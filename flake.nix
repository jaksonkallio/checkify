{
  description = "checkify: scheduled HTTP, TCP, DNS and ping checks with Prometheus metrics";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # Releases are git tags, so there is no version string in the tree to read. A date plus the short rev is the nixpkgs convention for builds from an arbitrary commit, and it changes whenever the source does.
      version = "0-unstable-${self.lastModifiedDate or "19700101"}-${
        self.shortRev or self.dirtyShortRev or "dirty"
      }";

      checkify =
        pkgs:
        pkgs.buildGoModule {
          pname = "checkify";
          inherit version;

          # Only what the Go build reads, so editing the README, docs or demo does not change the derivation and trigger a rebuild.
          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./go.mod
              ./go.sum
              ./cmd
              ./internal
            ];
          };

          # Changes whenever go.mod or go.sum does. When a dependency bump breaks the build with a hash mismatch, replace this with the "got:" value from the error.
          vendorHash = "sha256-8M2nDwgsq7HMB7cxzvjENkija+ZekBhm+rug/1aYbVI=";

          subPackages = [ "cmd" ];

          # Same flags as the Dockerfile. CGO stays off for the same reason: a static binary that runs anywhere.
          env.CGO_ENABLED = 0;
          ldflags = [
            "-s"
            "-w"
          ];

          # The main package is `./cmd`, so Go names the binary after the directory.
          postInstall = ''
            mv $out/bin/cmd $out/bin/checkify
          '';

          # buildGoModule runs `go test ./...` in the check phase. `-race` from the Makefile is left out because it needs cgo.

          meta = {
            description = "Scheduled HTTP, TCP, DNS and ping checks with Prometheus metrics";
            homepage = "https://github.com/jaksonkallio/checkify";
            license = lib.licenses.gpl3Only;
            mainProgram = "checkify";
          };
        };
    in
    {
      packages = forAllSystems (pkgs: rec {
        checkify = self.lib.checkify pkgs;
        default = checkify;
      });

      # `checkify pkgs` builds against the caller's nixpkgs instead of this flake's pin, for consumers that would rather not carry a second nixpkgs in their closure.
      lib.checkify = checkify;

      overlays.default = final: prev: {
        checkify = checkify final;
      };

      # `nix flake check` builds the package, which also runs the test suite, and checks formatting the way CI does.
      checks = forAllSystems (pkgs: {
        package = self.packages.${pkgs.stdenv.hostPlatform.system}.checkify;

        gofmt = pkgs.runCommand "checkify-gofmt" { nativeBuildInputs = [ pkgs.go ]; } ''
          unformatted="$(gofmt -l ${self.packages.${pkgs.stdenv.hostPlatform.system}.checkify.src})"
          if [ -n "$unformatted" ]; then
            echo "Not gofmt-formatted:"
            echo "$unformatted"
            exit 1
          fi
          touch $out
        '';
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          # The Go toolchain the package builds with, so `make test` in the shell and `nix build` agree.
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.checkify ];
          packages = [
            pkgs.gopls
            pkgs.gnumake
            # CI pins golangci-lint v2.12.2 in `.github/workflows/pr-checks.yml`; nixpkgs carries whatever its release has, so lint results can differ slightly between the two.
            pkgs.golangci-lint
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}

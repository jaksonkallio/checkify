Declarative HTTP, TCP, DNS, and ping checks with multi-environment support. Check metrics and pass/fail state available via Prometheus for visualization and alerting. 

See [demo/README.md](demo/README.md) for a demo.

![checkify metrics exposed in grafana via visualization panels](docs/screenshot.png)

## Features

- **Declarative YAML Configuration**: Define checks with endpoints, assertions, and intervals in YAML.
- **Multiple Check Types**: HTTP, TCP, DNS, and ping checks supported.
- **Multi-Environment Support**: Run the same checks across prod, stage, dev, external, etc.
- **Powerful Assertions**: Uses [CEL](https://github.com/google/cel-go) for asserting responses.
- **Monitoring Integration**: Check results are logged to stdout in JSON format and exposed as Prometheus metrics.

## Configuration

See [CONFIGURATION](docs/CONFIGURATION.md) for detailed configuration instructions.

## Commands

- `evaluator` - Run checks at their configured interval (default)
- `evaluate-once <check-name>` - Run a specific check once
- `validate` - Validate configuration file

## Nix

The repository is a flake. `nix run github:jaksonkallio/checkify -- evaluator` runs checkify against `config.yaml` in the current directory, and `nix profile install github:jaksonkallio/checkify` installs it. Append a tag to pin a release, as in `github:jaksonkallio/checkify/<tag>`; only tags cut after the flake was added carry one.

To use it from a NixOS configuration, add the flake as an input and either take `packages.<system>.default` or apply `overlays.default` to get `pkgs.checkify`. `lib.checkify pkgs` builds it against your own nixpkgs instead of the one this flake pins.

`nix develop` opens a shell with Go, gopls, golangci-lint and make, and `nix flake check` builds the package, runs the tests and checks gofmt. When go.mod or go.sum changes, `vendorHash` in `flake.nix` must change too: the build fails with a hash mismatch, and the `got:` value in that error is the new hash.

## Contributing

See [CONTRIBUTING](docs/CONTRIBUTING.md) for details.

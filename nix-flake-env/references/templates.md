# Templates

## Minimal devShell

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/<pinned-ref>";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f:
        nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [ pkgs.git pkgs.jq pkgs.curl ];
        };
      });
    };
}
```

## Packages, checks, and formatter

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/<pinned-ref>";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f:
        nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [ pkgs.git pkgs.jq ];
        };
      });

      packages = forAllSystems (pkgs: {
        # Replace with the project's real build.
        default = pkgs.stdenv.mkDerivation {
          pname = "example";
          version = "0.1.0";
          src = ./.;
          installPhase = "mkdir -p $out/bin && cp example $out/bin/";
        };
      });

      checks = forAllSystems (pkgs: {
        # Replace with the project's real test.
        default = pkgs.runCommand "check" { } "touch $out";
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
```

## Named devShells

Use a named shell when the project has a distinct environment that should not
be the default:

```nix
devShells = forAllSystems (pkgs: {
  default = pkgs.mkShell {
    packages = [ pkgs.git pkgs.jq ];
  };
  docs = pkgs.mkShell {
    packages = [ pkgs.mdbook ];
  };
});
```

Enter it with `nix develop .#docs`.

## Language shells

Use the version the project pins, not the newest.

```nix
# Node / Bun
packages = with pkgs; [ nodejs_22 bun ];
```

```nix
# Python
packages = with pkgs; [ python3 uv ];
```

```nix
# Rust
packages = with pkgs; [ rustc cargo rustfmt clippy ];
```

```nix
# Go
packages = with pkgs; [ go gopls ];
```

## direnv

`.envrc`:

```bash
use flake
```

`.gitignore`:

```text
.direnv/
```

## CI

```bash
nix develop --command <test-command>
```

or, when the flake defines a package:

```bash
nix build .#default
```

## Migrating from shell.nix

Move the `mkShell` body into `devShells.<system>.default`; keep the same
`packages`, `buildInputs`, and `shellHook`. Commit `flake.lock`, then remove
`shell.nix` only after every consumer uses `nix develop`.

---
name: nix-flake-env
description: "Use when a user explicitly wants a Nix flake to define a project's reproducible development environment: authoring or changing flake.nix, devShells, pinned inputs, shellHook, direnv integration, or migrating an ad-hoc or shell.nix setup to a flake. Not for NixOS system configuration, one-off tool execution, or package lookup."
---

# Nix Flake Environment

A project flake answers one question: **what does this repository need to
build, test, and run, pinned so every machine gets the same answer?** Keep it
to that question.

## 1. Decide whether a flake is the right tool

Use a flake when:

- the user explicitly asks for one;
- the project needs a reproducible toolchain across machines and CI;
- several tools, versions, environment variables, or a shell hook must be set
  together;
- the environment should be entered with `nix develop` or `direnv`.

Do not use a flake when:

- one command needs one tool: use `nix shell` or `nix run`;
- the target is the operating system, services, users, or boot: that is NixOS
  configuration;
- the language's own lockfile already gives the required reproducibility and
  the user did not ask for Nix.

A project flake is a development contract, not a system package list. Do not
put system services, global tools, or machine-specific state in it.

## 2. Inspect before writing

- Read the existing `flake.nix`, `flake.lock`, `shell.nix`, `.envrc`,
  `Justfile`/`Makefile`, CI, and language manifests.
- List the commands the environment must support: build, test, lint, format,
  dev server.
- Identify the exact tools and versions; prefer the project's existing pins.
- Check whether the repository is git-backed. A flake copies only tracked
  files; `git add` new files before `nix develop`.
- List the systems that must work: `x86_64-linux`, `aarch64-linux`,
  `x86_64-darwin`, `aarch64-darwin`.

Completion: you can name the commands the shell must make work, the tools each
needs, and the systems to support.

## 3. Shape the outputs

Use the smallest output set that serves the project:

| Output | Purpose | Command |
|---|---|---|
| `devShells.<system>.default` | interactive/dev environment | `nix develop` |
| `packages.<system>.<name>` | buildable artifacts | `nix build .#name` |
| `apps.<system>.<name>` | runnable programs | `nix run .#name` |
| `checks.<system>.<name>` | tests and validation | `nix flake check` |
| `formatter.<system>` | formatter | `nix fmt` |

Do not add outputs the project does not use. A dev environment usually needs
only `devShells`; add `packages` or `apps` when the repository actually
produces them.

## 4. Write the flake

Start from `references/templates.md`. The core shape:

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
          shellHook = ''
            export PROJECT_ROOT="$PWD"
          '';
        };
      });
    };
}
```

Rules:

- Pin `nixpkgs` to the project's existing ref, a release branch, or a commit;
  commit `flake.lock`.
- Prefer `pkgs.mkShell { packages = [ ... ]; }` for tools. Use
  `buildInputs`/`nativeBuildInputs` when a derivation needs them.
- Put environment variables and setup in `shellHook`; keep it idempotent.
- Do not add `flake-utils` just to iterate systems; `nixpkgs.lib.genAttrs` is
  enough. Add an input only when it earns its place.
- Avoid `--impure`. If an environment variable must come from outside,
  document it and provide a default in `shellHook`.
- Keep secrets out of the flake; read them from the environment at runtime.

## 5. Validate

Confirm flakes are enabled before blaming the flake: `nix show-config
experimental-features` must include `flakes`. Otherwise every command below
fails before the flake is evaluated.

```bash
nix flake show
nix flake check
nix develop --command <verification-command>
nix build .#<package>   # only if the flake defines one
nix run .#<app>         # only if the flake defines one
```

- `nix flake show` proves the outputs evaluate.
- `nix flake check` runs the checks and validates the flake.
- `nix develop --command ...` proves the shell provides the tools the task
  needs.
- Test the exact commands from the project's docs or CI, not just
  `--version`.
- If the flake is git-backed, confirm new files are tracked; otherwise
  `nix develop` may not see them.

## 6. Integrate

- **direnv** — `.envrc` with `use flake`; `nix-direnv` caches the shell. Do
  not commit `.direnv/`.
- **CI** — `nix develop --command <cmd>` or `nix build`; use the same
  `flake.lock`.
- **Editors** — enter the shell through direnv or `nix develop`; do not install
  project tools globally.
- **Named shells** — `devShells.<system>.<name>` is entered with
  `nix develop .#<name>`; `default` is the convention, not a requirement.
- **Migration** — move `shell.nix` contents into `devShells`; keep
  `shell.nix` only while another consumer still needs it.

## 7. Boundaries

- NixOS system configuration (services, users, boot, firewall) is a different
  flake shape, not a project development environment.
- One-off tools belong in `nix shell` or `nix run`, not in the project flake.
- Finding a package name is a lookup problem; use the package index or
  `nix-locate`, and do not guess attribute names.
- A project flake should not install global tools or enable system services.

## Evidence rules

- Prefer the repository's pinned `nixpkgs` and existing `flake.lock` over the
  registry.
- A flake output that evaluates is not a shell that works; run the project's
  commands.
- Do not update `flake.lock` as a side effect of setup; update only when the
  task is to move pins.
- Do not add inputs, outputs, or tools the project does not use.
- Add a tool because a project command needs it, not because the agent
  habitually uses it.

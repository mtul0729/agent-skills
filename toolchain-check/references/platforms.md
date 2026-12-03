# Platform Notes

Use these after the baseline and scope are clear. The mechanism differs by
platform; the diff and verification do not.

Commands below are defaults, not repository conventions. When a repository
documents its own build or switch task, use that instead.

## NixOS

- Declared system packages: `environment.systemPackages` in the flake.
- Declared user packages: Home Manager `home.packages`.
- Build without activating: `nixos-rebuild dry-build --flake ...`, or the
  repository's documented build task when it has one.
- Activate: use the repository's documented switch task when it has one;
  otherwise `nixos-rebuild switch --flake .#<host>`. Use the host's privilege
  mechanism (`run0` where available, otherwise `sudo`).
- Current generation: `nixos-rebuild list-generations` or
  `readlink -f /run/current-system`.
- Rollback: `nixos-rebuild switch --rollback` or select a generation at boot.
- Do not use `nix-env -i`; the next rebuild drops it.
- Check services and ports: `systemctl status`, `ss -lntup`.

## Debian / Ubuntu

- Manifest: the repository's package list, Ansible role, or meta-package.
- Dry-run: `apt-get install --dry-run <packages>`.
- Installed state: `dpkg-query -W -f='${Status} ${Version}\n' <package>`.
- Avoid `apt install` on a system managed by a declarative tool.

## Fedora / RHEL

- Dry-run: `dnf install --assumeno <packages>`.
- Installed state: `rpm -q <package>`.

## Arch

- Dry-run: `pacman -S --print <packages>`.
- Installed state: `pacman -Q <package>`.

## macOS

- Manifest: `Brewfile`; apply with `brew bundle`.
- Dry-run: `brew bundle check --verbose`.
- Installed state: `brew list --versions <formula>`.

## Containers

- The image is the baseline. Do not mutate a running container to add system
  tools; change the `Dockerfile` or devcontainer definition and rebuild.
- Check the image architecture against the host:
  `docker version --format '{{.Server.Arch}}'`, `uname -m`.

## Verification patterns

- A command that prints a version is weaker than a command that exercises the
  feature the baseline needs.
- For services, verify the unit is active and the intended port is listening.
- For language runtimes, verify the interpreter the service will actually use,
  not just the one first on `PATH`.

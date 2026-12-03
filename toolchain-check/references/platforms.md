# Platform Notes

Use these to read the declared baseline and the installed state. They do not
prescribe how to install or configure anything.

Do not install, remove, or reconfigure anything to make a check pass. Report
the state you found.

## NixOS

- Declared system packages: `environment.systemPackages` in the flake.
- Declared user packages: Home Manager `home.packages` when Home Manager is
  used; otherwise `users.users.<name>.packages`.
- Current generation: `readlink -f /run/current-system`.
- Installed command: `command -v <tool>`, or `scripts/probe.sh` for a batch.
- Do not infer declared packages from the running system; read the flake.

## Debian / Ubuntu

- Manifest: the repository's package list, Ansible role, or meta-package.
- Installed state: `dpkg-query -W -f='${Status} ${Version}\n' <package>`.

## Fedora / RHEL

- Installed state: `rpm -q <package>`.

## Arch

- Installed state: `pacman -Q <package>`.

## macOS

- Manifest: `Brewfile`.
- Installed state: `brew list --versions <formula>`.

## Containers

- The image is the baseline. Read the `Dockerfile` or devcontainer definition.
- Check the image architecture against the host:
  `docker version --format '{{.Server.Arch}}'`, `uname -m`.

## Verification patterns

- A command that prints a version is weaker than a command that exercises the
  feature the baseline needs.
- For services, verify the unit is active and the intended port is listening.
- For language runtimes, verify the interpreter the service will actually use,
  not just the one first on `PATH`.

# FAF NixOS hosts

Both hosts follow the same `main` commit, including the lockfile and the
`secrets` Git submodule revision. NixOS selects `fafprod3` or `faftest2`
from the current hostname. No host-specific branches or flake flags are needed.

## Private modules

The private repository contains the two machines' network settings, SSH
allowlists and private storage addresses. Keep its history private. Never
publish the preservation branches or the old private repository archives.

For a fresh checkout, use an account with read access to both repositories.
Clone only `main` in the private repository. The submodule URL in
`.gitmodules` points to the host's local checkout so that Nix can evaluate
the pinned revision without authenticating to GitHub during a rebuild.

```sh
umask 077
git clone --branch main --single-branch --no-recurse-submodules \
  https://github.com/FAForever/nixos-configuration.git /etc/nixos
cd /etc/nixos
git clone --branch main --single-branch --no-tags \
  git@github.com:FAForever/nixos-configuration-secrets.git secrets
git submodule init -- secrets
git submodule update --no-fetch --checkout -- secrets
```

The initrd SSH host key and Storage Box credentials are separate, ignored
runtime files under `/etc/nixos/secrets`. Provision those files separately
on their own host. Never copy them between hosts or add them to Git.

## Deployment

Publish any private module changes to private `main` before committing
the new submodule pin in the parent. Check both worktrees for local changes.
On a host with GitHub access, fetch the private objects before advancing
the public checkout. Use the same sequence on test and then production.

```sh
cd /etc/nixos
git -C secrets fetch --no-tags origin main
git pull --no-recurse-submodules --ff-only origin main
git submodule update --no-fetch --checkout -- secrets
git submodule status
nixos-rebuild build --flake .
```

On hosts without GitHub access, transfer both `main` branches using Git
bundles over SSH, then select the same submodule pin before building.

To activate an approved revision, run `nixos-rebuild switch --flake /etc/nixos`
as root on that host. Verify test first. A Git checkout alone changes neither
the active configuration nor the boot generation.

Keep each host's database mounts as configured. On test the live MariaDB
directory is **not** the older dedicated dataset mounted at `faf-db`.

The production backup service streams a logical dump from MariaDB in K3s
to a private, per-run CIFS mount. It needs the local Storage Box credential
file, a running database pod and room for a new compressed dump before
rotation. It keeps seven dated dumps and leaves the old numbered directories
alone. Verify capacity and restore a dump in isolation before relying on it.

## Public CI

Run `bash ci/check-nixos.sh` to check the committed public tree. The check
parses the Nix files and evaluates both active systems with disposable
inputs in a temporary directory. It does not read the private submodule,
build a system or activate anything. Check the actual private configuration
on the target host before deployment.

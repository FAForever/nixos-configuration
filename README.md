# FAF NixOS hosts

Both hosts follow the same `main` commit, including the lockfile and the
`secrets` Git submodule revision. NixOS selects `fafprod3` or `faftest2`
from the current hostname. No host-specific branches or flake flags are needed.

## Private modules

The private repository contains the two machines' network settings, SSH
allowlists and private storage addresses. Keep its history private. Never
publish the preservation branches or the old private repository archives.

For a new installation, check out the parent repository at `/etc/nixos`
without recursion. Provision the private repository at `/etc/nixos/secrets`
and check out the revision pinned by the parent. The submodule URL points
to this local repository so Nix can read the pin without GitHub access.
Distribute private commits to both hosts before updating the parent pin.
While the repositories have no shared remote for these commits, transfer
them over SSH using Git bundles. Never use a recursive public checkout to
provision the private modules.

The initrd SSH host key and Storage Box credentials are separate, ignored
runtime files under `/etc/nixos/secrets`. Provision those files separately
on their own host. Never copy them between hosts or add them to Git.

## Deployment

Check both repositories for local changes before updating. Advance the
parent with a fast-forward, then select the matching private revision.

```sh
cd /etc/nixos
git submodule update --no-fetch --checkout -- secrets
nixos-rebuild build --flake .
```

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

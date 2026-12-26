# FAF NixOS hosts

Both machines use the same flake, lockfile and common module. The final
commit on each host pins its own private Git repository at `secrets`.
Keep the host pins separate when integrating changes. Never push the
preservation branches or the private repositories to a public remote.

Deploy the matching private repository at `/etc/nixos/secrets` before
building. Nix reads its pinned revision locally. The host module
`secrets/<hostname>.nix` supplies network settings, SSH allowlists and
any private storage addresses. Runtime credentials and the initrd SSH
private key must exist on disk, outside the tracked flake source. Back
them up separately before changing checkouts. Updating a private module
requires committing it in that repository and updating the host gitlink.

From the host's `/etc/nixos` checkout, build without activation with

```sh
nix build --no-link --no-update-lock-file ".#nixosConfigurations.$(hostname).config.system.build.toplevel"
```

Keep each host's database mounts as configured. On test the live MariaDB
directory is **not** the older dedicated dataset mounted at `faf-db`.

The production backup service streams a logical dump from MariaDB in K3s
to a private, per-run CIFS mount. It needs the local Storage Box credential
file, a running database pod and room for a new compressed dump before
rotation. It keeps seven dated dumps and leaves the old numbered directories
alone. Verify capacity and restore a dump in isolation before relying on it.

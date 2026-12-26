#!/usr/bin/env bash
# Evaluate the committed public tree, even when a private checkout exists locally.
set -euo pipefail
umask 077
cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d)
trap 'rm -r -- "$tmp"' EXIT
tree="$tmp/public"
mkdir -p "$tree/secrets"
git archive HEAD flake.nix flake.lock common machines | tar -x -C "$tree"

# The disposable private key stays outside the flake source.
ssh-keygen -q -t ed25519 -N '' -C ci -f "$tmp/key"
cat > "$tree/secrets/users.nix" <<NIX
let keys = [ "$(cat "$tmp/key.pub")" ]; in {
  boot.initrd.network.ssh.authorizedKeys = keys;
  users.users.root.openssh.authorizedKeys.keys = keys;
}
NIX
cat > "$tree/secrets/fafprod3.nix" <<'NIX'
{ fileSystems."/opt/faf/backups".device = "//backup.invalid/share"; }
NIX
cat > "$tree/secrets/faftest2.nix" <<'NIX'
{ networking.interfaces.eth0.ipv4.addresses = [
    { address = "192.0.2.1"; prefixLength = 24; }
  ];
}
NIX

while IFS= read -r -d '' file; do
  nix-instantiate --parse "$file" >/dev/null
done < <(find "$tree" -name '*.nix' -type f -print0)

for host in fafprod3 faftest2; do
  echo "Evaluating $host"
  nix eval --raw --no-update-lock-file --no-write-lock-file \
    "path:$tree#nixosConfigurations.$host.config.system.build.toplevel.drvPath" >/dev/null
done

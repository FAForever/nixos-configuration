{ config, pkgs, ... }:

{
  systemd.timers.db-backup = {
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = "02:00:00";
  };

  systemd.services.db-backup = {
    description = "Back up the K3s MariaDB databases to the Storage Box";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "k3s.service" ];
    path = [ config.services.k3s.package pkgs.coreutils pkgs.gnugrep pkgs.zstd pkgs.cifs-utils ];
    serviceConfig = {
      Type = "oneshot";
      PrivateMounts = true;
      RuntimeDirectory = "faf-db-backup";
      RuntimeDirectoryMode = "0700";
      UMask = "0077";
    };
    # Resolve the Storage Box on each run. Its address can change while a
    # long-lived CIFS session remains connected to the previous server.
    script = ''
      set -euo pipefail
      mount.cifs "${config.fileSystems."/opt/faf/backups".device}" "$RUNTIME_DIRECTORY" \
        -o nosharesock,seal,vers=3.0,credentials=/etc/nixos/secrets/bx10-secrets
      mkdir -p "$RUNTIME_DIRECTORY/faf-db"
      cd "$RUNTIME_DIRECTORY/faf-db"
      tmp=$(mktemp .mariadb-XXXXXXXX)
      trap 'rm -f -- "$tmp"' EXIT

      k3s kubectl -n faf-infra exec mariadb-0 -c mariadb -- sh -ec '
        export MYSQL_PWD="$MARIADB_ROOT_PASSWORD"
        exec mariadb-dump --user=root --single-transaction --quick --hex-blob \
          --routines --events --triggers --all-databases
      ' | zstd -T2 -c > "$tmp"
      # Decompress to check the frame checksum and reject empty/truncated SQL.
      zstd -dc "$tmp" | tail -n 1 | grep -q '^-- Dump completed on '
      mv -f -- "$tmp" "mariadb-$(date -u +%F).sql.zst"
      trap - EXIT

      # Rotate only completed dumps, leaving the old numbered directories alone.
      export LC_ALL=C
      dumps=(mariadb-????-??-??.sql.zst)
      if (( ''${#dumps[@]} > 7 )); then
        rm -- "''${dumps[@]:0:''${#dumps[@]}-7}"
      fi
    '';
  };
}

{ pkgs, ... }:

let
    serverDir = "/mnt/games/Minecraft/GTNH-Server-2.9";
    repoDir = "/mnt/storage/Minecraft/backups/gtnh-restic";

    restic = "${pkgs.restic}/bin/restic";
    mcrcon = "${pkgs.mcrcon}/bin/mcrcon";

    backupScript = pkgs.writeShellScript "gtnh-backup" ''
        set -euo pipefail

        export RESTIC_REPOSITORY="${repoDir}"
        export RESTIC_PASSWORD_FILE="$CREDENTIALS_DIRECTORY/restic-password"

        running=0
        paused=0

        rcon() {
          ${mcrcon} -H 127.0.0.1 -P 25575 "$@"
        }

        resume_saves() {
          if [ "$paused" -eq 1 ]; then
            echo "Restoring Minecraft autosaves..."
            rcon "save-on" || {
              echo "WARNING: Failed to restore Minecraft autosaves" >&2
              return 1
            }
            paused=0
          fi
        }

        # Always try to resume saving after an error.
        trap resume_saves EXIT

        if ${pkgs.systemd}/bin/systemctl is-active --quiet gtnh.service; then
          echo "GTNH is running; preparing live backup."

          export MCRCON_PASS="$(
            ${pkgs.coreutils}/bin/cat \
              "$CREDENTIALS_DIRECTORY/rcon-password"
          )"

          # Check connectivity before changing save state.
          rcon "list"

          # Prevent normal world saves during the copy.
          rcon "save-off"
          paused=1

          # Request an explicit world save.
          rcon "save-all"

          running=1
        else
          echo "GTNH is stopped; backing up offline."
        fi

        # Backup current server directory.
        ${restic} backup "${serverDir}" \
          --exclude "logs" \
          --exclude "crash-reports"

        # Restore normal saving immediately after backup.
        if [ "$running" -eq 1 ]; then
          resume_saves
        fi

        trap - EXIT

        # Retention and cleanup.
        ${restic} forget \
          --keep-daily 7 \
          --keep-weekly 4 \
          --prune

        echo "GTNH backup completed successfully."
    '';

in
{
    environment.systemPackages = [
        pkgs.restic
    ];

    systemd.services.gtnh-backup = {
        description = "Backup GTNH 2.9.0 RC2";

        unitConfig.RequiresMountsFor = [
            serverDir
            repoDir
        ];

        serviceConfig = {
            Type = "oneshot";
            User = "root";

            LoadCredential = [
                "rcon-password:/etc/credstore/gtnh-rcon"
                "restic-password:/etc/credstore/gtnh-restic"
            ];

            ExecStart = backupScript;

            TimeoutStartSec = "infinity";
        };
    };

    systemd.timers.gtnh-backup = {
        description = "Scheduled GTNH backups";

        wantedBy = [ "timers.target" ];

        timerConfig = {
            OnCalendar = "*-*-* 00,06,12,18:00:00";
            Persistent = true;
            Unit = "gtnh-backup.service";
        };
    };
}

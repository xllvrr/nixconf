{ pkgs, ... }:

let
    serverDir = "/mnt/games/Minecraft/GTNH-Server-2.9";
    repoDir = "/mnt/storage/Minecraft/backups/gtnh-restic";

    restic = "${pkgs.restic}/bin/restic";
    mcrcon = "${pkgs.mcrcon}/bin/mcrcon";

    backupScript = pkgs.writeShellScript "gtnh-backup" ''
        set -eu

        export RESTIC_REPOSITORY="${repoDir}"
        export RESTIC_PASSWORD_FILE="$CREDENTIALS_DIRECTORY/restic-password"

        paused=0
        running=0

        rcon() {
          ${pkgs.coreutils}/bin/timeout 30s \
            ${mcrcon} -H 127.0.0.1 -P 25575 "$@"
        }

        resume_saves() {
          if [ "$paused" -eq 1 ]; then
            echo "Re-enabling Minecraft saves..."
            if rcon "save-on"; then
              paused=0
            else
              echo "ERROR: Could not re-enable Minecraft saves!" >&2
              return 1
            fi
          fi
        }

        # Always try to re-enable saving on exit.
        trap 'resume_saves' EXIT

        # Shared lock with the shutdown script.
        exec 9>/run/lock/gtnh-world.lock
        ${pkgs.util-linux}/bin/flock -x 9

        if ${pkgs.systemd}/bin/systemctl is-active --quiet gtnh.service; then
          running=1

          export MCRCON_PASS="$(
            ${pkgs.coreutils}/bin/cat \
              "$CREDENTIALS_DIRECTORY/rcon-password"
          )"

          echo "GTNH running: preparing live backup."

          # Confirm RCON is available before touching save state.
          rcon "list"

          # Flush current world state before pausing ordinary saves.
          rcon "save-all"
          rcon "save-off"
          paused=1
        else
          echo "GTNH stopped: performing offline backup."
        fi

        # Only a completed backup creates a retained snapshot.
        ${restic} backup "${serverDir}" \
          --tag gtnh \
          --exclude "logs" \
          --exclude "crash-reports"

        # Resume Minecraft saves before maintenance.
        resume_saves

        # Allow shutdown while repository maintenance proceeds.
        ${pkgs.util-linux}/bin/flock -u 9

        echo "Pruning older GTNH snapshots..."

        ${restic} forget \
          --tag gtnh \
          --keep-daily 7 \
          --keep-weekly 4 \
          --prune

        trap - EXIT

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

            TimeoutStartSec = 900;
        };
    };

    systemd.timers.gtnh-backup = {
        description = "Scheduled GTNH backups";

        wantedBy = [ "timers.target" ];

        timerConfig = {
            OnCalendar = "*-*-* 03:00:00";
            Persistent = true;
            Unit = "gtnh-backup.service";
        };
    };
}

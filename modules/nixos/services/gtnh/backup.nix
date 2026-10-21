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

        # Check GTNH state after acquiring the lock.
        state="$(${pkgs.systemd}/bin/systemctl show \
          --value --property=ActiveState gtnh.service)"

        case "$state" in
          active)
            echo "GTNH active: preparing live backup."

            export MCRCON_PASS="$(
              ${pkgs.coreutils}/bin/cat \
                "$CREDENTIALS_DIRECTORY/rcon-password"
            )"

            # Verify RCON before modifying save state.
            rcon "list"

            rcon "save-all"
            rcon "save-off"
            paused=1
            ;;

          inactive)
            echo "GTNH stopped: preparing offline backup."

            # Ensure no server process remains before copying.
            if ${pkgs.systemd}/bin/systemctl show \
              --value --property=MainPID gtnh.service |
              ${pkgs.gnugrep}/bin/grep -qv '^0$'; then
              echo "ERROR: GTNH process may still exist." >&2
              exit 1
            fi
            ;;

          *)
            echo "GTNH state is $state; skipping backup."
            exit 0
            ;;
        esac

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

    systemd.services = {
        gtnh-backup = {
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

        gtnh-backup-check = {
            description = "Verify GTNH Restic repository";

            serviceConfig = {
                Type = "oneshot";
                User = "root";

                LoadCredential = [
                    "restic-password:/etc/credstore/gtnh-restic"
                ];

                ExecStart = pkgs.writeShellScript "gtnh-backup-check" ''
                    export RESTIC_PASSWORD_FILE="$CREDENTIALS_DIRECTORY/restic-password"
                    export RESTIC_REPOSITORY="${repoDir}"

                    exec ${pkgs.restic}/bin/restic check
                '';
            };
        };
    };

    systemd.timers = {
        gtnh-backup = {
            description = "Scheduled GTNH backups";

            wantedBy = [ "timers.target" ];

            timerConfig = {
                OnCalendar = "*-*-* 03:00:00";
                Persistent = true;
                Unit = "gtnh-backup.service";
            };
        };

        gtnh-backup-check = {
            description = "Weekly backup integrity check";

            wantedBy = [ "timers.target" ];

            timerConfig = {
                OnCalendar = "Sun *-*-* 05:00:00";
                Persistent = true;
            };
        };
    };

}

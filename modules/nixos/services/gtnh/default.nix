{ pkgs, ... }:

let
    dataDir = "/mnt/games/Minecraft/GTNH-Server-2.9";

    # Replace with your actual Linux username.
    serverUser = "xllvr";

    java = "${pkgs.jdk21_headless}/bin/java";
    mcrcon = "${pkgs.mcrcon}/bin/mcrcon";

    # Settings managed by NixOS.
    # Other existing properties remain untouched.
    settings = {
        "server-ip" = "127.0.0.1";
        "server-port" = "25565";
        "online-mode" = "true";
        "white-list" = "true";
        "enable-rcon" = "true";
        "rcon.port" = "25575";
    };

    settingsFile = pkgs.writeText "gtnh-settings.json" (builtins.toJSON settings);

    prepareScript = pkgs.writeShellScript "gtnh-prepare" ''
            set -eu

            ${pkgs.python3}/bin/python3 - \
              "${dataDir}/server.properties" \
              "${settingsFile}" <<'PY'
        import json
        import os
        import pathlib
        import sys
        import tempfile

        path = pathlib.Path(sys.argv[1])
        settings = json.loads(
            pathlib.Path(sys.argv[2]).read_text()
        )

        credential = (
            pathlib.Path(os.environ["CREDENTIALS_DIRECTORY"])
            / "rcon-password"
        )

        password = credential.read_text().strip()
        if not password:
            raise RuntimeError("Empty RCON password")

        settings["rcon.password"] = password

        # Preserve GTNH-specific settings.
        original = (
            path.read_text(encoding="latin-1")
            if path.exists()
            else ""
        )

        lines = []
        seen = set()

        for line in original.splitlines():
            stripped = line.strip()

            if not stripped.startswith(("#", "!")) and "=" in line:
                key = line.split("=", 1)[0].strip()

                if key in settings:
                    if key not in seen:
                        lines.append(f"{key}={settings[key]}")
                        seen.add(key)
                    continue

            lines.append(line)

        for key, value in settings.items():
            if key not in seen:
                lines.append(f"{key}={value}")

        fd, tmp = tempfile.mkstemp(
            dir=path.parent,
            prefix=".gtnh-properties-"
        )

        try:
            os.fchmod(fd, 0o600)
            with os.fdopen(fd, "w", encoding="latin-1") as f:
                f.write("\n".join(lines) + "\n")
            os.replace(tmp, path)
        except BaseException:
            os.unlink(tmp)
            raise
        PY
    '';

    stopScript = pkgs.writeShellScript "gtnh-stop" ''
        set -eu

        # Run as root using ExecStop = "+..."
        export MCRCON_PASS="$(
          ${pkgs.coreutils}/bin/cat /etc/credstore/gtnh-rcon
        )"

        rcon() {
          ${pkgs.coreutils}/bin/timeout 15s \
            ${mcrcon} -H 127.0.0.1 -P 25575 "$@"
        }

        # systemd can invoke ExecStop after Java has exited.
        if [ -z "''${MAINPID:-}" ] || ! kill -0 "$MAINPID" 2>/dev/null; then
          echo "GTNH is already stopped."
          exit 0
        fi

        # Coordinate with the backup service.
        exec 9>/run/lock/gtnh-world.lock
        ${pkgs.util-linux}/bin/flock -x 9

        if ! kill -0 "$MAINPID" 2>/dev/null; then
          echo "GTNH exited while waiting for backup."
          exit 0
        fi

        echo "Saving GTNH world..."

        if ! rcon "save-all"; then
          echo "WARNING: RCON save failed; systemd will use SIGINT." >&2
          exit 1
        fi

        echo "Requesting GTNH shutdown..."

        # Minecraft may close RCON before returning a response.
        if ! rcon "stop"; then
          echo "RCON stop returned an error; checking Java process." >&2
        fi

        # Wait for Minecraft to finish shutting down.
        count=0
        while kill -0 "$MAINPID" 2>/dev/null; do
          if [ "$count" -ge 120 ]; then
            echo "ERROR: GTNH did not stop within 120 seconds." >&2
            exit 1
          fi

          ${pkgs.coreutils}/bin/sleep 1
          count=$((count + 1))
        done

        echo "GTNH stopped."
    '';

in
{

    imports = [ ./backup.nix ];

    systemd.services.gtnh = {
        description = "GTNH 2.9.0 RC2 Server";

        # Deliberately no wantedBy:
        # start and stop manually.

        unitConfig.RequiresMountsFor = [ dataDir ];

        serviceConfig = {
            Type = "simple";
            User = serverUser;
            WorkingDirectory = dataDir;

            LoadCredential = [
                "rcon-password:/etc/credstore/gtnh-rcon"
            ];

            ExecStartPre = prepareScript;

            ExecStart = ''
                ${java} -Xms6G -Xmx8G -Dfml.readTimeout=180 -Duser.language=en @java9args.txt -jar lwjgl3ify-forgePatches.jar nogui
            '';

            ExecStop = "+${stopScript}";

            TimeoutStopSec = 1020;
            KillSignal = "SIGINT";
            Restart = "no";
        };
    };
}

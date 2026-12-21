{
    inputs,
    lib,
    pkgs,
    repoRoot,
    ...
}:
let
    # Clipboard picker.
    fuzzclip = pkgs.writeShellApplication {
        name = "fuzzclip";
        runtimeInputs = [
            pkgs.cliphist
            pkgs.fuzzel
            pkgs.wl-clipboard
        ];
        text = ''
            selection="$(cliphist list | fuzzel -d -p 'Clipboard history below:')" || exit 0
            [ -n "$selection" ] || exit 0

            printf '%s\n' "$selection" | cliphist decode | wl-copy
        '';
    };

    # Noctalia screenshot mode picker.
    noctalia-shot = pkgs.writeShellApplication {
        name = "noctalia-shot";
        runtimeInputs = [
            inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
            pkgs.fuzzel
            pkgs.jq
            pkgs.niri
        ];
        text = ''
            mode="$(printf "region\nwindow\nfullscreen\npick screen\nall screens" | fuzzel -d -p 'Screenshot mode')" || exit 0

            case "$mode" in
                "region") noctalia msg screenshot-region;;
                "window")
                  window_id="$(niri msg -j pick-window | jq -r '.id // empty')" || exit 0
                  [ -n "$window_id" ] || exit 0
                  niri msg action screenshot-window --id "$window_id" --write-to-disk false
                  ;;
                "fullscreen") noctalia msg screenshot-fullscreen;;
                "pick screen") noctalia msg screenshot-fullscreen pick;;
                "all screens") noctalia msg screenshot-fullscreen all;;
            esac
        '';
    };

    # Audio recorder managed by a user service so only its own pipeline is stopped.
    record-audio-worker = pkgs.writeShellApplication {
        name = "record-audio-worker";
        runtimeInputs = [
            pkgs.coreutils
            pkgs.lame
            pkgs.pipewire
            pkgs.xdg-user-dirs
        ];
        text = ''
            state_dir="''${XDG_RUNTIME_DIR:?}/record-audio"
            mkdir -p "$state_dir"

            filename="$(xdg-user-dir DOWNLOAD)/out_$(date +%Y-%m-%d_%H-%M-%S).mp3"
            printf '%s\n' "$filename" > "$state_dir/output"

            pw-record -a -P '{ stream.capture.sink=true }' - \
              | lame -r -s 48 -m s -V7 - "$filename"
        '';
    };

    # Toggle the audio recorder service and copy the completed file URI on stop.
    record-audio = pkgs.writeShellApplication {
        name = "record-audio";
        runtimeInputs = [
            pkgs.coreutils
            pkgs.systemd
            pkgs.wl-clipboard
        ];
        text = ''
            state_dir="''${XDG_RUNTIME_DIR:?}/record-audio"

            if systemctl --user is-active --quiet record-audio.service; then
              systemctl --user stop record-audio.service

              if [ -s "$state_dir/output" ]; then
                filename="$(< "$state_dir/output")"
                [ -f "$filename" ] && wl-copy -t text/uri-list <<< "file://''${filename}"
              fi
            else
              systemctl --user start record-audio.service
            fi
        '';
    };

    # GTHN journal viewer session, opened in a dedicated kitty OS window.
    gtnh-session = pkgs.writeTextFile {
        name = "gtnh-kitty-session";
        text = builtins.readFile (repoRoot + "/configs/kitty/gtnh.session");
    };

    # Cheatsheet of the kitty keybinds and the niri keybinds that drive the
    # kitty workflow.
    kitty-keybinds-sheet = pkgs.writeTextFile {
        name = "kitty-keybinds";
        text = builtins.readFile (repoRoot + "/configs/kitty/keybinds.md");
    };

    # Show the kitty cheatsheet in the terminal pager.
    kitty-help = pkgs.writeShellApplication {
        name = "kitty-help";
        runtimeInputs = [ pkgs.bat ];
        text = ''
            exec bat --paging=always ${kitty-keybinds-sheet}
        '';
    };

    # Music player, run directly in the kitty window spawned by niri.
    music = pkgs.writeShellApplication {
        name = "music";
        runtimeInputs = [ pkgs.rmpc ];
        text = ''
            exec rmpc
        '';
    };

    # Editor shell for this repository, run directly in the kitty window spawned by niri.
    nixconf = pkgs.writeShellApplication {
        name = "nixconf";
        runtimeInputs = [ pkgs.fish ];
        text = ''
            cd "$HOME/nixconf"
            exec fish
        '';
    };

    # GTHN journal viewer. Spawns its own kitty OS window from a session file
    # so the layout (journal on top, control shell below) is restored.
    gtnh = pkgs.writeShellApplication {
        name = "gtnh";
        runtimeInputs = [
            pkgs.kitty
            pkgs.systemd
        ];
        text = ''
            exec kitty --session ${gtnh-session}
        '';
    };
in
{
    home.packages = [
        fuzzclip
        noctalia-shot
        record-audio
        music
        nixconf
        gtnh
        kitty-help
    ];

    systemd.user.services.record-audio = {
        Unit.Description = "Record desktop audio";
        Service = {
            Type = "simple";
            ExecStart = lib.getExe record-audio-worker;
            KillSignal = "SIGINT";
            TimeoutStopSec = 5;
        };
    };
}

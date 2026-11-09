{
    inputs,
    lib,
    pkgs,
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

    # Tmux sessions.
    tmux-music = pkgs.writeShellApplication {
        name = "tmux-music";
        runtimeInputs = [
            pkgs.tmux
            pkgs.rmpc
        ];
        text = ''
            tmux has-session -t music 2>/dev/null ||
                tmux new-session -d -s music -n "rmpc" "rmpc";
            tmux attach -t music
        '';
    };

    tmux-nixconf = pkgs.writeShellApplication {
        name = "tmux-nixconf";
        runtimeInputs = [ pkgs.tmux ];
        text = ''
            tmux has-session -t nixconf 2>/dev/null || \
              tmux new-session -d -s nixconf -c "$HOME/nixconf"
            tmux attach -t nixconf
        '';
    };

    tmux-gtnh = pkgs.writeShellApplication {
        name = "tmux-gtnh";
        runtimeInputs = [
            pkgs.tmux
            pkgs.systemd
        ];
        text = ''
            if ! tmux has-session -t gtnh 2>/dev/null; then
              journal_pane="$(
                tmux new-session -d -P -F '#{pane_id}' -s gtnh -n server \
                  "journalctl -u gtnh -f"
              )"
              control_pane="$(
                tmux split-window -v -p 30 -P -F '#{pane_id}' \
                  -t "$journal_pane"
              )"
              tmux select-pane -t "$journal_pane" -T journal
              tmux select-pane -t "$control_pane" -T control
            fi

            if [ -n "''${TMUX:-}" ]; then
              exec tmux switch-client -t gtnh
            else
              exec tmux attach-session -t gtnh
            fi
        '';
    };
in
{
    home.packages = [
        fuzzclip
        noctalia-shot
        record-audio
        tmux-music
        tmux-nixconf
        tmux-gtnh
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

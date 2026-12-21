# kitty keybinds

`Mod` is the Super key. Mirrors `modules/home/apps/terminal/kitty.nix`
and the niri keybinds in `configs/niri/config.kdl`.

## kitty

### Clipboard

    Alt+C        copy selection to clipboard (copy_on_select also does this)
    Alt+V        paste from clipboard

### Tabs

    Ctrl+T       new tab
    Ctrl+W       close tab
    Ctrl+1..9    goto tab 1..9

### Splits

    Ctrl+Alt+J   horizontal split
    Ctrl+Alt+K   vertical split

### Split navigation

    Ctrl+Shift+H / Ctrl+Shift+J / Ctrl+Shift+K / Ctrl+Shift+L
                 focus split left / down / up / right

### Mouse

    Middle click       paste from clipboard
    Triple click       select line

## niri (kitty workflow)

### Launch, tabs, windows

    Mod+Return   open terminal (kitty)
    Mod+W        toggle tabbed column
    Mod+O        overview
    Mod+C        close window
    Mod+F        fullscreen window

### Focus movement

    Mod+H / Mod+J / Mod+K / Mod+L
                 focus column left / window down / window up / column right

### Swap & move

    Mod+Ctrl+H / Mod+Ctrl+L          swap window left / right
    Mod+Ctrl+J / Mod+Ctrl+K          move window down / up
    Mod+Ctrl+Shift+H / Mod+Ctrl+Shift+L
                                     move column left / right

### Columns

    Mod+Alt+H / Mod+Alt+L            toggle merge left / right
    Mod+Alt+J                        consume window into column
    Mod+Alt+K                        expel window from column

### Resize

    Mod+Minus / Mod+Equal            column width -10% / +10%
    Mod+Shift+Minus / Mod+Shift+Equal
                                     window height -10% / +10%
    Mod+BackSpace                    reset window height

### Floating

    Mod+Z        toggle floating
    Mod+M        move window to floating
    Mod+Shift+Z  move window to tiling
    Mod+Shift+M  focus floating

### Workspaces

    Mod+1..0            switch to workspace 1..10
    Mod+Shift+1..0      move window to workspace 1..10

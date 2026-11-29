# Caelestia desktop dotfiles

This Arch Linux setup uses Hyprland, Caelestia Shell, and Quickshell. The taskbar appears when you hover at the left edge. Kitty and Bash share the desktop's cyan accent.

## Restore

Back up your existing configuration before copying these files. The paths under `config/` map to `~/.config/`, with two exceptions for Bash.

| Repo path | Destination |
|---|---|
| `config/caelestia`, `config/hypr`, `config/quickshell` | The matching directories under `~/.config/` |
| `config/kitty`, `config/starship.toml` | `~/.config/kitty`, `~/.config/starship.toml` |
| `config/bash/bashrc`, `config/bash/bash_profile` | `~/.bashrc`, `~/.bash_profile` |

Install Hyprland, Caelestia Shell and CLI, and a Quickshell build that matches the installed Qt version. This copy of the shell is based on Caelestia Shell v2.5.0. Review the monitor entries in `config/hypr/hyprland-gui.lua` before restoring to different hardware. [Caelestia installation guide](https://github.com/caelestia-dots/shell#installation)

Install IBM Plex Sans and JetBrainsMono Nerd Font from the Arch packages `ttf-ibm-plex` and `ttf-jetbrains-mono-nerd`. Install Cormorant Garamond Semibold for the dashboard calendar heading. [Cormorant source](https://github.com/CatharsisFonts/Cormorant)

For the terminal, install Kitty, Starship, eza, fzf, Zoxide, Direnv, fd, bat, and Neovim. Bash loads programmable completion from the Arch `bash-completion` package or a user install at `~/.local/share/bash-completion/bash_completion`. Inline suggestions use ble.sh from `~/.local/share/blesh/ble.sh` or `/usr/share/blesh/ble.sh`. [Bash completion](https://github.com/scop/bash-completion) · [ble.sh installation](https://github.com/akinomyoga/ble.sh#1-installation)

## Desktop shortcuts

| Shortcut | Action |
|---|---|
| Super + T | Obsidian |
| Super + Q | Kitty |
| Super + E | Dolphin |
| Super + B | Firefox |
| Super + N | Caelestia sidebar |
| Super + K | Caelestia panels |
| Ctrl + Super + Alt + R | Restart Caelestia |

## Color presets

The Nothing-inspired preset uses near-black surfaces, white text, a red accent, and Doto for the dashboard clock. Install Doto after restoring the dots. [Doto font](https://fonts.google.com/specimen/Doto)

```bash
# Near-black and red with a dot-matrix clock
caelestia scheme set -n catppuccin -f mocha -m dark -v neutral

# Cyan with the monospace clock
caelestia scheme set -n catppuccin -f mocha -m dark -v tonalspot

# Dark Green
caelestia scheme set -n darkgreen -f hard -m dark -v tonalspot
```

Kitty reads the active Caelestia scheme when it starts. The theme hook in `config/caelestia/cli.json` also updates open Kitty windows whenever you apply a scheme.

## Update the shell

Review your QML changes before applying an upstream Caelestia update. Git can produce the patch against the original snapshot in this repository.

```bash
git diff 6f41685 -- config/quickshell/caelestia
```

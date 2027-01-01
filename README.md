# Caelestia desktop dotfiles

This Arch Linux setup uses Hyprland, Caelestia Shell, and Quickshell. The taskbar appears when you hover at the left edge. Kitty, Hyprland borders, and Hyprexpo use the active Caelestia palette.

## Restore

Back up your existing configuration before copying these files. The paths under `config/` map to `~/.config/`, with two exceptions for Bash.

| Repo path | Destination |
|---|---|
| `config/caelestia`, `config/hypr`, `config/quickshell` | The matching directories under `~/.config/` |
| `config/kitty`, `config/starship.toml` | `~/.config/kitty`, `~/.config/starship.toml` |
| `config/bash/bashrc`, `config/bash/bash_profile` | `~/.bashrc`, `~/.bash_profile` |

Install Hyprland, Caelestia Shell 2.7.0, its matching library and CLI, and a Quickshell build that matches the installed Qt version. [Caelestia installation guide](https://github.com/caelestia-dots/shell#installation)

When upgrading from 2.5, move `~/.config/quickshell/caelestia` to a backup before copying the new tree. Old QML singletons can import modules removed in 2.7. For Cleaning Mode, install Zenity and run `install -Dm755 bin/hypr-cleaning-mode ~/.local/bin/hypr-cleaning-mode`. This toggle pauses keyboard input for up to 60 seconds; use the mouse to end it early.

Run `hyprctl reload`, `hyprctl configerrors`, then `caelestia shell restart -d`. Verify the shell responds with `qs -c caelestia ipc call drawers list`.

Install IBM Plex Sans and JetBrainsMono Nerd Font from the Arch packages `ttf-ibm-plex` and `ttf-jetbrains-mono-nerd`. Install Cormorant Garamond Semibold for the dashboard calendar heading. [Cormorant source](https://github.com/CatharsisFonts/Cormorant)

For the terminal, install Kitty, Starship, eza, fzf, Zoxide, Direnv, fd, bat, and Neovim. Bash loads programmable completion from the Arch `bash-completion` package or a user install at `~/.local/share/bash-completion/bash_completion`. Inline suggestions use ble.sh from `~/.local/share/blesh/ble.sh` or `/usr/share/blesh/ble.sh`. [Bash completion](https://github.com/scop/bash-completion) · [ble.sh installation](https://github.com/akinomyoga/ble.sh#1-installation)

## Displays

The shared Hyprland config uses each display's preferred mode and automatic placement and scaling. Put machine-specific display rules in `~/.config/hypr/monitors.local.lua`. **Nexus → Displays** saves overrides in `monitors.gui.json`, applied last. Both files are ignored by Git. Run `hyprctl monitors all` to find the output names on the machine you are setting up. [Hyprland monitor options](https://wiki.hypr.land/configuring/core/monitors/)

For example, this places a 144 Hz laptop screen to the left of a 75 Hz HDMI screen.

```lua
hl.monitor({ output = "eDP-1", mode = "1920x1080@144", position = "0x0", scale = 1 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@75", position = "1920x0", scale = 1 })
```

Run `hyprctl reload` and `hyprctl configerrors` after saving the local rules.

## Workspace overview

Install Hyprexpo from a terminal inside Hyprland. The startup config loads your enabled HyprPM plugins at login. [Hyprexpo installation guide](https://hyprexpo.lol/docs/getting-started/installation/)

```bash
sudo pacman -S --needed hyprpm
hyprpm add https://github.com/sandwichfarm/hyprexpo
hyprpm enable hyprexpo
hyprpm reload
hyprctl reload
```

After upgrading Hyprland, log into the upgraded session and rebuild the plugin with `hyprpm update`. Then run `hyprpm reload` and `hyprctl reload`. Check the result with `hyprctl plugin list`, `hyprctl configerrors`, or **Nexus → System → Plugins**.

## Desktop shortcuts

| Shortcut | Action |
|---|---|
| Super + T | Obsidian |
| Super + Q | Kitty |
| Super + E | Dolphin |
| Super + B | Firefox |
| Super + A | Agents panel |
| Super + N | Caelestia sidebar |
| Super + K | Caelestia panels |
| Super + L | Lock the session |
| Super + Shift + L | Suspend |
| Super + M | Toggle the Spotify workspace |
| Super + S | Toggle the special workspace |
| Three-finger swipe up | Open Hyprexpo |
| Three-finger swipe down | Close Hyprexpo and return to where you started |
| Ctrl + Super + Alt + R | Restart Caelestia |

## Agents panel

Press **Super+A** to toggle the Agents panel on the right edge of your active display. Pick a project folder and open Codex, Claude Code, or OpenCode in its own Kitty window. **New session** accepts an optional starting prompt. **Resume** uses the CLI's session picker or resumes its last session. Each runner uses its own login, tools, and permission settings. The panel lists open agent terminals launched from it. Select one to focus its Kitty window.

To add an agent or model preset, open **Edit runners** and add an entry to the `runners` array in `~/.config/caelestia/agents.json`. Each entry has a unique `id`, a `label`, and a `command` array. The optional `resume` array enables the Resume button. The optional `promptArgs` array describes how to pass a starting prompt through the `{prompt}` placeholder. Refresh the panel after saving.

This example adds an OpenCode preset for a model you have configured with a provider. Replace `provider/model-id` with its actual model ID. Agent tools depend on what the runner and model support. [OpenCode provider setup](https://opencode.ai/docs/providers/)

```json
{
    "id": "local-model",
    "label": "Local model",
    "command": ["opencode", "--model", "provider/model-id"],
    "resume": ["opencode", "--model", "provider/model-id", "--continue"],
    "promptArgs": ["--prompt={prompt}"]
}
```

### Project workspace layouts

Choose **Coding**, **Research**, or **Writing** in the Agents panel to open the selected folder in a named Hyprland workspace. If that layout's workspace already contains windows, the panel switches to it. Edit the `layouts` array in `agents.json` to change the presets. Each entry has an `id`, a `label`, and an `apps` array of command arrays. Commands start in the selected project directory.

## Focus Mode

Select the timer in **Utilities → Quick toggles** for a 25-minute focus session. It silences notification popups and pauses the wallpaper visualizer. Select it again to end the session early.

## Battery Saver

Open **Utilities → Quick toggles** and select the battery icon to pause Keep Awake and the wallpaper visualizer. Turn Battery Saver off to resume their previous behavior. Keep Awake and Reading Mode default to off. Reading Mode pauses automatic locking and screen blanking. Battery Conservation uses the Lenovo and UPower interfaces on supported laptops.

## Volume and lock screen

Scroll and volume keys raise the speaker volume to 100%. Drag the slider past its 100% marker to use the 150% range. The lock screen shows app icons and unread counts.

## Color presets

The Nothing-inspired preset uses near-black surfaces, white text, a red accent, and Doto for the dashboard clock. Install Doto after restoring the dots. [Doto font](https://fonts.google.com/specimen/Doto)

```bash
# Near-black and red with a dot-matrix clock
caelestia scheme set -n mocha-neutral

# Cyan with the monospace clock
caelestia scheme set -n mocha-cyan

# Dark Green
caelestia scheme set -n darkgreen
caelestia scheme set -f hard
```

Kitty reads the active Caelestia scheme when it starts. The theme hook in `config/caelestia/cli.json` also updates open Kitty windows whenever you apply a scheme.

## Update the shell

Before updating, compare this copy with the installed 2.7.0 shell to identify local changes. Run from the repository root. Exit code 1 means differences were found.

```bash
git diff --no-index /etc/xdg/quickshell/caelestia config/quickshell/caelestia
```

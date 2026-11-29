"""Use the selected Caelestia scheme for Kitty, on startup and on theme changes."""

import json
import os
from pathlib import Path
import re
import stat
import subprocess
import sys


KITTY_COLOURS = {
    "background": "surface",
    "foreground": "onSurface",
    "cursor": "primary",
    "cursor_text_color": "onPrimary",
    "selection_background": "primaryContainer",
    "selection_foreground": "onPrimaryContainer",
    "url_color": "primary",
    "active_border_color": "primary",
    "inactive_border_color": "outlineVariant",
    "active_tab_background": "primary",
    "active_tab_foreground": "onPrimary",
    "inactive_tab_background": "surfaceContainer",
    "inactive_tab_foreground": "onSurfaceVariant",
    "tab_bar_background": "surfaceContainerLowest",
    "mark1_background": "primary",
    "mark1_foreground": "onPrimary",
    "mark2_background": "secondary",
    "mark2_foreground": "onSecondary",
    "mark3_background": "tertiary",
    "mark3_foreground": "onTertiary",
    **{f"color{index}": f"term{index}" for index in range(16)},
    "color16": "primary",
    "color17": "secondary",
    "color18": "tertiary",
}


def selected_colours():
    state = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
    try:
        scheme = json.loads((state / "caelestia/scheme.json").read_text())
    except (FileNotFoundError, json.JSONDecodeError):
        return {}

    colours = scheme.get("colours", {})
    if (scheme.get("name"), scheme.get("flavour"), scheme.get("mode")) == ("catppuccin", "mocha", "dark"):
        filename = "mocha-neutral-colours.json" if scheme.get("variant") == "neutral" else "mocha-colours.json"
        custom = Path(__file__).with_name(filename)
        if custom.is_file():
            colours.update(json.loads(custom.read_text()))

    return {
        option: f"#{value}"
        for option, role in KITTY_COLOURS.items()
        if isinstance(value := colours.get(role), str) and re.fullmatch(r"[0-9a-fA-F]{6}", value)
    }


def update_open_windows(colours):
    options = [f"{name}={value}" for name, value in colours.items()]
    for path in Path("/tmp").glob("kitty-*"):
        if not path.name.removeprefix("kitty-").isdigit():
            continue
        try:
            info = path.lstat()
            if not stat.S_ISSOCK(info.st_mode) or info.st_uid != os.getuid():
                continue
            subprocess.run(
                ["kitty", "@", "--to", f"unix:{path}", "set-colors", "--all", "--configured", *options],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=2,
                check=False,
            )
        except (OSError, subprocess.TimeoutExpired):
            continue


if __name__ == "__main__":
    colours = selected_colours()
    if sys.argv[1:] == ["--apply"]:
        if colours:
            update_open_windows(colours)
    else:
        for name, value in colours.items():
            print(f"{name} {value}")

"""Read Hyprland outputs and persist validated monitor rules."""

import fcntl
import json
import os
import re
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path


RULES = Path.home() / ".config/hypr/monitors.gui.json"
MODE_PATTERN = re.compile(r"(\d+x\d+)@(\d+(?:\.\d+)?)Hz")
CONNECTOR_PATTERN = re.compile(r"[A-Za-z0-9_.-]+")


def hyprctl(*args):
    result = subprocess.run(
        ["hyprctl", *args], capture_output=True, text=True, timeout=5, check=True
    )
    return result.stdout.strip()


def read_monitors():
    monitors = json.loads(hyprctl("-j", "monitors", "all"))
    for monitor in monitors:
        name = monitor["name"]
        monitor["internal"] = name.startswith(("eDP-", "LVDS-", "DSI-"))
        mirror = monitor.get("mirrorOf")
        if isinstance(mirror, int):
            mirror = next((m["name"] for m in monitors if m.get("id") == mirror), "")
        monitor["mirrorOf"] = "" if mirror in (None, "", "none") else mirror
        monitor["modes"] = []
        for mode in monitor.get("availableModes", []):
            match = MODE_PATTERN.fullmatch(mode)
            if match:
                resolution, rate = match.groups()
                entry = {"resolution": resolution, "rate": float(rate), "mode": mode[:-2]}
                if entry not in monitor["modes"]:
                    monitor["modes"].append(entry)
    return monitors


def logical_size(width, height, scale, transform):
    if transform % 2:
        width, height = height, width
    return round(width / scale), round(height / scale)


def layout_position(monitor, monitors, placement, width, height, scale, transform):
    active = [
        m for m in monitors
        if m["name"] != monitor["name"] and not m["disabled"] and not m["mirrorOf"]
    ]
    if placement == "keep" and not monitor["disabled"] and not monitor["mirrorOf"]:
        return f'{monitor["x"]}x{monitor["y"]}'
    if not active:
        return "0x0"

    sizes = [
        logical_size(m["width"], m["height"], m["scale"], m["transform"]) for m in active
    ]
    width, height = logical_size(width, height, scale, transform)
    left = min(m["x"] for m in active)
    top = min(m["y"] for m in active)
    right = max(m["x"] + size[0] for m, size in zip(active, sizes))
    bottom = max(m["y"] + size[1] for m, size in zip(active, sizes))
    anchor = next((m for m in active if m["internal"]), active[0])
    x, y = {
        "keep": (right, anchor["y"]),
        "right": (right, anchor["y"]),
        "left": (left - width, anchor["y"]),
        "above": (anchor["x"], top - height),
        "below": (anchor["x"], bottom),
    }[placement]
    return f"{x}x{y}"


def build_rule(request, monitors):
    name = request["output"]
    monitor = next((m for m in monitors if m["name"] == name), None)
    if not monitor or not CONNECTOR_PATTERN.fullmatch(name):
        raise ValueError("That display is no longer connected.")

    mirror = request["mirror"]
    if mirror:
        if not CONNECTOR_PATTERN.fullmatch(mirror) or not any(
            m["name"] == mirror and m["internal"] and m["name"] != name
            and not m["disabled"] and not m["mirrorOf"] for m in monitors
        ):
            raise ValueError("Turn on the laptop display before duplicating it.")
        if monitor["internal"]:
            raise ValueError("Choose an external display to duplicate the laptop display.")

    mode = request["mode"]
    if mode != "preferred" and not any(m["mode"] == mode for m in monitor["modes"]):
        raise ValueError("That resolution and refresh rate are no longer available.")

    scale = request["scale"]
    transform = request["transform"]
    placement = request["placement"]
    if scale not in ("auto", 1, 1.25, 1.5, 1.6, 1.75, 2, 2.5, 3) and scale != monitor["scale"]:
        raise ValueError("Select a supported scale.")
    if transform not in range(8) or placement not in ("keep", "right", "left", "above", "below"):
        raise ValueError("Select a valid orientation and position.")

    if mode == "preferred":
        width, height = monitor["width"], monitor["height"]
    else:
        width, height = map(int, mode.split("@")[0].split("x"))
        if scale != "auto" and any(
            abs(size / scale - round(size / scale)) > 0.00001 for size in (width, height)
        ):
            raise ValueError("This resolution does not divide evenly at that scale.")

    position = layout_position(
        monitor, monitors, placement, width, height, scale if scale != "auto" else 1, transform
    )
    if scale == "auto" and placement in ("left", "above") or width <= 0 or height <= 0:
        position = {"left": "auto-left", "above": "auto-up", "below": "auto-down"}.get(placement, "auto")

    rule = {
        "output": name, "mode": mode, "position": position,
        "scale": scale, "transform": transform, "disabled": False,
    }
    if mirror:
        rule["mirror"] = mirror
    colour_mode = monitor.get("colorManagementPreset", "").lower()
    if colour_mode in {"auto", "srgb", "dcip3", "displayp3", "adobe", "wide", "edid", "hdr", "hdredid"}:
        rule["cm"] = colour_mode
    if "2101010" in monitor.get("currentFormat", ""):
        rule["bitdepth"] = 10
    return rule


def replace_rules(data):
    with tempfile.NamedTemporaryFile(dir=RULES.parent, delete=False) as file:
        temp_path = Path(file.name)
        try:
            file.write(data)
            file.close()
            temp_path.replace(RULES)
        finally:
            temp_path.unlink(missing_ok=True)


def matches(monitor, rule):
    if monitor["disabled"] or monitor["mirrorOf"] != rule.get("mirror", ""):
        return False
    if monitor["mirrorOf"]:
        return True
    if monitor["transform"] != rule["transform"]:
        return False
    if rule["scale"] != "auto" and abs(monitor["scale"] - rule["scale"]) > 0.01:
        return False
    if not rule["position"].startswith("auto") and f'{monitor["x"]}x{monitor["y"]}' != rule["position"]:
        return False
    if rule["mode"] == "preferred":
        return True
    resolution, rate = rule["mode"].split("@")
    return (
        f'{monitor["width"]}x{monitor["height"]}' == resolution
        and abs(monitor["refreshRate"] - float(rate)) < 0.02
    )


def apply(request):
    with RULES.with_suffix(".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        rule = build_rule(request, read_monitors())
        previous = RULES.read_bytes() if RULES.exists() else None
        rules = json.loads(previous) if previous is not None else []
        rules = [saved for saved in rules if saved["output"] != rule["output"]]
        rules.append(rule)
        existing_errors = set(hyprctl("configerrors").splitlines())
        try:
            replace_rules((json.dumps(rules, indent=2) + "\n").encode())
            reply = hyprctl("reload")
            if reply != "ok":
                raise ValueError(reply or "Hyprland rejected the reload.")
            for _ in range(15):
                time.sleep(0.2)
                errors = set(hyprctl("configerrors").splitlines()) - existing_errors
                if errors:
                    raise ValueError(next(iter(sorted(errors))))
                monitors = read_monitors()
                if any(m["name"] == rule["output"] and matches(m, rule) for m in monitors):
                    return monitors
            raise ValueError("Hyprland did not activate those settings.")
        except (ValueError, OSError, subprocess.SubprocessError) as error:
            try:
                if previous is None:
                    RULES.unlink(missing_ok=True)
                else:
                    replace_rules(previous)
                if hyprctl("reload") != "ok":
                    raise ValueError("Hyprland rejected the reload.")
            except (ValueError, OSError, subprocess.SubprocessError) as rollback_error:
                raise ValueError(f"{error} Restoring the previous settings failed. {rollback_error}") from error
            raise ValueError(f"{error} Previous display settings restored.") from error


def interrupt_apply(signum, frame):
    raise ValueError("Display settings update was interrupted.")


def main():
    try:
        action = sys.argv[1]
        if action == "apply":
            signal.signal(signal.SIGTERM, interrupt_apply)
            monitors = apply(json.loads(sys.argv[2]))
        else:
            monitors = read_monitors()
        print(json.dumps({"monitors": monitors}))
    except subprocess.SubprocessError:
        print(json.dumps({"error": "Could not contact your Hyprland session."}))
    except (KeyError, TypeError, ValueError, OSError) as error:
        print(json.dumps({"error": str(error)}))


if __name__ == "__main__":
    main()

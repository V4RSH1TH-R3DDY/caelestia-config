#!/usr/bin/env python3

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import tempfile

HOME = Path.home()
CONFIG = Path(__file__).with_name("agents.json")
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "caelestia"
RECENTS = STATE / "agent-projects.json"


def executable(command):
    return shutil.which(os.path.expanduser(command), path=os.environ["PATH"])


def arguments(value, field):
    if not isinstance(value, list) or not all(
        isinstance(arg, str) and arg and "\0" not in arg for arg in value
    ):
        raise ValueError(f"{field} must be an array of non-empty command arguments.")
    return value


def read_runners(data):
    if not isinstance(data, dict) or not isinstance(data.get("runners"), list):
        raise ValueError("agents.json must contain a runners array.")

    runners = {}
    for row in data["runners"]:
        if not isinstance(row, dict):
            raise ValueError("Every runner must be an object.")
        name = row.get("id")
        label = row.get("label")
        if not isinstance(name, str) or not re.fullmatch(r"[a-zA-Z0-9_-]+", name):
            raise ValueError("Every runner needs a letter, number, or dash ID.")
        if name in runners:
            raise ValueError(f"Duplicate runner ID {name}.")
        if not isinstance(label, str) or not label.strip():
            raise ValueError(f"Runner {name} needs a label.")

        command = arguments(row.get("command"), f"{name}.command")
        resume = arguments(row.get("resume", []), f"{name}.resume")
        prompt_args = arguments(row.get("promptArgs", []), f"{name}.promptArgs")
        if not command:
            raise ValueError(f"Runner {name} needs a command.")
        if prompt_args and not any("{prompt}" in arg for arg in prompt_args):
            raise ValueError(f"Runner {name} promptArgs needs a {{prompt}} placeholder.")
        runners[name] = {
            "id": name, "label": label, "command": command,
            "resume": resume, "promptArgs": prompt_args,
        }
    return runners


def read_layouts(data):
    layouts = {}
    for row in data.get("layouts", []):
        name = row["id"]
        label = row["label"]
        apps = [arguments(app, f"{name}.apps") for app in row["apps"]]
        if not isinstance(name, str) or not re.fullmatch(r"[a-zA-Z0-9_-]+", name) or name in layouts or not isinstance(label, str) or not label or not apps or not all(apps):
            raise ValueError("Each project layout needs a unique ID, label, and application commands.")
        layouts[name] = {"id": name, "label": label, "apps": apps}
    return layouts


def project_directory(directory):
    project = Path(directory).expanduser()
    if not project.is_absolute() or not project.is_dir():
        raise ValueError("Choose an existing project folder.")
    return project.resolve()


def hypr(*args):
    result = subprocess.run(["hyprctl", *args], capture_output=True, text=True, timeout=5)
    if result.returncode or (args[0] == "dispatch" and result.stdout.strip() != "ok"):
        raise ValueError(result.stderr.strip() or result.stdout.strip() or "Hyprland did not accept the workspace command.")
    return result.stdout


def launch_layout(layout, directory):
    project = project_directory(directory)
    slug = re.sub(r"[^a-zA-Z0-9_-]+", "-", project.name).strip("-")[:24] or "workspace"
    suffix = hashlib.sha256(os.fsencode(project)).hexdigest()[:8]
    workspace = f"project-{slug}-{layout['id']}-{suffix}"
    selector = f"name:{workspace}"
    workspaces = json.loads(hypr("-j", "workspaces"))
    has_windows = any(ws["name"] == workspace and ws["windows"] for ws in workspaces)
    commands = []
    if not has_windows:
        for app in layout["apps"]:
            program = executable(app[0])
            if program is None:
                raise ValueError(f"Couldn’t find {app[0]} for this layout.")
            commands.append(shlex.join([program, *app[1:]]))
    hypr("dispatch", f'hl.dsp.focus({{ workspace = "{selector}" }})')
    for command in commands:
        shell_command = "cd " + shlex.quote(str(project)) + " && exec " + command
        lua_command = json.dumps(shell_command, ensure_ascii=False)
        hypr("dispatch", f'hl.dsp.exec_cmd({lua_command}, {{ workspace = "{selector}" }})')
    return opened(project, f"{layout['label']} workspace opened.")


def recent_projects():
    try:
        saved = json.loads(RECENTS.read_text())
    except (OSError, ValueError):
        return []
    if not isinstance(saved, list):
        return []
    return [path for path in saved if isinstance(path, str) and Path(path).is_absolute()][:6]


def remember_project(project):
    projects = [str(project), *(path for path in recent_projects() if path != str(project))]
    STATE.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=STATE, delete=False) as output:
        temporary = Path(output.name)
        try:
            json.dump(projects[:6], output)
            output.close()
            temporary.replace(RECENTS)
        finally:
            temporary.unlink(missing_ok=True)


def list_runners(runners, layouts):
    return {
        "runners": [
            {
                "id": runner["id"],
                "label": runner["label"],
                "available": executable(runner["command"][0]) is not None,
                "canResume": bool(runner["resume"] and executable(runner["resume"][0])),
                "acceptsPrompt": bool(runner["promptArgs"]),
            }
            for runner in runners.values()
        ],
        "projects": recent_projects(),
        "layouts": [{"id": row["id"], "label": row["label"]} for row in layouts.values()],
    }


def launch(runner, mode, directory, prompt):
    project = project_directory(directory)

    command = list(runner["resume" if mode == "resume" else "command"])
    if not command:
        raise ValueError(f"{runner['label']} has no resume command.")
    program = executable(command[0])
    if not program:
        raise ValueError(f"Couldn’t find {command[0]}.")
    kitty = executable("kitty")
    if not kitty:
        raise ValueError("Couldn’t find Kitty.")
    if prompt and mode == "new":
        if not runner["promptArgs"]:
            raise ValueError(f"{runner['label']} doesn’t accept an initial prompt.")
        command.extend(arg.replace("{prompt}", prompt) for arg in runner["promptArgs"])

    result = subprocess.run(
        [kitty, "--detach", "--hold", "--class", f"caelestia-agent.{runner['id']}",
         "--title", str(project), "--directory", str(project), program, *command[1:]],
        capture_output=True, text=True, timeout=10,
    )
    if result.returncode:
        raise ValueError(result.stderr.strip() or "Kitty couldn’t open the session.")

    return opened(project, f"{runner['label']} opened in Kitty.")


def opened(project, message):
    try:
        remember_project(project)
    except OSError:
        message += " Couldn’t save the recent project."
    return {"projects": recent_projects(), "message": message}


def main():
    parser = argparse.ArgumentParser(description="Launch local agent runners from Caelestia.")
    parser.add_argument("action", choices=["list", "launch", "layout"])
    parser.add_argument("--runner")
    parser.add_argument("--layout")
    parser.add_argument("--mode", choices=["new", "resume"], default="new")
    parser.add_argument("--project", default=str(HOME))
    parser.add_argument("--prompt", default="")
    args = parser.parse_args()

    cli_paths = [HOME / ".local/bin", HOME / ".opencode/bin"]
    os.environ["PATH"] = os.pathsep.join([*(str(path) for path in cli_paths), os.environ.get("PATH") or os.defpath])

    try:
        data = json.loads(CONFIG.read_text())
        runners = read_runners(data)
        layouts = read_layouts(data)
        if args.action == "list":
            result = list_runners(runners, layouts)
        elif args.action == "layout":
            if args.layout not in layouts:
                raise ValueError("Layout is missing from agents.json. Refresh the panel.")
            result = launch_layout(layouts[args.layout], args.project)
        else:
            if args.runner not in runners:
                raise ValueError("Runner is missing from agents.json. Refresh the runner list.")
            result = launch(runners[args.runner], args.mode, args.project, args.prompt)
    except (OSError, KeyError, TypeError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        print(json.dumps({"error": str(error)}))
        return 1
    print(json.dumps(result))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

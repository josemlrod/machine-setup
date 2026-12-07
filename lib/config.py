#!/usr/bin/env python3
"""Apply the repo's `links` file: symlink configs, merge JSON, add TOML tables.

    config.py apply [--dry-run]   make the home folder match the repo
    config.py status              print each entry as ok, missing, or differs
    config.py capture             copy live values of merged keys back into the repo

The `links` file explains the three modes.
"""
import argparse
import datetime
import json
import os
import platform
import shutil
import sys
from pathlib import Path

try:
    import tomllib
except ImportError:  # Python older than 3.11
    tomllib = None

REPO = Path(__file__).resolve().parent.parent
HOME = Path.home()
STAMP = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
BACKUP = HOME / ".machine-setup-backup" / STAMP
OS = "macos" if platform.system() == "Darwin" else "linux"
DRY = False


def say(state, what):
    print(f"  {state:<9} {what}")


def rel(p):
    p = Path(p)
    try:
        return "~/" + str(p.relative_to(HOME))
    except ValueError:
        return str(p)


def entries():
    for n, line in enumerate((REPO / "links").read_text().splitlines(), 1):
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        parts = line.split()
        if len(parts) != 4 or parts[0] not in ("link", "merge", "toml") or parts[1] not in ("all", "linux", "macos"):
            sys.exit(f"links:{n}: expected `mode os repo-path home-path`, got: {line}")
        mode, os_name, src, dest = parts
        if os_name in ("all", OS):
            yield mode, REPO / src, Path(os.path.expanduser(dest))


def backup(path):
    """Move `path` into the backup folder, keeping its path relative to HOME."""
    dest = BACKUP / path.relative_to(HOME)
    say("backup", f"{rel(path)} -> {rel(dest)}")
    if DRY:
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.move(str(path), str(dest))


def write(path, text):
    if DRY:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


# ---------------------------------------------------------------- link

def link_state(src, dest):
    if dest.is_symlink() and Path(os.readlink(dest)) == src:
        return "ok"
    if dest.is_symlink() or dest.exists():
        return "unlinked"
    return "missing"


def apply_link(src, dest):
    state = link_state(src, dest)
    if state == "ok":
        say("ok", rel(dest))
        return
    if state == "unlinked":
        backup(dest)
    say("link", f"{rel(dest)} -> {rel(src)}")
    if not DRY:
        dest.parent.mkdir(parents=True, exist_ok=True)
        os.symlink(src, dest)


# ---------------------------------------------------------------- merge (JSON)

def deep_merge(live, ours):
    """`live` with every key from `ours` set to our value. Objects merge key by key;
    anything else, arrays included, is replaced."""
    if not (isinstance(live, dict) and isinstance(ours, dict)):
        return ours
    out = dict(live)
    for k, v in ours.items():
        out[k] = deep_merge(live[k], v) if k in live else v
    return out


def live_values(ours, live):
    """`ours` with each key's value replaced by the live one, where the live file has it."""
    if not (isinstance(ours, dict) and isinstance(live, dict)):
        return live
    return {k: (live_values(v, live[k]) if k in live else v) for k, v in ours.items()}


def read_json(path):
    try:
        return json.loads(path.read_text())
    except json.JSONDecodeError:
        return None


def dump(data):
    return json.dumps(data, indent=2, ensure_ascii=False) + "\n"


def merge_state(src, dest):
    if not dest.exists():
        return "missing"
    live = read_json(dest)
    if live is None:
        return "invalid"
    return "ok" if deep_merge(live, read_json(src)) == live else "differs"


def apply_merge(src, dest):
    ours = read_json(src)
    if ours is None:
        sys.exit(f"{rel(src)} is not valid JSON")
    if dest.is_symlink():
        backup(dest)  # an older setup linked it; the live file becomes a real copy
    elif dest.exists():
        live = read_json(dest)
        if live is None:
            say("skip", f"{rel(dest)} is not plain JSON; merge {rel(src)} into it by hand")
            return
        merged = deep_merge(live, ours)
        if merged == live:
            say("ok", rel(dest))
            return
        backup_copy(dest)
        say("merge", f"{rel(src)} -> {rel(dest)}")
        write(dest, dump(merged))
        return
    say("create", f"{rel(dest)} from {rel(src)}")
    write(dest, dump(ours))


def backup_copy(path):
    """Copy `path` into the backup folder before editing it in place."""
    if DRY:
        return
    dest = BACKUP / path.relative_to(HOME)
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(path, dest)


def capture_merge(src, dest):
    if not dest.exists():
        say("skip", f"{rel(dest)} does not exist")
        return
    ours, live = read_json(src), read_json(dest)
    if live is None:
        say("skip", f"{rel(dest)} is not plain JSON")
        return
    new = live_values(ours, live)
    if new == ours:
        say("ok", rel(src))
        return
    say("capture", f"{rel(dest)} -> {rel(src)}")
    write(src, dump(new))


# ---------------------------------------------------------------- toml

def render(src):
    return src.read_text().replace("{{HOME}}", str(HOME))


def toml_blocks(text, src):
    """Split TOML text into (table path, block text) pairs, one per [table]."""
    blocks, current = [], []
    for line in text.splitlines(keepends=True):
        if line.lstrip().startswith("[") and current:
            blocks.append("".join(current))
            current = []
        current.append(line)
    if current:
        blocks.append("".join(current))
    out = []
    for block in blocks:
        first = next((l.strip() for l in block.splitlines() if l.strip() and not l.strip().startswith("#")), "")
        if not first:
            continue
        if not first.startswith("["):
            # Appended at the end of a file, a top-level key would land in its last table.
            sys.exit("toml files in this repo may only hold [tables], not top-level keys")
        try:
            data, path = tomllib.loads(block), []
        except tomllib.TOMLDecodeError as e:
            sys.exit(f"{rel(src)} is not valid TOML: {e}")
        while isinstance(data, dict) and len(data) == 1:
            key = next(iter(data))
            path.append(key)
            data = data[key]
            if not isinstance(data, dict) or not any(isinstance(v, dict) for v in data.values()):
                break
        out.append((path, block.strip() + "\n"))
    return out


def has_table(live, path):
    for key in path:
        if not isinstance(live, dict) or key not in live:
            return False
        live = live[key]
    return True


def missing_tables(src, dest):
    """Blocks of the repo file whose table the live file lacks. Raises TOMLDecodeError
    only for the live file; a broken repo file exits with its own message."""
    live = tomllib.loads(dest.read_text())
    return [block for path, block in toml_blocks(render(src), src) if not has_table(live, path)]


def toml_state(src, dest):
    if not dest.exists():
        return "missing"
    if tomllib is None:
        return "unknown (needs Python 3.11)"
    try:
        return "differs" if missing_tables(src, dest) else "ok"
    except tomllib.TOMLDecodeError:
        return "invalid"


def apply_toml(src, dest):
    if not dest.exists():
        say("create", f"{rel(dest)} from {rel(src)}")
        write(dest, render(src))
        return
    if tomllib is None:
        say("skip", f"{rel(dest)}: checking it needs Python 3.11 or newer")
        return
    try:
        missing = missing_tables(src, dest)
    except tomllib.TOMLDecodeError as e:
        say("skip", f"{rel(dest)} is not valid TOML ({e}); add the tables from {rel(src)} by hand")
        return
    if not missing:
        say("ok", rel(dest))
        return
    say("add", f"{len(missing)} table(s) from {rel(src)} to {rel(dest)}")
    if not DRY:
        backup_copy(dest)
        text = dest.read_text()
        with dest.open("a") as f:
            f.write(("\n" if text and not text.endswith("\n") else "") + "\n" + "\n".join(missing))


# ---------------------------------------------------------------- main

def main():
    global DRY
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["apply", "status", "capture"])
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    DRY = a.dry_run

    for mode, src, dest in entries():
        if not src.exists():
            say("error", f"{rel(src)} is listed in links but missing from the repo")
            continue
        if a.command == "status":
            state = {"link": link_state, "merge": merge_state, "toml": toml_state}[mode](src, dest)
            say(state, rel(dest))
        elif a.command == "capture":
            if mode == "merge":
                capture_merge(src, dest)
        else:
            {"link": apply_link, "merge": apply_merge, "toml": apply_toml}[mode](src, dest)


if __name__ == "__main__":
    main()

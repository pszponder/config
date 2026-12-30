"""Set Omarchy's machine preferences without reformatting VS Code JSONC."""

import json
import os
from pathlib import Path
import re
import tempfile

# Mask comments and trailing commas without shifting offsets or touching strings.
STRING = r'"(?:[^"\\]|\\.)*"'
COMMENTS = re.compile(STRING + r"|//[^\r\n]*|/\*.*?\*/", re.S)
COMMAS = re.compile(STRING + r"|,(?=\s*[}\]])")
PROPERTY = re.compile(r"\s*,?\s*(" + STRING + r")\s*:\s*")


def mask(match):
    return match[0] if match[0].startswith('"') else " " * len(match[0])


def parse(text):
    clean = COMMAS.sub(mask, COMMENTS.sub(mask, text))
    if not isinstance(json.loads(clean), dict):
        raise ValueError("Expected a JSON object")
    # Walk only the outer object. The decoder skips nested settings as a unit.
    decoder = json.JSONDecoder()
    opening = clean.index("{")
    pos = opening + 1
    fields = {}
    while prop := PROPERTY.match(clean, pos):
        name = json.loads(prop[1])
        if name in fields:
            raise ValueError(f"Duplicate setting: {name}")
        value, pos = decoder.raw_decode(clean, prop.end())
        fields[name] = (value, prop.end(), pos)
    return opening, fields


def merge(text, defaults, ignore=()):
    opening, fields = parse(text)
    changes = []
    additions = {}
    for key, value in defaults.items():
        if key not in fields:
            additions[key] = value
        else:
            old, start, end = fields[key]
            if old != value:
                changes.append((start, end, json.dumps(value)))
    key = "settingsSync.ignoredSettings"
    # Omarchy mistakes the sync exclusion for an existing theme property.
    if "workbench.colorTheme" in ignore and "workbench.colorTheme" not in fields:
        state = Path.home() / ".local/state/omarchy"
        theme = state / "current/theme"
        descriptor = theme / "vscode.json"
        if not (state / "toggles/skip-vscode-theme-changes").exists():
            if descriptor.is_file():
                name = json.loads(descriptor.read_text()).get("name")
                if isinstance(name, str) and name:
                    additions["workbench.colorTheme"] = name
            elif (theme / "vscode-theme.json").is_file():
                additions["workbench.colorTheme"] = "Omarchy"
    if ignore and key not in fields:
        additions[key] = ignore
    elif ignore:
        items, start, _ = fields[key]
        if not isinstance(items, list) or not all(isinstance(i, str) for i in items):
            raise ValueError(f"Expected an array of strings for {key}")
        missing = [i for i in ignore if i not in items and "-" + i not in items]
        if missing:
            prefix = ", ".join(map(json.dumps, missing)) + (", " if items else "")
            changes.append((start + 1, start + 1, prefix))
    if additions:
        block = json.dumps(additions, indent=2)[1:-2]
        changes.append((opening + 1, opening + 1, block + ("," if fields else "\n")))
    for start, end, replacement in sorted(changes, reverse=True):
        text = text[:start] + replacement + text[end:]
    parse(text)
    return text


def apply(path, defaults, ignore=()):
    if path.is_symlink():
        raise ValueError(f"Refusing to edit a linked VS Code file: {path}")
    original = path.read_bytes() if path.exists() else None
    raw = original or b"{}\n"
    text = raw.decode("utf-8-sig")
    updated = merge(text if text.strip() else "{}\n", defaults, ignore)
    if updated == text:
        return
    if "\r\n" in text:
        updated = updated.replace("\r\n", "\n").replace("\n", "\r\n")
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        tmp.write(updated.encode("utf-8-sig" if raw.startswith(b"\xef\xbb\xbf") else "utf-8"))
    stage = Path(tmp.name)
    try:
        if original is not None:
            stage.chmod(path.stat().st_mode & 0o777)
        if (path.read_bytes() if path.exists() else None) != original:
            raise RuntimeError(f"{path} changed during apply")
        stage.replace(path)
    finally:
        stage.unlink(missing_ok=True)


if __name__ == "__main__":
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    apply(
        config / "Code/User/settings.json",
        {"update.mode": "none"},
        ["update.mode", "workbench.colorTheme"],
    )
    argv = Path(__file__).resolve().parent.parent / "dots/Code/argv.json"
    apply(Path.home() / ".vscode/argv.json", json.loads(argv.read_text()))

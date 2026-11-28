"""Private values from the ai-dev config dir ($AI_DEV_CONFIG, default ~/.config/ai-dev)."""

import json
import os
from pathlib import Path

DEFAULT_DIR = "~/.config/ai-dev"


def config_dir():
    """The config dir: $AI_DEV_CONFIG or ~/.config/ai-dev, re-read on every call."""
    return Path(os.environ.get("AI_DEV_CONFIG") or DEFAULT_DIR).expanduser()


def _read_text(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def _unquote(value):
    if len(value) >= 2 and value[0] == value[-1] and value[0] in ("'", '"'):
        return value[1:-1]
    return value


def _env_value(text, name):
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        key, sep, raw = stripped.partition("=")
        if sep and key.strip() == name:
            return _unquote(raw.strip())
    return None


def get(name, default=None, file="gateway.env"):
    """The value of name in config_dir()/file, or default; never raises.

    A *.json file is read as an object and its top-level value for name is
    str()-ed; any other file is env format (KEY=VALUE lines). A missing or
    unreadable file, invalid or non-object JSON, a missing key, and None or
    empty values all give default.
    """
    try:
        if file.endswith(".json"):
            data = json.loads(_read_text(config_dir() / file))
            if not isinstance(data, dict) or name not in data:
                return default
            value = data[name]
        else:
            value = _env_value(_read_text(config_dir() / file), name)
        if value is None or value == "":
            return default
        return str(value)
    except Exception:
        return default


def get_lines(file, default=None):
    """The non-blank, non-comment lines of config_dir()/file, stripped; default when missing or none."""
    try:
        lines = []
        for line in _read_text(config_dir() / file).splitlines():
            stripped = line.strip()
            if stripped and not stripped.startswith("#"):
                lines.append(stripped)
        return lines or default
    except Exception:
        return default

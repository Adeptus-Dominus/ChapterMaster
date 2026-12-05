"""Validation helpers and the DispatcherError error contract."""

from __future__ import annotations

import json
import re
from pathlib import Path

TYPE_NAMES = {dict: "an object", list: "a list", str: "a string", bool: "a boolean"}


class DispatcherError(Exception):
    """Raised by fail(); main() prints ::error:: and returns exit code 1."""


def fail(message):
    raise DispatcherError(message)


def parse_positive_int(value):
    text = str(value).strip()
    if not text.isdigit():
        return None
    number = int(text)
    return number if number > 0 else None


def require_field(data, key, expected, label, nullable=False, name=None):
    value = data.get(key)
    if nullable and value is None:
        return None
    if not isinstance(value, expected):
        field = name or key
        expected_name = TYPE_NAMES[expected] + (" or null" if nullable else "")
        fail(f"{label}: {field} must be {expected_name}")
    return value


def require_nonempty_str(data, key, label, name=None):
    value = require_field(data, key, str, label, name=name)
    if not value.strip():
        fail(f"{label}: {name or key} must be a non-empty string")
    return value


def require_list(data, key, label, name=None):
    return require_field(data, key, list, label, name=name)


def load_json_file(path, writer):
    label = str(path)
    path = Path(path)
    if not path.exists():
        fail(f"{label} was not written by the {writer}")
    raw = path.read_text(encoding="utf-8").strip()
    raw = re.sub(r"^```(?:json)?\s*", "", raw)
    raw = re.sub(r"\s*```$", "", raw)
    try:
        data = json.loads(raw)
    except json.JSONDecodeError as error:
        fail(f"{label} is not valid JSON: {error}")
    if not isinstance(data, dict):
        fail(f"{label} must be a JSON object")
    return data

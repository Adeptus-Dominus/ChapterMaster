"""GitHub Actions IO: event input and GITHUB_OUTPUT / GITHUB_ENV bookkeeping."""

from __future__ import annotations

import json
import secrets
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from oc_dispatch.config import Config


def _output_text(value):
    if value is True:
        return "true"
    if value is False:
        return "false"
    return value


def _write_github_kv(path, values):
    if not path:
        return
    with open(path, "a", encoding="utf-8") as handle:
        for key, value in values.items():
            delimiter = f"oc_{secrets.token_hex(16)}"
            while delimiter in value:
                delimiter = f"oc_{secrets.token_hex(16)}"
            handle.write(f"{key}<<{delimiter}\n{value}\n{delimiter}\n")


class ActionsIO:
    """Event input and GITHUB_OUTPUT / GITHUB_ENV bookkeeping."""

    def __init__(self, config: Config):
        self.config = config

    def event(self):
        return json.loads(self.config.event_path.read_text(encoding="utf-8"))

    def set_output(self, **values):
        _write_github_kv(
            self.config.github_output,
            {key: _output_text(value) for key, value in values.items()},
        )

    def set_env(self, name, value):
        _write_github_kv(self.config.github_env, {name: value})

    def output_result(self, **overrides):
        values = {
            "run": "false",
            "agent": "",
            "command": "",
            "number": "",
            "is_pr": False,
            "notice": "",
            "request": "",
        }
        values.update(overrides)
        self.set_output(**values)

    def skip(self, reason):
        self.output_result()
        print(f"Skipping: {reason}")

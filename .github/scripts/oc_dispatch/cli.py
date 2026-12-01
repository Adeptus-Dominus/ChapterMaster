"""Dispatcher for the OpenCode GitHub workflows.

Subcommands:
  route    Decide whether an event should run, and which agent handles it.
  context  Build /tmp/prompt.txt and export the per-command environment.
  sync     Apply the agent result to GitHub. Every repository write lives here.
"""

from __future__ import annotations

import sys

from oc_dispatch.actions import ActionsIO
from oc_dispatch.clients import GitClient, GitHubClient
from oc_dispatch.config import Config
from oc_dispatch.context import context
from oc_dispatch.registry import command_def
from oc_dispatch.route import route
from oc_dispatch.runtime import Runtime
from oc_dispatch.sync import sync
from oc_dispatch.validation import DispatcherError, fail


def build_context(runtime):
    context(runtime, command_def(runtime.config.agent))


def _apply_result(runtime):
    sync(runtime, command_def(runtime.config.agent))


def main():
    try:
        handlers = {"route": route, "context": build_context, "sync": _apply_result}
        if len(sys.argv) < 2 or sys.argv[1] not in handlers:
            fail("usage: oc.py <route|context|sync>")
        config = Config.from_environ()
        runtime = Runtime(
            config=config,
            io=ActionsIO(config),
            github=GitHubClient(config),
            git=GitClient(config),
        )
        handlers[sys.argv[1]](runtime)
    except DispatcherError as error:
        print(f"::error::{error}")
        return 1
    return 0

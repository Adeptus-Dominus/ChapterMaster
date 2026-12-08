"""Single command registry: one CommandDef per command, plus access policies."""

from __future__ import annotations

from collections.abc import Callable
from dataclasses import dataclass
from typing import TYPE_CHECKING

from oc_dispatch.clients import GitHubClient
from oc_dispatch.context import general_sections, issue_sections, review_sections
from oc_dispatch.sync import (
    task_ask,
    task_do,
    task_investigate,
    task_review,
    task_triage,
)
from oc_dispatch.validation import fail

if TYPE_CHECKING:
    from oc_dispatch.runtime import Runtime


# Stored as unbound GitHubClient methods so route() finds each check next to
# its denial.
ACCESS_POLICIES = {
    "write": (GitHubClient.can_write, "the requester does not have write access"),
    "triage": (GitHubClient.can_triage, "the requester does not have triage access"),
    "read": (
        GitHubClient.can_access,
        "the requester is not a repository collaborator or organization member",
    ),
}


@dataclass(frozen=True)
class TaskDef:
    command: str
    skip_if_typed: bool = False


@dataclass(frozen=True)
class CommandDef:
    # Registry invariant: each def.agent equals its COMMANDS key.
    agent: str
    min_access: str
    build_context: Callable[[Runtime], list | None]
    sync: Callable[[Runtime], None]
    target: str = "any"
    require_request: bool = False
    tasks: tuple[TaskDef, ...] = ()


COMMANDS = {
    "ask": CommandDef(
        agent="ask",
        min_access="read",
        build_context=general_sections,
        sync=task_ask,
        require_request=True,
    ),
    "do": CommandDef(
        agent="do",
        min_access="write",
        build_context=general_sections,
        sync=task_do,
        require_request=True,
    ),
    "review": CommandDef(
        agent="review",
        min_access="read",
        build_context=review_sections,
        sync=task_review,
        target="pr",
    ),
    "triage": CommandDef(
        agent="triage",
        min_access="triage",
        build_context=issue_sections,
        sync=task_triage,
        target="issue",
        tasks=(TaskDef("triage", skip_if_typed=True),),
    ),
    "investigate": CommandDef(
        agent="investigate",
        min_access="triage",
        build_context=issue_sections,
        sync=task_investigate,
        target="issue",
        tasks=(TaskDef("triage", skip_if_typed=True), TaskDef("investigate")),
    ),
}


def command_def(agent):
    definition = COMMANDS.get(agent)
    if definition is None:
        fail(f"unknown agent {agent!r}")
    return definition

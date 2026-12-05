"""Event parsing and routing decisions."""

from __future__ import annotations

import re
from pathlib import Path
from typing import NamedTuple

from oc_dispatch.registry import ACCESS_POLICIES, COMMANDS
from oc_dispatch.validation import fail, parse_positive_int


class ParsedEvent(NamedTuple):
    command: str | None
    number: str
    is_pr: bool
    request: str
    trusted: bool


def _strip_command(body, command):
    return re.sub(
        rf"^\s*/{re.escape(command)}\b[ \t]*",
        "",
        body or "",
        count=1,
        flags=re.IGNORECASE,
    ).strip()


def _parse_workflow_dispatch(runtime):
    config = runtime.config
    command = (config.dispatch_command or "").strip().lower()
    number = (config.dispatch_target or "").strip()
    request = (config.dispatch_prompt or "").strip()
    if number and parse_positive_int(number) is None:
        fail("invalid target issue or pull request number")
    is_pr = bool(
        number
        and runtime.github.gh_json(
            "api", f"/repos/{runtime.github.repo()}/pulls/{number}"
        )
    )
    return ParsedEvent(command, number, is_pr, request, True)


def _parse_comment(runtime, payload):
    config = runtime.config
    body = payload.get("comment", {}).get("body", "")
    match = re.match(r"\s*/([A-Za-z]+)", body)
    command = None
    request = ""
    if match:
        command = match.group(1).lower()
        request = _strip_command(body, command)
    if config.event_name == "issue_comment":
        number = str(payload["issue"]["number"])
        is_pr = "pull_request" in payload["issue"]
    else:
        number = str(payload["pull_request"]["number"])
        is_pr = True
    author = (payload.get("comment") or {}).get("user", {}).get("login")
    if not author or not config.actor or author != config.actor:
        runtime.io.skip("the comment author does not match the actor")
        return None
    return ParsedEvent(command, number, is_pr, request, False)


def _parse_pull_request_target(payload):
    return ParsedEvent(
        "review", str(payload["pull_request"]["number"]), True, "", False
    )


def _parse_issues(payload):
    return ParsedEvent("triage", str(payload["issue"]["number"]), False, "", True)


def route(runtime):
    config = runtime.config
    payload = runtime.io.event()
    name = config.event_name

    if payload.get("sender", {}).get("type") == "Bot":
        runtime.io.skip("the event was authored by a bot")
        return

    action = payload.get("action")
    allowed_actions = {
        "issue_comment": "created",
        "pull_request_review_comment": "created",
        "pull_request_target": "review_requested",
        "issues": "opened",
    }
    if (
        name in allowed_actions
        and action is not None
        and action != allowed_actions[name]
    ):
        runtime.io.skip(f"the {name} action {action!r} is not handled")
        return

    if name == "workflow_dispatch":
        parsed = _parse_workflow_dispatch(runtime)
    elif name in ("issue_comment", "pull_request_review_comment"):
        parsed = _parse_comment(runtime, payload)
    elif name == "pull_request_target":
        parsed = _parse_pull_request_target(payload)
    elif name == "issues":
        parsed = _parse_issues(payload)
    else:
        parsed = ParsedEvent(None, "", False, "", False)
    if parsed is None:
        return

    command = parsed.command
    number = parsed.number
    is_pr = parsed.is_pr
    request = parsed.request
    trusted = parsed.trusted

    if command not in COMMANDS:
        runtime.io.skip(f"{command!r} is not a known command")
        return

    spec = COMMANDS[command]

    if spec.target == "pr" and not is_pr:
        runtime.io.skip(f"{command} needs a pull request")
        return
    if spec.target == "issue" and is_pr:
        runtime.io.skip(f"{command} needs an issue")
        return

    if not trusted:
        check, denial = ACCESS_POLICIES[spec.min_access]
        trusted = check(runtime.github, config.actor)
        if not trusted:
            runtime.io.skip(denial)
            return

    if spec.require_request and not request:
        if name == "workflow_dispatch":
            fail(f"the {command} command needs a prompt")
        runtime.io.output_result(number=number, is_pr=is_pr, notice="usage")
        print("Empty request.")
        return

    agent_file = Path(".opencode/agents") / f"{spec.agent}.md"
    if not agent_file.exists():
        fail(f"No agent file for /{command}: {agent_file}")

    runtime.io.output_result(
        run="true",
        agent=spec.agent,
        command=command,
        number=number,
        is_pr=is_pr,
        notice="",
        request=request,
    )
    print(f"Routing /{command} to agent {spec.agent} for #{number}.")

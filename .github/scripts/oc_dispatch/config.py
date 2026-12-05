"""Dispatcher configuration and domain constants."""

from __future__ import annotations

import os
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path

ISSUE_TYPES = {"Bug", "Feature", "Task"}
PRIORITY_LABELS = {
    "Priority: Critical",
    "Priority: High",
    "Priority: Medium",
    "Priority: Low",
}
PROTECTED_ROOTS = (".github", ".opencode", "opencode.json", "opencode.jsonc")

WRITE_ROLES = {"admin", "maintain", "write"}
TRIAGE_ROLES = {"admin", "maintain", "write", "triage"}


@dataclass(frozen=True)
class Config:
    """Every environment value the dispatcher reads, captured once in main()."""

    repo: str
    event_name: str
    event_path: Path
    actor: str = ""
    dry_run: bool = False
    command: str = ""
    agent: str = ""
    number: str = ""
    is_pr: bool = False
    branch: str = ""
    base_sha: str = ""
    fork: bool = False
    patch_file: str = ""
    request_text: str = ""
    review_sha: str = ""
    pr_sha: str = ""
    lyra_slug: str = ""
    github_output: str | None = None
    github_env: str | None = None
    dispatch_command: str = ""
    dispatch_target: str = ""
    dispatch_prompt: str = ""
    prompt_path: Path = Path("/tmp/prompt.txt")
    result_path: Path = Path("/tmp/result.json")
    review_path: Path = Path("/tmp/review.json")
    pr_diff_path: Path = Path("/tmp/pr.diff")

    @classmethod
    def from_environ(cls, env: Mapping = os.environ) -> Config:
        return cls(
            repo=env["GITHUB_REPOSITORY"],
            event_name=env["GITHUB_EVENT_NAME"],
            event_path=Path(env["GITHUB_EVENT_PATH"]),
            actor=env.get("GITHUB_ACTOR", ""),
            dry_run=env.get("DRY_RUN", "false").lower() == "true",
            command=env.get("COMMAND", ""),
            agent=env.get("AGENT", ""),
            number=env.get("NUMBER", ""),
            is_pr=env.get("IS_PR", "false").lower() == "true",
            branch=env.get("BRANCH", ""),
            base_sha=env.get("BASE_SHA", ""),
            fork=env.get("FORK", "false").lower() == "true",
            patch_file=env.get("PATCH_FILE", ""),
            request_text=env.get("REQUEST_TEXT", ""),
            review_sha=env.get("REVIEW_SHA", ""),
            pr_sha=env.get("PR_SHA", ""),
            lyra_slug=env.get("LYRA_SLUG", ""),
            github_output=env.get("GITHUB_OUTPUT"),
            github_env=env.get("GITHUB_ENV"),
            dispatch_command=env.get("DISPATCH_COMMAND", ""),
            dispatch_target=env.get("DISPATCH_TARGET", ""),
            dispatch_prompt=env.get("DISPATCH_PROMPT", ""),
            prompt_path=Path(env.get("PROMPT_PATH", "/tmp/prompt.txt")),
            result_path=Path(env.get("RESULT_PATH", "/tmp/result.json")),
            review_path=Path(env.get("REVIEW_PATH", "/tmp/review.json")),
            pr_diff_path=Path(env.get("PR_DIFF_PATH", "/tmp/pr.diff")),
        )

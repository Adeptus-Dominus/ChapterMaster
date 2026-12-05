"""Subprocess transport: the shared runner, the gh client, and the git client."""

from __future__ import annotations

import json
import re
import subprocess
from typing import TYPE_CHECKING, Protocol

from oc_dispatch.config import TRIAGE_ROLES, WRITE_ROLES
from oc_dispatch.validation import fail

if TYPE_CHECKING:
    from oc_dispatch.config import Config


def _default_runner(command):
    return subprocess.run(command, check=False, capture_output=True, text=True)


class Runner(Protocol):
    def __call__(self, command: list) -> subprocess.CompletedProcess: ...


class CommandRunner:
    """Shared subprocess runner. Holds the only dry-run gate."""

    def __init__(self, config: Config, runner: Runner = _default_runner):
        self.config = config
        self.runner = runner

    def run(self, command, check=True, mutates=False, payload=None, dry_run_result=""):
        # The only dry-run gate; a mutating command is printed, never executed.
        if mutates and self.config.dry_run:
            notice = "[dry-run] " + " ".join(command)
            if payload:
                notice += "\n[payload] " + payload
            print(notice)
            return subprocess.CompletedProcess(command, 0, dry_run_result, "")
        result = self.runner(command)
        if check and result.returncode != 0:
            fail(
                f"{' '.join(command[:3])} failed: "
                f"{result.stderr.strip() or result.stdout.strip()}"
            )
        return result


class GitHubClient(CommandRunner):
    """gh transport, permission queries, and comment writes."""

    def gh(self, *args, check=True):
        return self.run(["gh", *args], check=check).stdout.strip()

    def gh_json(self, *args):
        output = self.gh(*args, check=False)
        if not output:
            return None
        try:
            return json.loads(output)
        except json.JSONDecodeError:
            return None

    def gh_json_pages(self, endpoint):
        # --slurp (gh >= 2.30) emits one JSON array of pages; array endpoints
        # give a list per page, so flatten when every page is a list.
        output = self.gh("api", "--paginate", "--slurp", endpoint, check=False)
        if not output:
            return []
        try:
            pages = json.loads(output)
        except json.JSONDecodeError as error:
            fail(f"gh api --paginate --slurp returned invalid JSON: {error}")
        if not isinstance(pages, list):
            fail("gh api --paginate --slurp did not return a JSON array")
        if all(isinstance(page, list) for page in pages):
            return [item for page in pages for item in page]
        return pages

    def gh_write(self, *args, payload=None, dry_run_result=""):
        return self.run(
            ["gh", *args],
            mutates=True,
            payload=payload,
            dry_run_result=dry_run_result,
        ).stdout.strip()

    def repo(self):
        return self.config.repo

    def permission(self, actor):
        if not actor:
            return ""
        return self.gh(
            "api",
            f"repos/{self.repo()}/collaborators/{actor}/permission",
            "--jq",
            ".permission",
            check=False,
        )

    def is_collaborator(self, actor):
        result = self.run(
            ["gh", "api", f"repos/{self.repo()}/collaborators/{actor}"], check=False
        )
        return result.returncode == 0

    def can_access(self, actor):
        if not actor:
            return False
        if self.is_collaborator(actor):
            return True
        org = self.repo().split("/")[0]
        result = self.run(["gh", "api", f"orgs/{org}/members/{actor}"], check=False)
        return result.returncode == 0

    def has_permission(self, actor, roles):
        return self.permission(actor) in roles

    def can_write(self, actor):
        return self.has_permission(actor, WRITE_ROLES)

    def can_triage(self, actor):
        return self.has_permission(actor, TRIAGE_ROLES)

    def post_comment(self, number, body):
        body = (body or "").strip()
        if not body:
            return
        if not number:
            print(body)
            return
        if len(body) > 60000:
            body = body[:60000] + "\n\n(truncated)"
        self.gh_write("issue", "comment", number, "--body", body)


class GitClient(CommandRunner):
    """git transport; pushing belongs to git, not gh."""

    def git(self, *args, check=True):
        return self.run(["git", *args], check=check).stdout.strip()

    def push_branch(self, branch, force=False):
        if not branch or branch.startswith("-"):
            fail(f"invalid branch name for push: {branch!r}")
        url = self.git("remote", "get-url", "origin")
        expected = self.config.repo
        if not re.fullmatch(
            rf"(?:https://|ssh://git@|git@)github\.com[:/]{re.escape(expected)}(?:\.git)?/?",
            url,
        ):
            fail(f"unexpected origin URL {url!r}")
        helper = (
            '!f() { echo "username=x-access-token"; echo "password=$PUSH_TOKEN"; }; f'
        )
        command = [
            "git",
            "-c",
            "credential.helper=",
            "-c",
            f"credential.helper={helper}",
            "push",
        ]
        if force:
            command.append("--force")
        command.extend(["--", "origin", branch])
        self.run(command, mutates=True)

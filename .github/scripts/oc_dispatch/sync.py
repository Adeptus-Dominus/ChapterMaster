"""Write-back handlers: apply the agent result to GitHub."""

from __future__ import annotations

import json
from pathlib import Path, PurePosixPath
from typing import TYPE_CHECKING

from oc_dispatch.config import ISSUE_TYPES, PRIORITY_LABELS, PROTECTED_ROOTS
from oc_dispatch.validation import (
    fail,
    load_json_file,
    parse_positive_int,
    require_field,
    require_list,
    require_nonempty_str,
)

if TYPE_CHECKING:
    from oc_dispatch.registry import CommandDef
    from oc_dispatch.runtime import Runtime


def _protected_path(path):
    parts = PurePosixPath(path).parts
    return bool(parts) and parts[0] in PROTECTED_ROOTS


def _diff_entries(output):
    records = output.split("\0")
    entries = []
    index = 0
    while index < len(records) and records[index]:
        header = records[index]
        index += 1
        # :oldmode newmode oldsha newsha status
        old_mode, new_mode, _old_sha, _new_sha, status = header[1:].split(" ")
        count = 2 if status[:1] in ("R", "C") else 1
        entries.append((old_mode, new_mode, records[index : index + count]))
        index += count
    return entries


def _pr_notice(comment, label, url):
    notice = f"{label}: {url}"
    return f"{comment}\n\n{notice}" if comment else notice


def _apply_verified_patch(runtime):
    """Apply the agent patch and commit it; True when a commit was created."""
    config = runtime.config
    patch_file = config.patch_file
    if not patch_file or not Path(patch_file).is_file():
        fail("PATCH_FILE is missing; cannot apply agent changes")
    patch = Path(patch_file).read_bytes()

    head = runtime.git.git("rev-parse", "HEAD")
    if not config.base_sha or head != config.base_sha:
        fail(f"HEAD {head} does not match BASE_SHA {config.base_sha}")

    current = runtime.git.git("rev-parse", "--abbrev-ref", "HEAD")
    if not config.branch or current != config.branch:
        fail(f"current branch {current!r} does not match BRANCH {config.branch!r}")

    changed = bool(patch)
    if changed:
        runtime.git.git("apply", "--binary", "--index", patch_file)
        # -z keeps paths raw; without it git C-quotes control and non-ASCII
        # bytes, which can hide a protected prefix.
        status = runtime.git.git("diff", "--cached", "--raw", "-M", "-z")
        for _old_mode, new_mode, paths in _diff_entries(status):
            for path in paths:
                if _protected_path(path):
                    fail(f"patch touches protected path {path}")
            if new_mode in ("120000", "160000"):
                fail(f"patch introduces a symlink or gitlink at {paths[-1]}")
        changed = bool(status)

    if not changed:
        return False

    runtime.git.git("commit", "-m", "chore: automated changes")
    return True


def _push_changes(runtime, comment, create_pr):
    """Push the commit and post its comment; True when the response is done."""
    config = runtime.config
    if config.is_pr and config.fork:
        fork_branch = f"automation/pr-{config.number}"
        runtime.git.git("checkout", "-B", fork_branch)
        runtime.git.push_branch(fork_branch, force=True)
        note = (
            f"\n\nNote: fork pull request #{config.number} was not updated directly. "
            f"The changes are in branch `{fork_branch}`."
        )
        runtime.github.post_comment(config.number, comment + note)
        return True
    runtime.git.push_branch(config.branch)
    if config.is_pr or not create_pr:
        runtime.github.post_comment(
            config.number, comment or f"Changes pushed to branch `{config.branch}`."
        )
        return True
    return False


def _create_or_update_pr(runtime, comment, description):
    config = runtime.config
    number = config.number
    if not number:
        print(f"Pushed branch {config.branch} with no linked issue.")
        return
    existing = (
        runtime.github.gh_json("pr", "list", "--head", config.branch, "--json", "url")
        or []
    )
    if existing:
        runtime.github.post_comment(
            number,
            _pr_notice(comment, "Updated existing pull request", existing[0]["url"]),
        )
        return
    default_branch = (
        (
            runtime.github.gh_json("repo", "view", "--json", "defaultBranchRef") or {}
        ).get("defaultBranchRef")
        or {}
    ).get("name", "main")
    url = runtime.github.gh_write(
        "pr",
        "create",
        "--head",
        config.branch,
        "--base",
        default_branch,
        "--title",
        f"Fix for issue #{number}",
        "--body",
        description or f"Closes #{number}.",
        dry_run_result="<dry-run-url>",
    )
    runtime.github.post_comment(number, _pr_notice(comment, "Created pull request", url))


def task_ask(runtime):
    config = runtime.config
    data = load_json_file(config.result_path, "agent")
    body = require_nonempty_str(data, "comment", str(config.result_path)).strip()
    runtime.github.post_comment(config.number, body)


def task_do(runtime):
    config = runtime.config
    data = load_json_file(config.result_path, "agent")
    comment = (
        require_field(data, "comment", str, str(config.result_path), nullable=True)
        or ""
    )
    create_pr = require_field(data, "create_pr", bool, str(config.result_path))
    description = data.get("pr_description") or ""
    if not _apply_verified_patch(runtime):
        runtime.github.post_comment(config.number, comment)
        return
    if _push_changes(runtime, comment, create_pr):
        return
    _create_or_update_pr(runtime, comment, description)


def task_review(runtime):
    config = runtime.config
    number = config.number
    data = load_json_file(config.review_path, "reviewer")
    event_value = (
        require_field(data, "event", str, str(config.review_path)).strip().upper()
    )
    if event_value not in ("APPROVE", "COMMENT", "REQUEST_CHANGES"):
        fail(f"{config.review_path}: event must be APPROVE, COMMENT or REQUEST_CHANGES")
    body = require_field(data, "body", str, str(config.review_path))
    comments = data.get("comments")
    comments = (
        []
        if comments is None
        else require_list(data, "comments", str(config.review_path))
    )
    normalized_comments = []
    for item in comments:
        if not isinstance(item, dict):
            fail(f"{config.review_path}: every comment must be an object")
        comment_path = item.get("path")
        if not isinstance(comment_path, str) or not comment_path:
            fail(f"{config.review_path}: comment path must be a non-empty string")
        line = parse_positive_int(item.get("line"))
        if line is None:
            fail(f"{config.review_path}: comment line must be a positive integer")
        comment_body = require_field(
            item, "body", str, str(config.review_path), name="comment body"
        )
        normalized_comments.append(
            {"path": comment_path, "line": line, "body": comment_body}
        )
    sha = (config.review_sha or config.pr_sha or "").strip()
    if not sha:
        fail("REVIEW_SHA is missing; cannot anchor the review")
    normalized = json.dumps(
        {
            "body": body,
            "event": event_value,
            "comments": normalized_comments,
            "commit_id": sha,
        }
    )
    config.review_path.write_text(normalized, encoding="utf-8")
    runtime.github.run(
        [
            "gh",
            "api",
            "--method",
            "POST",
            "-H",
            "Accept: application/vnd.github+json",
            f"/repos/{runtime.github.repo()}/pulls/{number}/reviews",
            "--input",
            str(config.review_path),
        ],
        mutates=True,
        payload=normalized,
    )


def task_triage(runtime):
    config = runtime.config
    number = config.number
    data = load_json_file(config.result_path, "agent")
    payload = require_field(data, "data", dict, str(config.result_path))

    issue_type = payload.get("type")
    if issue_type in ISSUE_TYPES:
        runtime.github.gh_write("issue", "edit", number, "--type", issue_type)
    else:
        print(f"No valid issue type ({issue_type!r}); skipping.")

    priority = payload.get("priority_label")
    if priority in PRIORITY_LABELS:
        runtime.github.gh_write("issue", "edit", number, "--add-label", priority)
    else:
        print(f"No valid priority label ({priority!r}); skipping.")

    duplicate = payload.get("duplicate")
    if duplicate is None:
        duplicate = {}
    if not isinstance(duplicate, dict):
        fail(f"{config.result_path}: duplicate must be an object")

    action = str(duplicate.get("action") or "nothing").lower()
    canonical = str(duplicate.get("canonical_issue") or "").lstrip("#")
    comment = require_field(
        duplicate,
        "comment",
        str,
        str(config.result_path),
        nullable=True,
        name="duplicate comment",
    )

    if action in ("close", "warn") and (
        parse_positive_int(canonical) is None or canonical == number
    ):
        print(f"::warning::invalid canonical issue for {action}; skipping")
        action = "nothing"

    if action == "close":
        runtime.github.gh_write(
            "issue",
            "close",
            number,
            "--reason",
            "duplicate",
            "--duplicate-of",
            canonical,
            "--comment",
            comment or f"Closing as duplicate of #{canonical}.",
        )
    elif action == "warn":
        runtime.github.post_comment(
            number, comment or f"This issue might be a duplicate of #{canonical}."
        )
    else:
        print("No duplicate action required.")


def task_investigate(runtime):
    config = runtime.config
    data = load_json_file(config.result_path, "agent")
    comment = (
        require_field(data, "comment", str, str(config.result_path), nullable=True)
        or ""
    )
    runtime.github.post_comment(config.number, comment)


def sync(runtime: Runtime, spec: CommandDef) -> None:
    spec.sync(runtime)

"""Behavior-free collaborator bundle passed to every handler."""

from __future__ import annotations

from dataclasses import dataclass
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from oc_dispatch.actions import ActionsIO
    from oc_dispatch.clients import GitClient, GitHubClient
    from oc_dispatch.config import Config


@dataclass(frozen=True)
class Runtime:
    config: Config
    io: ActionsIO
    github: GitHubClient
    git: GitClient

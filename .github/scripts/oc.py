"""Entrypoint for the OpenCode GitHub workflow dispatcher."""

import sys

from oc_dispatch.cli import main

if __name__ == "__main__":
    sys.exit(main())

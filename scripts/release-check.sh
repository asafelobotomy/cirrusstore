#!/bin/bash
# Everything that must pass before a merge to main (uQ's `uq-release check cirrusstore`).
set -euo pipefail
cd "$(dirname "$0")/.."
shellcheck scripts/*.sh
scripts/check.sh

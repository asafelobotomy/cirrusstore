#!/bin/bash
# Everything that must pass before a merge to main (uQ's `uq-release check cirrusstore`).
set -euo pipefail
cd "$(dirname "$0")/.."
shellcheck scripts/*.sh
scripts/check.sh
# The apps page builds from the signed site (publish-site.sh makes it).
if [ -f site/index.json ]; then
	out=$(mktemp)
	python3 scripts/page.py site "$out"
	rm -f "$out"
fi

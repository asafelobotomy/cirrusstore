#!/bin/bash
# Lists the releases after each pinned image, by the rule the panel's own
# update check uses (the pinned tag's shape, no pre-releases, one major
# version at a time), with the newest one's digest. Changes nothing unless
# asked:
#
#   scripts/newest.sh                    every definition
#   scripts/newest.sh defs/gitea.json    one
#   scripts/newest.sh --write [DEF...]   put the newest tag and digest in
#
# A written pin is not a tested one: install the new version, and update
# from the old one, before signing. For a LinuxServer image also run
# scripts/pins.sh afterwards: a rebuild of the same version only changes
# the -lsNN part, which this rule doesn't compare, and pins.sh shows it as
# "latest is another image".
#
# It needs a CirrusUX with `cirrusstore newest` (after 0.15.0). Until
# cirrusux.env pins one, point CIRRUSUX_SRC at a checkout that has it.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
args=()
if [ "${1:-}" = --write ]; then
	args=(-write)
	shift
fi
[ $# -gt 0 ] || set -- defs/*.json
tool=$(scripts/tool.sh)
exec "$tool" newest "${args[@]}" "$@"

#!/bin/bash
# Signs defs/ into site/ with the official offline key, for the maintainer
# only. Then review `git diff site/`, commit, push and run
# scripts/publish-site.sh.
#
#   scripts/sign.sh /media/offline/cirrusstore.key [DAYS]
#   scripts/sign.sh --agent [DAYS]
#
# With --agent the key stays in the SSH agent at $SSH_AUTH_SOCK (a password
# manager's, say): the agent must offer the key in cirrusstore.pub, as an
# Ed25519 SSH key. It may ask you to approve each signature.
#
# An unchanged definition keeps its serial and only gets a new expiry
# (DAYS, default 180); a changed one goes up by one. An app removed from
# defs/ leaves the catalogue. The index's serial goes up on every run.
set -euo pipefail
usage='usage: scripts/sign.sh /path/to/cirrusstore.key [DAYS] | scripts/sign.sh --agent [DAYS]'
first=${1:?$usage}
root=$(cd "$(dirname "$0")/.." && pwd)
days=${2:-180}
if [ "$first" = --agent ]; then
	keyargs=(-agent -pub "$root/cirrusstore.pub")
else
	key=$(cd "$(dirname "$first")" && pwd)/$(basename "$first")
	keyargs=(-key "$key")
fi
cd "$root"

# Only what was reviewed gets signed: defs/ as it is on main, with nothing
# changed or added beside it. SIGN_ANYWAY=1 signs the folder as it stands
# (a trial run with a throwaway key, say).
if [ "${SIGN_ANYWAY:-}" != 1 ]; then
	git fetch -q origin main || { echo "sign.sh: can't reach origin to compare defs/ with main" >&2; exit 1; }
	if [ -n "$(git status --porcelain -- defs)" ] || ! git diff --quiet origin/main -- defs; then
		echo "sign.sh: defs/ differs from origin/main. Sign what was merged: git checkout main && git pull" >&2
		git status --short -- defs >&2
		git diff --stat origin/main -- defs >&2
		exit 1
	fi
fi

# Broken definitions are refused before anything is signed. The old site
# isn't checked: an expired one is exactly what this run replaces.
scripts/check.sh --defs-only >/dev/null
tool=$(scripts/tool.sh)

shopt -s nullglob
for f in site/apps/*.json; do
	id=$(basename "$f" .json)
	if [ ! -f "defs/$id.json" ]; then
		rm -f "site/apps/$id.json" "site/apps/$id.json.sig"
		echo "removed: $id"
	fi
done
"$tool" sign "${keyargs[@]}" -source cirrusstore -days "$days" -dir site defs/*.json
"$tool" index "${keyargs[@]}" -source cirrusstore -days "$days" -dir site
if ! "$tool" verify -pub cirrusstore.pub site; then
	echo "sign.sh: site/ doesn't verify against cirrusstore.pub: is this the official key?" >&2
	echo "sign.sh: undo with: git checkout -- site/ && git clean -fd site/" >&2
	exit 1
fi
rm -f site/.gitkeep
echo
git status --short site

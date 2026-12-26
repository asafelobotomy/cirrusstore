#!/bin/bash
# Publishes the signed site/ of main: checks it, then pushes exactly those
# files, plus a page listing the apps, to the gh-pages branch, which GitHub
# Pages serves. Run it after the
# newly signed site/ is on main.
#
#   scripts/publish-site.sh [--dry-run]
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
fail() { echo "publish-site: $*" >&2; exit 1; }

git fetch -q origin
[ -z "$(git status --porcelain)" ] || fail "there are uncommitted changes"
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "run this on an up-to-date main"
[ -f site/index.json ] || fail "site/ isn't signed yet"
scripts/check.sh

# The branch holds site/ as it is, .nojekyll so Pages leaves it alone, and
# index.html: the page that lists the apps for people, made from the signed
# files (scripts/page.py). The page isn't signed and no panel reads it.
empty=$(git hash-object -w --stdin </dev/null)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 scripts/page.py site "$tmp/index.html" >/dev/null
page=$(git hash-object -w "$tmp/index.html")
tree=$({
	git ls-tree HEAD:site
	printf '100644 blob %s\t.nojekyll\n' "$empty"
	printf '100644 blob %s\tindex.html\n' "$page"
} | git mktree)
old=$(git rev-parse -q --verify origin/gh-pages || true)
if [ -n "$old" ] && [ "$(git rev-parse "$old^{tree}")" = "$tree" ]; then
	echo "publish-site: gh-pages already has this site"
	exit 0
fi
new=$(git commit-tree "$tree" ${old:+-p "$old"} -m "Site of $(git rev-parse --short HEAD)")
if [ "${1:-}" = --dry-run ]; then
	git ls-tree -r --name-only "$new"
	exit 0
fi
git push -q origin "$new:refs/heads/gh-pages"

url=https://asafelobotomy.github.io/cirrusstore
for _ in $(seq 30); do
	if curl -fsS "$url/index.json?$new" 2>/dev/null | cmp -s - site/index.json; then
		echo "publish-site: $url serves the new site"
		exit 0
	fi
	sleep 10
done
fail "pushed, but $url doesn't serve it yet: look at the repository's Pages settings"

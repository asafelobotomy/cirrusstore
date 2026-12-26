#!/bin/bash
# Compares every pinned image in defs/ with its registry, and changes
# nothing. For each definition it asks the registry two things:
#   - does the pinned tag still have the pinned digest? If not, the tag was
#     rebuilt or replaced, and the pin no longer names what was tested;
#   - does `latest` have another digest? Then there is probably a newer
#     release to test and pin. (`latest` is only ever compared, never used.)
# It needs curl and jq, and no login: it reads public images only.
#
#   scripts/pins.sh              a line per image, then a summary
#   scripts/pins.sh --markdown   the same findings as a list for an issue
#
# Exit status: 0 nothing to do, 1 something to look at, 2 it couldn't ask.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
markdown=""
[ "${1:-}" != --markdown ] || markdown=1
for need in curl jq; do
	command -v "$need" >/dev/null || { echo "pins: needs $need" >&2; exit 2; }
done

accept='Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json'

# token HOST REPO: an anonymous pull token, from wherever the registry's
# own 401 answer says to ask.
token() {
	local host=$1 repo=$2 challenge realm service
	challenge=$(curl -sS -m 30 -o /dev/null -D - "https://$host/v2/" | tr -d '\r' | grep -i '^www-authenticate:' || true)
	realm=$(sed -n 's/.*realm="\([^"]*\)".*/\1/p' <<<"$challenge")
	service=$(sed -n 's/.*service="\([^"]*\)".*/\1/p' <<<"$challenge")
	[ -n "$realm" ] || return 0 # no token needed
	curl -sS -m 30 -G "$realm" --data-urlencode "service=$service" --data-urlencode "scope=repository:$repo:pull" |
		jq -r '.token // .access_token // empty'
}

# digest HOST REPO TAG TOKEN: the digest the registry gives that tag;
# "missing" when it has no such tag, nothing when it couldn't be asked.
digest() {
	local host=$1 repo=$2 tag=$3 tok=$4 head code
	local auth=()
	[ -z "$tok" ] || auth=(-H "Authorization: Bearer $tok")
	head=$(curl -sS -m 30 -I -H "$accept" "${auth[@]}" "https://$host/v2/$repo/manifests/$tag" | tr -d '\r') || return 0
	code=$(sed -n '1s/^[^ ]* \([0-9]*\).*/\1/p' <<<"$head")
	case $code in
	200) grep -i '^docker-content-digest:' <<<"$head" | awk '{print $2}' ;;
	404) echo missing ;;
	esac
}

moved=() newer=() unknown=()
shopt -s nullglob
for f in defs/*.json; do
	id=$(jq -r .id "$f")
	image=$(jq -r .image "$f")
	tag=$(jq -r .tag "$f")
	pinned=$(jq -r .digest "$f")
	host=${image%%/*}
	repo=${image#*/}
	[ "$host" != docker.io ] || host=registry-1.docker.io
	tok=$(token "$host" "$repo" || true)
	now=$(digest "$host" "$repo" "$tag" "$tok")
	latest=$(digest "$host" "$repo" latest "$tok")
	state=current
	if [ -z "$now" ]; then
		state="couldn't ask the registry"
		unknown+=("$id ($image:$tag)")
	elif [ "$now" != "$pinned" ]; then
		state="the tag $tag now has another digest"
		[ "$now" != missing ] || state="the tag $tag is gone from the registry"
		moved+=("$id: $image:$tag, pinned ${pinned:0:19}…, registry ${now:0:19}…")
	elif [ -n "$latest" ] && [ "$latest" != missing ] && [ "$latest" != "$pinned" ]; then
		state="latest is another image"
		newer+=("$id: $image:$tag")
	fi
	[ -n "$markdown" ] || printf '%-18s %s\n' "$id" "$state"
done

# The backticks below are Markdown, not commands.
# shellcheck disable=SC2016
if [ -n "$markdown" ]; then
	if [ ${#moved[@]} -gt 0 ]; then
		printf '### Pinned tags that changed\n\nThe tag no longer has the digest in `defs/`. Installs still get the pinned image if the registry keeps it, but check what happened.\n\n'
		printf -- '- %s\n' "${moved[@]}"
		echo
	fi
	if [ ${#newer[@]} -gt 0 ]; then
		printf '### Probably a newer release\n\n`latest` is a different image from the pin. Find the new tag, test it (install, open, update, remove) and pin it by tag and digest.\n\n'
		printf -- '- %s\n' "${newer[@]}"
		echo
	fi
	if [ ${#unknown[@]} -gt 0 ]; then
		printf '### Could not be checked\n\n'
		printf -- '- %s\n' "${unknown[@]}"
		echo
	fi
else
	echo "pins: ${#moved[@]} changed, ${#newer[@]} probably newer, ${#unknown[@]} not checked"
fi
[ ${#unknown[@]} -eq 0 ] || exit 2
[ $((${#moved[@]} + ${#newer[@]})) -eq 0 ] || exit 1

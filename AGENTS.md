# CirrusStore

The official, signed app catalogue for CirrusUX (sister repository:
`asafelobotomy/CirrusUX`, usually checked out beside this one as
`../CirrusUX`). Static files only, served by GitHub Pages at
`https://asafelobotomy.github.io/cirrusstore/`. README.md explains the
layout.

## Commands
- GitHub Actions is not used. Check everything before merging to main:
  `scripts/release-check.sh` (shellcheck, `scripts/check.sh` and a build of
  the apps page; needs git, Go and python3, and builds the pinned
  `cirrusstore` tool into `.tools/` the first time), or the same in a clean
  container: `uq-release check cirrusstore` (uQ's `scripts/uq-release`).
- `scripts/publish-site.sh` publishes the signed `site/` of main to the
  `gh-pages` branch, with the page that lists the apps for people
  (`scripts/page.py`) as `index.html`. The page is made at publishing and
  never committed into `site/`. Run it after a signing is merged.
- `scripts/pins.sh` compares every pin with its registry (curl and jq, no
  login) and changes nothing. Run it by hand now and then. "Probably newer"
  means `latest` is another image: find the tag, test it, then pin it.
- Try a tool change from a local CirrusUX checkout:
  `CIRRUSUX_SRC=../CirrusUX scripts/check.sh`.
- `scripts/sign.sh KEY` (or `--agent`, through the SSH agent) signs with the offline key. Only the maintainer
  runs it; never run it, never ask for the key, and never edit `site/` by
  hand: its files are signed byte for byte.

## Rules
- A change to the catalogue is a change to `defs/` only. One app per
  file, named `<id>.json`.
- Images are pinned by tag and `sha256` digest (of the tag's manifest, the
  image index for multi-arch images), never `latest`, betas or release
  candidates. Find a digest with
  `skopeo inspect --raw docker://IMAGE:TAG | sha256sum`.
- Set `minVersion` only when a definition uses a field newer than some
  CirrusUX release, and keep `cirrusux.env` at or above the newest
  `minVersion` (raise `CIRRUSUX_TAG` and `CIRRUSUX_COMMIT` together).
- Download apps (the Downloads group) share one writable media volume,
  `data` at `/data`: downloads in `/data/downloads`, the library in
  `/data/media/{films,series,music}`, so finished files move without a copy.
  New ones follow the same layout.
- No host port may clash with another app's: check every file in `defs/`.
- No secrets and no personal details: use `homeserver`, `192.0.2.x`,
  `aa:bb:cc:dd:ee:ff`.
- Plain English in descriptions and notes: short sentences, no jargon a
  home user wouldn't know.

## Open work
The first site was published on 11 November 2026 (serial 1, 19 apps).
The current one is serial 2, signed on 19 November 2026 with 24 apps, and
expires on 18 May 2027. The first was signed by the maintainer, deployed by GitHub Pages,
verified from a download against `cirrusstore.pub`, and fetched by a
CirrusUX 0.7.1 panel, which installed, opened and removed Prowlarr from it.
Every app was first installed, opened and removed through a panel on a
Debian 13 test VM (Podman), and Sonarr updated through the update check.

When pinning a LinuxServer image, check the tag against the `latest`
digest, not the highest build number: LinuxServer restarts its build
counter (Sonarr's `-ls4` is newer than `-ls329`).

To publish a change: edit `defs/`, let `scripts/release-check.sh` pass,
then the maintainer runs `scripts/sign.sh KEY`, commits and pushes
`site/`, and runs `scripts/publish-site.sh`.

Waiting for the CirrusUX release after 0.15.0: it checks definitions more
strictly (text is one plain line, paths are plain) and adds Settings to an
installed app's page. Once it is out, raise `CIRRUSUX_TAG` and
`CIRRUSUX_COMMIT` in `cirrusux.env` to it, then sign: Vaultwarden's and
Vikunja's notes already point at Settings for turning new accounts off,
which older panels don't have. Gitea's definition says nothing about
registration yet (Gitea's own default lets anyone register): give it a
choice like Vaultwarden's, tested, in its own pull request. `pins.sh` on
26 December 2026 found a newer `latest` for every app but Jellyfin.

Later: new apps (one per pull request, with the tested tag), and
re-signing before 18 May 2027 (the weekly check fails from 18 April). The
apps page first appears the next time `scripts/publish-site.sh` runs.

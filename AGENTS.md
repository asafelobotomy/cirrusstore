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
- No backward compatibility yet: until the maintainer confirms a real install
  of CirrusUX, no server runs an older one that has to be told. So leave
  `minVersion` out of new definitions. Eleven still have `0.16.0`, because
  the pinned tool insists; take it out once `cirrusux.env` pins a release
  that doesn't (CirrusUX after 0.17.0), with the next signing.
- Keep `cirrusux.env` at a release that knows every field used in `defs/`
  (raise `CIRRUSUX_TAG` and `CIRRUSUX_COMMIT` together).
- Download apps (the Downloads group) share one writable media volume,
  `data` at `/data`: downloads in `/data/downloads`, the library in
  `/data/{films,series,music}`, so finished files move without a copy.
  New ones follow the same layout.
- An app starts ready to use: whatever it needs to know about the server goes
  in `env`, or in `files` (CirrusUX's docs/APPS.md, "Starting files") when
  the app only reads it from its own settings file. `notes` is for what only
  the owner can do. Try it by the server's name, by its address, and with the
  headers of an HTTPS address (`X-Forwarded-For: 100.64.0.5`): Home Assistant
  and SABnzbd refused those.
- No host port may clash with another app's: check every file in `defs/`.
- No secrets and no personal details: use `homeserver`, `192.0.2.x`,
  `aa:bb:cc:dd:ee:ff`.
- Plain English in descriptions and notes: short sentences, no jargon a
  home user wouldn't know.

## Open work
The published site is serial 3, signed on 27 December 2026 with 24 apps, and
expires on 25 June 2027. It was verified from a fresh download, but not yet
installed from through a panel. Re-sign it before it expires (the weekly
check fails from 26 May).

When pinning a LinuxServer image, check the tag against the `latest`
digest, not the highest build number: LinuxServer restarts its build
counter (Sonarr's `-ls4` is newer than `-ls329`).

To publish a change: edit `defs/`, let `scripts/release-check.sh` pass,
then the maintainer runs `scripts/sign.sh KEY`, commits and pushes
`site/`, and runs `scripts/publish-site.sh`.

Sonarr, Radarr, Lidarr, Bazarr, Prowlarr, qBittorrent, SABnzbd, Seerr and
Jellyfin share the private network `media` and find each other by id
(`http://qbittorrent:8090`), and qBittorrent, Gitea and Audiobookshelf are
told the port the owner picked. Vaultwarden's, Vikunja's and Gitea's choice
to turn new accounts off is under Settings on the app's page.

Uptime Kuma's `latest` is not its newest 2.x release, so `pins.sh` keeps
listing it.

The next signing publishes one change: Gitea installs with new accounts
off (the admin account is made on its setup page). `sign.sh` now refuses
when `defs/` differs from `origin/main`.

`files` (with `{{random:28}}`) and `needsHTTPS` need the CirrusUX release after 0.18.0: raise
`cirrusux.env` to it before this is signed. Until then, check with
`CIRRUSUX_SRC=../CirrusUX scripts/check.sh`.

Still made by hand after an install, because no definition can do it: each
app's own account, and Nextcloud's other addresses. CirrusUX itself links
Sonarr, Radarr, Lidarr, Prowlarr, Bazarr, Seerr, qBittorrent and SABnzbd
(`internal/applink` there): it reads their API keys from their settings files,
and the web ports and the `config` and `data` volumes from their definitions.
Keep those names, and when you raise one of these images, try an install of
the group.

Known and left as it is: Vaultwarden and Vikunja install with sign-up on,
because the first account can only be made that way; their notes say to
turn it off. Picard and tinyMediaManager have no password: the images can
ask for one, but a definition has no way to give the owner a password of
their choosing.

Later: new apps (one per pull request, with the tested tag).

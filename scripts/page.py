#!/usr/bin/env python3
"""Writes the page at the site's root that lists the apps for people.

    scripts/page.py SITE OUT.html

It reads the signed files in SITE (index.json and apps/*.json) and writes
one self-contained page: no scripts, nothing loaded from anywhere else. The
page is for reading. It isn't signed and CirrusUX never reads it; panels
fetch and verify the JSON files beside it. pages.yml runs this on a copy of
site/ when it publishes, so site/ itself stays exactly as it was signed.
"""
import html
import json
import pathlib
import sys

CSS = """
:root { color-scheme: light dark; --bg: #f6f7f9; --card: #fff; --text: #16181d; --muted: #5b6270; --line: #dfe3ea; --accent: #3257d6; }
@media (prefers-color-scheme: dark) {
  :root { --bg: #0f1115; --card: #171a21; --text: #e6e8ee; --muted: #9aa3b2; --line: #272c37; --accent: #8fa8ff; }
}
* { box-sizing: border-box; }
body { margin: 0; background: var(--bg); color: var(--text); font: 16px/1.5 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; }
main { max-width: 68rem; margin: 0 auto; padding: 2.5rem 1.25rem 4rem; }
h1 { font-size: 1.9rem; margin: 0 0 .5rem; text-wrap: balance; }
h2 { font-size: 1.1rem; margin: 2.25rem 0 .75rem; }
p { margin: 0 0 .75rem; }
.lead { max-width: 44rem; color: var(--muted); }
a { color: var(--accent); }
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 19rem), 1fr)); gap: .9rem; padding: 0; margin: 0; list-style: none; }
.app { background: var(--card); border: 1px solid var(--line); border-left: 4px solid var(--dot, var(--line)); border-radius: 10px; padding: 1rem 1.1rem; display: flex; flex-direction: column; gap: .4rem; }
.app h3 { margin: 0; font-size: 1.05rem; }
.app p { margin: 0; color: var(--muted); font-size: .95rem; }
.facts { margin-top: auto; padding-top: .5rem; font-size: .85rem; color: var(--muted); display: flex; flex-wrap: wrap; gap: .25rem .9rem; }
code { font: .85em ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; overflow-wrap: anywhere; }
footer { margin-top: 3rem; padding-top: 1rem; border-top: 1px solid var(--line); color: var(--muted); font-size: .9rem; max-width: 44rem; }
"""


def e(value):
    return html.escape(str(value), quote=True)


def safe_link(url):
    """Only plain web links become links; anything else is left out."""
    return url if isinstance(url, str) and url.startswith("https://") else ""


def safe_colour(value):
    ok = isinstance(value, str) and len(value) == 7 and value[0] == "#" and all(c in "0123456789abcdefABCDEF" for c in value[1:])
    return value if ok else ""


def card(app):
    facts = [f"Version <code>{e(app.get('tag', ''))}</code>"]
    if app.get("minMemoryMB"):
        facts.append(f"{e(app['minMemoryMB'])} MB of memory or more")
    link = safe_link(app.get("website"))
    if link:
        facts.append(f'<a href="{e(link)}" rel="noopener noreferrer">Project site</a>')
    colour = safe_colour(app.get("color"))
    style = f' style="--dot: {colour}"' if colour else ""
    return (
        f'<li class="app"{style}><h3>{e(app.get("name", app.get("id", "")))}</h3>'
        f'<p>{e(app.get("description", ""))}</p>'
        f'<div class="facts">{"".join(f"<span>{f}</span>" for f in facts)}</div></li>'
    )


def page(site):
    index = json.loads((site / "index.json").read_text(encoding="utf-8"))
    groups = {}
    for entry in index["apps"]:
        app = json.loads((site / "apps" / f"{entry['id']}.json").read_text(encoding="utf-8"))["app"]
        groups.setdefault(app.get("group") or "Other", []).append(app)
    sections = []
    for name in sorted(groups):
        cards = "".join(card(a) for a in sorted(groups[name], key=lambda a: str(a.get("name", "")).lower()))
        sections.append(f'<h2>{e(name)}</h2><ul class="grid">{cards}</ul>')
    count = sum(len(v) for v in groups.values())
    until = str(index.get("expires", ""))[:10]
    return f"""<!doctype html>
<html lang="en-GB">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CirrusStore: apps for CirrusUX</title>
<meta name="description" content="The official app catalogue for CirrusUX: {count} apps, each tested and pinned to an exact image.">
<style>{CSS}</style>
</head>
<body>
<main>
<h1>CirrusStore</h1>
<p class="lead">The official app catalogue for <a href="https://github.com/asafelobotomy/CirrusUX">CirrusUX</a>, a web panel for a server at home. There are {count} apps here. Each was installed, opened and removed on a test machine first, and is pinned to one exact image.</p>
<p class="lead">To install one, open <strong>CirrusStore</strong> in your own panel and press <strong>Check CirrusStore</strong>. Nothing is installed from this page.</p>
{"".join(sections)}
<footer>
<p>Catalogue number {e(index.get("serial", ""))}, signed until {e(until)}. Your server checks every app's signature itself before it runs anything; this page is only a list for people and isn't part of that check.</p>
<p>To suggest an app or report a problem, see the <a href="https://github.com/asafelobotomy/cirrusstore">repository</a>.</p>
</footer>
</main>
</body>
</html>
"""


def main(argv):
    if len(argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2
    out = pathlib.Path(argv[2])
    out.write_text(page(pathlib.Path(argv[1])), encoding="utf-8")
    print(f"page: wrote {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

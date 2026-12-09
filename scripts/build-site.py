#!/usr/bin/env python3
"""Builds the GitHub Pages site in docs/ from site/: one page per language."""

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
DOCS = ROOT / "docs"
URL = "https://valievio.github.io/laylakqor/"

# The English page sends a first-time visitor whose browser speaks Russian or Uzbek to their page.
REDIRECT = """<script>try{var l=localStorage.getItem("laylakqor-lang")||((navigator.languages||[])[0]||navigator.language||"").slice(0,2).toLowerCase();if(l==="ru"||l==="uz")location.replace(l+"/")}catch(e){}</script>"""


def main() -> None:
    template = (SITE / "template.html").read_text()
    languages = json.loads((SITE / "strings.json").read_text())
    keys = set(re.findall(r"{{(\w+)}}", template))

    for lang, strings in languages.items():
        values = dict(strings)
        values["lang"] = lang
        values["root"] = "../" * strings["path"].count("/")
        values["url"] = URL + strings["path"]
        values["redirect"] = REDIRECT if lang == "en" else ""
        for other in languages:
            values[f"current_{other}"] = ' aria-current="page"' if other == lang else ""

        missing = keys - values.keys()
        if missing:
            raise SystemExit(f"{lang}: no text for {', '.join(sorted(missing))}")
        page = re.sub(r"{{(\w+)}}", lambda m: values[m.group(1)], template)

        out = DOCS / strings["path"] / "index.html"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(page)
        print(out.relative_to(ROOT))

    assets = DOCS / "assets"
    assets.mkdir(exist_ok=True)
    for name in ("site.css", "site.js", "garland.js"):
        shutil.copyfile(SITE / name, assets / name)
    (DOCS / ".nojekyll").touch()


if __name__ == "__main__":
    main()

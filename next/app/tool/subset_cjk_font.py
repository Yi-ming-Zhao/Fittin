"""Makes assets/fonts/NotoSansSC-AppSubset.ttf: the Chinese font the app bundles.

The full Noto Sans SC is 10.5 MB, too much for the first start of the web app. The subset
keeps every character of the 1.6 subset (so nothing 1.6 showed goes missing) plus every
CJK character in the app's own text (lib/), the core's sources (../crates) and the bundled
plans (../../assets/plans). Text a lifter types that is not in it falls back to the
platform's Chinese font (phones) or to Flutter's font fallback (browsers).

Run after adding Chinese text to the app:
    ~/food-buddies/.venv/bin/python tool/subset_cjk_font.py
Needs fontTools and git (the full font is read from the tag v1.6.0, it is not committed
again).
"""

import pathlib
import re
import subprocess
import sys
import tempfile

from fontTools import subset
from fontTools.ttLib import TTFont

APP = pathlib.Path(__file__).resolve().parent.parent
REPO = APP.parent.parent
OUT = APP / "assets" / "fonts" / "NotoSansSC-AppSubset.ttf"

# CJK ideographs, CJK punctuation, full-width forms, and the small Latin and symbol sets
# Chinese text uses next to them.
WANTED = re.compile(
    "[　-〿㐀-䶿一-鿿豈-﫿＀-￯ -⁯←-⇿■-◿]"
)


def git_bytes(spec):
    return subprocess.run(
        ["git", "-C", str(REPO), "show", spec], check=True, capture_output=True
    ).stdout


def text_files():
    roots = [APP / "lib", REPO / "next" / "crates", REPO / "assets" / "plans"]
    for root in roots:
        for path in root.rglob("*"):
            if path.is_file() and path.suffix in {".dart", ".rs", ".json", ".txt", ".md", ".toml"}:
                yield path


def main():
    with tempfile.TemporaryDirectory() as folder:
        full = pathlib.Path(folder) / "full.ttf"
        old = pathlib.Path(folder) / "old.ttf"
        full.write_bytes(git_bytes("v1.6.0:assets/fonts/NotoSansSC-Regular.ttf"))
        old.write_bytes(git_bytes("v1.6.0:assets/fonts/NotoSansSC-AppSubset.ttf"))

        codepoints = set(TTFont(old).getBestCmap())
        before = len(codepoints)
        for path in text_files():
            for char in WANTED.findall(path.read_text(encoding="utf-8", errors="ignore")):
                codepoints.add(ord(char))
        available = set(TTFont(full).getBestCmap())
        codepoints &= available

        options = subset.Options()
        options.layout_features = ["ccmp", "locl", "liga", "vert", "vrt2"]
        options.name_IDs = ["*"]
        options.notdef_outline = True
        options.hinting = False
        font = TTFont(full, recalcTimestamp=False)  # the same characters give the same file
        subsetter = subset.Subsetter(options)
        subsetter.populate(unicodes=sorted(codepoints))
        subsetter.subset(font)
        font.save(OUT)
    print(
        f"{OUT.name}: {len(codepoints)} characters ({len(codepoints) - before} new since 1.6), "
        f"{OUT.stat().st_size} bytes",
        file=sys.stderr,
    )


if __name__ == "__main__":
    main()

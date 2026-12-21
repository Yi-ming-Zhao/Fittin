"""Screenshots of the built web app for design review, with a contact sheet.

Build first:  tool/build_web_core.sh && flutter build web --release
Run:          python3 tool/shots.py [--out DIR] [--screens gallery,app] [--langs en,zh]
                  [--sizes 390x844,320x640] [--palettes obsidianBrass,porcelainInk,midnightCobalt]
                  [--sections type,numbers] [--scale 2]

Writes DIR/<palette>/<lang>-<width>/<screen>.png and DIR/index.html, a contact sheet that
links every shot. The gallery (?screen=gallery) needs no core; each section is shot whole
in a tall window, cut where the gallery ends. The app screens go through a real first run
(a program, its maxes, a workout) in a fresh browser profile; the language, palette and
size of each shot come from the address and the window, so one run serves them all.

Chromium here needs the libraries and fonts of the no-root setup:
  LD_LIBRARY_PATH=$(find ~/.local/share/fb-libs/root -type d -name 'x86_64-linux-gnu' | tr '\\n' ':')
  FONTCONFIG_FILE=~/.local/share/fb-libs/fonts.conf
"""

import argparse
import html
import pathlib
import re
import sys
import time

from playwright.sync_api import Error as PlaywrightError
from playwright.sync_api import expect, sync_playwright

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from web_test import SITE, serve  # noqa: E402  (the same server as the web test)

GALLERY_SECTIONS = [
    "type",
    "surfaces",
    "actions",
    "numbers",
    "logging",
    "equipment",
    "overlays",
    "states",
]
APP_SCREENS = ["start", "plans", "ai", "pr", "body", "me", "setup", "today", "session"]
TIMEOUT_MS = 120_000  # generous: the machine is shared
# The tallest canvas that renders right in headless Chromium here, in device pixels.
MAX_CANVAS = 8000

# The few strings the run clicks, in each language (from lib/app/strings.dart).
TEXT = {
    "en": {"continue": "Continue workout", "start": "Start ", "set": "Set"},
    "zh": {"continue": "继续训练", "start": "开始", "set": "确定"},
}


# Where the gallery's last node is: its label is the text of a semantics node on the web.
END_MARKER = """() => {
  for (const node of document.querySelectorAll('flt-semantics')) {
    const label = node.getAttribute('aria-label') ?? node.textContent;
    if (label === 'gallery-end') return node.getBoundingClientRect().y;
  }
  return null;
}"""


def address(base, query):
    return base + "?" + "&".join(f"{k}={v}" for k, v in query.items() if v is not None)


def settle(page, ms=700):
    """Waits for the first frame and lets the entry animations end."""
    page.wait_for_function(
        "() => document.querySelector('flt-semantics')", timeout=TIMEOUT_MS
    )
    page.wait_for_timeout(ms)


class Shooter:
    def __init__(self, browser, out, scale, resume=False):
        self.browser, self.out, self.scale, self.resume = browser, out, scale, resume
        self.taken = []  # (palette, lang, width, screen, path)
        self.problems = []

    def path(self, palette, lang, size, screen):
        folder = self.out / palette / f"{lang}-{size[0]}"
        folder.mkdir(parents=True, exist_ok=True)
        return folder / f"{screen}.png"

    def watch(self, page, where):
        page.on("pageerror", lambda error: self.problems.append(f"{where}: {error}"))

    def keep(self, palette, lang, size, screen, path):
        self.taken.append((palette, lang, size[0], screen, path))

    def gallery(self, base, palette, lang, size, section, tries=3):
        """One gallery section, with a second and third try on a busy machine."""
        if self.resume and self.path(palette, lang, size, f"gallery-{section}").exists():
            self.keep(palette, lang, size, f"gallery-{section}", self.path(palette, lang, size, f"gallery-{section}"))
            return
        for attempt in range(tries):
            try:
                return self._gallery(base, palette, lang, size, section)
            except PlaywrightError as error:
                if attempt == tries - 1:
                    self.problems.append(f"gallery {section} {palette} {lang} {size[0]}: {error}")

    def _gallery(self, base, palette, lang, size, section):
        """One gallery section, whole: a window tall enough, cut at the end marker.

        The window stays under MAX_CANVAS device pixels: a taller canvas does not render
        right (wrong colours, scaled text), so a longer section is reported, not shot.
        """
        width, height = size
        tall = int(MAX_CANVAS / self.scale)
        context = self.browser.new_context(
            viewport={"width": width, "height": tall},
            device_scale_factor=self.scale,
            locale="zh-CN" if lang == "zh" else "en-US",
        )
        try:
            page = context.new_page()
            page.set_default_timeout(TIMEOUT_MS)
            self.watch(page, f"gallery {section} {palette} {lang} {width}")
            query = {"screen": "gallery", "section": section, "lang": lang, "palette": palette}
            page.goto(address(base, query))
            settle(page, 1200)
            end = page.evaluate(END_MARKER)
            found = end is not None and end + 40 < tall
            bottom = min(tall, end + 24) if found else tall
            path = self.path(palette, lang, size, f"gallery-{section}")
            page.screenshot(
                path=str(path),
                clip={"x": 0, "y": 0, "width": width, "height": max(height, bottom)},
            )
        finally:
            context.close()
        self.keep(palette, lang, size, f"gallery-{section}", path)
        if not found:
            self.problems.append(f"gallery {section} {palette} {lang} {width}: longer than the window")

    def app(self, base, langs, sizes, palettes, screens):
        """The app screens: one first run, each state shot in every language, palette, size."""
        # The context keeps its storage (the database in OPFS) between page loads.
        context = self.browser.new_context(
            viewport={"width": 390, "height": 844}, device_scale_factor=self.scale, locale="en-US"
        )
        page = context.new_page()
        self.watch(page, "app")

        def shoot_all(screen, then=None, tab=None):
            if screen not in screens:
                return
            for palette in palettes:
                for lang in langs:
                    for size in sizes:
                        page.set_viewport_size({"width": size[0], "height": size[1]})
                        page.goto(address(base, {"lang": lang, "palette": palette, "tab": tab}))
                        settle(page, 1500)
                        if then:
                            then(lang)
                            page.wait_for_timeout(900)
                        path = self.path(palette, lang, size, screen)
                        page.screenshot(path=str(path))
                        self.keep(palette, lang, size, screen, path)

        def button(name):
            return page.get_by_role("button", name=name, exact=True)

        expect.set_options(timeout=TIMEOUT_MS)
        page.goto(address(base, {"lang": "en"}))
        expect(page.get_by_role("heading", name=re.compile("^Choose a program"))).to_be_visible()

        shoot_all("start")
        for tab in ["plans", "ai", "pr", "body", "me"]:
            shoot_all(tab, tab=tab)

        def open_setup(_lang):
            page.get_by_role("button", name=re.compile("^GZCLP")).first.click()

        shoot_all("setup", then=open_setup)

        # The first run, in English: a program with every max, then Today.
        page.set_viewport_size({"width": 390, "height": 844})
        page.goto(address(base, {"lang": "en"}))
        settle(page, 1500)
        open_setup("en")
        blank = page.get_by_role("button", name=re.compile("Not entered"))
        expect(blank.first).to_be_visible()
        for _ in range(8):
            if blank.count() == 0:
                break
            blank.first.click()
            for digit in "100":
                button(digit).click()
            button("Set").click()
            page.wait_for_timeout(300)
        button("Start the program").click()
        expect(page.get_by_role("heading", name=re.compile("^Today"))).to_be_visible()
        shoot_all("today")

        # A workout with one set done: the session screen.
        page.set_viewport_size({"width": 390, "height": 844})
        page.goto(address(base, {"lang": "en"}))
        settle(page, 1500)
        page.get_by_role("button", name=re.compile(r"^Start ")).first.click()
        expect(button("Done")).to_be_visible()
        button("Done").click()
        page.wait_for_timeout(600)

        def open_session(lang):
            page.get_by_role("button", name=re.compile("^" + re.escape(TEXT[lang]["continue"]))).first.click()

        shoot_all("session", then=open_session)
        context.close()


def review_sheets(out, taken, column=390, slice_height=1400):
    """sheets/<palette>-<screen>-<n>.png: the languages and widths of one screen side by
    side at one CSS pixel per pixel, cut into slices a reviewer can read as images.
    Needs Pillow; without it there are no sheets."""
    try:
        from PIL import Image
    except ImportError:
        return []
    folder = out / "sheets"
    folder.mkdir(exist_ok=True)
    groups = {}
    for palette, lang, width, screen, path in taken:
        groups.setdefault((palette, screen), []).append((lang, width, path))
    made = []
    for (palette, screen), shots in groups.items():
        images = []
        for _, width, path in shots:
            image = Image.open(path).convert("RGB")
            scale = width / image.width
            images.append(image.resize((width, round(image.height * scale)), Image.LANCZOS))
        tallest = max(image.height for image in images)
        wide = sum(column + 12 for _ in images)
        for n, top in enumerate(range(0, tallest, slice_height)):
            sheet = Image.new("RGB", (wide, min(slice_height, tallest - top)), (40, 40, 44))
            x = 0
            for image in images:
                if top < image.height:
                    sheet.paste(image.crop((0, top, image.width, min(top + slice_height, image.height))), (x, 0))
                x += column + 12
            target = folder / f"{palette}-{screen}-{n}.png"
            sheet.save(target)
            made.append(target)
    return made


def contact_sheet(out, taken, problems):
    """index.html: rows are screens, columns are language and width, one block per palette."""
    palettes = list(dict.fromkeys(p for p, *_ in taken))
    columns = list(dict.fromkeys((lang, width) for _, lang, width, _, _ in taken))
    screens = list(dict.fromkeys(s for *_, s, _ in taken))
    found = {(p, lang, width, s): path for p, lang, width, s, path in taken}
    parts = [
        "<!doctype html><meta charset=utf-8><title>Fittin design shots</title>",
        "<style>body{margin:24px;font:14px/1.4 system-ui,sans-serif;background:#16171a;color:#ddd}"
        "h2{margin:40px 0 8px}table{border-collapse:collapse}td,th{vertical-align:top;padding:6px}"
        "th{font-weight:500;color:#999;text-align:left}td.name{color:#999;white-space:nowrap}"
        "img{width:195px;display:block;border:1px solid #333}a{color:inherit}"
        ".bad{color:#f88}</style>",
        f"<h1>Fittin design shots</h1><p>{len(taken)} shots, {time.strftime('%Y-%m-%d %H:%M')}."
        " Click a shot for full size.</p>",
    ]
    if problems:
        parts.append("<p class=bad>Page errors:<br>" + "<br>".join(html.escape(p) for p in problems) + "</p>")
    for palette in palettes:
        parts.append(f"<h2 id={palette}>{palette}</h2><table><tr><th></th>")
        parts += [f"<th>{lang} · {width}</th>" for lang, width in columns]
        parts.append("</tr>")
        for screen in screens:
            parts.append(f"<tr><td class=name>{screen}</td>")
            for lang, width in columns:
                path = found.get((palette, lang, width, screen))
                if path:
                    rel = path.relative_to(out).as_posix()
                    parts.append(f'<td><a href="{rel}"><img loading=lazy src="{rel}" alt=""></a></td>')
                else:
                    parts.append("<td></td>")
            parts.append("</tr>")
        parts.append("</table>")
    (out / "index.html").write_text("\n".join(parts))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=str(pathlib.Path.home() / ".cache" / "fb-tmp" / "fittin-shots"))
    parser.add_argument("--screens", default="gallery,app", help="gallery, app, or both")
    parser.add_argument("--langs", default="en,zh")
    parser.add_argument("--sizes", default="390x844,320x640")
    parser.add_argument("--palettes", default="obsidianBrass,porcelainInk,midnightCobalt")
    parser.add_argument("--sections", default=",".join(GALLERY_SECTIONS))
    parser.add_argument("--app-screens", default=",".join(APP_SCREENS))
    parser.add_argument("--scale", type=float, default=2, help="device pixel ratio")
    parser.add_argument("--resume", action="store_true", help="keep the shots already taken")
    parser.add_argument(
        "--index-only", action="store_true", help="only remake index.html and the sheets"
    )
    args = parser.parse_args()

    out = pathlib.Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    if args.index_only:
        taken = [
            (shot.parent.parent.name, *shot.parent.name.split("-"), shot.stem, shot)
            for shot in sorted(out.glob("*/*-*/*.png"))
        ]
        taken = [(p, lang, int(width), screen, path) for p, lang, width, screen, path in taken]
        contact_sheet(out, taken, [])
        print(len(review_sheets(out, taken)), "review sheets")
        return
    langs = args.langs.split(",")
    sizes = [tuple(int(n) for n in size.split("x")) for size in args.sizes.split(",")]
    palettes = args.palettes.split(",")
    which = args.screens.split(",")

    server, base = serve()
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(headless=True)
        shooter = Shooter(browser, out, args.scale, resume=args.resume)
        if "gallery" in which:
            for palette in palettes:
                for lang in langs:
                    for size in sizes:
                        for section in args.sections.split(","):
                            shooter.gallery(base, palette, lang, size, section)
                            print("gallery", palette, lang, size[0], section, flush=True)
        if "app" in which:
            assert (SITE / "core" / "worker.js").exists(), "the app screens need the web core"
            shooter.app(base, langs, sizes, palettes, args.app_screens.split(","))
        browser.close()
    server.shutdown()
    contact_sheet(out, shooter.taken, shooter.problems)
    sheets = review_sheets(out, shooter.taken)
    if sheets:
        print(f"{len(sheets)} review sheets in {out / 'sheets'} (columns as in index.html)")
    print(f"{len(shooter.taken)} shots, {len(shooter.problems)} page errors: {out / 'index.html'}")
    for problem in shooter.problems:
        print("  ", problem)


if __name__ == "__main__":
    main()

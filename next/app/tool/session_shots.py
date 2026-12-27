"""Screenshots of the session and the summary, and a contact sheet per palette with the
matching 1.6 screenshot beside each state.

Build first:  FITTIN_DEMO=1 tool/build_web_core.sh && flutter build web --release
Run:          python3 tool/session_shots.py [--out DIR] [--langs en,zh] [--sizes 390x844,320x640]
                  [--palettes obsidianBrass,porcelainInk] [--states card,swipe,…] [--ref DIR]

It uses the made-up lifter of the demo (?demo=1: a workout open, a rest running). Nothing is
saved there, so every load starts from the same state. The libraries Chromium needs here are
named in shots.py.
"""

import argparse
import pathlib
import re
import sys
import traceback

from playwright.sync_api import sync_playwright

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from shots import address, settle  # noqa: E402
import web_test  # noqa: E402

TIMEOUT_MS = 60_000
STATES = [
    "card", "pad", "swipe", "offer", "rest", "rated", "over", "sheet", "rest-sheet", "done",
    "classic", "amrap", "warmup", "exercises", "picker", "swap", "dumbbell", "bodyweight",
    "machine", "convert", "finish", "summary", "summary-scrolled", "share",
]
# The 1.6 screenshot each state is compared with.
REFERENCE = {
    "card": "06-session-card",
    "swipe": "07-session-card-drag-up",
    "rest": "08-session-card-after-log",
    "pad": "13-session-weight-dialog",
    "exercises": "10-session-exercise-switcher",
    "picker": "11-session-replace-exercise-sheet",
    "finish": "14-session-conclude-dialog",
    "classic": "15-session-traditional",
}
TEXT = {
    "en": {
        "start": "^Start", "only": "Only this set", "heavier": "More weight",
        "back": "^(Back to the workout|Continue|Resume)", "log": "Log set", "undo": "Undo",
        "close": "Close", "weight": "Type the weight", "menu": "Menu", "classic": "Classic list",
        "card": "Cards", "finish": "Finish", "yes": "Finish workout", "exercises": "Exercise ",
        "add": "Add exercise", "rest": r"^Rest\s+\d", "enter": "Enter weight",
        "more": "More reps", "set": "Set", "shorter": "15 seconds less", "replace": "Replace",
        "reps": "Enter reps", "leave": "Back", "share": "Share", "convert": "Kilograms and pounds",
    },
    "zh": {
        "start": "^开始", "only": "只改这组", "heavier": "加重量",
        "back": "^(回到训练|继续)", "log": "记录这组", "undo": "撤销", "close": "关闭",
        "weight": "输入重量", "menu": "菜单", "classic": "经典列表", "card": "卡片",
        "finish": "结束", "yes": "结束训练", "exercises": "第 ", "add": "添加动作",
        "rest": r"^休息\s+\d", "enter": "输入重量", "more": "加一次", "set": "确定", "shorter": "少 15 秒",
        "replace": "替换", "reps": "输入次数", "leave": "返回", "share": "分享", "convert": "公斤与磅换算",
    },
}


class Run:
    def __init__(self, page, base, out):
        self.page, self.base, self.out = page, base, out
        self.lang = "en"
        self.taken, self.problems = [], []

    def button(self, name, exact=True):
        return self.page.get_by_role("button", name=name, exact=exact)

    def click(self, name, exact=True, last=False):
        found = self.button(name, exact)
        (found.last if last else found.first).click(timeout=30_000)
        self.page.wait_for_timeout(450)

    def say(self, key):
        return TEXT[self.lang][key]

    def open(self, palette, size, demo):
        """The demo's open workout (`1`), its rest running; or (`next`) the next day, just
        started, at the first work set of its barbell lift."""
        self.page.set_viewport_size({"width": size[0], "height": size[1]})
        self.page.goto(address(self.base, {"demo": demo, "lang": self.lang, "palette": palette}))
        settle(self.page, 1500)
        words = re.compile(self.say("back" if demo == 1 else "start"))
        way = self.page.get_by_role("button", name=words)
        way.first.click(timeout=45_000)  # the demo makes nine weeks first
        self.page.wait_for_timeout(1300)
        if demo == "next":
            for _ in range(3):  # past the warm-ups
                self.drag(size, -150, 0)
                self.page.mouse.up()
                self.page.wait_for_timeout(700)

    def drag(self, size, dx, dy):
        """Presses on the card and moves; the button stays down."""
        x, y = size[0] / 2, size[1] * 0.36
        self.page.mouse.move(x, y)
        self.page.mouse.down()
        for step in range(1, 13):
            self.page.mouse.move(x + dx * step / 12, y + dy * step / 12)
            self.page.wait_for_timeout(16)

    def add_exercise(self, name):
        self.click(self.say("menu"))
        self.click(self.say("add"))
        self.page.get_by_role("textbox").first.click()
        self.page.keyboard.type(name, delay=30)
        self.page.wait_for_timeout(900)
        self.click(re.compile("^" + re.escape(name), re.I))
        self.page.wait_for_timeout(900)

    def type_digits(self, digits, done="set"):
        for digit in digits:
            self.button(digit).last.click()
        self.click(self.say(done), last=True)

    def rate(self, stop):
        """Taps the ruler at a stop, from 1 for RPE 6 to 9 for RPE 10."""
        box = self.page.get_by_role("slider", name="RPE").first.bounding_box()
        self.page.mouse.click(box["x"] + 29 + stop * (box["width"] - 58) / 9, box["y"] + 28)
        self.page.wait_for_timeout(500)

    def shoot(self, palette, size, state):
        folder = self.out / palette / f"{self.lang}-{size[0]}"
        folder.mkdir(parents=True, exist_ok=True)
        path = folder / f"{state}.png"
        self.page.screenshot(path=str(path))
        self.taken.append((palette, self.lang, size[0], state, path))

    def all(self, palette, lang, size, states):
        page = self.page
        self.lang = lang
        shoot = lambda state: self.shoot(palette, size, state)  # noqa: E731
        want = lambda *names: any(name in states for name in names)  # noqa: E731
        if want("warmup"):
            self.page.set_viewport_size({"width": size[0], "height": size[1]})
            self.page.goto(address(self.base, {"demo": "next", "lang": lang, "palette": palette}))
            settle(page, 1500)
            page.get_by_role("button", name=re.compile(self.say("start"))).first.click(timeout=45_000)
            page.wait_for_timeout(1300)
            shoot("warmup")
        if want(
            "card", "pad", "swipe", "offer", "rest", "rated", "over", "sheet", "rest-sheet",
            "done", "classic", "amrap",
        ):
            self.open(palette, size, "next")
            page.mouse.move(2, 2)
            page.wait_for_timeout(500)
            if want("card"):
                shoot("card")
            if want("pad"):
                self.click(re.compile("^" + self.say("weight")))
                page.wait_for_timeout(400)
                shoot("pad")
                self.click(self.say("close"))
            for _ in range(2):
                self.click(self.say("heavier"))
            page.mouse.move(2, 2)
            if want("offer"):
                page.wait_for_timeout(400)
                shoot("offer")
            self.click(self.say("only"))
            if want("swipe"):
                self.drag(size, 0, -108)
                page.wait_for_timeout(250)
                shoot("swipe")
                page.mouse.up()
            else:
                self.click(self.say("log"))
            page.wait_for_timeout(1300)
            page.mouse.move(2, 2)
            if want("rest"):
                shoot("rest")
            if want("rated"):
                self.rate(5)
                shoot("rated")
            if want("sheet"):
                self.click(self.say("menu"))
                page.wait_for_timeout(500)
                shoot("sheet")
                self.click(self.say("close"))
            if want("done"):
                self.drag(size, 150, 0)
                page.mouse.up()
                page.wait_for_timeout(900)
                shoot("done")
                self.drag(size, -150, 0)
                page.mouse.up()
                page.wait_for_timeout(700)
            if want("classic"):
                self.click(self.say("menu"))
                self.click(self.say("classic"))
                self.click(self.say("close"))
                page.wait_for_timeout(600)
                shoot("classic")
                self.click(self.say("menu"))
                self.click(self.say("card"))
                self.click(self.say("close"))
            if want("over", "rest-sheet"):
                # Planned shorter than it is already.
                page.wait_for_timeout(16_000)
                self.click(re.compile(self.say("rest")))
                if want("rest-sheet"):
                    page.wait_for_timeout(500)
                    shoot("rest-sheet")
                for _ in range(11):  # from 3:00 to 0:15
                    self.button(self.say("shorter")).first.click()
                    page.wait_for_timeout(120)
                self.click(self.say("close"))
                page.wait_for_timeout(900)
                page.mouse.move(2, 2)
                if want("over"):
                    shoot("over")
            if want("amrap"):
                for _ in range(8):
                    if self.button(self.say("reps")).count():
                        break
                    self.drag(size, -150, 0)
                    page.mouse.up()
                    page.wait_for_timeout(700)
                shoot("amrap")
        if not want(
            "exercises", "picker", "swap", "finish", "dumbbell", "bodyweight", "machine",
            "summary", "summary-scrolled", "share", "convert",
        ):
            return
        self.open(palette, size, 1)
        page.wait_for_timeout(500)
        if want("exercises"):
            self.click(re.compile("^" + self.say("exercises") + r".*\d"))
            page.wait_for_timeout(400)
            shoot("exercises")
            self.click(self.say("close"))
        if want("finish"):
            self.click(self.say("finish"))
            page.wait_for_timeout(400)
            shoot("finish")
            self.click(self.say("close"))
        if want("convert"):
            self.click(self.say("menu"))
            self.click(self.say("convert"))
            page.wait_for_timeout(600)
            shoot("convert")
            self.click(self.say("close"), last=True)
        for state, tile in (("swap", "replace"), ("picker", "add")):
            if want(state):
                self.click(self.say("menu"))
                self.click(self.say(tile))
                page.wait_for_timeout(900)
                shoot(state)
                self.click(self.say("leave"))
        for state, name, weight in (
            ("dumbbell", "Dumbbell row", "22.5"),
            ("machine", "Leg press", "120"),
            ("bodyweight", "Pull-up", None),
        ):
            if want(state):
                self.add_exercise(name)
                if weight:
                    self.click(self.say("enter"))
                    self.type_digits(weight)
                for _ in range(8):
                    self.button(self.say("more")).first.click()
                page.mouse.move(2, 2)
                page.wait_for_timeout(3500)  # the toast leaves
                shoot(state)
        if want("summary", "summary-scrolled", "share"):
            self.click(self.say("finish"))
            self.click(self.say("yes"), last=True)
            page.wait_for_timeout(1300)
            shoot("summary")
            page.mouse.move(size[0] / 2, size[1] / 2)
            page.mouse.wheel(0, size[1] * 0.8)
            page.wait_for_timeout(900)
            shoot("summary-scrolled")
            if want("share"):
                page.mouse.wheel(0, -size[1] * 2)
                page.wait_for_timeout(600)
                self.click(self.say("share"))
                page.wait_for_timeout(900)
                shoot("share")


def sheets(out, taken, reference, columns):
    """<palette>-<n>.png: per state the 1.6 shot, then every language and size."""
    from PIL import Image, ImageDraw

    height, gap, label = 844, 16, 26
    made = []
    for palette in dict.fromkeys(p for p, *_ in taken):
        found = {(l, w, s): path for p, l, w, s, path in taken if p == palette}
        states = list(dict.fromkeys(s for p, *_, s, _ in taken if p == palette))
        for n, start in enumerate(range(0, len(states), 2)):
            rows = states[start:start + 2]
            wide = 390 + gap + sum(w + gap for _, w in columns)
            sheet = Image.new("RGB", (wide, len(rows) * (height + label + gap)), (74, 74, 80))
            draw = ImageDraw.Draw(sheet)
            for r, state in enumerate(rows):
                top = r * (height + label + gap)
                draw.text((6, top + 7), f"1.6   ({state})", fill=(235, 235, 235))
                shot = reference / f"{REFERENCE.get(state, '-')}.png"
                if shot.exists():
                    image = Image.open(shot).convert("RGB")
                    sheet.paste(image.resize((390, round(image.height * 390 / image.width))).crop((0, 0, 390, height)), (0, top + label))
                x = 390 + gap
                for lang, width in columns:
                    draw.text((x + 6, top + 7), f"{state} {lang} {width}", fill=(235, 235, 235))
                    path = found.get((lang, width, state))
                    if path:
                        image = Image.open(path).convert("RGB")
                        sheet.paste(image.resize((width, round(image.height * width / image.width)), Image.LANCZOS), (x, top + label))
                    x += width + gap
            target = out / f"sheet-{palette}-{n + 1}.png"
            sheet.save(target)
            made.append(target)
    return made


def main():
    parser = argparse.ArgumentParser()
    home = pathlib.Path.home()
    parser.add_argument("--out", default=str(home / ".cache" / "fb-tmp" / "session-shots"))
    parser.add_argument("--langs", default="en,zh")
    parser.add_argument("--sizes", default="390x844,320x640")
    parser.add_argument("--palettes", default="obsidianBrass,porcelainInk")
    parser.add_argument("--states", default=",".join(STATES))
    parser.add_argument("--ref", default=str(home / "fittin-ref-shots" / "en"))
    parser.add_argument("--site", help="another build than build/web")
    parser.add_argument("--base", help="the address of a build that is served already")
    parser.add_argument("--sheets-only", action="store_true", help="only remake the sheets")
    args = parser.parse_args()
    out = pathlib.Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    sizes = [tuple(int(n) for n in size.split("x")) for size in args.sizes.split(",")]
    langs, states = args.langs.split(","), args.states.split(",")
    columns = [(lang, width) for lang in langs for width, _ in sizes]
    if args.sheets_only:
        taken = [
            (palette, lang, width, state, path)
            for palette in args.palettes.split(",")
            for state in states
            for lang, width in columns
            if (path := out / palette / f"{lang}-{width}" / f"{state}.png").exists()
        ]
        print(*sheets(out, taken, pathlib.Path(args.ref), columns), sep="\n")
        return
    if args.site:
        web_test.SITE = pathlib.Path(args.site)
    server, base = (None, args.base) if args.base else web_test.serve()
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(headless=True)
        context = browser.new_context(
            viewport={"width": 390, "height": 844}, device_scale_factor=2, locale="en-US"
        )
        page = context.new_page()
        page.set_default_timeout(TIMEOUT_MS)
        run = Run(page, base, out)
        page.on("pageerror", lambda error: run.problems.append(str(error)))
        for palette in args.palettes.split(","):
            for lang in langs:
                for size in sizes:
                    try:
                        run.all(palette, lang, size, states)
                    except Exception:
                        page.screenshot(path=str(out / f"stuck-{palette}-{lang}-{size[0]}.png"))
                        traceback.print_exc()
                    print(palette, lang, size[0], flush=True)
        browser.close()
    if server:
        server.shutdown()
    for sheet in sheets(out, run.taken, pathlib.Path(args.ref), columns):
        print(sheet)
    if run.problems:
        print("page errors:", *run.problems, sep="\n")


if __name__ == "__main__":
    main()

"""Screenshots of the session and the summary, and a contact sheet per palette with the
matching 1.6 screenshot beside each state.

Build first:  tool/build_web_core.sh && flutter build web --release
Run:          python3 tool/session_shots.py [--out DIR] [--langs en,zh] [--sizes 390x844,320x640]
                  [--palettes obsidianBrass,porcelainInk] [--states card,swipe,…] [--ref DIR]

It goes through a real first run (made-up numbers): a program, its first day up to the
second work set, a dumbbell and a bodyweight exercise added. Every state is then reached
the way a lifter reaches it, in every language, palette and size, and taken back.
The libraries Chromium needs here are named in shots.py.
"""

import argparse
import pathlib
import re
import sys
import traceback

from playwright.sync_api import expect, sync_playwright

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from shots import address, settle  # noqa: E402
from web_test import serve  # noqa: E402

TIMEOUT_MS = 60_000
STATES = [
    "card", "swipe", "rest", "pad", "exercises", "dumbbell", "bodyweight",
    "finish", "classic", "summary", "summary-scrolled",
]
# The 1.6 screenshot each state is compared with.
REFERENCE = {
    "card": "06-session-card",
    "swipe": "07-session-card-drag-up",
    "rest": "08-session-card-after-log",
    "pad": "13-session-weight-dialog",
    "exercises": "10-session-exercise-switcher",
    "finish": "14-session-conclude-dialog",
    "classic": "15-session-traditional",
}
TEXT = {
    "en": {
        "continue": "Continue workout", "done": "Done", "undo": "Undo", "close": "Close",
        "weight": "Type the weight", "menu": "Menu", "classic": "Classic list", "card": "Cards",
        "finish": "Finish", "yes": "Finish workout", "exercises": "Exercise ", "go": "Go to ",
    },
    "zh": {
        "continue": "继续训练", "done": "完成", "undo": "撤销", "close": "关闭",
        "weight": "输入重量", "menu": "菜单", "classic": "经典列表", "card": "卡片",
        "finish": "结束", "yes": "结束训练", "exercises": "第 ", "go": "转到 ",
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
        (found.last if last else found.first).click()
        self.page.wait_for_timeout(450)

    def say(self, key):
        return TEXT[self.lang][key]

    def open(self, palette, lang, size):
        self.lang = lang
        self.page.set_viewport_size({"width": size[0], "height": size[1]})
        self.page.goto(address(self.base, {"lang": lang, "palette": palette}))
        settle(self.page, 1200)

    def add_exercise(self, name):
        self.click(re.compile("^" + self.say("exercises")), last=False)
        self.click("Add")
        self.page.get_by_role("textbox").first.click()
        self.page.keyboard.type(name, delay=30)
        self.page.wait_for_timeout(900)
        found = self.page.get_by_role("button", name=re.compile("^" + name + "$", re.I))
        if found.count():
            found.first.click()
        else:
            self.click(re.compile("^New exercise"))
        self.page.wait_for_timeout(700)

    def type_digits(self, digits):
        for digit in digits:
            self.button(digit).last.click()
        self.click("Set")

    def prepare(self, maximum):
        page = self.page
        self.open("obsidianBrass", "en", (390, 844))
        self.click("Browse plans")
        page.wait_for_timeout(500)
        page.get_by_role("button", name=re.compile("GZCLP")).first.click()
        page.wait_for_timeout(800)
        self.click("Start plan")
        for action in ["Next", "Next", "Next", "Review loads"]:
            page.wait_for_timeout(300)
            for digit in str(maximum):
                self.button(digit).last.click()
            self.click(action)
        page.wait_for_timeout(800)
        self.click("Start plan")
        page.wait_for_timeout(800)
        self.click(re.compile("^Start "))
        page.wait_for_timeout(800)
        for n in range(4):  # three warm-ups and the first work set
            if n == 3:
                self.click("RPE 8")
            self.click("Done")
            self.click("Skip rest")
        self.add_exercise("Dumbbell row")
        self.click("Enter weight")
        self.type_digits("22.5")
        for _ in range(8):
            self.click("More reps")
        self.add_exercise("Pull-up")
        for _ in range(8):
            self.click("More reps")

    def shoot(self, palette, size, state):
        folder = self.out / palette / f"{self.lang}-{size[0]}"
        folder.mkdir(parents=True, exist_ok=True)
        path = folder / f"{state}.png"
        self.page.screenshot(path=str(path))
        self.taken.append((palette, self.lang, size[0], state, path))

    def go(self, name):
        self.click(re.compile("^" + self.say("exercises") + r".*\d"))
        self.click(re.compile("^" + self.say("go") + name, re.I))
        self.page.wait_for_timeout(500)

    def all(self, palette, lang, size, states):
        page = self.page
        shoot = lambda state: self.shoot(palette, size, state)  # noqa: E731
        want = lambda *names: any(name in states for name in names)  # noqa: E731
        self.open(palette, lang, size)
        self.click(re.compile("^" + self.say("continue")))
        page.wait_for_timeout(900)
        if want("card"):
            shoot("card")
        if want("swipe"):
            x, y = size[0] / 2, size[1] * 0.42
            page.mouse.move(x, y)
            page.mouse.down()
            for step in range(1, 13):
                page.mouse.move(x, y - step * 9)
            page.wait_for_timeout(250)
            shoot("swipe")
            for step in range(11, -1, -1):
                page.mouse.move(x, y - step * 9)
            page.wait_for_timeout(300)
            page.mouse.up()
            page.wait_for_timeout(600)
        if want("rest"):
            self.click(self.say("done"))
            page.wait_for_timeout(1500)
            shoot("rest")
            self.click(self.say("undo"))
            page.wait_for_timeout(3600)  # the toast leaves
        if want("pad"):
            self.click(re.compile("^" + self.say("weight")))
            page.wait_for_timeout(400)
            shoot("pad")
            self.click(self.say("close"))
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
        if want("classic"):
            for mode in ["classic", "card"]:
                self.click(self.say("menu"))
                self.click(self.say(mode))
                self.click(self.say("close"))
                page.wait_for_timeout(500)
                if mode == "classic":
                    shoot("classic")
        if want("dumbbell"):
            self.go("Dumbbell")
            shoot("dumbbell")
        if want("bodyweight"):
            self.go("Pull")
            shoot("bodyweight")
        if want("summary", "summary-scrolled"):
            self.click(self.say("finish"))
            self.click(self.say("yes"), last=True)
            page.wait_for_timeout(1300)
            shoot("summary")
            page.mouse.move(size[0] / 2, size[1] / 2)
            page.mouse.wheel(0, size[1] * 0.8)
            page.wait_for_timeout(900)
            shoot("summary-scrolled")
            page.mouse.wheel(0, -4000)
            page.wait_for_timeout(500)
            self.click(self.say("undo"))
            page.wait_for_timeout(900)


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
    parser.add_argument("--max", default="120", help="every max of the made-up lifter, in kg")
    args = parser.parse_args()
    out = pathlib.Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    sizes = [tuple(int(n) for n in size.split("x")) for size in args.sizes.split(",")]
    langs, states = args.langs.split(","), args.states.split(",")
    server, base = serve()
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(headless=True)
        context = browser.new_context(
            viewport={"width": 390, "height": 844}, device_scale_factor=2, locale="en-US"
        )
        page = context.new_page()
        page.set_default_timeout(TIMEOUT_MS)
        run = Run(page, base, out)
        page.on("pageerror", lambda error: run.problems.append(str(error)))
        try:
            run.prepare(args.max)
            for palette in args.palettes.split(","):
                for lang in langs:
                    for size in sizes:
                        run.all(palette, lang, size, states)
                        print(palette, lang, size[0], flush=True)
        except Exception:
            page.screenshot(path=str(out / "stuck.png"))
            traceback.print_exc()
        browser.close()
    server.shutdown()
    for sheet in sheets(out, run.taken, pathlib.Path(args.ref), [(l, w) for l in langs for w, _ in sizes]):
        print(sheet)
    if run.problems:
        print("page errors:", *run.problems, sep="\n")


if __name__ == "__main__":
    main()

"""Runs the built web app in a browser: the screens, the bridge, the core in its worker and
the database in the browser's private file system.

Build first:  tool/build_web_core.sh && flutter build web --release [--base-href /some/path/]
Run:          python3 tool/web_test.py [chromium|firefox|webkit] [--url URL] [--shots DIR]
              (prints a JSON report)

The build is served under the path of its <base href>, so a build for a sub-path is tested
where it will live. With --url the test uses that site instead (for a published build).
"""

import argparse
import functools
import http.server
import json
import pathlib
import re
import tempfile
import threading
import time

from playwright.sync_api import expect, sync_playwright

SITE = pathlib.Path(__file__).resolve().parent.parent / "build" / "web"
TIMEOUT_MS = 60_000
PHONE = {"width": 390, "height": 844}


def base_href(site):
    found = re.search(r'<base href="([^"]*)"', (site / "index.html").read_text())
    return found.group(1) if found else "/"


class Handler(http.server.SimpleHTTPRequestHandler):
    """Serves the build under `prefix`, like the site it is made for."""

    prefix = "/"
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".js": "text/javascript",
        ".mjs": "text/javascript",
    }

    def translate_path(self, path):
        if not path.startswith(self.prefix):
            return str(SITE / "__missing__")
        return super().translate_path("/" + path[len(self.prefix):])

    def log_message(self, *args):
        pass


def serve():
    prefix = base_href(SITE)
    handler = type("Prefixed", (Handler,), {"prefix": prefix})
    server = http.server.ThreadingHTTPServer(
        ("127.0.0.1", 0), functools.partial(handler, directory=str(SITE))
    )
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, f"http://127.0.0.1:{server.server_port}{prefix}"


class Problems(list):
    """Errors of the pages, each with the step of the test it came in."""

    step = "start"

    def add(self, page, text):
        self.append(f"{self.step} ({page}): {text}")


def open_app(context, url, problems, name):
    page = context.new_page()
    page.on("pageerror", lambda error: problems.add(name, f"page error: {error}"))

    def console(message):
        if message.type == "error":
            where = message.location
            at = f" at {where['url']}:{where['lineNumber']}" if where and where.get("url") else ""
            problems.add(name, f"console error: {message.text}{at}")

    page.on("console", console)
    started = time.monotonic()
    page.goto(url)
    return page, started


def button(page, name):
    return page.get_by_role("button", name=name, exact=True)


def heading(page, start):
    """The top of a screen: its small line, title and subtitle are one heading, which the
    browsers call a heading or a banner."""
    name = re.compile(r"(^|\s)" + re.escape(start))
    return page.get_by_role("heading", name=name).or_(page.get_by_role("banner", name=name)).first


def rest_button(page):
    return page.get_by_role("button", name=re.compile(r"^Rest\s+\d+:\d\d")).first


def rest_seconds(page):
    """The time since the last set, as the card shows it."""
    name = rest_button(page).evaluate("e => e.getAttribute('aria-label') ?? e.textContent")
    minutes, seconds = re.search(r"(\d+):(\d\d)", name).groups()
    return 60 * int(minutes) + int(seconds)


def current_set(page):
    """The set the card in front is for, as a screen reader says it: "Warm-up 1 of 3"."""
    card = page.get_by_label(re.compile(r"\. Swipe up to log it")).first
    expect(card).to_be_visible()
    return card.get_attribute("aria-label").split(". Swipe up")[0]


def expect_set(page, name):
    card = re.compile("^" + re.escape(name) + r"\. Swipe up to log it")
    expect(page.get_by_label(card).first).to_be_visible()


def shot(page, shots, name):
    if shots:
        page.wait_for_timeout(600)
        page.screenshot(path=str(pathlib.Path(shots) / f"{name}.png"))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("browser", nargs="?", default="chromium")
    parser.add_argument("--url", help="test this site instead of the local build")
    parser.add_argument("--shots", help="save a screenshot of each step here")
    args = parser.parse_args()
    if args.shots:
        pathlib.Path(args.shots).mkdir(parents=True, exist_ok=True)

    server = None
    if args.url:
        url = args.url
    else:
        assert (SITE / "core" / "worker.js").exists(), "build the core and the app first"
        server, url = serve()
    report, problems = {"browser": args.browser, "url": url}, Problems()

    with sync_playwright() as playwright, tempfile.TemporaryDirectory() as profile:
        expect.set_options(timeout=TIMEOUT_MS)
        launch = functools.partial(
            getattr(playwright, args.browser).launch_persistent_context,
            profile,
            headless=True,
            viewport=PHONE,
            locale="en-US",
        )

        # First visit: an empty browser profile, so no program runs yet.
        problems.step = "first start"
        context = launch()
        report["version"] = context.browser.version if context.browser else "unknown"
        page, started = open_app(context, url, problems, "first tab")
        expect(button(page, "Browse plans")).to_be_visible()
        report["first start, seconds"] = round(time.monotonic() - started, 2)
        button(page, "Browse plans").click()
        plan = page.get_by_role("button", name=re.compile("GZCLP")).first
        expect(plan).to_be_visible()
        shot(page, args.shots, "1-plans")

        # A plan from its page, with every max typed on the one sheet, then the review.
        problems.step = "plan and maxes"
        plan.click()
        button(page, "Start plan").click()
        maxes = 0
        for action in ["Next", "Next", "Next", "Review loads"]:
            expect(button(page, action)).to_be_visible()
            for digit in "100":
                button(page, digit).click()
            maxes += 1
            if action == "Review loads":
                shot(page, args.shots, "2-maxes")
            button(page, action).click()
        report["maxes entered"] = maxes
        expect(heading(page, "Your first weights")).to_be_visible()
        expect(page.get_by_text(re.compile(r"of your 5RM")).first).to_be_visible()
        button(page, "Start plan").click()

        # Today, then the first day.
        problems.step = "today"
        expect(heading(page, "Good ")).to_be_visible()
        expect(page.get_by_text(re.compile(r"\d kg")).first).to_be_visible()
        shot(page, args.shots, "3-today")
        button(page, "Start workout").click()

        # The first set is recorded as aimed; the next card comes and the rest is counted.
        problems.step = "first set"
        first = current_set(page)
        shot(page, args.shots, "4-session")
        button(page, "Log set").click()
        logged = time.monotonic()
        expect(rest_button(page)).to_be_visible()
        expect(page.get_by_label(re.compile("^" + re.escape(first) + r"\. "))).to_have_count(0)
        second = current_set(page)
        assert first != second, first
        report["sets"] = [first, second]
        shot(page, args.shots, "5-done")

        # A second tab cannot have the database, and says so instead of showing nothing.
        problems.step = "second tab"
        other, _ = open_app(context, url, problems, "second tab")
        expect(other.get_by_text("Fittin is open in another tab", exact=True)).to_be_visible()
        report["second tab"] = "says it is open in another tab"
        shot(other, args.shots, "6-second-tab")
        problems.step = "second tab closed"
        other.close()

        # Reloading the page keeps the set: the workout goes on at the second set.
        problems.step = "reload"
        page.reload()
        button(page, re.compile(r"^Resume")).click()
        expect_set(page, second)
        # The rest is counted from when the set was logged, not from the reload.
        away = int(time.monotonic() - logged)
        report["rest after a reload"] = [away, rest_seconds(page)]
        assert abs(rest_seconds(page) - int(time.monotonic() - logged)) <= 3, report
        problems.step = "browser closed"
        context.close()

        # So does closing the browser.
        problems.step = "browser restart"
        context = launch()
        page, started = open_app(context, url, problems, "first tab")
        button(page, re.compile(r"^Resume")).click()
        expect_set(page, second)
        report["start after browser restart, seconds"] = round(time.monotonic() - started, 2)
        problems.step = "browser closed again"
        context.close()

    if server:
        server.shutdown()
        core = SITE / "core" / "fittin_web_bg.wasm"
        report["core size, MB"] = round(core.stat().st_size / 1e6, 2)
    # The second tab's worker reports why it could not start; that is expected.
    problems = [p for p in problems if "another tab" not in p and "storage" not in p.lower()]
    report["page errors"] = problems
    print(json.dumps(report, indent=2, ensure_ascii=False))
    assert not problems, problems


if __name__ == "__main__":
    main()

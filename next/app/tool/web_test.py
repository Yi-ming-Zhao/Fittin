"""Runs the built web app in a browser: the screens, the bridge, the core in its worker and
the database in the browser's private file system.

Build first:  tool/build_web_core.sh && flutter build web --release
Run:          python3 tool/web_test.py [chromium|firefox|webkit]     (prints a JSON report)
"""

import functools
import http.server
import json
import pathlib
import re
import sys
import tempfile
import threading
import time

from playwright.sync_api import expect, sync_playwright

SITE = pathlib.Path(__file__).resolve().parent.parent / "build" / "web"
TIMEOUT_MS = 60_000


class Handler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def open_app(context, url, problems):
    page = context.new_page()
    page.on("pageerror", lambda error: problems.append(f"page error: {error}"))
    started = time.monotonic()
    page.goto(url)
    return page, started


def main(browser="chromium"):
    assert (SITE / "core" / "worker.js").exists(), "build the core and the app first"
    handler = functools.partial(Handler, directory=str(SITE))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/"
    report, problems = {"browser": browser}, []

    with sync_playwright() as playwright, tempfile.TemporaryDirectory() as profile:
        expect.set_options(timeout=TIMEOUT_MS)

        # First visit: an empty browser profile.
        context = getattr(playwright, browser).launch_persistent_context(profile, headless=True)
        report["version"] = context.browser.version if context.browser else "unknown"
        page, started = open_app(context, url, problems)
        expect(page.get_by_text(re.compile(r"^Core \d+\.\d+\.\d+, database schema 2$"))).to_be_visible()
        report["first start, seconds"] = round(time.monotonic() - started, 2)
        expect(page.get_by_text("5 plans in the database")).to_be_visible()
        expect(page.get_by_text("Load 102.5 kg")).to_be_visible()
        expect(page.get_by_text("Each side: 1 × 25 kg + 1 × 15 kg + 1 × 1.25 kg")).to_be_visible()

        # A choice goes through the bridge into the database, and the answer comes back.
        page.get_by_text("lb", exact=True).click()
        expect(page.get_by_text("Load 100 lb")).to_be_visible()
        expect(page.get_by_text("Each side: 1 × 25 lb + 1 × 2.5 lb")).to_be_visible()

        # A second tab cannot have the database, and says so instead of showing nothing.
        second, _ = open_app(context, url, problems)
        expect(second.get_by_text(re.compile(r"^The core is not available: storage"))).to_be_visible()
        report["second tab"] = second.get_by_text(re.compile(r"^The core is not available")).inner_text()
        second.close()
        # The first tab still has it and still answers.
        page.get_by_text("kg", exact=True).click()
        expect(page.get_by_text("Load 102.5 kg")).to_be_visible()
        page.get_by_text("lb", exact=True).click()
        expect(page.get_by_text("Load 100 lb")).to_be_visible()

        # Reloading the page keeps the choice.
        page.reload()
        expect(page.get_by_text("Load 100 lb")).to_be_visible()
        context.close()

        # So does closing the browser.
        context = getattr(playwright, browser).launch_persistent_context(profile, headless=True)
        page, started = open_app(context, url, problems)
        expect(page.get_by_text("Load 100 lb")).to_be_visible()
        report["start after browser restart, seconds"] = round(time.monotonic() - started, 2)
        expect(page.get_by_text("5 plans in the database")).to_be_visible()
        context.close()

    server.shutdown()
    core = SITE / "core" / "fittin_web_bg.wasm"
    report["core size, MB"] = round(core.stat().st_size / 1e6, 2)
    report["page errors"] = problems
    print(json.dumps(report, indent=2, ensure_ascii=False))
    assert not problems, problems


if __name__ == "__main__":
    main(*sys.argv[1:2])

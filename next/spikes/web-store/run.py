"""Drives the web storage test in Chromium. Build first (see README.md)."""

import functools
import http.server
import json
import pathlib
import tempfile
import threading

from playwright.sync_api import sync_playwright

WEB = pathlib.Path(__file__).parent / "web"


class Handler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def open_page(context, url):
    page = context.new_page()
    page.on("pageerror", lambda error: print("page error:", error))
    page.goto(url)
    page.wait_for_function("window.ready")
    page.evaluate("start()")
    return page


def call(page, name, *args):
    return page.evaluate("([name, args]) => call(name, ...args)", [name, list(args)])


def boot(page):
    times = {step: round(call(page, step)["ms"], 1) for step in ("load", "install", "open")}
    return times


def cut_everywhere(context, url, page):
    """Returns how many cuts were survived. Raises on a lost or half-written step."""
    result = {"whole operations": 0, "half writes": 0, "kept old step": 0, "kept new step": 0}
    for half in (False, True):
        survive = 0
        while True:
            before = call(page, "lastStep")["value"]
            outcome = call(page, "commitAndDie", survive, half)["value"]
            page.evaluate("kill()")
            page.close()
            page = open_page(context, url)
            boot(page)
            after = call(page, "lastStep")["value"]  # raises when the step is torn
            where = f"cut after {survive} operations, half={half}"
            assert after in (before, before + 1), f"{where}: step {before} became {after}"
            assert after == before + 1 or not outcome["saved"], f"{where}: a saved step was lost"
            call(page, "close")
            assert call(page, "integrity")["value"] == "ok", where
            call(page, "open")
            if not outcome["cut"]:
                break  # the whole commit fitted before the cut
            result["half writes" if half else "whole operations"] += 1
            result["kept new step" if after > before else "kept old step"] += 1
            survive += 1
    page.close()
    return result


def main():
    server = http.server.ThreadingHTTPServer(
        ("127.0.0.1", 0), functools.partial(Handler, directory=str(WEB)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/"
    report = {}
    with sync_playwright() as p, tempfile.TemporaryDirectory() as profile:
        # A profile on disk, so closing the browser is a real restart.
        launch = lambda: p.chromium.launch_persistent_context(profile, headless=True)
        context = launch()
        page = open_page(context, url)
        report["first start ms"] = boot(page)
        assert call(page, "savePlans")["value"] == 5
        assert call(page, "plansIntact")["value"] is True
        report["one saved action ms"] = call(page, "commitTimes", 300)["value"]

        # A second tab must get a clear error and must not disturb the first one.
        second = open_page(context, url)
        call(second, "load")
        try:
            call(second, "install")
            report["second tab"] = "opened (unexpected)"
        except Exception as error:
            report["second tab"] = str(error).split("\n")[0][:160]
        assert report["second tab"] != "opened (unexpected)"
        second.close()
        assert call(page, "plansIntact")["value"] is True

        # Cut the disk off at every operation of a commit, then kill the worker and reopen.
        # worker.terminate() alone is no test: Chromium lets the running task finish first.
        report["disk cut off"] = cut_everywhere(context, url, page)
        page = open_page(context, url)
        boot(page)

        saved = call(page, "lastStep")["value"]
        context.close()
        context = launch()
        page = open_page(context, url)
        report["start after browser restart ms"] = boot(page)
        assert call(page, "lastStep")["value"] == saved
        assert call(page, "plansIntact")["value"] is True
        call(page, "close")
        assert call(page, "integrity")["value"] == "ok"

        report["write 200k sets ms"] = round(call(page, "fillHistory", 200_000)["ms"])
        chart = call(page, "chartPoints")
        report["chart query over 200k sets ms"] = round(chart["ms"], 1)
        report["chart points"] = chart["value"]
        context.close()
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()

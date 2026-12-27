#!/usr/bin/env python3
"""A stand-in for a language model, for trying and photographing the AI tab.

    python3 tool/fake_model.py [PORT]
    python3 tool/fake_model.py --answer FILE    the answer to the request in FILE, at once

Then connect the assistant to http://127.0.0.1:PORT/v1 with any model name and any key.
It speaks the OpenAI-compatible protocol (`/chat/completions`, streamed, with tools), knows
a few questions in English and Chinese, reads the log through the app's tools like a real
model, and puts the numbers it was given into its answers. Nothing leaves this machine.
"""

import json
import re
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# How long it takes for each piece of an answer.
PACE = 0.03


def messages_since_question(body):
    messages = body["messages"]
    at = max(i for i, message in enumerate(messages) if message["role"] == "user")
    return messages[at]["content"], messages[at + 1 :]


def results(messages):
    """What the app answered to each tool, by the name of the tool."""
    names, found = {}, {}
    for message in messages:
        for call in message.get("tool_calls") or []:
            names[call["id"]] = call["function"]["name"]
        if message["role"] == "tool":
            try:
                found[names[message["tool_call_id"]]] = json.loads(message["content"])
            except (KeyError, ValueError):
                pass
    return found


def lift(question):
    for words, name in [
        (r"squat|深蹲", "squat"),
        (r"bench|卧推", "bench press"),
        (r"deadlift|硬拉", "deadlift"),
        (r"press|推举", "overhead press"),
    ]:
        if re.search(words, question, re.I):
            return name
    return "squat"


def answer(body):
    """(text, [(tool, arguments)]) for the last question."""
    question, since = messages_since_question(body)
    zh = re.search(r"[\u4e00-\u9fff]", question) is not None
    had = results(since)
    if not body.get("tools"):
        return ("你好。" if zh else "Hello."), []
    if [tool["function"]["name"] for tool in body["tools"]] == ["ping"]:
        return "", [("ping", {})]
    if re.search(r"deload|减量", question, re.I):
        return deload(zh, had)
    if re.search(r"palette|colou?rs|配色|颜色", question, re.I):
        return palette(zh, had)
    if re.search(r"muscle|肌", question, re.I):
        return muscles(zh, had)
    if re.search(r"weigh|体重", question, re.I):
        return weigh_in(zh, had, question, body)
    if re.search(r"time|leave out|时间|跳过", question, re.I):
        return skip(zh, had)
    if re.search(r"light|heavy|lower|reset|轻|重一点|降", question, re.I):
        return lighter(zh, had, lift(question))
    return trend(zh, had, lift(question))


def trend(zh, had, name):
    if "get_progress" not in had:
        args = {"exercise": name, "weeks": 9}
        return "", [("get_progress", args), ("get_history", {"exercise": name, "limit": 6})]
    if "show_chart" not in had:
        return "", [("show_chart", {"exercise": name, "weeks": 9})]
    progress = had["get_progress"]
    weeks = progress["by_week"]
    span = progress["weeks_asked_for"]
    first, last = weeks[0]["best_estimated_1rm"], weeks[-1]["best_estimated_1rm"]
    bests = progress["heaviest_ever_for_reps"]
    best = max(bests, key=lambda one: (one["reps"] >= 3, float(one["weight"].split()[0])))
    workouts = sum(week["workouts"] for week in weeks)
    exercise = progress["exercise"]
    if zh:
        return (
            f"还在进步。{exercise}的估算 1RM 在 {span} 周里从 {first} 到了 **{last}**。\n\n"
            f"- 你最好的一组是 **{best['weight']} × {best['reps']}**，{best['on']} 完成。\n"
            f"- 这段时间你练了 **{workouts} 次**，没有中断。\n\n"
            "下次按计划加重就好，不需要改动。"
        ), []
    return (
        f"Yes. Your estimated 1RM went from {first} to **{last}** in {span} weeks.\n\n"
        f"- Your best set was **{best['weight']} × {best['reps']}** on {best['on']}.\n"
        f"- You trained it **{workouts} times** in that time.\n\n"
        "Go on with the plan as it is. I would not change anything here."
    ), []


MUSCLES = {
    "chest": "胸部", "anterior_deltoids": "三角肌前束", "lateral_deltoids": "三角肌中束",
    "rear_deltoids": "三角肌后束", "triceps": "肱三头肌", "biceps": "肱二头肌",
    "lats": "背阔肌", "upper_back": "上背部", "lower_back": "下背部", "glutes": "臀部",
    "quadriceps": "股四头肌", "hamstrings": "腘绳肌", "core": "核心", "forearms": "前臂",
}


def muscles(zh, had):
    if "get_volume" not in had:
        return "", [("get_volume", {"weeks": 4})]
    told = had["get_volume"]["muscles"]
    name = lambda key: MUSCLES.get(key, key) if zh else key.replace("_", " ").capitalize()
    each = [one for one in told["each"] if one["muscle"] in MUSCLES]
    rows = [(one["muscle"], one["hard_sets_a_week"]) for one in each]
    rows = rows[:3] + rows[-2:] if len(rows) > 5 else rows
    rows += [(muscle, 0) for muscle in told["without_a_set"][:2]]
    least = [name(muscle) for muscle, _ in rows[-2:]]
    head = "| 肌群 | 每周组数 |" if zh else "| Muscle | Hard sets a week |"
    table = "\n".join([head, "|---|---|"] + [f"| {name(muscle)} | {sets:g} |" for muscle, sets in rows])
    if zh:
        return (
            f"练得最少的是**{'**和**'.join(least)}**。最近四周平均：\n\n{table}\n\n"
            "可以在上肢日最后加两组。要我改到计划里吗？"
        ), []
    return (
        f"**{'** and **'.join(least)}** get the least. The average of the last four weeks:\n\n"
        f"{table}\n\nTwo sets at the end of an upper-body day would do. Shall I put them into your plan?"
    ), []


def weigh_in(zh, had, question, body):
    if "propose_measurement" in had:
        return decided(zh, had["propose_measurement"], "记好了。" if zh else "It is written down.")
    if "get_body" not in had:
        return "", [("get_body", {"days": 30})]
    # The day is in what the app told the model. Without a time it is noon, which must be over.
    now = re.search(r"Now: (\S+) \S+ (\d\d:\d\d)", body["messages"][0]["content"])
    when = {"date": now[1]} | ({"time": now[2]} if now[2] < "12:01" else {})
    weight = float(re.search(r"\d+(\.\d+)?", question)[0])
    why = "你刚告诉我的数值。" if zh else "The number you just told me."
    return "", [("propose_measurement", when | {"weight": weight, "why": why})]


def decided(zh, result, done):
    if result.get("status") == "confirmed":
        return done, []
    return ("好的，计划保持不变。" if zh else "All right, your plan stays as it is."), []


def skip(zh, had):
    if "get_training" not in had:
        return "", [("get_training", {})]
    days = had["get_training"]["days"]
    left = [day for day in days if not day["done"]]
    if "propose_skip_day" in had:
        done = (
            "这一天已跳过，重量不变。下次训练接着按计划进行。"
            if zh
            else "That day is left out. Your weights stay the same, and the next workout is ready."
        )
        return decided(zh, had["propose_skip_day"], done)
    last = left[-1]
    lifts = "、" if zh else " and "
    names = lifts.join(one["exercise"] for one in last["exercises"][:2])
    if zh:
        text = f"这周还剩 {len(left)} 次训练。最适合跳过的是**{last['name']}**：其他训练日也会练到相近的动作。"
        why = f"这样能省下约 {last.get('about_minutes', 60)} 分钟，{names}下周照常进行。"
    else:
        text = (
            f"You have {len(left)} workouts left this week. The one to leave out is "
            f"**{last['name']}**: the other days train the same muscles."
        )
        why = f"It saves about {last.get('about_minutes', 60)} minutes. {names} come back next week."
    return text, [("propose_skip_day", {"day": last["day"], "why": why})]


def lighter(zh, had, name):
    if "get_training" not in had:
        args = {"exercise": name, "limit": 4}
        return "", [("get_training", {}), ("get_history", args)]
    if "propose_working_weight" in had:
        done = (
            "好了。下次训练就用新的重量，之后照常加重。"
            if zh
            else "Done. Your next workout uses the new weight, and it goes up from there as before."
        )
        return decided(zh, had["propose_working_weight"], done)
    if "get_history" not in had:
        return "", [("get_history", {"exercise": name, "limit": 4})]
    word = name.split()[0]
    chinese = {"squat": "深蹲", "bench": "卧推", "deadlift": "硬拉", "overhead": "推举"}[word]
    tracks = [
        track
        for track in had["get_training"]["working_weights"]
        if re.search(f"{word}|{chinese}", track["exercise"], re.I)
    ]
    track = max(tracks, key=lambda track: float(track["weight"].split()[0]))
    now, unit = track["weight"].split()
    step = 2.5 if unit == "kg" else 5
    new = round(float(now) * 0.95 / step) * step
    workouts = len(had["get_history"]["workouts"])
    if zh:
        text = f"我看了你最近 {workouts} 次的{track['exercise']}。先退一小步，再重新加上去，比硬撑更快。"
        why = "降低约 5%，能把每组做完整，三到四周后就会超过现在的重量。"
    else:
        text = (
            f"I looked at your last {workouts} workouts with {track['exercise']}. "
            "One step back and a clean climb is faster than grinding at the same weight."
        )
        why = "About 5% less, so that you finish every rep. In three to four weeks you are past today's weight."
    return text, [("propose_working_weight", {"track": track["track"], "weight": new, "why": why})]


def deload(zh, had):
    if "get_training" not in had:
        return "", [("get_training", {})]
    if "propose_program_change" in had:
        done = (
            "已保存。你可以在“计划”里开始这个新计划。"
            if zh
            else "Saved. You find it under Plans, and can start it when you like."
        )
        return decided(zh, had["propose_program_change"], done)
    now = had["get_training"]
    week = now["of_weeks"]
    edit = {"do": "add_week", "after": week, "copy_of": week, "week_kind": "deload"}
    edit |= {"name": "减量周" if zh else "Deload", "load_percent": 85, "most_sets": 2}
    if zh:
        text = f"可以。我在第 {week} 周之后加一周：动作不变，重量减到 85%，每个动作最多两组。"
        why = "每个周期结束后减量一周，再开始下一轮时更有力气。"
        name = f"{now['program']} · 含减量周"
    else:
        text = (
            f"Good idea. I put one after week {week}: the same exercises with 85% of the weight, "
            "and no more than two sets each."
        )
        why = "One easy week at the end of each round, so that you start the next one fresh."
        name = f"{now['program']} + deload"
    args = {"program": now["program_id"], "name": name, "edits": [edit], "why": why}
    return text, [("propose_program_change", args)]


def palette(zh, had):
    if "propose_palette" in had:
        return decided(zh, had["propose_palette"], "已换上。" if zh else "It is on now.")
    colors = {
        "background": "#140C0E", "surface": "#211417", "foreground": "#F6ECE6",
        "muted_foreground": "#B39C97", "accent": "#E2584B", "accent_ink": "#1A0B0C",
        "strength": "#E2584B", "cardio": "#8E97E8", "success": "#7DBB6E",
        "warning": "#E3B04B", "danger": "#F07A6A",
    }
    args = {
        "name": "深红" if zh else "Red Clay", "dark": True, "colors": colors,
        "why": "深色背景配暖红色，在暗处也看得清。" if zh
        else "Dark ground with a warm red, easy to read in a dim gym.",
    }
    return "", [("propose_palette", args)]


def events(body, pace=PACE):
    """The answer as server-sent events, with a pause before each."""
    text, calls = answer(body)

    def event(delta, end=None):
        choice = {"index": 0, "delta": delta, "finish_reason": end}
        return "data: " + json.dumps({"id": "fake", "choices": [choice]}, ensure_ascii=False) + "\n\n"

    yield 10 * pace, event({"role": "assistant", "content": ""})
    for piece in re.findall(r"[\u3000-\u9fff\uff00-\uffef]{1,2}|\S+\s*|\s+", text):
        yield pace, event({"content": piece})
    for index, (tool, arguments) in enumerate(calls):
        function = {"name": tool, "arguments": json.dumps(arguments, ensure_ascii=False)}
        call = {"index": index, "id": f"call_{time.time_ns()}_{index}", "type": "function", "function": function}
        yield 5 * pace, event({"tool_calls": [call]})
    yield pace, event({}, "tool_calls" if calls else "stop")
    yield 0, "data: [DONE]\n\n"


class Handler(BaseHTTPRequestHandler):
    def _head(self, status, kind="application/json"):
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "authorization, content-type")
        self.send_header("Connection", "close")
        self.end_headers()

    def do_OPTIONS(self):
        self._head(204)

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if not self.path.endswith("/chat/completions"):
            self._head(404)
            self.wfile.write(b'{"error":{"message":"There is nothing at this address."}}')
            return
        if not (self.headers.get("Authorization") or "").startswith("Bearer "):
            self._head(401)
            self.wfile.write(b'{"error":{"message":"No key."}}')
            return
        self._head(200, "text/event-stream")
        for pause, text in events(json.loads(body)):
            time.sleep(pause)
            self.wfile.write(text.encode())
            self.wfile.flush()

    def log_message(self, *_):
        pass


if __name__ == "__main__":
    if sys.argv[1:2] == ["--answer"]:
        with open(sys.argv[2], encoding="utf-8") as request:
            sys.stdout.reconfigure(encoding="utf-8")
            sys.stdout.write("".join(text for _, text in events(json.load(request))))
        sys.exit()
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8123
    print(f"http://127.0.0.1:{port}/v1")
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()

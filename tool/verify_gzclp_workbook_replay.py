"""Replay logged four-day sessions; compare the engine only to Excel formula outputs.

Run from anywhere with openpyxl and Flutter on PATH. The workbook is read-only.
No athlete-specific loads or fixtures are written into the app or the repository.
"""
import json
import os
from pathlib import Path
import re
import subprocess

from openpyxl import load_workbook


ROOT = Path(__file__).resolve().parents[1]
BOOK = ROOT / "2.0_GZCLP 4-Day 12-Week.xlsx"


def read_transitions():
    template = json.loads((ROOT / "assets/plans/gzclp_4day_12week.json").read_text())
    days = template["phases"][0]["workouts"]
    values = load_workbook(BOOK, read_only=True, data_only=True)
    formulas = load_workbook(BOOK, read_only=True)
    previous = {}
    transitions = []
    try:
        for week in range(1, 13):
            sheet = f"4D Week {week}"
            results = list(values[sheet].values)
            expressions = list(formulas[sheet].values)
            current = {}
            for day, workout in enumerate(days):
                start = day * 10 + 2
                filled = [i for i in range(start, start + 5) if results[i][0]]
                for i, exercise in zip(filled, workout["exercises"], strict=True):
                    row = results[i]
                    key = exercise["id"]
                    if row[0] != exercise["name"]:
                        raise ValueError(f"{sheet}!A{i + 1} differs from {key}")
                    current[key] = row
                    if key not in previous:
                        continue
                    old = previous[key]
                    scheme = re.fullmatch(r"(\d+)x(\d+)\+?", str(old[2]))
                    if not scheme:
                        continue
                    reps = [
                        v if isinstance(v, (int, float)) else None
                        for v in old[6 : 6 + int(scheme[1])]
                    ]
                    if not any(v is not None for v in reps):
                        continue
                    transitions.append({
                        "week": week - 1, "ex": key,
                        "stage": old[2], "weight": old[1], "reps": reps,
                        "next": row[2], "load": row[1],
                        "calcLoad": str(expressions[i][1]).startswith("="),
                        "calcStage": str(expressions[i][2]).startswith("="),
                    })
            previous = current
    finally:
        formulas.close()
        values.close()
    return transitions


if __name__ == "__main__":
    rows = read_transitions()
    env = dict(os.environ, FITTIN_WORKBOOK_ROWS=json.dumps(rows))
    subprocess.run(
        ["flutter", "test", "--no-pub", "--reporter", "expanded",
         "tool/gzclp_workbook_replay_test.dart"],
        cwd=ROOT, env=env, check=True,
    )

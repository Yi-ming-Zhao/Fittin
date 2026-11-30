"""Read the saved four-day workbook, not the separate three-day sheets."""
from pathlib import Path
import json
import sys
from openpyxl import load_workbook


def main():
    path = Path(__file__).with_name("2.0_GZCLP 4-Day 12-Week.xlsx")
    workbook = load_workbook(path, read_only=True, data_only=True)
    try:
        verify = "--verify" in sys.argv[1:]
        template_path = path.parent / "assets/plans/gzclp_4day_12week.json"
        days = json.loads(template_path.read_text())["phases"][0]["workouts"]
        checked = 0
        for week in range(1, 13) if verify else (1, 2):
            sheet = workbook[f"4D Week {week}"]
            slots = [[] for _ in days]
            for number, row in enumerate(sheet.values, 1):
                day, offset = divmod(number - 3, 10)
                if 0 <= day < 4 and offset < 5 and row[0]:
                    slots[day].append((row[0], row[2]))
                    if not verify:
                        print(f"{sheet.title}!A{number}: D{day + 1} {row[0]} | {row[2]} | saved load: {row[1]}")
            if verify:
                for day, entries in zip(days, slots, strict=True):
                    for exercise, (name, scheme) in zip(day["exercises"], entries, strict=True):
                        if name != exercise["name"]:
                            raise ValueError(f"{sheet.title}: {name} != {exercise['name']}")
                        if week == 1:
                            work = [s for s in exercise["stages"][0]["sets"] if s["kind"] == "working"]
                            actual = f"{len(work)}x{work[0]['targetReps']}" + ("+" if work[-1]["isAmrap"] else "")
                            if actual != scheme:
                                raise ValueError(f"{sheet.title}, {name}: {actual} != {scheme}")
                        checked += 1
        if verify:
            print(f"Matched {checked} exercise slots across all twelve four-day sheets, including first-week working prescriptions.")
    finally:
        workbook.close()


if __name__ == "__main__":
    main()

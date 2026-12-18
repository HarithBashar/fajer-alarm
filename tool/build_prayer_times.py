"""Builds assets/data/prayer_times_<city>.json from tool/timetables/<city>.txt.

Usage: python3 tool/build_prayer_times.py duhok

The text file has one "## <month>" header per month, then one line per day:
fajr sunrise dhuhr asr maghrib isha, on the 12 hour clock as the printed
timetables show it. Times repeat every year, so the output is keyed by MM-dd
only, and 02-29 repeats 02-28. The script refuses a table with a wrong number
of days, times out of order, or a jump of more than 3 minutes between days,
which catches most typing mistakes.
"""
import json
import sys
from pathlib import Path

KEYS = ["fajr", "sunrise", "dhuhr", "asr", "maghrib", "isha"]
DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


def minutes(key, text):
    hour, minute = (int(p) for p in text.split(":"))
    if key in ("asr", "maghrib", "isha"):
        hour += 12  # always afternoon or evening
    return hour * 60 + minute  # fajr and sunrise are morning; dhuhr is 11:xx or 12:xx


city = sys.argv[1]
months = {}
month = None
for line in Path(f"tool/timetables/{city}.txt").read_text().splitlines():
    if line.startswith("## "):
        month = int(line[3:])
        months[month] = []
    elif line.strip() and not line.startswith("#"):
        months[month].append([minutes(k, v) for k, v in zip(KEYS, line.split())])

errors = []
days = []
for month in range(1, 13):
    rows = months.get(month, [])
    if len(rows) != DAYS[month - 1]:
        errors.append(f"month {month}: {len(rows)} days, expected {DAYS[month - 1]}")
    for day, row in enumerate(rows, start=1):
        key = f"{month:02d}-{day:02d}"
        if row != sorted(row) or len(set(row)) != 6:
            errors.append(f"{key}: times out of order")
        days.append((key, row))
for (a, x), (b, y) in zip(days, days[1:]):
    for name, first, second in zip(KEYS, x, y):
        if abs(second - first) > 3:
            errors.append(f"{a} -> {b}: {name} jumps {first} -> {second}")
if errors:
    sys.exit("\n".join(errors))

times = {key: {k: f"{v // 60:02d}:{v % 60:02d}" for k, v in zip(KEYS, row)} for key, row in days}
times["02-29"] = dict(times["02-28"])
out = Path(f"assets/data/prayer_times_{city}.json")
out.write_text(json.dumps({
    "timezone": "Asia/Baghdad",
    "time_format": "HH:mm (24h, local time)",
    "date_format": "MM-dd (same every year; 02-29 repeats 02-28)",
    "times": dict(sorted(times.items())),
}, ensure_ascii=False, indent=2) + "\n")
print(f"{out}: {len(times)} days")

#!/usr/bin/env python3
"""Итог прогона: список ошибок, время ответа и код выхода для CI."""
import collections
import csv
import math
import sys

path, mode = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8", newline="") as f:
    rows = list(csv.DictReader(f))
if not rows:
    sys.exit("Нет результатов: см. jmeter.log")

def p95(values):
    return sorted(values)[math.ceil(len(values) * 0.95) - 1]

failed = [r for r in rows if r["success"] != "true"]
times = [int(r["elapsed"]) for r in rows]
start = min(int(r["timeStamp"]) for r in rows)
end = max(int(r["timeStamp"]) + int(r["elapsed"]) for r in rows)
rate = 100 * len(failed) / len(rows)
print(f"Запросов: {len(rows)}, ошибок: {len(failed)} ({rate:.2f}%), "
      f"среднее: {sum(times) / len(times):.0f} мс, p95: {p95(times)} мс, "
      f"{len(rows) / max((end - start) / 1000, 0.001):.1f} запр/с")

if mode == "load":
    groups = collections.defaultdict(list)
    for r in rows:
        groups[r["label"]].append(int(r["elapsed"]))
    for label, values in groups.items():
        print(f"  {label}: {len(values)} запр., p95 {p95(values)} мс")

errors = collections.Counter((r["label"], r["responseCode"], r["failureMessage"]) for r in failed)
for (label, code, message), count in errors.most_common(30):
    print(f"  ОШИБКА x{count} [{code}] {label}: {message[:200]}")

if mode == "load":
    ok = rate <= 1 and p95(times) <= 2000
    print("Критерий (ошибок до 1%, p95 до 2000 мс):", "выполнен" if ok else "НЕ выполнен")
else:
    ok = not failed
sys.exit(0 if ok else 1)

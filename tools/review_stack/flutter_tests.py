#!/usr/bin/env python3
"""Read `flutter test --machine` output on stdin; print failing test names and "PASSED <n>".

Lines may be JSON objects or JSON lists; anything that is not JSON is skipped.
Hidden tests and "loading <file>" entries are ignored when passing, but a file
that fails to load is reported as a failure.
"""
import json, sys

names, results = {}, {}

def feed(e):
    if not isinstance(e, dict):
        return
    if e.get("type") == "testStart":
        names[e["test"]["id"]] = e["test"]["name"]
    elif e.get("type") == "testDone" and not e.get("hidden"):
        results[e["testID"]] = e["result"]

for line in sys.stdin:
    line = line.strip()
    if not line.startswith(("{", "[")):
        continue
    try:
        data = json.loads(line)
    except ValueError:
        continue
    for e in data if isinstance(data, list) else [data]:
        feed(e)

passed = 0
failed = set()
for i, r in results.items():
    name = names.get(i, str(i))
    if r == "success":
        if not name.startswith("loading "):
            passed += 1
    else:
        failed.add(name)
for name in sorted(failed):
    print(name)
print(f"PASSED {passed}")

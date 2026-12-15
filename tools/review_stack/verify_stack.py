#!/usr/bin/env python3
"""Verify each level of a PR stack against a baseline, quietly.

usage: verify_stack.py [--base main] [--config .review-stack.json] [--jobs 4] BRANCH...

Config (JSON) in the repo root:
  {"setup": "flutter pub get",
   "checks": {"analyze": "dart run tool/analyze_issues.sh",
              "test": "python3 path/to/flutter_tests.py"}}
Each check command runs inside a worktree and prints, to stdout:
  one line per problem (an analyzer issue or a failing test, line numbers removed)
  and optionally a line "PASSED <n>".
A problem counts as new when it is not in the baseline run on --base.
Full logs go to .review-stack/logs/; stdout gets only the summary table.
"""
import argparse, json, os, subprocess, sys, tempfile, shutil
from concurrent.futures import ThreadPoolExecutor

def run(cmd, cwd, log):
    with open(log, "w") as f:
        p = subprocess.run(cmd, shell=True, cwd=cwd, stdout=f, stderr=subprocess.STDOUT)
    return p.returncode

def check(ref, cfg, root, logdir):
    wt = tempfile.mkdtemp(prefix="rs_", dir=os.path.join(root, ".review-stack"))
    subprocess.run(["git", "-C", root, "worktree", "add", "-q", "--detach", wt, ref], check=True)
    name = ref.replace("/", "_")
    out = {"ref": ref, "problems": {}, "passed": None}
    try:
        if cfg.get("setup"):
            run(cfg["setup"], wt, f"{logdir}/{name}.setup.log")
        for kind, cmd in cfg["checks"].items():
            log = f"{logdir}/{name}.{kind}.log"
            run(cmd.replace("$REVIEW_STACK_DIR", os.path.dirname(os.path.abspath(__file__))), wt, log)
            probs = set()
            for line in open(log, errors="ignore"):
                line = line.strip()
                if line.startswith("PASSED "):
                    out["passed"] = (out["passed"] or 0) + int(line.split()[1])
                elif line:
                    probs.add(f"{kind}: {line}")
            out["problems"][kind] = probs
    finally:
        subprocess.run(["git", "-C", root, "worktree", "remove", "--force", wt])
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("branches", nargs="+")
    ap.add_argument("--base", default="main")
    ap.add_argument("--config", default=".review-stack.json")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    root = subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip()
    cfg = json.load(open(os.path.join(root, a.config)))
    logdir = os.path.join(root, ".review-stack", "logs")
    os.makedirs(logdir, exist_ok=True)
    with ThreadPoolExecutor(a.jobs) as ex:
        results = list(ex.map(lambda r: check(r, cfg, root, logdir), [a.base] + a.branches))
    base = results[0]
    base_all = set().union(*base["problems"].values())
    print(f"baseline {a.base}: passed {base['passed']}, problems {len(base_all)}")
    print("| Level | New issues | New failures | Passed |")
    print("| --- | --- | --- | --- |")
    for r in results[1:]:
        new = {k: v - base_all for k, v in r["problems"].items()}
        print(f"| {r['ref']} | {len(new.get('analyze', ()))} | {len(new.get('test', ()))} | {r['passed']} |")
        for k, v in new.items():
            for p in sorted(v)[:5]:
                print(f"  new {p[:160]}")
    bad = any(v - base_all for r in results[1:] for v in r["problems"].values())
    sys.exit(1 if bad else 0)

main()

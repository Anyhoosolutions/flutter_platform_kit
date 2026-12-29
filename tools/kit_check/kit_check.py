#!/usr/bin/env python3
"""Checks that every feature kit package meets the kit standard in docs/feature-kit-anatomy.md.

Usage: python3 tools/kit_check/kit_check.py [--config tools/kit_check/kits.json] [--root .] [--no-waivers]

Reads kits.json (the kit list, their members and waivers) and checks each member package. A waiver is
"<package>": {"<rule>": "<reason>"}; a rule ending in `*` (for example "readme-section:*") covers every rule with that prefix. Exit code 1 if a member
breaks a rule without a waiver, or if a waiver is no longer needed (so fixed debt cannot stay hidden).
Standard library only.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path

import kit_paths

# Section titles every README must have, by kind of member. Matched as the start of a `##` or `###` heading.
README_SECTIONS = {
    "all": ["What is in it", "Using it"],
    "flutter": ["What the app must supply"],
    "functions": ["What the app must supply"],
    "models": ["Collections"],
}

RULES = ("entry-file", "readme", "readme-section", "tests", "fakes", "seam", "rules-fragment")


@dataclass(frozen=True)
class Finding:
    package: str
    rule: str  # for readme-section the rule is "readme-section:<title>"
    message: str


def read_lib(pkg_dir: Path) -> dict[Path, str]:
    return {f: f.read_text(errors="replace") for f in sorted((pkg_dir / "lib").rglob("*.dart"))}


def check_member(pkg: str, kind: str, pkg_dir: Path, kit_rules: list[str], root: Path) -> list[Finding]:
    out: list[Finding] = []
    lib = read_lib(pkg_dir)

    entry = pkg_dir / "lib" / f"{pkg}.dart"
    if not entry.is_file() or "export " not in entry.read_text(errors="replace"):
        out.append(Finding(pkg, "entry-file", f"lib/{pkg}.dart must exist and export the public API"))

    readme = pkg_dir / "README.md"
    if not readme.is_file():
        out.append(Finding(pkg, "readme", "README.md is missing"))
    else:
        headings = [m.group(2).strip().lower() for m in re.finditer(r"^(#{2,3})\s+(.+?)\s*$", readme.read_text(), re.M)]
        for title in README_SECTIONS["all"] + README_SECTIONS.get(kind, []):
            if not any(h.startswith(title.lower()) for h in headings):
                out.append(Finding(pkg, f"readme-section:{title}", f'README.md needs a "## {title}" section'))

    if not list((pkg_dir / "test").rglob("*_test.dart")):
        out.append(Finding(pkg, "tests", "no *_test.dart files in test/"))

    if kind == "flutter":
        for path, text in lib.items():
            for m in re.finditer(r"^abstract (?:interface )?class (\w*Repository)\b", text, re.M):
                name = m.group(1)
                fake = re.compile(rf"^class (?:Fake|InMemory)\w*\s+(?:implements|extends)\s+{name}\b", re.M)
                if not any(fake.search(t) for t in lib.values()):
                    out.append(Finding(pkg, "fakes", f"{name} has no Fake*/InMemory* implementation in lib/"))
        if not any(re.search(r"\b(?:extends|implements|with)\s+AnyhooFeature\b", t) for t in lib.values()):
            out.append(Finding(pkg, "seam", "no class extends AnyhooFeature (the Flutter registration seam)"))

    if kind == "functions":
        handler = re.compile(r"^Future<Response> Function\(Request\)\s+\w+Handler\s*\(", re.M)
        if not any(handler.search(t) for t in lib.values()):
            out.append(Finding(pkg, "seam", "no exported Future<Response> Function(Request) <name>Handler(...)"))

    if kind == "models":
        for fragment in kit_rules:
            candidates = [
                root / "packages" / "anyhoo_firestore_rules" / "fragments" / f"{fragment}.rules",
                pkg_dir / "rules" / "fragments" / f"{fragment}.rules",
            ]
            if not any(c.is_file() for c in candidates):
                out.append(Finding(pkg, "rules-fragment", f'rules fragment "{fragment}" not found'))
    return out


def matching_waiver(rule: str, waivers: dict[str, str]) -> str | None:
    """The waiver key covering [rule]: an exact match, or a key ending in `*` that is a prefix of it."""
    if rule in waivers:
        return rule
    for key in waivers:
        if key.endswith("*") and rule.startswith(key[:-1]):
            return key
    return None


def run(config: dict, root: Path, use_waivers: bool = True) -> tuple[list[Finding], list[Finding], list[str]]:
    """Returns (unwaived findings, waived findings, stale waiver messages)."""
    unwaived: list[Finding] = []
    waived: list[Finding] = []
    stale: list[str] = []
    for kit_name, kit in config["kits"].items():
        members = kit["members"]
        # The rules fragment is checked once per kit, on its models member, or on the first member if it has none.
        rules_owner = "models" if "models" in members else next(iter(members))
        for kind, pkg in members.items():
            pkg_dir = root / kit_paths.layout({"kits": {kit_name: kit}})[pkg]
            if not pkg_dir.is_dir():
                unwaived.append(Finding(pkg, "entry-file", f"package directory {pkg_dir.relative_to(root)} does not exist"))
                continue
            findings = check_member(pkg, kind, pkg_dir, kit.get("rules", []) if kind == rules_owner else [], root)
            waivers = dict(kit.get("waivers", {}).get(pkg, {})) if use_waivers else {}
            used: set[str] = set()
            for f in findings:
                key = matching_waiver(f.rule, waivers)
                if key is not None:
                    waived.append(f)
                    used.add(key)
                else:
                    unwaived.append(f)
            for rule in waivers:
                if rule not in used:
                    stale.append(f"{pkg}: waiver for {rule!r} is no longer needed, remove it from kits.json")
    return unwaived, waived, stale


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", default=".")
    parser.add_argument("--config", default=None)
    parser.add_argument("--no-waivers", action="store_true", help="ignore waivers and list every gap")
    args = parser.parse_args(argv)

    root = Path(args.root)
    config = json.loads(Path(args.config or root / "tools/kit_check/kits.json").read_text())
    unwaived, waived, stale = run(config, root, use_waivers=not args.no_waivers)

    for f in unwaived:
        print(f"FAIL  {f.package}: {f.message}  [{f.rule}]")
    for s in stale:
        print(f"FAIL  {s}")
    if waived:
        print(f"\n{len(waived)} waived gap(s) (see kits.json):")
        for f in waived:
            print(f"  waived  {f.package}: {f.message}  [{f.rule}]")
    total = len(config["kits"])
    ok = not unwaived and not stale
    print(f"\n{total} kits checked: {'OK' if ok else 'FAILED'}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Where each kit package lives, and rewriting paths when packages move.

The layout comes from kits.json: a kit's members live in packages/kits/<kit>/<member>. Every other package stays in
packages/<name>.

  python3 tools/kit_check/kit_paths.py map                    # print package name -> directory
  python3 tools/kit_check/kit_paths.py rewrite-repo           # after moving the directories, fix paths in this repo
  python3 tools/kit_check/kit_paths.py rewrite-consumer FILE  # fix `path: packages/<name>` git dependencies in an app

rewrite-consumer is for apps that depend on this repo through git (`url: ...flutter_platform_kit.git`, `path:
packages/anyhoo_x`). Run it in the same commit that bumps `ref` to a commit with the new layout. Standard library only.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

SKIP_DIRS = {"build", ".dart_tool", "node_modules", ".git", ".gradle", "Pods"}


def layout(config: dict) -> dict[str, str]:
    """Package name -> its directory (relative to the repo root) for every kit package."""
    return {
        pkg: f"packages/kits/{kit}/{member}"
        for kit, spec in config["kits"].items()
        for member, pkg in spec["members"].items()
    }


def load_layout(root: Path) -> dict[str, str]:
    return layout(json.loads((root / "tools/kit_check/kits.json").read_text()))


def pubspecs(root: Path):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        if "pubspec.yaml" in filenames:
            yield Path(dirpath) / "pubspec.yaml"


_PATH_LINE = re.compile(r"^(\s*path:\s*)(\S+?)(\s*)$")


def _is_path_dependency(lines: list[str], i: int) -> bool:
    """A `path:` line is a path dependency, not the `path:` of a git dependency, unless a url/ref sits next to it."""
    for j in (i - 1, i + 1):
        if 0 <= j < len(lines) and re.match(r"^\s*(url|ref):", lines[j]):
            return False
    return True


def rewrite_repo_text(
    text: str, old_dir: str, new_dir: str, old_to_new: dict[str, str], is_package=lambda rel: False
) -> str:
    """Rewrites the path dependencies, workspace entries and homepage of one pubspec that moves old_dir -> new_dir.

    A path that already points at an existing package from new_dir (`is_package(<repo-relative dir>)`) is kept, so
    running the rewrite twice is safe."""
    out: list[str] = []
    lines = text.split("\n")
    for i, line in enumerate(lines):
        m = _PATH_LINE.match(line)
        if (
            m
            and _is_path_dependency(lines, i)
            and not m.group(2).startswith(("/", "http"))
            and not is_package(os.path.normpath(os.path.join(new_dir, m.group(2))))
        ):
            target_old = os.path.normpath(os.path.join(old_dir, m.group(2)))
            target_new = old_to_new.get(target_old, target_old)
            rel = os.path.relpath(target_new, new_dir)
            line = f"{m.group(1)}{rel}{m.group(3)}"
        else:
            ws = re.match(r"^(\s*-\s+)(packages/\S+?)(\s*)$", line)
            if ws and ws.group(2) in old_to_new:
                line = f"{ws.group(1)}{old_to_new[ws.group(2)]}{ws.group(3)}"
            elif "/tree/main/" in line:
                for old, new in old_to_new.items():
                    line = line.replace(f"/tree/main/{old}", f"/tree/main/{new}")
        out.append(line)
    return "\n".join(out)


def rewrite_repo(root: Path, packages: dict[str, str]) -> list[Path]:
    """Call after the directories have moved. `packages` is name -> new dir for the packages that moved."""
    old_to_new = {f"packages/{name}": new for name, new in packages.items()}
    new_to_old = {new: old for old, new in old_to_new.items()}
    changed: list[Path] = []
    for pubspec in pubspecs(root):
        new_dir = pubspec.parent.relative_to(root).as_posix()
        new_dir = "" if new_dir == "." else new_dir
        old_dir = new_to_old.get(new_dir, new_dir)
        text = pubspec.read_text()
        rewritten = rewrite_repo_text(
            text, old_dir, new_dir, old_to_new, is_package=lambda rel: (root / rel / "pubspec.yaml").is_file()
        )
        if rewritten != text:
            pubspec.write_text(rewritten)
            changed.append(pubspec)
    return changed


_GIT_DEP = re.compile(r"(url:\s*\S*flutter_platform_kit(?:\.git)?\s*\n\s*path:\s*)packages/(\w+)", re.I)


def rewrite_consumer_text(text: str, packages: dict[str, str]) -> tuple[str, list[str]]:
    """Returns the new text and the names of kit_platform packages whose `path:` was rewritten."""
    done: list[str] = []

    def repl(m: re.Match) -> str:
        name = m.group(2)
        if name in packages:
            done.append(name)
            return m.group(1) + packages[name]
        return m.group(0)

    return _GIT_DEP.sub(repl, text), done


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["map", "rewrite-repo", "rewrite-consumer"])
    parser.add_argument("files", nargs="*", help="pubspec.yaml files (rewrite-consumer)")
    parser.add_argument("--root", default=".")
    args = parser.parse_args(argv)
    root = Path(args.root)
    packages = load_layout(root)

    if args.command == "map":
        for name, path in sorted(packages.items()):
            print(f"{name} {path}")
    elif args.command == "rewrite-repo":
        for f in rewrite_repo(root, packages):
            print(f"rewrote {f.relative_to(root)}")
    else:
        if not args.files:
            parser.error("rewrite-consumer needs at least one pubspec.yaml")
        for name in args.files:
            path = Path(name)
            text = path.read_text()
            new, done = rewrite_consumer_text(text, packages)
            if new != text:
                path.write_text(new)
            print(f"{path}: {len(done)} path(s) rewritten" + (f" ({', '.join(sorted(done))})" if done else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())

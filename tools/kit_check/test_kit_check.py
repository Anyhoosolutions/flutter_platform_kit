import tempfile
import textwrap
import unittest
from pathlib import Path

import kit_check

GOOD_README = "# x\n\n## What is in it\n\n## Using it\n\n## What the app must supply\n\n## Collections\n"


# The tests' kit is called "k" (see config()); its members live where the layout puts them.
KIND = {"p_models": "models", "p_functions": "functions", "p": "flutter", "nope": "flutter"}


def pkg_dir(root: Path, name: str) -> Path:
    return root / "packages" / "kits" / "k" / KIND[name]


def write(path: Path, text: str = "") -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(textwrap.dedent(text))


def make_pkg(root: Path, name: str, *, readme: str | None = GOOD_README, test: bool = True, lib: str = "") -> None:
    pkg = pkg_dir(root, name)
    write(pkg / "lib" / f"{name}.dart", "export 'src/a.dart';\n")
    write(pkg / "lib" / "src" / "a.dart", lib)
    if readme is not None:
        write(pkg / "README.md", readme)
    if test:
        write(pkg / "test" / "a_test.dart", "void main() {}\n")


FEATURE = "class F extends AnyhooFeature {}\n"
HANDLER = "Future<Response> Function(Request) fooHandler() => (r) async => Response.ok('');\n"


def config(members: dict, **kit) -> dict:
    return {"kits": {"k": {"members": members, **kit}}}


class KitCheckTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def rules(self, cfg, **kw):
        unwaived, waived, stale = kit_check.run(cfg, self.root, **kw)
        return sorted(f.rule for f in unwaived), sorted(f.rule for f in waived), stale

    def test_compliant_kit_passes(self):
        make_pkg(self.root, "p_models")
        make_pkg(self.root, "p_functions", lib=HANDLER)
        make_pkg(self.root, "p", lib=FEATURE)
        cfg = config({"models": "p_models", "functions": "p_functions", "flutter": "p"})
        self.assertEqual(self.rules(cfg), ([], [], []))

    def test_missing_readme_and_tests(self):
        make_pkg(self.root, "p", readme=None, test=False, lib=FEATURE)
        self.assertEqual(self.rules(config({"flutter": "p"}))[0], ["readme", "tests"])

    def test_missing_readme_section(self):
        make_pkg(self.root, "p", readme="# x\n\n## Using it\n", lib=FEATURE)
        unwaived = self.rules(config({"flutter": "p"}))[0]
        self.assertEqual(unwaived, ["readme-section:What is in it", "readme-section:What the app must supply"])

    def test_repository_needs_a_fake(self):
        make_pkg(self.root, "p", lib=FEATURE + "abstract class FooRepository {}\n")
        self.assertEqual(self.rules(config({"flutter": "p"}))[0], ["fakes"])
        make_pkg(self.root, "p", lib=FEATURE + "abstract class FooRepository {}\nclass InMemoryFoo implements FooRepository {}\n")
        self.assertEqual(self.rules(config({"flutter": "p"}))[0], [])

    def test_flutter_member_needs_a_feature_and_functions_a_handler(self):
        make_pkg(self.root, "p")
        make_pkg(self.root, "p_functions")
        unwaived = self.rules(config({"flutter": "p", "functions": "p_functions"}))[0]
        self.assertEqual(unwaived, ["seam", "seam"])

    def test_rules_fragment_must_exist(self):
        make_pkg(self.root, "p_models")
        cfg = config({"models": "p_models"}, rules=["auth"])
        self.assertEqual(self.rules(cfg)[0], ["rules-fragment"])
        write(self.root / "packages" / "anyhoo_firestore_rules" / "fragments" / "auth.rules")
        self.assertEqual(self.rules(cfg)[0], [])
        write(pkg_dir(self.root, "p_models") / "rules" / "fragments" / "other.rules")
        self.assertEqual(self.rules(config({"models": "p_models"}, rules=["other"]))[0], [])

    def test_waivers_hide_gaps_and_wildcards_match_prefixes(self):
        make_pkg(self.root, "p", readme="# x\n", lib="")
        cfg = config({"flutter": "p"}, waivers={"p": {"readme-section:*": "old", "seam": "later"}})
        unwaived, waived, stale = self.rules(cfg)
        self.assertEqual((unwaived, stale), ([], []))
        self.assertEqual(len(waived), 4)

    def test_stale_waiver_fails(self):
        make_pkg(self.root, "p", lib=FEATURE)
        cfg = config({"flutter": "p"}, waivers={"p": {"seam": "no longer true"}})
        self.assertEqual(self.rules(cfg)[2], ["p: waiver for 'seam' is no longer needed, remove it from kits.json"])

    def test_no_waivers_option_lists_every_gap(self):
        make_pkg(self.root, "p")
        cfg = config({"flutter": "p"}, waivers={"p": {"seam": "later"}})
        self.assertEqual(self.rules(cfg, use_waivers=False)[0], ["seam"])

    def test_missing_package_directory_fails(self):
        self.assertEqual(self.rules(config({"flutter": "nope"}))[0], ["entry-file"])


if __name__ == "__main__":
    unittest.main()

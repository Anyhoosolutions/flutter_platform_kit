import tempfile
import unittest
from pathlib import Path

import kit_paths

CONFIG = {
    "kits": {
        "collab": {"members": {"models": "anyhoo_collab_models", "flutter": "anyhoo_collab_flutter"}},
        "solo": {"members": {"flutter": "anyhoo_solo"}},
    }
}
LAYOUT = kit_paths.layout(CONFIG)


class LayoutTest(unittest.TestCase):
    def test_kit_members_live_in_packages_kits(self):
        self.assertEqual(
            LAYOUT,
            {
                "anyhoo_collab_models": "packages/kits/collab/models",
                "anyhoo_collab_flutter": "packages/kits/collab/flutter",
                "anyhoo_solo": "packages/kits/solo/flutter",
            },
        )


class RewriteRepoTextTest(unittest.TestCase):
    OLD_TO_NEW = {f"packages/{n}": p for n, p in LAYOUT.items()}

    def rewrite(self, text, old_dir, new_dir):
        return kit_paths.rewrite_repo_text(text, old_dir, new_dir, self.OLD_TO_NEW)

    def test_a_moved_package_pointing_at_a_package_that_stays(self):
        text = "dependencies:\n  anyhoo_core:\n    path: ../anyhoo_core\n"
        out = self.rewrite(text, "packages/anyhoo_collab_flutter", "packages/kits/collab/flutter")
        self.assertIn("path: ../../../anyhoo_core", out)

    def test_a_moved_package_pointing_at_a_sibling_that_also_moved(self):
        text = "  anyhoo_collab_models:\n    path: ../anyhoo_collab_models\n"
        out = self.rewrite(text, "packages/anyhoo_collab_flutter", "packages/kits/collab/flutter")
        self.assertIn("path: ../models", out)

    def test_a_package_that_stays_pointing_at_a_moved_package(self):
        text = "  anyhoo_solo:\n    path: ../anyhoo_solo\n"
        out = self.rewrite(text, "packages/anyhoo_app", "packages/anyhoo_app")
        self.assertIn("path: ../kits/solo/flutter", out)

    def test_an_app_outside_packages(self):
        text = "  anyhoo_solo:\n    path: ../packages/anyhoo_solo\n"
        out = self.rewrite(text, "widgetbook", "widgetbook")
        self.assertIn("path: ../packages/kits/solo/flutter", out)

    def test_a_git_dependency_path_is_left_alone(self):
        text = "  x:\n    git:\n      url: https://example.com/other.git\n      path: packages/anyhoo_solo\n      ref: abc\n"
        self.assertEqual(self.rewrite(text, "widgetbook", "widgetbook"), text)

    def test_workspace_entries_and_homepage(self):
        text = "workspace:\n  - packages/anyhoo_solo\n  - packages/anyhoo_core\nhomepage: https://x/tree/main/packages/anyhoo_solo\n"
        out = self.rewrite(text, "", "")
        self.assertIn("  - packages/kits/solo/flutter\n  - packages/anyhoo_core", out)
        self.assertIn("tree/main/packages/kits/solo/flutter", out)

    def test_unrelated_text_is_unchanged(self):
        text = "name: x\nversion: 1.0.0\n"
        self.assertEqual(self.rewrite(text, "packages/x", "packages/x"), text)


class RewriteRepoTreeTest(unittest.TestCase):
    def test_rewrites_every_pubspec_after_the_directories_moved(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            def write(rel, text):
                p = root / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(text)

            write("pubspec.yaml", "workspace:\n  - packages/anyhoo_collab_models\n  - packages/anyhoo_core\n")
            write("packages/anyhoo_core/pubspec.yaml", "name: anyhoo_core\n")
            # the directories are already at their new locations, still holding old relative paths
            write("packages/kits/collab/models/pubspec.yaml", "dependencies:\n  anyhoo_core:\n    path: ../anyhoo_core\n")
            write("packages/kits/collab/flutter/pubspec.yaml", "dependencies:\n  m:\n    path: ../anyhoo_collab_models\n")
            changed = kit_paths.rewrite_repo(root, LAYOUT)
            self.assertEqual(len(changed), 3)
            self.assertIn("path: ../../../anyhoo_core", (root / "packages/kits/collab/models/pubspec.yaml").read_text())
            self.assertIn("path: ../models", (root / "packages/kits/collab/flutter/pubspec.yaml").read_text())
            self.assertIn("  - packages/kits/collab/models", (root / "pubspec.yaml").read_text())
            # a second run changes nothing
            self.assertEqual(kit_paths.rewrite_repo(root, LAYOUT), [])


class RewriteConsumerTest(unittest.TestCase):
    TEXT = (
        "  anyhoo_solo:\n    git:\n      url: https://github.com/Anyhoosolutions/flutter_platform_kit.git\n"
        "      path: packages/anyhoo_solo\n      ref: abc\n"
        "  anyhoo_core:\n    git:\n      url: https://github.com/Anyhoosolutions/flutter_platform_kit.git\n"
        "      path: packages/anyhoo_core\n      ref: abc\n"
        "  other:\n    git:\n      url: https://github.com/someone/else.git\n      path: packages/anyhoo_solo\n"
    )

    def test_only_moved_kit_packages_from_this_repo_are_rewritten(self):
        out, done = kit_paths.rewrite_consumer_text(self.TEXT, LAYOUT)
        self.assertEqual(done, ["anyhoo_solo"])
        self.assertIn("path: packages/kits/solo/flutter\n      ref: abc", out)
        self.assertIn("path: packages/anyhoo_core", out)
        self.assertEqual(out.count("path: packages/anyhoo_solo"), 1)  # the other repo's one

    def test_idempotent(self):
        once, _ = kit_paths.rewrite_consumer_text(self.TEXT, LAYOUT)
        twice, done = kit_paths.rewrite_consumer_text(once, LAYOUT)
        self.assertEqual((once, done), (twice, []))


if __name__ == "__main__":
    unittest.main()

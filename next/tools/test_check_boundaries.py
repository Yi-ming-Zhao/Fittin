"""Tests for check_boundaries.py: every kind of violation must be reported.

Run: python3 -m unittest discover -s tools -p "test_*.py"   (from next/)
"""

from __future__ import annotations

import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_boundaries as cb  # noqa: E402


class Tree:
    """A throwaway next/ folder with only the files a test writes."""

    def __init__(self) -> None:
        self._dir = tempfile.TemporaryDirectory()
        self.root = Path(self._dir.name)

    def close(self) -> None:
        self._dir.cleanup()

    def write(self, path: str, text: str) -> None:
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(textwrap.dedent(text), encoding="utf-8")

    def crate(self, name: str, deps: str = "", package: str | None = None,
              lints: str = "[lints]\nworkspace = true\n") -> None:
        self.write(
            f"crates/{name}/Cargo.toml",
            f'[package]\nname = "{package or "fittin-" + name}"\n\n' + textwrap.dedent(deps)
            + "\n" + lints,
        )


class RustBoundaries(unittest.TestCase):
    def setUp(self) -> None:
        self.tree = Tree()
        self.addCleanup(self.tree.close)

    def errors(self) -> list[str]:
        return cb.check_rust(self.tree.root)

    def assertReports(self, fragment: str) -> None:
        errors = self.errors()
        self.assertTrue(any(fragment in e for e in errors), f"{fragment!r} not in {errors}")

    def test_the_real_workspace_passes(self) -> None:
        self.assertEqual(cb.check_rust(), [])
        self.assertEqual(cb.check_flutter(), [])

    def test_only_the_ffi_crate_may_drop_the_workspace_lints(self) -> None:
        own = '[lints.rust]\nunsafe_op_in_unsafe_fn = "deny"\n'
        self.tree.crate("ffi", '[dependencies]\nfittin-api.workspace = true\n', lints=own)
        self.assertEqual(self.errors(), [])
        self.tree.crate("store", lints=own)
        self.tree.crate("core", lints="")
        self.tree.crate("plan", lints="[lints]\nworkspace = false\n")
        errors = self.errors()
        self.assertEqual(len(errors), 3, errors)
        for crate in ("store", "core", "plan"):
            self.assertReports(f"fittin-{crate} must take the workspace lints")

    def test_shells_reach_the_core_only_through_the_api(self) -> None:
        self.tree.crate("web", '[target.\'cfg(target_family = "wasm")\'.dependencies]\n'
                               'fittin-api.workspace = true\nfittin-store.workspace = true\n')
        self.assertReports("fittin-web may not depend on fittin-store")
        self.assertEqual(len(self.errors()), 1)

    def test_allowed_dependencies_pass(self) -> None:
        self.tree.crate("engine", '[dependencies]\nfittin-core.workspace = true\n'
                                  'fittin-plan.workspace = true\nserde = "1"\n')
        self.assertEqual(self.errors(), [])

    def test_a_forbidden_fittin_dependency_is_reported(self) -> None:
        self.tree.crate("engine", "[dependencies]\nfittin-store.workspace = true\n")
        self.assertReports("fittin-engine may not depend on fittin-store")

    def test_dev_and_build_dependencies_count(self) -> None:
        self.tree.crate("plan", "[dev-dependencies]\nfittin-engine.workspace = true\n")
        self.assertReports("fittin-plan may not depend on fittin-engine")
        self.tree.crate("plan", "[build-dependencies]\nfittin-engine.workspace = true\n")
        self.assertReports("fittin-plan may not depend on fittin-engine")

    def test_a_renamed_dependency_is_seen_through(self) -> None:
        self.tree.crate("core", '[dependencies]\nstorage = { package = "fittin-store", path = "x" }\n')
        self.assertReports("fittin-core may not depend on fittin-store")

    def test_platform_specific_dependencies_count(self) -> None:
        self.tree.crate("core", "[target.'cfg(unix)'.dependencies]\nfittin-plan.workspace = true\n")
        self.assertReports("fittin-core may not depend on fittin-plan")

    def test_domain_crates_may_not_do_io(self) -> None:
        self.tree.crate("plan", '[dependencies]\nrusqlite = "0.3"\n')
        self.assertReports("domain crate fittin-plan may not use rusqlite")

    def test_the_store_may_use_sqlite(self) -> None:
        self.tree.crate("store", '[dependencies]\nrusqlite = "0.3"\nfittin-engine.workspace = true\n')
        self.assertEqual(self.errors(), [])

    def test_an_unknown_crate_is_reported(self) -> None:
        self.tree.crate("gadgets")
        self.assertReports("crate `gadgets` is not in the crate map")

    def test_the_package_name_must_match_the_folder(self) -> None:
        self.tree.crate("plan", package="plans")
        self.assertReports("package must be named fittin-plan")


class FlutterBoundaries(unittest.TestCase):
    def setUp(self) -> None:
        self.tree = Tree()
        self.addCleanup(self.tree.close)

    def errors(self, source: str) -> list[str]:
        self.tree.write("app/lib/features/today/today_screen.dart", source)
        return cb.check_flutter(self.tree.root)

    def test_allowed_imports_pass(self) -> None:
        self.assertEqual(self.errors("""\
            import 'dart:async';
            import 'package:flutter/widgets.dart';
            import 'package:fittin/bridge/api.dart';
            import '../../design/components/buttons.dart';
            import '../../app/state.dart';
            import '../../widgets/common.dart';
            import 'widgets/set_row.dart';
            export 'package:fittin/platform/keep_awake.dart';
            """), [])

    def test_a_feature_may_open_the_screens_and_sheets_of_another(self) -> None:
        self.assertEqual(self.errors("""\
            import '../history/history_screen.dart';
            import 'package:fittin/features/session/why_sheet.dart';
            """), [])

    def test_importing_the_inside_of_another_feature_is_reported(self) -> None:
        errors = self.errors("import '../history/history_strings.dart';\n")
        self.assertEqual(len(errors), 1)
        self.assertIn("feature `today` may not import", errors[0])

    def test_package_imports_of_another_feature_are_reported(self) -> None:
        self.assertEqual(len(self.errors("import 'package:fittin/features/plans/x.dart';\n")), 1)

    def test_importing_the_router_is_reported(self) -> None:
        self.assertEqual(len(self.errors("export 'package:fittin/router/routes.dart';\n")), 1)

    def test_the_design_system_knows_no_feature_and_no_state(self) -> None:
        for target in ["../features/today/today_screen.dart", "package:fittin/app/state.dart"]:
            self.tree.write("app/lib/design/tokens.dart", f"import '{target}';\nimport 'palettes.dart';\n")
            errors = cb.check_flutter(self.tree.root)
            self.assertEqual(len(errors), 1, target)
            self.assertIn("design/ may not import", errors[0])


if __name__ == "__main__":
    unittest.main()

#!/usr/bin/env python3
"""Checks the module boundaries in openspec/changes/rust-core-rewrite/design.md.

Rust: every crate under next/crates may depend only on the fittin crates listed for it in
ALLOWED, domain crates may not use IO crates, and only fittin-ffi may contain unsafe code. A crate missing from ALLOWED is an error,
so a new crate forces a design decision.

Flutter (once next/app exists): a feature imports only bridge/, design_system/, l10n/ and
its own folder; features never import each other; only router/ knows all features.

Standard library only. Exit code 1 on any violation. Tests: tools/test_check_boundaries.py.
"""

from __future__ import annotations

import re
import sys
import tomllib
from pathlib import Path

NEXT = Path(__file__).resolve().parent.parent

DOMAIN = {"core", "plan", "engine", "session", "history", "analytics", "library", "body", "cardio"}
CLIENT = DOMAIN | {"sync-protocol", "store", "sync", "agent", "media"}

# crate -> fittin crates it may depend on (design.md, "Crate map").
ALLOWED: dict[str, set[str]] = {
    "core": set(),
    "plan": {"core"},
    "engine": {"core", "plan"},
    "session": {"core", "plan", "engine"},
    "history": {"core", "plan", "engine"},
    "analytics": {"core", "plan"},
    "library": {"core"},
    "body": {"core"},
    "cardio": {"core"},
    "sync-protocol": {"core", "plan", "library", "body", "cardio", "history"},
    "store": DOMAIN | {"sync-protocol"},
    "sync": {"store", "sync-protocol"},
    "agent": DOMAIN | {"store"},
    "media": {"store", "sync-protocol"},
    "api": CLIENT,
    # Shells: they move bytes between the app and `api`, and hold no logic (fittin-2-0 D8).
    "ffi": {"api"},
    "web": {"api"},
    "server": {"core", "plan", "engine", "sync-protocol", "library", "body", "cardio", "history"},
    "migrate": DOMAIN | {"store", "server"},
}

# Domain crates are plain functions over plain types: no IO, async, SQL or FFI.
FORBIDDEN_IN_DOMAIN = {
    "rusqlite", "sqlx", "tokio", "async-std", "reqwest", "hyper", "axum",
    "flutter_rust_bridge", "sqlite-wasm-rs",
}

# The only crate that may contain `unsafe`: the C functions Dart calls. Every other crate
# takes the workspace lints, which forbid it.
UNSAFE_ALLOWED = {"ffi"}

FEATURE_MAY_IMPORT = ("bridge/", "design_system/", "l10n/")


def dependency_names(manifest: dict) -> set[str]:
    names: set[str] = set()
    for table in ("dependencies", "dev-dependencies", "build-dependencies"):
        for name, spec in manifest.get(table, {}).items():
            if isinstance(spec, dict) and "package" in spec:
                name = spec["package"]
            names.add(name)
    for target in manifest.get("target", {}).values():
        names |= dependency_names(target)
    return names


def check_rust(root: Path = NEXT) -> list[str]:
    errors: list[str] = []
    crates_dir = root / "crates"
    for manifest_path in sorted(crates_dir.glob("*/Cargo.toml")):
        crate = manifest_path.parent.name
        manifest = tomllib.loads(manifest_path.read_text())
        package = manifest.get("package", {}).get("name", "")
        where = manifest_path.relative_to(root)
        if package != f"fittin-{crate}":
            errors.append(f"{where}: package must be named fittin-{crate}, found {package!r}")
        if crate not in ALLOWED:
            errors.append(f"{where}: crate `{crate}` is not in the crate map; add it to design.md "
                          "and tools/check_boundaries.py first")
            continue
        if crate not in UNSAFE_ALLOWED and manifest.get("lints", {}).get("workspace") is not True:
            errors.append(f"{where}: fittin-{crate} must take the workspace lints "
                          "(`[lints] workspace = true`), which forbid unsafe code")
        deps = dependency_names(manifest)
        for dep in sorted(deps):
            if dep.startswith("fittin-"):
                target = dep.removeprefix("fittin-")
                if target not in ALLOWED[crate]:
                    allowed = ", ".join(sorted(ALLOWED[crate])) or "nothing"
                    errors.append(f"{where}: fittin-{crate} may not depend on {dep} "
                                  f"(allowed: {allowed})")
            elif crate in DOMAIN and dep in FORBIDDEN_IN_DOMAIN:
                errors.append(f"{where}: domain crate fittin-{crate} may not use {dep} (no IO)")
    return errors


IMPORT = re.compile(r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""", re.MULTILINE)


def check_flutter(root: Path = NEXT) -> list[str]:
    lib = root / "app" / "lib"
    if not lib.is_dir():
        return []
    errors: list[str] = []
    features = lib / "features"
    for dart in sorted(features.rglob("*.dart")) if features.is_dir() else []:
        feature = dart.relative_to(features).parts[0]
        for target in IMPORT.findall(dart.read_text(encoding="utf-8")):
            if target.startswith("dart:"):
                continue
            if target.startswith("package:"):
                pkg, _, rest = target.removeprefix("package:").partition("/")
                if pkg != "fittin":
                    continue  # third-party packages are reviewed in pubspec.yaml
                resolved = rest
            else:
                resolved = (dart.parent / target).resolve().relative_to(lib.resolve()).as_posix()
            if resolved.startswith(FEATURE_MAY_IMPORT) or resolved.startswith(f"features/{feature}/"):
                continue
            errors.append(f"{dart.relative_to(root)}: feature `{feature}` may not import "
                          f"`{target}` (only bridge/, design_system/, l10n/ and its own folder)")
    return errors


def main() -> int:
    errors = check_rust() + check_flutter()
    for error in errors:
        print(f"boundary violation: {error}", file=sys.stderr)
    if not errors:
        print("module boundaries OK")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

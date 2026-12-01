#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
backup="$(mktemp -d)"
cp lib/src/data/models/*.g.dart "$backup/"
restore() { cp "$backup/"*.g.dart lib/src/data/models/; rm -rf "$backup"; }
trap restore EXIT
dart run tool/fix_isar_web_schema_ids.dart --web-safe
# Flutter can reuse an obsolete plugin registrant for a long-lived secondary
# entrypoint after pubspec.lock changes. Give each dependency set its own cache.
dependency_stamp="$(shasum -a 256 pubspec.lock | cut -d' ' -f1)"
flutter build web --release --dart-define="FITTIN_REVIEW_DEPENDENCIES=$dependency_stamp" --no-pub --no-web-resources-cdn --target tool/agent_review_app.dart --output build/agent-review

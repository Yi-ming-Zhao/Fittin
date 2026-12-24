#!/usr/bin/env bash
# Builds the Rust core for browsers into web/core/ (not committed). Run it before
# `flutter build web` or `flutter run -d chrome`.
#
# Needs the wasm32-unknown-unknown target, a C compiler that can target it (clang), and
# wasm-bindgen-cli in the version of ../Cargo.lock.
set -euo pipefail
app="$(cd "$(dirname "$0")/.." && pwd)"
cd "$app/.."
# FITTIN_DEMO=1 adds the made-up lifter of `?demo=1`: for previews and screenshots only.
cargo build --release --locked -p fittin-web --target wasm32-unknown-unknown \
  ${FITTIN_DEMO:+--features demo}
rm -rf "$app/web/core"
mkdir -p "$app/web/core"
wasm-bindgen --target web --no-typescript --out-dir "$app/web/core" \
  target/wasm32-unknown-unknown/release/fittin_web.wasm
cp crates/web/js/worker.js "$app/web/core/"
ls -l "$app/web/core"

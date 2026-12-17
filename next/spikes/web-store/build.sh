#!/usr/bin/env bash
# Needs the wasm32-unknown-unknown target, a C compiler that can target it (clang), and
# wasm-bindgen-cli in the version of Cargo.lock.
set -euo pipefail
cd "$(dirname "$0")"
cargo build --release --locked --target wasm32-unknown-unknown
wasm-bindgen --target web --out-dir web/pkg target/wasm32-unknown-unknown/release/web_store_spike.wasm

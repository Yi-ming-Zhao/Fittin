#!/bin/bash
# shots.sh FILE... : pictures of screens from widget tests (see test/shots/shots.dart).
# LOOKS=en-dark,zh-light,en-small chooses languages, palettes and sizes; pictures go to
# ~/.cache/fittin-shots/<area>/ (or FITTIN_SHOTS).
set -e
cd "$(dirname "$0")/.."
export FITTIN_SHOTS=${FITTIN_SHOTS:-$HOME/.cache/fittin-shots}
export FITTIN_DEMO_DB=$FITTIN_SHOTS/demo-$(pwd | cksum | cut -d' ' -f1).db
mkdir -p "$FITTIN_SHOTS"
# Made again every time: its open workout began 25 minutes ago.
rm -f "$FITTIN_DEMO_DB"*
cargo run --quiet --manifest-path ../Cargo.toml -p fittin-api --features demo --example demo_db -- \
  "$FITTIN_DEMO_DB" $(( $(date +%z | sed -E 's/([+-])(..)(..)/\1(10#\2*60+10#\3)/') ))
flutter test --no-pub -j1 "$@"

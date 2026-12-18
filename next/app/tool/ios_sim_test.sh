#!/usr/bin/env bash
# Runs the integration test on an iPhone simulator, for CI on macOS.
#
# The test tool waits without limit for the app to say where its debug port is, so a
# simulator that never says it holds the job until the job itself is cancelled, and nothing
# is learned. Here each attempt has a time limit; after a failed attempt the app's own log
# and any crash report are printed, and the test is tried again on the now warm simulator.
#
#   tool/ios_sim_test.sh [attempts] [minutes per attempt]
set -uo pipefail

attempts="${1:-2}"
minutes="${2:-15}"
app_id="com.example.fittin"

device="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
print(next(d["udid"] for group in devices.values() for d in group if d["name"].startswith("iPhone")))
')" || { echo "no iPhone simulator is installed" >&2; exit 2; }

xcrun simctl boot "$device" 2>/dev/null || true
# -b prints one line a second for minutes; only the end matters here.
xcrun simctl bootstatus "$device" -b | tail -n 2

show_what_happened() {
  echo "::group::What the app logged"
  xcrun simctl spawn "$device" log show --last "$((minutes + 2))m" --style compact \
    --predicate 'process == "Runner"' 2>&1 | tail -n 200
  echo "::endgroup::"
  echo "::group::Crash reports"
  local reports=~/Library/Logs/DiagnosticReports
  ls -lt "$reports" 2>/dev/null | head -n 10
  local newest
  newest="$(ls -t "$reports"/Runner* 2>/dev/null | head -n 1)"
  if [ -n "$newest" ]; then head -n 80 "$newest"; else echo "no crash report for Runner"; fi
  echo "::endgroup::"
  echo "::group::The end of the test tool's own log"
  tail -n 120 "$1"
  echo "::endgroup::"
}

for attempt in $(seq 1 "$attempts"); do
  log="$(mktemp)"
  echo "attempt $attempt of $attempts, limit $minutes minutes"
  # perl's alarm outlives exec, so the tool is stopped at the limit whatever it is doing.
  perl -e 'alarm shift; exec @ARGV or die "cannot run: $!"' "$((minutes * 60))" \
    flutter test integration_test -d "$device" --verbose >"$log" 2>&1
  code=$?
  # The useful lines of a verbose run: test names and results.
  grep -E '^\[ *\+?[0-9]+ ms\] +[0-9]{2}:[0-9]{2} \+[0-9]+|All tests passed|Some tests failed|\[E\]' "$log" \
    | tail -n 20
  if [ "$code" -eq 0 ]; then
    echo "the integration test passed on the simulator (attempt $attempt)"
    exit 0
  fi
  if [ "$code" -eq 142 ]; then
    echo "::warning::attempt $attempt gave no result within $minutes minutes"
  else
    echo "::warning::attempt $attempt failed with exit code $code"
  fi
  show_what_happened "$log"
  # Leave nothing of this attempt behind for the next one.
  pkill -f flutter_tools.snapshot 2>/dev/null
  pkill -f "simctl spawn $device log" 2>/dev/null
  xcrun simctl terminate "$device" "$app_id" 2>/dev/null
done

echo "the integration test did not pass on the simulator in $attempts attempts" >&2
exit 1

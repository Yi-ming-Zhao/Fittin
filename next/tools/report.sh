#!/usr/bin/env bash
# Runs a command that prints a JSON report, and copies the report (or the failure) into the
# job summary under a title. Usage: report.sh '<title>' <command...>
set -uo pipefail
title="$1"
shift
output="$("$@" 2>&1)"
status=$?
echo "$output"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### $title"
    [ "$status" -eq 0 ] || echo "**Failed.**"
    echo '```'
    echo "$output" | tail -n 40
    echo '```'
  } >> "$GITHUB_STEP_SUMMARY"
fi
exit "$status"

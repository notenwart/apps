#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Runs a command for CI and, if it fails, says why in an annotation: scripts/tell.sh flutter test
#
# GitHub shows logs to those who are signed in alone; what is in an annotation everybody can read, and every program.
set -uo pipefail
[ $# -gt 0 ] || { echo "usage: scripts/tell.sh <command> …" >&2; exit 2; }
log=$(mktemp)
trap 'rm -f "$log"' EXIT
"$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
if [ "$status" != 0 ]; then
  # The tests that failed and what they said, or the last lines if it was none of them. One annotation has one line: %0A is a break.
  why=$(grep -E -A 14 '\[E\]|^❌|══╡|[Ee]xception|^Error|ERROR|Expected:' "$log" | head -n 70)
  [ -n "$why" ] || why=$(tail -n 40 "$log")
  why=${why//'%'/%25}
  why=${why//$'\r'/}
  echo "::error title=$(basename "$1") failed::${why//$'\n'/%0A}"
fi
exit "$status"

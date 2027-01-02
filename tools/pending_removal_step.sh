#!/usr/bin/env bash
# The pending-removal step of a hand bump (ADR-081 decision 3): prints the report of tools/pending_removal.py for the
# repository ROOT and exits with its result: 0 (report), 3 (report with the ask line: the count grew at this bump and at
# the one before), 1 when the count could not be read (a shallow checkout, a failed git read, a crash): the report
# then says so, so the bump is never finished with a blank report. Tests: tools/tests/test_pending_removal_step.sh
#   tools/pending_removal_step.sh ROOT
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
rc=0
out="$(python3 -I "$here/pending_removal.py" "$1" 2>&1)" || rc=$?
case "$rc" in
  0 | 3) printf '%s\n' "$out"; exit "$rc" ;;
  *) printf 'pending removal: count FAILED (exit %s): %s\n' "$rc" "$out"; exit 1 ;;
esac

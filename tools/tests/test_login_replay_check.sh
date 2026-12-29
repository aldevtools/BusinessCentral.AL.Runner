#!/usr/bin/env bash
# Test of tools/login_replay_check.sh: bash tools/tests/test_login_replay_check.sh
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
check=$here/../login_replay_check.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0
# pass LATER REFUSED CHECKED NOKEPT: the lines of one pass with LATER sessions of a key seen before.
pass() {
  local why=""
  [ "$2" -gt 0 ] && why=" ($2: target: unmeasured)"
  echo "login replay check: $(($1 + 1)) sessions over 1 keys (a key seen before: $1 sessions, 50%), $1 compared, 0 differ (not comparable 0, rows 0, session state 0, marks 0, open writes 0)"
  echo "login image: 1 keys, 1 imaged, 0 not imaged; round trips 1, 0 differ; per key: none"
  echo "login start: 0 replayed, 1 kept (0.3 MB), 0 not imaged, 0 too large, $2 refused by the gate$why, 0 no key; replay vs run: $3 checked, 0 differ; no kept start: $4"
}
# want NAME STATUS TEXT: the check of $work/log exits with STATUS and prints TEXT.
want() {
  local out status
  out=$(bash "$check" 27 "$work/log" 2>&1)
  status=$?
  if [ "$status" != "$2" ] || ! grep -qF -- "$3" <<<"$out"; then
    echo "FAIL: $1: exit $status, want $2 with '$3'"
    echo "$out"
    fail=1
  fi
}
{ pass 5946 272 5737 0; pass 1 0 1 0; } >"$work/log"
want "the refused share of a real run passes, with its reasons" 0 "5738 checked, 0 differ, 0 with no kept start, 272 refused by the gate (272: target: unmeasured)"
{ pass 6008 5900 109 0; pass 34 0 34 0; } >"$work/log"
want "almost every session refused" 1 "above 10 percent"
pass 100 10 90 0 >"$work/log"
want "a share of exactly 10 percent passes" 0 "90 checked"
pass 100 11 89 0 >"$work/log"
want "a share above 10 percent" 1 "above 10 percent"
{ pass 5946 0 5737 0; pass 3 0 0 0; } >"$work/log"
want "a pass with later sessions that compared none" 1 "a pass with sessions compared no replay"
{ pass 5946 0 5737 0; pass 0 1 0 0; } >"$work/log"
want "a pass whose only session is refused" 1 "a pass with sessions compared no replay"
{ pass 5946 0 5737 0; pass 0 0 0 0; } >"$work/log"
want "a pass of one session has nothing to compare" 0 "5737 checked"
pass 5946 0 5737 209 >"$work/log"
want "sessions with no kept start" 1 "no kept start"
pass 0 0 0 0 >"$work/log"
want "nothing compared at all" 1 "0 checked in every pass"
[ "$fail" = 0 ] && echo "PASS"
exit "$fail"

#!/usr/bin/env bash
# ADR-073 amendment 2026-12-19: the output of one `ALRUNNER_LOGIN_REPLAY_CHECK=1 al-test-cli --bc-version V` run.
# Every pass of the run prints three lines (al-testrun `login_replay.rs`):
#   login replay check: ... C compared, D differ (not comparable N, rows R, session state S, marks M, open writes W; ...)
#   login image: ... round trips T, D differ (...)
#   login start: ... replay vs run: C checked, D differ (...); no kept start: N
# A value with no comparable form ("not comparable") is never imaged, so no start of it is replayed; the check counts it
# apart from the others. A session that is no target ("refused by the gate") runs its real login and is not compared; the
# check prints that count with its reasons. This fails when a pass has a replay that differs from its run (replay vs
# run), a round trip that differs, or a real login that differs from an earlier one of its key in rows, session state,
# marks or open writes. It fails when a session of a known key had no kept start to be compared with ("no kept start": a
# cap of the run is too low, or a later session is a target of a key whose earlier sessions were not). It fails when the
# refused sessions are more than 10 percent of refused + checked, over all passes (a share, so that a corpus bump needs
# no edit). And it fails when the run printed no "replay vs run" line, when every one says 0 checked, or when one pass
# had something to compare (a later session of a key, or a refused one) and says 0 checked. Test:
# tools/tests/test_login_replay_check.sh
#   tools/login_replay_check.sh VERSION LOGFILE
set -uo pipefail
v=${1:?version}; log=${2:?log file}
awk -v v="$v" '
  /^login replay check: / && match($0, /\(not comparable [0-9]+, rows [0-9]+, session state [0-9]+, marks [0-9]+, open writes [0-9]+/) {
    s = substr($0, RSTART, RLENGTH)
    gsub(/[^0-9 ]/, " ", s); split(s, c, " ")
    # c[1] not comparable, c[2] rows, c[3] session state, c[4] marks, c[5] open writes
    real += c[2] + c[3] + c[4] + c[5]; notcmp += c[1]
  }
  /^login replay check: / { later = match($0, /a key seen before: [0-9]+/) ? substr($0, RSTART + 19, RLENGTH - 19) + 0 : 0 }
  /^login image: / && match($0, /round trips [0-9]+, [0-9]+ differ/) { split(substr($0, RSTART, RLENGTH), t, /[ ,]+/); trips += t[4] }
  /^login start: / && match($0, /replay vs run: [0-9]+ checked, [0-9]+ differ/) {
    split(substr($0, RSTART, RLENGTH), r, /[ ,:]+/); seen++; checked += r[4]; replay += r[6]
    if (match($0, /; no kept start: [0-9]+$/)) { s = substr($0, RSTART, RLENGTH); gsub(/[^0-9]/, "", s); skipped += s }
    else uncounted++
    n = 0
    if (match($0, /[0-9]+ refused by the gate( \(.*\))?, [0-9]+ no key;/)) {
      s = substr($0, RSTART, RLENGTH); n = s + 0; refused += n
      sub(/^[0-9]+ refused by the gate/, "", s); sub(/, [0-9]+ no key;$/, "", s)
      if (s != "") why = why (why == "" ? "" : ";") s
    } else ungated++
    if (r[4] == 0 && (later > 0 || n > 0)) empty++
    later = 0
  }
  END {
    printf "BC %s: replay vs run %d checked, %d differ, %d with no kept start, %d refused by the gate%s; round trips differ %d; real logins differing in content %d; not comparable %d (never imaged)\n", v, checked, replay, skipped, refused, why, trips, real, notcmp
    if (!seen) { print "::error::BC " v ": the check printed no \"replay vs run\" line"; exit 1 }
    if (uncounted) { print "::error::BC " v ": a \"replay vs run\" line has no \"no kept start\" count"; exit 1 }
    if (ungated) { print "::error::BC " v ": a \"replay vs run\" line has no \"refused by the gate\" count"; exit 1 }
    if (skipped > 0) { print "::error::BC " v ": the check left sessions uncompared (no kept start)"; exit 1 }
    if (checked == 0) { print "::error::BC " v ": the check compared no replay (replay vs run: 0 checked in every pass)"; exit 1 }
    if (refused * 10 > checked + refused) { print "::error::BC " v ": the gate refused above 10 percent of the sessions the check should compare"; exit 1 }
    if (empty) { print "::error::BC " v ": a pass with sessions compared no replay"; exit 1 }
    if (replay + trips + real > 0) { print "::error::BC " v ": the login replay check found differences"; exit 1 }
  }' "$log"

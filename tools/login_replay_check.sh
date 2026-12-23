#!/usr/bin/env bash
# ADR-073 amendment 2026-12-19: the output of one `ALRUNNER_LOGIN_REPLAY_CHECK=1 al-test-cli --bc-version V` run.
# Every pass of the run prints three lines (al-testrun `login_replay.rs`):
#   login replay check: ... C compared, D differ (not comparable N, rows R, session state S, marks M, open writes W; ...)
#   login image: ... round trips T, D differ (...)
#   login start: ... replay vs run: C checked, D differ (...); no kept start: N
# A value with no comparable form ("not comparable") is never imaged, so no start of it is replayed; the check counts it
# apart from the others. This fails when a pass has a replay that differs from its run (replay vs run), a round trip
# that differs, or a real login that differs from an earlier one of its key in rows, session state, marks or open
# writes; when a session of a known key had no kept start to be compared with (no kept start, the run's caps are too low);
# and when the run printed no "replay vs run" line at all or every one says 0 checked (the check compared nothing).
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
  /^login image: / && match($0, /round trips [0-9]+, [0-9]+ differ/) { split(substr($0, RSTART, RLENGTH), t, /[ ,]+/); trips += t[4] }
  /^login start: / && match($0, /replay vs run: [0-9]+ checked, [0-9]+ differ/) {
    split(substr($0, RSTART, RLENGTH), r, /[ ,:]+/); seen++; checked += r[4]; replay += r[6]
    if (match($0, /; no kept start: [0-9]+$/)) { s = substr($0, RSTART, RLENGTH); gsub(/[^0-9]/, "", s); skipped += s }
    else uncounted++
  }
  END {
    printf "BC %s: replay vs run %d checked, %d differ, %d with no kept start; round trips differ %d; real logins differing in content %d; not comparable %d (never imaged)\n", v, checked, replay, skipped, trips, real, notcmp
    if (!seen) { print "::error::BC " v ": the check printed no \"replay vs run\" line"; exit 1 }
    if (uncounted) { print "::error::BC " v ": a \"replay vs run\" line has no \"no kept start\" count"; exit 1 }
    if (skipped > 0) { print "::error::BC " v ": the check left sessions uncompared (no kept start)"; exit 1 }
    if (checked == 0) { print "::error::BC " v ": the check compared no replay (replay vs run: 0 checked in every pass)"; exit 1 }
    if (replay + trips + real > 0) { print "::error::BC " v ": the login replay check found differences"; exit 1 }
  }' "$log"

#!/usr/bin/env bash
# Test of tools/pending_removal_step.sh: bash tools/tests/test_pending_removal_step.sh
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
step=$here/../pending_removal_step.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0
check() { if ! eval "$2"; then echo "FAIL: $1"; fail=1; fi; }
g() { git -C "$work/r" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "$@"; }
mkdir -p "$work/r/metrics"
g init -q
commit() { # commit IDS PIN: a list of the ids and the corpus marker at PIN
  { echo "# c"; for i in $1; do echo "$i area pin -"; done; } >"$work/r/metrics/awaiting-pending-removal.txt"
  echo "$2" >"$work/r/corpus"
  g add -A && g commit -q -m "$2"
}
commit "" pin1
commit "a" pin2
commit "a b" pin3
printf '# c\na x p -\nb x p -\nc x p -\n' >"$work/r/metrics/awaiting-pending-removal.txt"

out=$("$step" "$work/r"); rc=$?
check "two growths in a row exit 3" "[ $rc = 3 ]"
check "the report has the ask line" "grep -q 'ASK THE OWNER' <<<\"\$out\""

# A shallow checkout: the report says the count failed and the step fails.
git clone -q --depth 1 "file://$work/r" "$work/s"
mkdir -p "$work/s/metrics"
cp "$work/r/metrics/awaiting-pending-removal.txt" "$work/s/metrics/"
out=$("$step" "$work/s"); rc=$?
check "a shallow checkout exits 1" "[ $rc = 1 ]"
check "a shallow checkout names the failure" "grep -q 'pending removal: count FAILED' <<<\"\$out\" && grep -q shallow <<<\"\$out\""

# A failed git read (the object store is gone).
cp -r "$work/r" "$work/b" && rm -rf "$work/b/.git/objects/pack" && find "$work/b/.git/objects" -type f -delete
out=$("$step" "$work/b"); rc=$?
check "a failed git read exits 1" "[ $rc = 1 ]"
check "a failed git read names the failure" "grep -q 'pending removal: count FAILED' <<<\"\$out\""

# The caller of corpus_bump.sh turns an exit other than 0 and 3 into a to-do line.
check "corpus_bump.sh handles the failed count" "grep -q 'the pending-removal count failed' $here/../corpus_bump.sh"
[ "$fail" = 0 ] && echo "ok"
exit "$fail"

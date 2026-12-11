#!/usr/bin/env bash
# Test of tools/corpus-find.sh on a hand-made corpus and repository: bash tools/tests/test_corpus_find.sh
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tool=$here/../corpus-find.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/corpus/tests/app" "$work/metrics/29" "$work/crates/x/src" "$work/docs"
cat >"$work/corpus/tests/app/Cases.al" <<'AL'
codeunit 50100 "Cases"
{
    Subtype = Test;

    [Test]
    procedure Passing_Case()
    begin
        Assert.AreEqual('Reading the row failed', GetLastErrorText(), '');
    end;

    [Test]
    [HandlerFunctions('H')]
    procedure Listed_Case()
    begin
        Assert.ExpectedError('Listed text here');
    end;

    local procedure Helper()
    begin
        Message('Only in a helper');
    end;
}
AL
printf '# header\n50100 Listed_Case\n' >"$work/metrics/29/not-passing.txt"
echo '// pinned by tests/app/Cases.al:5' >"$work/crates/x/src/lib.rs"
git -C "$work" init -q . 2>/dev/null
cd "$work" || exit 2

fail=0
check() { # name, expected substring, actual
    if [[ $3 == *"$2"* ]]; then echo "ok   $1"; else echo "FAIL $1: wanted [$2] in:"; echo "$3"; fail=1; fi
}
out=$("$tool" "reading the row failed" --corpus "$work/corpus")
check "finds a text, case-insensitive, with codeunit and test" "tests/app/Cases.al:8 | codeunit 50100 Passing_Case | not on a not-passing list (BC 29)" "$out"
out=$("$tool" "Listed text here" --corpus "$work/corpus")
check "a test with two attributes is on its list" "codeunit 50100 Listed_Case | NOT PASSING in not-passing.txt (BC 29)" "$out"
out=$("$tool" "Only in a helper" --corpus "$work/corpus")
check "a helper procedure is named as one" "(helper procedure)" "$out"
out=$("$tool" "Cases" --corpus "$work/corpus" --max 1 | grep -c ' | codeunit ')
check "--max limits the hits" "1" "$out"
out=$("$tool" "no such text anywhere" --corpus "$work/corpus"); rc=$?
check "no hit prints its reason" "no corpus .al file contains" "$out"
[[ $rc == 1 ]] || { echo "FAIL no hit exits $rc, wanted 1"; fail=1; }
out=$("$tool" "Listed text here" --corpus "$work/corpus" --cites)
check "--cites shows the runtime comment" "crates/x/src/lib.rs:1" "$out"
"$tool" "x" --corpus "$work/none" >/dev/null 2>&1; rc=$?
[[ $rc == 2 ]] && echo "ok   a missing corpus exits 2" || { echo "FAIL missing corpus exits $rc, wanted 2"; fail=1; }
exit $fail

#!/usr/bin/env bash
# The corpus bump bot (.github/workflows/corpus-bump-bot.yml): the mechanical part of a corpus bump, so the pin
# follows the corpus branch master without a person starting it. Three steps, each usable on its own:
#
#   tools/corpus_bump_bot.sh find
#       Prints `run=ID` and `sha=COMMIT` of the newest green corpus CI push, nightly (schedule) or by-hand
#       (workflow_dispatch) run whose commit is on master after the pin and passes the checks of tools/corpus_bump.sh
#       (--dry-run). Prints nothing when there is none. When no green run of these is at master's head, it says on
#       stderr how to start one; it never starts one (owner, 2026-12-02, "Cron plus a run per bump").
#   tools/corpus_bump_bot.sh bump RUN OUT
#       In the checkout this script belongs to: the corpus outcomes on the old pin, then tools/corpus_bump.sh RUN
#       without the not-passing lists (pin, oracle, harness counts, citations, and the tables derived from corpus files,
#       tools/corpus_tables.sh, so the diff run measures with the new pin's tables), then one run on the new pin that writes the two
#       kinds of list change a bump may make (ADR-065: lines for new cases that do not pass, `--list-new-cases HEAD`;
#       deletion of stale lines, `--prune-not-passing`) and prints --baseline-diff with the pass-loss table (ADR-081;
#       after the awaiting check, whose BLOCK verdicts the table reads), the awaiting assumptions (rewriting
#       metrics/awaiting-pending.txt and metrics/awaiting-pending-removal.txt, removing the entries whose removal is automatic; the workflow opens and updates
#       one runner issue per area of tests not run yet once the pull request is open), the
#       gate, harness and golden-file tests. Writes the pull request body to OUT/body.md
#       (tools/corpus_bump_report.py) and commits with `commit`. What needs judgment does not stop it: the
#       body lists it. It exits nonzero only when the bump itself or the commit is refused,
#       and the commit is refused on any blocking pass loss of the diff run (after the report is written).
#   tools/corpus_bump_bot.sh commit REPO SHA RUN
#       Commits the bump in REPO: only the corpus submodule (at SHA), oracle/, the harness counts and the not-passing
#       lists metrics/*/not-passing*.txt (and the strict-order lists, whose renamed lines a bump moves), and files of
#       crates/, docs/ and metrics/strict-order-codeunits.txt whose every changed line holds a citation token (the
#       citations the bump rewrote to the new pin, ADR-065 amendment 2), and the files of an assumption the awaiting
#       check removed by itself with docs/probes-needed.md (ADR-081), and the tables of tools/corpus_tables.sh whose
#       generator test passes without UPDATE_GOLDEN (each is what the new pin generates). Any other changed path is
#       refused. A list
#       may only gain lines for cases the base oracle (HEAD) did not have and lose lines: `al-test-cli --list-changes
#       HEAD` must find no line for a case HEAD's oracle had (that line would hide a regression; adding one is the
#       owner's decision, CLAUDE.md hard rule 2) and no passing case the corpus rename map sends to no oracle (ADR-065
#       amendment 1).
#
# It never pushes and never opens a pull request; the workflow does. For tests: CORPUS_BUMP_GH,
# CORPUS_BUMP_CORPUS and CORPUS_BUMP_NO_FETCH as for tools/corpus_bump.sh, CORPUS_BUMP_BOT_PIN (the pin),
# CORPUS_BUMP_BOT_CLI (the al-test-cli that checks the list changes, default the release build of this checkout),
# CORPUS_BUMP_BOT_NAME and CORPUS_BUMP_BOT_EMAIL (the commit identity, default the github-actions bot).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(dirname "$here")"
gh="${CORPUS_BUMP_GH:-gh}"
corpus="${CORPUS_BUMP_CORPUS:-$root/corpus}"
repo="aldevtools/BusinessCentral.AL.Language.Tests"
workflow="AL Language Test Suite"
harness="crates/al-test-cli/tests/corpus_harness.rs"

die() { echo "corpus bump bot: refused: $*" >&2; exit 1; }
usage() { echo "usage: tools/corpus_bump_bot.sh find | bump RUN OUT | commit REPO SHA RUN" >&2; exit 2; }

pin_of() { # repository
  if [ -n "${CORPUS_BUMP_BOT_PIN:-}" ]; then echo "$CORPUS_BUMP_BOT_PIN"; return; fi
  git -C "$1" ls-tree HEAD corpus | awk '{print $3}'
}

find_run() {
  local pin ref push nightly id sha
  pin="$(pin_of "$root")"
  [[ "$pin" =~ ^[0-9a-f]{40}$ ]] || die "no corpus pin"
  if [ "${CORPUS_BUMP_NO_FETCH:-0}" != 1 ]; then
    git -C "$corpus" fetch -q origin master
    ref=origin/master
  else
    ref=master
  fi
  if [ "$(git -C "$corpus" rev-parse "$ref")" = "$pin" ]; then
    echo "the pin ${pin:0:12} is corpus master" >&2
    return 0
  fi
  # Only push and nightly (schedule) runs on master: a pull request run tests only the changed files (run 41182315237
  # had 27 cases where the oracle had 19831), and its commit can still pass the checks of corpus_bump.sh. The nightly
  # is listed too (owner, 2026-11-18): when master does not move after a run the checks refuse, it is the only run
  # left to bump from. corpus_bump.sh checks it as any other run (ADR-077).
  push="$("$gh" run list -R "$repo" --workflow "$workflow" --event push --branch master --status success -L 40 \
    --json databaseId,headSha,createdAt)"
  nightly="$("$gh" run list -R "$repo" --workflow "$workflow" --event schedule --branch master --status success -L 40 \
    --json databaseId,headSha,createdAt)"
  # A full run started by hand on master (owner, 2026-12-02: the orchestrator starts one when master's head has no
  # green full run; the corpus writes its manifest only without inputs, and corpus_bump.sh refuses one without).
  byhand="$("$gh" run list -R "$repo" --workflow "$workflow" --event workflow_dispatch --branch master --status success \
    -L 40 --json databaseId,headSha,createdAt)"
  # Master is tested on a schedule that can start hours late (corpus PR 1828), so its head may have no green run yet.
  head="$(git -C "$corpus" rev-parse "$ref")"
  if ! python3 -c 'import json, sys; sys.exit(0 if any(r["headSha"] == sys.argv[1] for a in sys.argv[2:]
for r in json.loads(a)) else 1)' "$head" "$nightly" "$byhand"; then
    echo "no green full master run on ${head:0:12}: start one with gh workflow run ci.yml -R $repo --ref master" >&2
  fi
  # Both lists merged, newest created first.
  while read -r id sha; do
    [ -n "$id" ] || continue
    if [ "$sha" = "$pin" ] || ! git -C "$corpus" cat-file -e "$sha^{commit}" 2>/dev/null \
      || ! git -C "$corpus" merge-base --is-ancestor "$pin" "$sha" \
      || ! git -C "$corpus" merge-base --is-ancestor "$sha" "$ref"; then
      echo "run $id: commit ${sha:0:12} is not on master after the pin, skipped" >&2
      continue
    fi
    if CORPUS_BUMP_NO_FETCH=1 CORPUS_BUMP_CORPUS="$corpus" CORPUS_BUMP_GH="$gh" \
      bash "$here/corpus_bump.sh" --dry-run "$id" >&2; then
      printf 'run=%s\nsha=%s\n' "$id" "$sha"
      return 0
    fi
    echo "run $id: refused by the bump checks, skipped" >&2
  done < <(python3 -c '
import json, sys
runs = [r for a in sys.argv[1:] for r in json.loads(a)]
for r in sorted(runs, key=lambda r: r["createdAt"], reverse=True):
    print(r["databaseId"], r["headSha"])' "$push" "$nightly" "$byhand")
  echo "no green corpus run after the pin ${pin:0:12}" >&2
}

# The number of test cases of a JUnit file (`-` reads standard input).
junit_cases() {
  python3 -c '
import sys, xml.etree.ElementTree as ET
src = sys.stdin if sys.argv[1] == "-" else sys.argv[1]
print(sum(1 for _ in ET.parse(src).iter("testcase")))' "$1"
}

# The paths a bump may change, and why any other is refused.
allowed() {
  case "$1" in
    corpus | oracle/* | "$harness" | metrics/*/not-passing*.txt | metrics/awaiting-pending.txt | metrics/awaiting-pending-removal.txt) return 0 ;;
  esac
  removed "$1"
}

# Whether the awaiting check of this bump removed an assumption by itself and changed path $1 (its `  applied: ` lines
# in OUT/awaiting.txt, ADR-081 decision 3); docs/probes-needed.md is regenerated after such a removal.
removed() {
  local log="${out:-}/awaiting.txt"
  [ -n "${out:-}" ] && [ -f "$log" ] && grep -q "^  applied: " "$log" || return 1
  [ "$1" = docs/probes-needed.md ] || grep -qxF "  applied: $1" "$log"
}

# Whether the working tree changed file $2 of repository $1 against HEAD (staged or not: the bot commits the whole
# file) only in its citation tokens by name (tools/citations_only.py).
citations_only() { # repository, path
  git -C "$1" diff HEAD -U0 --no-color -- "$2" | python3 "$here/citations_only.py"
}

commit_bump() { # repository, commit, run
  local r="$1" sha="$2" run="$3" bad=0 path cited=() tables=() table_rc
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || die "commit $sha is not a full commit id"
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    # A table derived from corpus files (tools/corpus_tables.sh, regenerated by the bump's step 6e) is taken only when
    # its generator test passes without UPDATE_GOLDEN: the file is what the new pin generates, never a hand edit.
    table_rc=0
    bash "$here/corpus_tables.sh" check "$r" "$path" || table_rc=$?
    case "$table_rc" in
      0) tables+=("$path"); continue ;;
      1) echo "corpus bump bot: $path is not what its generator writes for the new pin (tools/corpus_tables.sh)" >&2; bad=1; continue ;;
    esac
    case "$path" in
      metrics/*/not-passing*.txt) ;;
      # ADR-081: the serving-pending list; --update-awaiting-pending adds an id only at a new pin.
      metrics/awaiting-pending.txt) ;;
      # ADR-081 decision 3 (owner, 2026-12-13): the landed assumptions the tool cannot remove; the bump lists them.
      metrics/awaiting-pending-removal.txt) ;;
      # A strict-list line of a case the corpus rename map renamed moves to the new key (ADR-065 amendment 1); a line
      # added to that list makes --list-changes below exit 3.
      metrics/*/strict-order-not-run.txt) ;;
      # The strict-order list names its codeunits by token (al-test-cli strict_order.rs), a neighbor folder its PINNED
      # cases (tests/neighbors/README.md): rewritten like a citation.
      metrics/strict-order-codeunits.txt | tests/neighbors/*/differences.tsv | crates/* | docs/*)
        allowed "$path" || { citations_only "$r" "$path" && cited+=("$path"); } || { echo "corpus bump bot: $path changed in a line without a citation token: a bump rewrites only citations there" >&2; bad=1; } ;;
      metrics/*) echo "corpus bump bot: $path changed: a bump writes no file under metrics/ but the not-passing and strict-order lists" >&2; bad=1 ;;
      *) allowed "$path" || { echo "corpus bump bot: $path is not part of a corpus bump" >&2; bad=1; } ;;
    esac
  done < <(git -C "$r" status --porcelain=v1 -uall --ignore-submodules=none | cut -c4-)
  [ "$bad" = 0 ] || die "paths outside the bump changed; nothing committed"
  # Never weaken an oracle (CLAUDE.md hard rule 2): no JUnit file of oracle/ may lose cases.
  local f was is
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    was="$(git -C "$r" show "HEAD:$f" 2>/dev/null | junit_cases -)" || was=0
    is="$(junit_cases "$r/$f" 2>/dev/null)" || is=0
    if [ "$is" -lt "$was" ]; then
      echo "corpus bump bot: $f has $is cases, $was before: an oracle never shrinks in a bump" >&2
      bad=1
    fi
  done < <(git -C "$r" ls-files -- 'oracle/*.xml')
  [ "$bad" = 0 ] || die "an oracle file lost cases; nothing committed"
  # ADR-065: a list line for a case HEAD's oracle had is a regression, never the bot's to add. Run on every bump, not
  # only when a list changed: a passing case the rename map sends to no oracle changes no list (exit 4, ADR-065
  # amendment 1, item 2).
  local cli="${CORPUS_BUMP_BOT_CLI:-$r/target/release/al-test-cli}" changes
  local loss=()
  if [ -n "${out:-}" ]; then
    # Owner rule (ADR-081): a true pass never becomes failed or not run in a bump. `keep` lets the diff run end in any
    # exit code (a plain regression is reported in the body), so the blocking losses of its pass-loss table stop the
    # commit here, and so does a run without the old pin's report (--all-versions names it pass-rate-<major>.json):
    # without it the pass-loss check would silently not run.
    [ -f "$out/before/pass-rate-27.json" ] || die "$out/before/pass-rate-27.json is missing: the pass-loss check cannot run; nothing committed"
    # `keep` writes both files of the diff run whatever its exit code: one missing is a broken run, never a clean one.
    [ -f "$out/diff.txt" ] && [ -r "$out/diff.txt" ] || die "$out/diff.txt is missing or unreadable: the pass-loss check cannot run; nothing committed"
    local diff_code
    diff_code="$(cat "$out/diff.code" 2>/dev/null)" && [[ "$diff_code" =~ ^[0-9]+$ ]] || die "$out/diff.code is missing or not a number: the --baseline-diff run is unknown; nothing committed"
    [ "$diff_code" -le 1 ] || die "the --baseline-diff run exited above 1 (setup error, $out/diff.txt); nothing committed"
    # The table line of each of BC 27, 28 and 29 must be there (tools/pass-loss-line.ere, one pattern for the bump
    # tooling): a wording change of the table must stop the bump, not pass it. Exit 3: a table is missing, 1: a loss.
    local gate_rc=0
    python3 "$here/pass_loss_gate.py" "$out/diff.txt" 27 28 29 || gate_rc=$?
    case "$gate_rc" in
      0) ;;
      1) die "a pass the pin does not show wrong became failed or not run (table above): a bump never takes one; nothing committed" ;;
      *) die "the pass-loss tables of BC 27, 28 and 29 are not all in $out/diff.txt (above); nothing committed" ;;
    esac
    loss=(--pass-loss-before "$out/before/pass-rate.json" --pass-loss-awaiting "$out/awaiting.txt")
  fi
  changes="$("$cli" --root "$r" --list-changes HEAD "${loss[@]}" 2>&1)" || {
    printf '%s\n' "$changes" >&2
    die "a not-passing list gained a line for a case the base oracle had (a regression; exit 6 with the pin moved, 5: a pass the pin does not show wrong, ADR-081), a strict-order list gained a line, or the rename map sends a passing case to no oracle; nothing committed"
  }
  local now
  now="$(git -C "$r/corpus" rev-parse HEAD)"
  [ "$now" = "$sha" ] || die "the corpus submodule is at ${now:0:12}, not at the target ${sha:0:12}; nothing committed"
  grep -q "^corpus_commit = \"$sha\"" "$r/oracle/oracle.toml" || die "oracle/oracle.toml does not pin ${sha:0:12}; nothing committed"
  git -C "$r" add -- corpus oracle
  git -C "$r" add -A -- 'metrics/*/not-passing*.txt' 2>/dev/null || true
  git -C "$r" add -A -- 'metrics/*/strict-order-not-run.txt' 2>/dev/null || true
  git -C "$r" add -A -- metrics/awaiting-pending.txt metrics/awaiting-pending-removal.txt 2>/dev/null || true
  # ADR-081 decision 3: the files of the assumptions the awaiting check removed by itself.
  if removed docs/probes-needed.md; then
    git -C "$r" add -A -- docs/probes-needed.md $(sed -n 's/^  applied: //p' "$out/awaiting.txt")
  fi
  [ ! -e "$r/$harness" ] || git -C "$r" add -- "$harness"
  # The citations the bump rewrote (checked above: every changed line holds a token).
  [ "${#cited[@]}" = 0 ] || git -C "$r" add -- "${cited[@]}"
  # The tables derived from corpus files (checked above against their generator).
  [ "${#tables[@]}" = 0 ] || git -C "$r" add -- "${tables[@]}"
  if git -C "$r" diff --cached --quiet; then
    echo "corpus bump bot: nothing to commit" >&2
    return 0
  fi
  git -C "$r" -c user.name="${CORPUS_BUMP_BOT_NAME:-github-actions[bot]}" \
    -c user.email="${CORPUS_BUMP_BOT_EMAIL:-41898282+github-actions[bot]@users.noreply.github.com}" \
    commit -q -m "Corpus bump to master ${sha:0:12} (bump bot)" \
    -m "Pin, oracle, harness counts and not-passing lists from corpus run $run, made by tools/corpus_bump_bot.sh. The lists gained lines only for cases new in the oracle and lost the lines of stale cases (ADR-065)."
  echo "committed $(git -C "$r" rev-parse --short HEAD)"
}

# Runs a command, keeps its output in OUT/NAME.txt and its exit code in OUT/NAME.code; never fails.
keep() { # name, command...
  local name="$1" code=0
  shift
  "$@" > "$out/$name.txt" 2>&1 || code=$?
  echo "$code" > "$out/$name.code"
  echo "$name: exit $code"
}

bump() { # run, out
  local run="$1" sha old
  out="$2"
  mkdir -p "$out/before" "$out/after"
  cd "$root"
  [ -z "$(git status --porcelain=v1 -uall --ignore-submodules=none)" ] || die "the checkout has changes"
  old="$(pin_of "$root")"
  cargo build --release -q -p al-test-cli
  # The outcomes on the old pin, to tell new failures from old ones, and its flagged passes for the pass-loss table
  # (ADR-081).
  keep before ./target/release/al-test-cli --root . --all-versions --require-dotnet --no-ratchet --junit "$out/before/runtime-junit.xml" \
    --json "$out/before/pass-rate.json"
  CORPUS_BUMP_LISTS=0 bash "$here/corpus_bump.sh" "$run" 2>&1 | tee "$out/bump.log"
  sha="$(git -C corpus rev-parse HEAD)"
  python3 -c '
import json, sys
json.dump({"sha": sys.argv[1], "old": sys.argv[2], "run": sys.argv[3], "repo": sys.argv[4]}, open(sys.argv[5], "w"))' \
    "$sha" "$old" "$run" "$repo" "$out/meta.json"
  git -C corpus log --first-parent --format='%h %s' "$old..$sha" > "$out/corpus-log.txt" || true
  cargo build --release -q -p al-test-cli
  # ADR-081: wrong values block, landed entries whose tests all pass are removed by the tool when that is automatic
  # (else their edits are printed), tests not run yet are serving pending (per area, kept in
  # metrics/awaiting-pending.txt, which this new pin may extend; the workflow updates one runner issue per area from
  # OUT/awaiting.txt once the bump pull request is open).
  # It runs before the diff: the pass-loss table reads its BLOCK verdicts, the assumptions the new pin contradicts
  # (--pass-loss-awaiting, ADR-081 decision 1).
  keep awaiting ./target/release/al-test-cli --root . --awaiting-assumptions --update-awaiting-pending --apply-removals
  if grep -q "^  applied: " "$out/awaiting.txt"; then
    # The removed entries leave the registry: rebuild, then regenerate the table of docs/probes-needed.md.
    cargo build --release -q -p al-test-cli
    keep assumptions-doc ./target/release/al-test-cli --root . --assumptions-doc
  fi
  # The outcomes on the new pin against the not-passing lists (ADR-065). The same run lists the new cases that do not
  # pass and deletes the stale lines; a regression exits 1, stays out of the lists and is reported in the body.
  keep diff ./target/release/al-test-cli --root . --all-versions --require-dotnet --baseline-diff \
    --list-new-cases HEAD --prune-not-passing --junit "$out/after/runtime-junit.xml" \
    --pass-loss-before "$out/before/pass-rate.json" --pass-loss-awaiting "$out/awaiting.txt"
  keep gates cargo test -q -p al-test-cli --test gate_completeness
  keep harness cargo test -q --release -p al-test-cli --test corpus_harness
  keep golden cargo test -q --release -p al-test-cli --test corpus_resolve_deps -- --ignored
  python3 -I "$here/corpus_bump_report.py" "$out" > "$out/body.md"
  commit_bump "$root" "$sha" "$run"
}

case "${1:-}" in
  find) [ $# = 1 ] || usage; find_run ;;
  bump) [ $# = 3 ] || usage; [[ "$2" =~ ^[0-9]+$ ]] || usage; bump "$2" "$3" ;;
  commit) [ $# = 4 ] || usage; commit_bump "$2" "$3" "$4" ;;
  *) usage ;;
esac

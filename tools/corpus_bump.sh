#!/usr/bin/env bash
# Bump the corpus to the commit of a green corpus CI run, in one command (issue 44). The steps are the
# ones oracle/README.md describes ("To bump"):
#   1. check the run: completed and green (or the nightly exception of ADR-077), its results manifest (ADR-077,
#      tools/corpus_bump_provenance.py), and its head commit on the corpus branch master (the default
#      branch; it moves only through a pull request from al-runtime-rs-staging, merged with a merge commit);
#      when a merge commit brought the commit into master, that merge must hold exactly the commit's files;
#   2. find the artifacts, download them and check their provenance (ADR-077): per leg (27.5, 28.5, 29.0) two or more
#      named junit-test-results-<leg>, each holding one JUnit file of tools/corpus_bump_suites.py: the oracle
#      (junit-al-language.xml), the OnPrem file and one per other corpus CI job (OnPrem DotNet, TestLibraries,
#      Isolation Disabled, TryWrites, Install Session, GetUrl, ...);
#   3. move the corpus submodule to the run's commit;
#   4. copy the XML of each artifact downloaded in step 2 unchanged to oracle/<major>/<oracle file of its row>
#      (junit.xml, junit-onprem.xml, ...);
#   5. write the new pin, run and artifact ids into oracle/oracle.toml and oracle/README.md;
#   6. build release, rewrite the citations by name of crates/, docs/ and metrics/strict-order-codeunits.txt to the
#      new pin (al-test-cli --rewrite-citations OLD), regenerate the tables derived from corpus files
#      (tools/corpus_tables.sh regenerate: catalog/signatures.txt, builtin_ids.rs, windows_language_rows.rs,
#      conv/rows.rs; also with CORPUS_BUMP_LISTS=0) and rebuild, then update the not-passing lists (ADR-065): lines for the new
#      oracle cases that do not pass (--list-new-cases HEAD), stale lines deleted (--prune-not-passing); al-test-cli
#      exits 1 on a regression and on a case the corpus rename map renamed that passed and does not pass now (ADR-065
#      amendment 1). Before the list passes: the assumptions whose awaited corpus pin is now in the corpus
#      (al-test-cli --awaiting-assumptions --update-awaiting-pending --apply-removals: wrong values, entries removed by
#      the tool or edits to apply by hand, and the awaited tests that do not run yet, per area, kept in
#      metrics/awaiting-pending.txt, with one runner issue per area, tools/corpus_bump_area_issues.py, whose command
#      it prints for after the commit; an entry whose removal the tool cannot apply is no failure: it goes to
#      the same file (as a pending-removal row), with an area issue of its own, and the script prints its count and how it
#      moved, tools/pending_removal_step.sh). The last list pass also prints the pass-loss table (ADR-081: the passes of the
#      old pin each version lost, from the old pin's pass-rate report written before the pin moved; a lost pass blocks
#      unless it is a flagged pass of an assumption the awaiting check blocks), then checks the list lines as the bot does (al-test-cli --list-changes HEAD);
#   7. write the new case counts into crates/al-test-cli/tests/corpus_harness.rs.
# It never edits a JUnit file, and edits docs/probes-needed.md only to regenerate its table after an automatic removal
# of an awaited assumption (awaiting_check): it prints the corpus files added
# since the old pin, and the number of table rows of probes-needed before and after, so the person
# running it can strike the rows the new probes settle.
#
#   tools/corpus_bump.sh [--dry-run] [--windows-run N] RUN_ID
#   tools/corpus_bump.sh [--dry-run] [--body FILE] --from-pr N[,N...]
#
# --dry-run checks the run and prints what it would do, changing nothing.
# --windows-run N records the BC 28 isolation oracle from the corpus Windows nightly run N
# (tools/record_windows_oracle.sh) right after the pin moved. Needed when the new pin changes the isolation probe app:
# the old pin's pass-rate report reads the old isolation oracle, the list passes the new one. In a dry run the
# recording is a dry run against the run's commit.
# --from-pr (owner decision 2026-11-05) does not wait for the corpus master run: the pin moves to the merge commit of
# the given corpus pull requests, and the oracle is the current oracle with the codeunits each pull request's own CI
# run ran replaced by that run's results (tools/corpus_bump_pr.py lists when it refuses). Steps 6 and 7 are the same.
# --body FILE writes the bump pull request body (which corpus runs the oracle came from) to FILE.
# A bump from a run (not --from-pr) also passes the provenance checks of ADR-077 (tools/corpus_bump_provenance.py): the
# run is green or the nightly exception, its results manifest is of its latest attempt, and its JUnit files pass the
# checks of decision 5. They run in a dry run too, on the downloaded files.
# For tests: CORPUS_BUMP_GH (the gh to call), CORPUS_BUMP_CORPUS (the corpus repository),
# CORPUS_BUMP_NO_FETCH=1 (do not fetch the corpus branch), CORPUS_BUMP_LISTS=0 (do not update the not-passing lists),
# CORPUS_BUMP_RECORD_WINDOWS (the script --windows-run calls),
# CORPUS_BUMP_PIN (the old pin, default the corpus commit HEAD pins) and CORPUS_BUMP_ORACLE (the oracle folder the
# provenance checks compare with, default oracle/).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(dirname "$here")"
gh="${CORPUS_BUMP_GH:-gh}"
corpus="${CORPUS_BUMP_CORPUS:-$root/corpus}"
repo="aldevtools/BusinessCentral.AL.Language.Tests"
branch="master"
legs="27.5 28.5 29.0"

usage() { echo "usage: tools/corpus_bump.sh [--dry-run] [--windows-run N] RUN_ID | [--dry-run] [--body FILE] --from-pr N[,N...]" >&2; exit 2; }
die() { echo "corpus_bump: refused: $*" >&2; exit 1; }
# A setup error of al-test-cli (its output in $1) that is a suite oracle recorded for an older corpus commit whose app
# the pin changed (src/pin.rs): the isolation probe's oracle comes from the corpus Windows nightly, which this script
# does not read, so point to the tool that records it. Prints nothing for any other error.
explain_setup_error() {
  printf '%s\n' "$1" | grep -q "the oracle is recorded for corpus commit" || return 0
  echo "a suite oracle is recorded for an older corpus commit whose app the pin changed (above)." >&2
  if printf '%s\n' "$1" | grep -q "tests/al-language-isolation-probe/"; then
    echo "the isolation suites take their oracle from the corpus Windows nightly: record it with" >&2
    echo "  tools/record_windows_oracle.sh [--dry-run] RUN_ID   (a green 'Nightly Windows' run whose commit is an ancestor of the pin)" >&2
    echo "then run this bump again." >&2
  fi
}

dry=0
run=""
prs=""
body=""
wrun=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --from-pr) [ $# -ge 2 ] || usage; prs="$2"; shift ;;
    --from-pr=*) prs="${1#--from-pr=}" ;;
    --body) [ $# -ge 2 ] || usage; body="$2"; shift ;;
    --windows-run) [ $# -ge 2 ] || usage; wrun="$2"; shift ;;
    -*) usage ;;
    *) [ -z "$run" ] || usage; run="$1" ;;
  esac
  shift
done
if [ -n "$prs" ]; then
  [ -z "$run" ] || usage
  [ -z "$wrun" ] || usage
  [[ "$prs" =~ ^[0-9]+(,[0-9]+)*$ ]] || usage
else
  [ -z "$body" ] || usage
  [ -n "$run" ] || usage
  [[ "$run" =~ ^[0-9]+$ ]] || usage
  [ -z "$wrun" ] || [[ "$wrun" =~ ^[0-9]+$ ]] || usage
fi
# The isolation oracle of --windows-run. Arguments: those of tools/record_windows_oracle.sh before the run id.
record_windows() {
  [ -n "$wrun" ] || return 0
  RECORD_WINDOWS_ORACLE_GH="${RECORD_WINDOWS_ORACLE_GH:-$gh}" \
    bash "${CORPUS_BUMP_RECORD_WINDOWS:-$here/record_windows_oracle.sh}" "$@" "$wrun" \
    || die "recording the isolation oracle from Windows run $wrun failed (above)"
}

probe_rows() { grep -c '^| ' "$root/docs/probes-needed.md" || true; }
# ADR-081: the pass-rate report of the old pin, written before the pin moves. Its flagged passes tell the true passes
# among the passes a version loses (al-test-cli --pass-loss-before, pass_loss.rs). Not with CORPUS_BUMP_LISTS=0 (no
# list pass reads it).
before=""
old_pin_report() {
  [ "${CORPUS_BUMP_LISTS:-1}" != 0 ] || return 0
  local dir rc=0 major
  dir="$(mktemp -d)"
  (cd "$root" && cargo build --release -q) || die "cargo build --release failed (output above)"
  echo "the pass-rate report of the old pin (for the pass-loss table):"
  local fetched
  fetched="$("$root/target/release/al-test-cli" --root "$root" --all-versions --fetch-deps 2>&1)" \
    || { printf '%s\n' "$fetched" >&2; explain_setup_error "$fetched"; die "al-test-cli --all-versions --fetch-deps at the old pin failed (above)"; }
  "$root/target/release/al-test-cli" --root "$root" --all-versions --no-ratchet --json "$dir/pass-rate.json" \
    >/dev/null 2>&1 || rc=$?
  [ "$rc" -le 1 ] || die "the pass-rate run of the old pin failed (exit $rc)"
  for major in 27 28 29; do
    [ -f "$dir/pass-rate-$major.json" ] || die "the pass-rate run of the old pin wrote no $dir/pass-rate-$major.json"
  done
  before="$dir/pass-rate.json"
}
# The runtime's harness totals leave out the cases real BC skipped (BC 27 lists O_Database_CopyCompany as <skipped/>):
# 14975 JUnit cases were 14974 runtime cases in bump 27. The oracle README keeps the JUnit count (cases()).
run_cases() { python3 - "$1" <<'PY'
import sys, xml.etree.ElementTree as ET
n = sum(1 for c in ET.parse(sys.argv[1]).iter("testcase")
        if c.get("name") != "OnRun" and c.find("skipped") is None)
print(n)
PY
}
# Steps 6 and 7, the same for both modes. Argument: where the oracle came from (for the last line).
finish() {
# 6. The not-passing lists (ADR-065). The base is HEAD, the commit before the bump: a line is added only for a case its
# oracle did not have, and a case it had that does not pass is a regression (exit 1).
cd "$root"
cargo build --release -q
# 6d. The citations by name in crates/ and docs/ (ADR-065 amendment 2): rewritten from the old pin to the new one by
# object id and the rename map. A citation of a test the map splits or removes is printed as "not rewritten" and left;
# the citations test (crates/al-test-cli/tests/suite/citations.rs) fails until it is cited by hand. It runs before the
# first list pass: metrics/strict-order-codeunits.txt holds citations by name, and a list pass reads it.
echo "citations by name:"
./target/release/al-test-cli --root . --rewrite-citations "$old" 2>&1 | sed 's/^/  /' \
  || echo "  WARNING: the citation rewrite failed (lines above)"
# 6e. The tables the runtime derives from corpus files (tools/corpus_tables.sh: the builtin catalog and its ids, the
# Windows language rows, the conversion matrix), written for the new pin and rebuilt, in both modes and for the bump
# bot too (CORPUS_BUMP_LISTS=0): the awaiting check and every list pass after this read the new pin's values. After
# the citation rewrite, so the rewrite cannot change a generated file. They belong in the bump commit.
echo "the tables derived from corpus files:"
bash "$here/corpus_tables.sh" regenerate "$root" || die "regenerating the tables derived from corpus files failed (output above)"
cargo build --release -q
# Problems that need a person are collected and printed at the end as a to-do list; the script exits 1 after the
# last step then, never in the middle (a bump that stops at the first one leaves the rest undone).
todo=()
# The pass-loss tables of the last list pass, and the per-area pending lines of the awaiting check (ADR-081).
loss_file="$(mktemp)"
pending_file="$(mktemp)"
# 6b. The assumptions that waited for a corpus pin now in the corpus (Info::awaiting in
# crates/al-builtins/src/assumptions.rs), ADR-081: a wrong value blocks (fix the code); when every awaited test passes
# --apply-removals removes the entry by itself when its removal is automatic (awaiting_remove.rs: the entry sets
# awaited_cover_gates and is named only by one-line marks and citation tokens); else it prints the edits and why, and
# the check fails; awaited tests that do not run yet are serving pending: the entry stays,
# metrics/awaiting-pending.txt lists it (only a bump adds a line); a removal the tool cannot apply changes no test result
# and does not fail: a row of metrics/awaiting-pending.txt lists it (owner, 2026-12-13); tools/corpus_bump_area_issues.py opens
# and updates one runner issue per area from the "pending-serve <area>:" lines, after the bump commits (the
# script prints the command; the bot path, CORPUS_BUMP_LISTS=0, runs it in its workflow once the pull request is
# open). It runs before the list passes: their pass-loss tables read its BLOCK verdicts, the assumptions the new pin
# contradicts (--pass-loss-awaiting, ADR-081 decision 1). Without the list step (CORPUS_BUMP_LISTS=0, the bot) it does
# not run here at all: the bot (tools/corpus_bump_bot.sh) runs it once, keeps its log through the commit (its
# `applied:` paths authorize the removed files). A BLOCK verdict does not stop the bot: the pull request body lists it
# and the pull request's CI goes red on the wrong value.
awaiting_check() {
  echo "assumptions waiting for a corpus pin:"
  local awaiting_rc=0
  ./target/release/al-test-cli --root . --awaiting-assumptions --update-awaiting-pending --apply-removals >"$pending_file" 2>&1 || awaiting_rc=$?
  grep -E "^(assumption |warning: assumption |awaiting assumptions: |  edit: |  cannot: |  applied: |  the bump tool |metrics/awaiting-pending)" "$pending_file" | sed 's/^/  /' || true
  if [ "$awaiting_rc" != 0 ]; then
    todo+=("assumptions: fix the code of each wrong value, apply the printed edits of each assumption the bump tool cannot remove by itself (above)")
  fi
  if grep -q "^  applied: " "$pending_file"; then
    # The removed entries leave the registry: rebuild, then regenerate the table of docs/probes-needed.md from it.
    cargo build --release -q
    ./target/release/al-test-cli --root . --assumptions-doc
    echo "add to the bump commit: docs/probes-needed.md $(sed -n 's/^  applied: //p' "$pending_file" | tr '\n' ' ')"
  fi
}
# One pass over the three BC versions. Arguments: extra al-test-cli flags. Prints the lines of the lists; when the
# check exits 1 (a regression or a case without an outcome) it prints the whole output first, so the cases are named.
# An exit above 1 is a setup error and stops the bump. Sets list_rc to 1 when a version still has a problem.
list_pass() {
  local major out rc
  local loss=()
  [ -z "$before" ] || loss=(--pass-loss-before "$before" --pass-loss-awaiting "$pending_file")
  list_rc=0
  : > "$loss_file"
  for major in 27 28 29; do
    rc=0
    out="$(./target/release/al-test-cli --root . --baseline-diff "${loss[@]}" "$@" --bc-version "$major" 2>&1)" || rc=$?
    printf '%s\n' "$out" | grep -E "^BC [0-9.]+[: ]" || true
    printf '%s\n' "$out" | sed -n '/^Pass loss, BC /,/^$/p' >> "$loss_file"
    if [ "$rc" -gt 1 ]; then printf '%s\n' "$out" >&2; explain_setup_error "$out"; die "not-passing lists for BC $major (exit $rc)"; fi
    if [ "$rc" = 1 ]; then
      printf '%s\n' "$out" | grep -vE "^BC [0-9.]+[: ]" || true
      list_rc=1
    fi
  done
}
# CORPUS_BUMP_LISTS=0 leaves the lists, the golden files of corpus_resolve_deps and the gate check alone: the bump bot
# (tools/corpus_bump_bot.sh) does them in its own run. The tables derived from corpus files are written above (6e) for
# both.
if [ "${CORPUS_BUMP_LISTS:-1}" != 0 ]; then
  # Microsoft's apps come only from the builds oracle/oracle.toml pins, read from the artifact cache (ADR-013 amendment
  # of 2026-11-10: the corpus tree holds none and its .alpackages is not searched). Fill the cache before the lists and
  # the golden files: a list pass on a cache without them would record every case that needs a Microsoft app.
  echo "fetching Microsoft's apps of the pinned builds into the artifact cache:"
  fetch_log="$(mktemp)"
  ./target/release/al-test-cli --root . --all-versions --fetch-deps 2>&1 | tee "$fetch_log" \
    || { explain_setup_error "$(cat "$fetch_log")"; rm -f "$fetch_log"; die "./target/release/al-test-cli --root . --all-versions --fetch-deps failed (output above: the artifact feed, or the oracle and the pin disagree). Nothing was listed and no golden file was written. Run again when it passes"; }
  rm -f "$fetch_log"
  awaiting_check

  # Lines for the new cases that do not pass, stale lines deleted. A pass that exits 1 is not final: the golden files
  # below change what the runtime compiles, so the lists are pruned again after them.
  list_pass --list-new-cases HEAD --prune-not-passing

  # 6a. The golden files of corpus_resolve_deps (pinned_columns.rs, expected-unresolved.txt), which need Microsoft's
  # apps: regenerated here, so the pull request does not fail on stale ones. They belong in the bump commit. (The
  # tables derived from corpus files alone were written in 6e, before the first list pass.)
  # The tests read Microsoft's apps of the pinned BC 27 build from the cache and fail before they write when the
  # System app or Base Application is not loaded: a golden file written without them would list every Microsoft
  # reference as unresolved and then agree with itself.
  golden_build="$(python3 - "$root/oracle/oracle.toml" <<'PY'
import sys, tomllib
with open(sys.argv[1], "rb") as f:
    versions = tomllib.load(f)["version"]
print(min(versions, key=lambda v: v["major"]).get("bc_build", "no pinned build"))
PY
)"
  echo "regenerating the golden files (corpus_resolve_deps) against Microsoft's apps of BC build $golden_build:"
  UPDATE_GOLDEN=1 cargo test --release -q -p al-test-cli --test corpus_resolve_deps -- --ignored \
    || die "regenerating the golden files failed (output above)"
  echo "golden files generated against BC build $golden_build"
  golden="crates/al-builtins/src/pinned_columns.rs crates/al-sema/tests/expected-unresolved.txt"
  # shellcheck disable=SC2086
  git -C "$root" diff --stat -- $golden
  echo "add to the bump commit: $golden"
  cargo build --release -q
  list_pass --prune-not-passing
  if [ -n "$before" ]; then
    echo "pass-loss table (ADR-081; the blocking losses must be 0: a flagged pass may go only for an assumption the awaiting check blocks):"
    sed 's/^/  /' "$loss_file"
    if ! python3 "$here/pass_loss_gate.py" "$loss_file" >/dev/null 2>&1; then
      todo+=("pass loss: a pass the pin does not show wrong became failed or not run (table above); a bump never takes one (ADR-081)")
    fi
  fi
  # ADR-081 decision 1b: the bot's commit gate on the list lines, here for the lines a person adds by hand. The pin
  # moves, so a line for a case the base oracle had exits 6 (5: it hides a pass the pin does not show wrong).
  if [ -n "$before" ]; then
    changes_rc=0
    loss=(--pass-loss-before "$before" --pass-loss-awaiting "$pending_file")
    changes_out="$(./target/release/al-test-cli --root . --list-changes HEAD "${loss[@]}" 2>&1)" || changes_rc=$?
    if [ "$changes_rc" != 0 ]; then
      printf '%s\n' "$changes_out" | sed 's/^/  /'
      todo+=("the list lines (--list-changes HEAD exits $changes_rc, above): a bump adds lines only for new cases, never one that hides a lost pass (ADR-081 decision 1b)")
    fi
  fi
  if [ "$list_rc" = 1 ]; then
    todo+=("the not-passing lists: fix each regression and each case without an outcome listed above (the bump added no line for them)")
  fi

  # 6c. The version gates: a new `#if BC28PLUS` file needs a gate that cites it. Never extended here.
  gates_out="$(cargo test -q -p al-version 2>&1)" || {
    printf '%s\n' "$gates_out"
    echo "files with a guard above the floor and no gate:"
    printf '%s\n' "$gates_out" | sed -n '/corpus guards with no gate/,/^$/p' | grep -E "\(BC[0-9]+(_[0-9]+)?PLUS\)" | sed 's/^/  /' || true
    todo+=("version gates: extend a Gate in crates/al-version/src/gates.rs (its evidence list) for each file above, then cargo test -p al-version")
  }
fi

if [ "${CORPUS_BUMP_LISTS:-1}" != 0 ]; then
  echo "serving pending, per area (one runner issue per area):"
  grep -E "^pending-serve " "$pending_file" | sed 's/^/  /' || echo "  none"
fi
# The pending removals (ADR-081 decision 3, owner 2026-12-13): their count and how it moved since the last bump. A count
# that grew at this bump and at the one before waits for the owner.
removal_report=""
if [ "${CORPUS_BUMP_LISTS:-1}" != 0 ]; then
  removal_rc=0
  removal_report="$("$here/pending_removal_step.sh" "$root")" || removal_rc=$?
  echo "pending removal (landed assumptions the bump tool cannot remove by itself; one runner issue per area):"
  grep -E "^pending-remove " "$pending_file" | sed 's/^/  /' || echo "  none"
  printf '%s\n' "$removal_report" | sed 's/^/  /'
  case "$removal_rc" in
    0) ;;
    3) todo+=("ask the owner before landing: the pending-removal count grew at this bump and at the one before (above)") ;;
    *) todo+=("the pending-removal count failed (above): fetch the full history (git fetch --unshallow) and rerun tools/pending_removal_step.sh") ;;
  esac
fi
if [ "${CORPUS_BUMP_LISTS:-1}" != 0 ]; then
  # The area issues follow only a committed bump (ADR-081 decision 2): keep the output, print the command.
  kept="$HOME/.cache/al-runtime/corpus-bump/awaiting-${sha:0:12}.txt"
  mkdir -p "${kept%/*}" && cp "$pending_file" "$kept"
  echo "after the bump commit, update the area issues and link them in the removal list (commit the list): python3 -I tools/corpus_bump_area_issues.py --link metrics/awaiting-pending.txt --pin $sha $kept"
fi
if [ -n "$body" ] && [ -f "$body" ]; then
  {
    echo
    echo "## Pass loss (ADR-081)"
    echo
    if [ -n "$before" ]; then sed 's/^/    /' "$loss_file"; else echo "not measured (CORPUS_BUMP_LISTS=0)"; fi
    echo
    echo "## Serving pending, per area (ADR-081)"
    echo
    grep -E "^pending-serve " "$pending_file" | sed 's/^/- /' || echo "none"
    echo
    echo "## Pending removal (ADR-081)"
    echo
    printf '%s\n' "$removal_report"
    grep -E "^pending-remove " "$pending_file" | sed 's/^/- /' || true
  } >> "$body"
fi
rm -f "$loss_file" "$pending_file"

# 7. The harness counts: totals per major and the BC 29 area totals the harness asserts.
dir="$(mktemp -d)"
./target/release/al-test-cli --root . --all-versions --no-deps --json "$dir/pass-rate.json" >/dev/null 2>&1 || true
hargs=()
for leg in $legs; do
  major="${leg%%.*}"
  hargs+=("$major" 0 0 "$(run_cases "$root/oracle/$major/junit.xml")" "$(run_cases "$root/oracle/$major/junit-onprem.xml")")
done
python3 -I "$here/corpus_bump_harness.py" "$root" "$dir" "$old" "$sha" "${hargs[@]}"
rm -rf "$dir"
echo "docs/probes-needed.md table rows after: $(probe_rows) (strike the rows the new probes settle by hand)"
echo "bumped to $sha from $1; review git diff and open the pull request (its CI is the gate)"
if [ "${#todo[@]}" -gt 0 ]; then
  echo "TO DO before the pull request (the bump is not finished):" >&2
  printf '  - %s\n' "${todo[@]}" >&2
  exit 1
fi
}

# The PR-results bump (--from-pr): tools/corpus_bump_pr.py checks, merges the oracle, moves the pin; then steps 6 and 7.
if [ -n "$prs" ]; then
  echo "docs/probes-needed.md table rows before: $(probe_rows)"
  pargs=(--root "$root" --prs "$prs")
  [ "$dry" = 0 ] || pargs+=(--dry-run)
  [ -z "$body" ] || pargs+=(--body "$body")
  [ "$dry" = 1 ] || old_pin_report
  python3 -I "$here/corpus_bump_pr.py" "${pargs[@]}" || exit $?
  [ "$dry" = 0 ] || exit 0
  old="$(git -C "$root" ls-tree HEAD corpus | awk '{print $3}')"
  sha="$(git -C "$corpus" rev-parse HEAD)"
  finish "corpus PR(s) $prs (a PR-results bump)"
  exit 0
fi

# 1. The run: its commit on master (the corpus fetched first: the provenance checks below read the run's commit and the
# nightly runs' commits), then green (or the nightly exception) and its results manifest, ADR-077
# (tools/corpus_bump_provenance.py run).
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
"$gh" run view "$run" -R "$repo" \
  --json databaseId,status,conclusion,headSha,attempt,event,headBranch,workflowDatabaseId > "$tmp/run.json"
sha="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1])).get("headSha", ""))' "$tmp/run.json")"
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || die "run $run has no head commit"
if [ "${CORPUS_BUMP_NO_FETCH:-0}" != 1 ]; then
  git -C "$corpus" fetch -q origin "$branch"
  ref="origin/$branch"
else
  ref="$branch"
fi
git -C "$corpus" cat-file -e "$sha^{commit}" 2>/dev/null || die "commit $sha of run $run is not in the corpus repository"
git -C "$corpus" merge-base --is-ancestor "$sha" "$ref" || die "commit $sha of run $run is not on the corpus branch $branch"
# A bump lands through a pull request: the run tested the commit merged with master. When master had commits
# the commit did not have, the run's JUnit covers files the pinned commit lacks. The merge commit that brought
# the commit into master (the oldest first-parent commit of master that contains it) must have its files.
if ! git -C "$corpus" rev-list --first-parent "$ref" | grep -x "$sha" >/dev/null; then
  merge="$(git -C "$corpus" rev-list --first-parent --ancestry-path "$sha..$ref" | tail -n 1)"
  [ "$(git -C "$corpus" rev-parse "$merge^{tree}")" = "$(git -C "$corpus" rev-parse "$sha^{tree}")" ] \
    || die "commit $sha of run $run came into $branch with merge ${merge:0:7}, whose files differ from it ($branch had commits the run's commit lacks): merge origin/$branch into the bump branch, run CI on the pull request again and bump from that run"
fi
arts="$("$gh" api "repos/$repo/actions/runs/$run/artifacts?per_page=100")"
printf '%s\n' "$arts" > "$tmp/artifacts.json"
CORPUS_BUMP_GH="$gh" python3 -I "$here/corpus_bump_provenance.py" run --repo "$repo" --run "$run" \
  --run-json "$tmp/run.json" --artifacts "$tmp/artifacts.json" --corpus "$corpus" --state "$tmp/provenance.json"
echo "run $run: commit $sha on $branch"

# 2. The artifacts: per leg the larger is the oracle, the smaller the OnPrem file.
# Each artifact is downloaded once, to $tmp/zip/<id>.zip; the role and the file are read from that copy.
zip_of() {
  local z="$tmp/zip/$1.zip"
  mkdir -p "$tmp/zip"
  [ -f "$z" ] || "$gh" api "repos/$repo/actions/artifacts/$1/zip" > "$z.part" || return 1
  [ -f "$z" ] || mv "$z.part" "$z"
  printf '%s\n' "$z"
}
# The XML file name an artifact holds (junit-al-language.xml, -onprem.xml, -onprem-dotnet.xml).
xml_of() {
  local z
  z="$(zip_of "$1")" || return 1
  unzip -Z1 "$z" | grep '\.xml$' | head -n 1
}
# The roles (tools/corpus_bump_suites.py, one row per JUnit file of a corpus CI job): "<JUnit file> <oracle file> <label>".
mapfile -t roles < <(python3 -I "$here/corpus_bump_suites.py" roles)
[ "${#roles[@]}" -gt 0 ] || die "tools/corpus_bump_suites.py roles printed no role (its error is above)"
# "<leg>:<JUnit file>" -> the artifact id of that role in that leg.
declare -A role_id oracle_id onprem_id
for leg in $legs; do
  # Two artifacts: the oracle (larger) and the OnPrem file. Three (since the OnPrem DotNet app runs in CI): the DotNet file is the smallest.
  read -r n big mid small < <(python3 -c '
import json, sys
a = [x for x in json.loads(sys.argv[1]).get("artifacts", []) if x.get("name") == "junit-test-results-" + sys.argv[2]]
a.sort(key=lambda x: x.get("size_in_bytes", 0))
n = len(a)
if n == 2:
    print(n, a[1]["id"], a[0]["id"], 0)
elif n == 3:
    print(n, a[2]["id"], a[1]["id"], a[0]["id"])
else:
    print(n, 0, 0, 0)' "$arts" "$leg")
  role_id[$leg:junit-al-language.xml]=$big
  role_id[$leg:junit-al-language-onprem.xml]=$mid
  role_id[$leg:junit-al-language-onprem-dotnet.xml]=$small
  if [ "$n" -gt 3 ]; then
    # More (since the TestLibraries job): the role is the XML file each artifact holds, a file no role names is refused.
    # A job rerun (corpus run 39303760055, attempt 2) keeps the first attempt's artifact under the same name: per role
    # the newest artifact is the rerun's.
    for r in "${roles[@]}"; do role_id[$leg:${r%% *}]=0; done
    while read -r id; do
      # A command substitution cannot stop the script: a failed download is caught here (gh printed its error).
      xml="$(xml_of "$id")" || die "downloading artifact $id of junit-test-results-$leg failed (the gh error is above)"
      [ -n "${role_id[$leg:$xml]+set}" ] || die "artifact $id of junit-test-results-$leg holds no known JUnit file"
      [ "${role_id[$leg:$xml]}" != 0 ] || role_id[$leg:$xml]=$id
    done < <(python3 -c '
import json, sys
a = [x for x in json.loads(sys.argv[1]).get("artifacts", []) if x.get("name") == "junit-test-results-" + sys.argv[2]]
a.sort(key=lambda x: x.get("created_at", ""), reverse=True)
print("\n".join(str(x["id"]) for x in a))' "$arts" "$leg")
    { [ "${role_id[$leg:junit-al-language.xml]}" != 0 ] && [ "${role_id[$leg:junit-al-language-onprem.xml]}" != 0 ]; } \
      || die "run $run: junit-test-results-$leg lacks the oracle or the OnPrem file"
  fi
  { [ "$n" -ge 2 ]; } || die "run $run has $n artifact(s) named junit-test-results-$leg, expected 2 or more (the oracle, the OnPrem file and one per other JUnit file of tools/corpus_bump_suites.py)"
  oracle_id[$leg]=${role_id[$leg:junit-al-language.xml]}
  onprem_id[$leg]=${role_id[$leg:junit-al-language-onprem.xml]}
  line=""
  for r in "${roles[@]}"; do
    read -r xml _ label <<< "$r"
    id=${role_id[$leg:$xml]:-0}
    [ "$id" = 0 ] || line="${line:+$line, }$label artifact $id"
  done
  echo "$leg: $line"
done

old="${CORPUS_BUMP_PIN:-$(git -C "$root" ls-tree HEAD corpus 2>/dev/null | awk '{print $3}')}"
old="${old:-$(git -C "$corpus" rev-parse HEAD)}"

# The JUnit files, downloaded before anything changes: the provenance checks read them, also in a dry run.
# new/<major>/<oracle file name>; files.txt has per file the leg, its path and the JUnit file name the artifact held.
fetch_xml() { # leg, artifact id, oracle file name
  local leg="$1" id="$2" dest="$tmp/new/${1%%.*}/$3" d="$tmp/xml-$2" z
  mkdir -p "$d" "$(dirname "$dest")"
  z="$(zip_of "$id")" || die "downloading artifact $id failed (the gh error is above)"
  unzip -q "$z" -d "$d"
  local xml
  xml="$(find "$d" -name '*.xml' | head -n 2)"
  [ "$(printf '%s\n' "$xml" | grep -c .)" = 1 ] || die "artifact $id does not hold exactly one XML file"
  cp "$xml" "$dest"
  printf '%s %s %s\n' "$leg" "$dest" "$(basename "$xml")" >> "$tmp/files.txt"
}
: > "$tmp/files.txt"
# SUITE_IDS of corpus_bump_edit.py: the artifact of each suite's file per major (the onprem suite's goes in the positional
# arguments). corpus_bump_edit.py adds a suite a version lacks.
suite_ids=""
for leg in $legs; do
  for r in "${roles[@]}"; do
    read -r xml file label <<< "$r"
    id=${role_id[$leg:$xml]:-0}
    [ "$id" != 0 ] || continue
    fetch_xml "$leg" "$id" "$file"
    case "$label" in oracle|onprem) ;; *) suite_ids="$suite_ids $label:${leg%%.*}=$id" ;; esac
  done
done
# The checks of the files (ADR-077 decisions 4, 5 and 7): the oracle.toml fields go to provenance-summary.json.
CORPUS_BUMP_GH="$gh" python3 -I "$here/corpus_bump_provenance.py" files --state "$tmp/provenance.json" \
  --corpus "$corpus" --sha "$sha" --old "$old" --oracle "${CORPUS_BUMP_ORACLE:-$root/oracle}" \
  --list "$tmp/files.txt" --summary "$tmp/provenance-summary.json"
# The preprocessor symbols of each leg (ADR-078 point 3): the manifest's agree with the runner's, and its list of
# released minors goes to oracle.toml (tools/corpus_bump_symbols.py).
python3 -I "$here/corpus_bump_symbols.py" --state "$tmp/provenance.json" --oracle "${CORPUS_BUMP_ORACLE:-$root/oracle}" \
  --out "$tmp/released-minors.json"

if git -C "$corpus" cat-file -e "$old^{commit}" 2>/dev/null; then
  echo "corpus files added since the old pin ${old:0:7}:"
  git -C "$corpus" diff --name-only --diff-filter=A "$old" "$sha" -- tests | sed 's/^/  /'
else
  echo "the old pin ${old:0:7} is not in the corpus repository: no list of added files"
fi
echo "docs/probes-needed.md table rows before: $(probe_rows)"

if [ "$dry" = 1 ]; then
  record_windows --dry-run --pin "$sha"
  echo "would move corpus to $sha, copy the artifacts above into oracle/27, 28, 29,"
  echo "update oracle/oracle.toml and oracle/README.md, the not-passing lists and the harness counts"
  echo "suite artifacts for oracle.toml:${suite_ids:- none}"
  echo "dry run: nothing changed"
  exit 0
fi

cases() { python3 - "$1" <<'PY'
import sys, xml.etree.ElementTree as ET
n = sum(1 for c in ET.parse(sys.argv[1]).iter("testcase") if c.get("name") != "OnRun")
print(n)
PY
}
declare -A before_cases before_onprem
for leg in $legs; do
  major="${leg%%.*}"
  before_cases[$leg]="$(cases "$root/oracle/$major/junit.xml")"
  before_onprem[$leg]="$(cases "$root/oracle/$major/junit-onprem.xml")"
done

# 3. The submodule, after the old pin's pass-rate report (ADR-081).
old_pin_report
git -C "$corpus" checkout -q "$sha"
record_windows

# 4. The oracle files, copied unchanged.
for leg in $legs; do
  major="${leg%%.*}"
  cp "$tmp/new/$major/"*.xml "$root/oracle/$major/"
done

# 5. oracle.toml and README.md.
args=()
added_files="$(git -C "$corpus" diff --name-only --diff-filter=A "$old" "$sha" -- tests 2>/dev/null | grep -c . || true)"
echo "oracle cases per leg, before -> after (OnPrem in brackets):"
for leg in $legs; do
  major="${leg%%.*}"
  now="$(cases "$root/oracle/$major/junit.xml")"
  now_onprem="$(cases "$root/oracle/$major/junit-onprem.xml")"
  echo "  $leg: ${before_cases[$leg]} -> $now ($(( now - ${before_cases[$leg]} )) more) [${before_onprem[$leg]} -> $now_onprem]"
  if [ "${added_files:-0}" -gt 0 ] && [ "$now" = "${before_cases[$leg]}" ] && [ "$now_onprem" = "${before_onprem[$leg]}" ]; then
    echo "  WARNING: $added_files corpus file(s) were added but the oracle of $leg has no new case: did the CI run the new tests?"
  fi
done
for leg in $legs; do
  major="${leg%%.*}"
  args+=("$major" "${oracle_id[$leg]}" "${onprem_id[$leg]}" "$(cases "$root/oracle/$major/junit.xml")" "$(cases "$root/oracle/$major/junit-onprem.xml")")
done
released=""
[ -f "$tmp/released-minors.json" ] && released="$tmp/released-minors.json"
SUITE_IDS="$suite_ids" \
  PROVENANCE="$tmp/provenance-summary.json" RELEASED_MINORS="$released" python3 "$here/corpus_bump_edit.py" "$root" "$sha" "$run" "${args[@]}"

finish "run $run"

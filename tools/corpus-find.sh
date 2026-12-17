#!/usr/bin/env bash
# corpus-find.sh: find the corpus tests that pin a behavior, by a text in their AL source: an AL keyword or method,
# a refusal text, or an error text. Prints per hit file:line, the test codeunit id and test procedure, and whether
# the case is on a not-passing list of the BC major (metrics/<major>/not-passing*.txt). Tests: tools/tests/test_corpus_find.sh
#
#   tools/corpus-find.sh QUERY [--bc N] [--max N] [--corpus DIR] [--regex] [--cites]
#
#   QUERY        text to find (fixed string, case-insensitive; --regex: an extended regular expression)
#   --bc N       BC major of the not-passing lists (default 29)
#   --max N      at most N hits (default 20)
#   --corpus DIR the corpus checkout (default: $AL_CORPUS_DIR, else <repo>/corpus, else the corpus of the main
#                checkout when this is a worktree). Not checked out: git submodule update --init corpus
#   --cites      also print where the runtime code or docs cite each hit file (grep of the file name)
#
# A case that is not on a list is not proof that it passes: the lists name the cases the runtime does not pass yet.
# Exit 0 hits printed, 1 no hit, 2 usage or no corpus.
set -uo pipefail
query="" bc=29 max=20 corpus="${AL_CORPUS_DIR:-}" regex=0 cites=0
while [[ $# -gt 0 ]]; do
    case $1 in
        --bc) bc=$2; shift 2 ;;
        --max) max=$2; shift 2 ;;
        --corpus) corpus=$2; shift 2 ;;
        --regex) regex=1; shift ;;
        --cites) cites=1; shift ;;
        -h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
        *) [[ -z $query ]] && query=$1 || { echo "corpus-find: one QUERY only (quote it)" >&2; exit 2; }; shift ;;
    esac
done
[[ -n $query ]] || { echo "usage: corpus-find.sh QUERY [--bc N] [--max N] [--corpus DIR] [--regex] [--cites]" >&2; exit 2; }
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$PWD
if [[ -z $corpus ]]; then
    corpus=$root/corpus
    if [[ ! -d $corpus/tests ]]; then
        common=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) && corpus=$(dirname "$common")/corpus
    fi
fi
[[ -d $corpus/tests ]] || { echo "corpus-find: no corpus at $corpus (git submodule update --init corpus, or --corpus DIR)" >&2; exit 2; }

mode=-F; [[ $regex == 1 ]] && mode=-E
hits=$(grep -rnI -i $mode --include='*.al' -e "$query" "$corpus/tests" | head -n "$max")
[[ -n $hits ]] || { echo "no corpus .al file contains: $query"; exit 1; }

lists=("$root"/metrics/"$bc"/not-passing*.txt)
seen=""
while IFS= read -r hit; do
    file=${hit%%:*}; rest=${hit#*:}; line=${rest%%:*}; text=${rest#*:}
    # the codeunit id and the nearest procedure above the hit; it is a test when [Test] stands within 4 lines above it
    read -r cu test kind < <(awk -v L="$line" '
        NR > L { exit }
        /^[ \t]*codeunit[ \t]+[0-9]+/ { cu = $2 }
        /^[ \t]*\[Test[]\(,]/ { armed = NR }
        /^[ \t]*(local[ \t]+)?procedure[ \t]/ {
            n = $0; sub(/^[ \t]*(local[ \t]+)?procedure[ \t]+/, "", n); sub(/\(.*/, "", n); gsub(/"/, "", n)
            proc = n; istest = (armed && NR - armed <= 4) ? "test" : "helper"
        }
        END { print (cu == "" ? "-" : cu), (proc == "" ? "-" : proc), (istest == "" ? "none" : istest) }' "$file")
    rel=${file#"$corpus"/}
    status="-"
    if [[ $kind == test ]]; then
        status="not on a not-passing list (BC $bc)"
        for l in "${lists[@]}"; do
            [[ -f $l ]] && grep -qxF "$cu $test" "$l" && { status="NOT PASSING in $(basename "$l") (BC $bc)"; break; }
        done
    fi
    printf '%s:%s | codeunit %s %s%s | %s\n    %s\n' "$rel" "$line" "$cu" "$test" "$([[ $kind == helper ]] && echo ' (helper procedure)')" "$status" \
        "$(printf '%s' "$text" | sed 's/^[ \t]*//' | cut -c1-150)"
    seen+="$(basename "$file")"$'\n'
done <<<"$hits"

if [[ $cites == 1 ]]; then
    echo "cited by runtime code or docs:"
    while IFS= read -r f; do
        out=$(grep -rn --include='*.rs' --include='*.md' -F -e "$f" "$root/crates" "$root/docs" 2>/dev/null | head -n 3 | sed "s|^$root/||" | cut -c1-160)
        [[ -n $out ]] && printf '  %s\n%s\n' "$f" "$(sed 's/^/    /' <<<"$out")"
    done < <(sort -u <<<"$seen")
fi

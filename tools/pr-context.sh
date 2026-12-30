#!/usr/bin/env bash
# pr-context.sh: one pack for a pull request: its card (tools/pr-state.py), its changed files with the codemap owner of
# each (tools/codemap-owner.py), and the digest of every failed job (tools/ci-digest.py). Run it in a checkout of the
# repository, so docs/codemap.md and docs/codemap/ are there.
#
#   tools/pr-context.sh N [--repo OWNER/NAME | --corpus] [--files N]   (--files: at most N changed files, default 40)
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
n="" files=40 repo_args=()
while [[ $# -gt 0 ]]; do
    case $1 in
        --repo) repo_args=(--repo "$2"); shift 2 ;;
        --corpus) repo_args=(--corpus); shift ;;
        --files) files=$2; shift 2 ;;
        -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
        *) n=$1; shift ;;
    esac
done
[[ $n =~ ^[0-9]+$ ]] || { echo "usage: pr-context.sh N [--repo OWNER/NAME | --corpus] [--files N]" >&2; exit 2; }
repo=aldevtools/BusinessCentral.AL.Runner
[[ ${repo_args[0]:-} == --repo ]] && repo=${repo_args[1]}
[[ ${repo_args[0]:-} == --corpus ]] && repo=aldevtools/BusinessCentral.AL.Language.Tests

python3 "$here/pr-state.py" "$n" "${repo_args[@]}" --ci >/dev/null 2>&1; ci=$?   # 0 pass, 1 failed, 3 running
python3 "$here/pr-state.py" "$n" "${repo_args[@]}" || exit $?
echo
echo "changed files (+added -deleted), codemap owner:"
list=$(gh pr view "$n" -R "$repo" --json files --jq '.files[] | "\(.additions)\t\(.deletions)\t\(.path)"' 2>/dev/null) || exit 2
total=$(wc -l <<<"$list")
while IFS=$'\t' read -r add del path; do
    [[ -z $path ]] && continue
    owner=$(python3 "$here/codemap-owner.py" "$path" 2>/dev/null | head -n 1 | grep -E 'docs/codemap[^:]*\.md:' | sed "s|^$path: ||" | cut -c1-110)
    printf '  +%s -%s %s\n      %s\n' "$add" "$del" "$path" "${owner:-(no codemap entry)}"
done < <(head -n "$files" <<<"$list")
[[ $total -gt $files ]] && echo "  ... $((total - files)) more files"
if [[ $ci == 1 ]]; then
    echo
    python3 "$here/ci-digest.py" "$n" "${repo_args[@]}"
fi

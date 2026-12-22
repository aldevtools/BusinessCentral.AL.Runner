#!/usr/bin/env bash
# Usage: tools/name_by_version.sh MAJOR FILE...
#
# Renames each FILE the way a run with `--all-versions` names its report files: `pass-rate.json` becomes
# `pass-rate-29.json`, `runtime-junit-onprem.xml` becomes `runtime-junit-onprem-29.xml`. A leg of the CI matrix runs one
# version (`--bc-version`), which writes the names it is given. The comparison scripts (demand_vs_eager.sh and the others
# of the nightly set) and the job summary read the all-versions names, so the leg renames its files right after the run.
# A FILE that does not exist is skipped (a glob that matched nothing).
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 MAJOR FILE..." >&2; exit 2; }
major="$1"
shift
for f in "$@"; do
  [ -e "$f" ] || continue
  mv "$f" "${f%.*}-$major.${f##*.}"
done

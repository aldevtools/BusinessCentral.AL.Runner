#!/usr/bin/env bash
# The tables the runtime derives from corpus files, in one list for the corpus bump (tools/corpus_bump.sh, step 6,
# which the bump bot runs too) and the bump bot's commit check (tools/corpus_bump_bot.sh, commit). A stale table
# serves the old pin's values: the bump to fbf82892 failed Windows Language 1067 on BC 28 because
# windows_language_rows.rs still held the older 65001.
#
#   tools/corpus_tables.sh files              prints the tables, one path per line, in generation order
#   tools/corpus_tables.sh regenerate REPO    writes every table of checkout REPO for its pinned corpus
#   tools/corpus_tables.sh check REPO PATH    exit 0: PATH is a table and REPO's file is what its generator writes
#                                             (its generator test passes without UPDATE_GOLDEN); 1: it is not;
#                                             2: PATH is no table
#
# For tests: CORPUS_TABLES_CARGO (the cargo to call).
set -euo pipefail
cargo="${CORPUS_TABLES_CARGO:-cargo}"

# The builtin catalog comes first: builtin_ids.rs holds an id for every catalog overload (all_builtin_names).
tables=(
  crates/al-builtins/catalog/signatures.txt
  crates/al-builtins/src/builtin_ids.rs
  crates/al-vm/src/platform/windows_language_rows.rs
  crates/al-builtins/src/conv/rows.rs
)

# The test of table $1 that passes only when the file is what its generator writes for the pinned corpus.
test_of() {
  case "$1" in
    crates/al-builtins/catalog/signatures.txt)
      echo "-p al-builtins --test catalog_generated -- --exact signatures_file_is_up_to_date_with_the_pinned_corpus" ;;
    crates/al-builtins/src/builtin_ids.rs)
      echo "-p al-builtins --test builtin_ids_current -- --exact the_checked_in_table_is_what_the_generator_writes" ;;
    crates/al-vm/src/platform/windows_language_rows.rs) echo "-p al-test-cli --test windows_language_rows" ;;
    crates/al-builtins/src/conv/rows.rs) echo "-p al-builtins --test conv_matrix_rows" ;;
    *) return 1 ;;
  esac
}

# Writes table $1: its generator test with UPDATE_GOLDEN=1, or for builtin_ids.rs the example that writes it.
write() {
  # shellcheck disable=SC2046
  case "$1" in
    crates/al-builtins/src/builtin_ids.rs) "$cargo" run --release -q -p al-builtins --example gen_builtin_ids ;;
    *) UPDATE_GOLDEN=1 "$cargo" test --release -q $(test_of "$1") ;;
  esac
}

case "${1:-}" in
  files)
    [ $# = 1 ] || exit 2
    printf '%s\n' "${tables[@]}"
    ;;
  regenerate)
    [ $# = 2 ] || exit 2
    cd "$2"
    for t in "${tables[@]}"; do
      write "$t" || { echo "corpus_tables: regenerating $t failed (output above)" >&2; exit 1; }
    done
    git diff --stat -- "${tables[@]}"
    echo "add to the bump commit: ${tables[*]}"
    ;;
  check)
    [ $# = 3 ] || exit 2
    args="$(test_of "$3")" || exit 2
    cd "$2"
    # shellcheck disable=SC2086
    "$cargo" test --release -q $args >/dev/null 2>&1 || exit 1
    ;;
  *)
    echo "usage: tools/corpus_tables.sh files | regenerate REPO | check REPO PATH" >&2
    exit 2
    ;;
esac

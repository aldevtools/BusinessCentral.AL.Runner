TruncateReseedsCounter => {
    id: "truncate-reseeds-counter",
    assumed: "On a database table with an AutoIncrement field, Truncate without an argument or with true restarts the counter after the highest value the table still holds, and at 1 where none is above 0; rows kept by a filter or by their marks count, a row deleted earlier does not. With MarkedOnly on a variable without any mark the counter stays; a mark outside the filters removes no row and still restarts it. Truncate(false) keeps the counter (al-vm autoinc.rs `restart_truncated`). Flagged: an Insert that takes a number from the counter after such a Truncate, where a restart at 1 by Truncate(true) alone and a kept counter otherwise would give another number; a Truncate followed by no such Insert is not flagged.",
    tests: "No Microsoft test run on BC for this shape here. A local server of the 28 series, standalone app.",
    probe: "Corpus PR 3011, tests/al-language/record/MarksTruncate.al, codeunit 94766, and tests/al-language/record/TruncateMarksCounter.al: all, filtered and marked rows, gaps from earlier deletes, an explicit high key, negative keys, an AutoIncrement field outside the primary key, RecordRef and GetTable.",
    awaiting: Awaiting {
        issues: &[12343],
        cases: &[r#"corpus-pr3011:"LT Marks Trunc Counter""#],
        since: "2026-12-28",
    },
}

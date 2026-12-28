MarkedOnlyCalcSums => {
    id: "marked-only-calc-sums",
    assumed: "Record.CalcSums and FieldRef.CalcSum on a record with MarkedOnly on add the marked rows of the view only: filters, FlowField filters and MarkedOnly all narrow it, on a database table and on a temporary one, and no marked row gives 0 (al-vm flowfields.rs). Flagged: a sum that leaves at least one row of the view out because it is not marked. Nothing refuses anew, except a mark whose key does not compare with a row's, as Count and FindSet refuse it (al-runner issue 7644).",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 12343 measured the sum of the marked rows on BC of the 27 and 29 series; a local server of the 28 series gave the same in 11 cells.",
    probe: "Corpus PR 3011, tests/al-language/record/MarksCalcSumsSetTable.al, codeunit 94761: one and two rows marked, none marked, marks with MarkedOnly off, MarkedOnly with a filter, with a FlowField filter, on a temporary record, with a marked row deleted, and FieldRef.CalcSum with the marks of a record and of a RecordRef.",
    awaiting: Awaiting {
        issues: &[12343],
        cases: &[r#"corpus-pr3011:"LT Marks CalcSums""#],
        since: "2026-12-28",
    },
}

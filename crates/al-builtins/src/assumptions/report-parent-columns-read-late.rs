ReportParentColumnsReadLate => {
    id: "report-parent-columns-read-late",
    assumed: "In the dataset of a `SaveAs(.., ReportFormat::Xml, ..)` stream save (a report variable or `Report.SaveAs`) with empty parameters and no RecordRef, the columns of a data item record that has nested data items are read when its `DataItem` element is written, once per record: at the first record written below it, else at the end of its first child data item (before that child's `OnPostDataItem` when it found no record, after it when its records wrote nothing) (al-vm `reports/late_columns.rs`). A column that is a variable, field or constant, or operators and `Format`/`StrSubstNo` over them, is also read right after `OnAfterGetRecord`, and the run is flagged only when the two values differ. Any other column is read once, late, and the run is flagged when AL code of a nested data item ran in between. Main's answer (read right after `OnAfterGetRecord`): a report with report extensions, a nested data item with `PrintOnlyIfDetail` or without columns, every other save format and call shape, and the request page's data file.",
    tests: "No Microsoft test. An outside report measured the parent's picture column on a real BC (al-runner issue 12675). Measured on one BC version with a standalone app: report \"P75 Tree\" with two, no and one child rows, skipped and broken child rows, a Break in OnPreDataItem, a grandchild, sibling data items, two parent rows, a column with a counter function and PrintOnlyIfDetail on the parent.",
    probe: "Corpus PR 3142 (draft), reports: the parent data item's columns in the Xml dataset, one test per shape above.",
    awaiting: Awaiting {
        issues: &[12675],
        cases: &[r#"corpus-pr3142:"PCol Tests""#],
        since: "2026-12-31",
    },
}

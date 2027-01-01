BlankRecordKeyFilter => {
    id: "blank-record-key-filter",
    assumed: "A top-level List, or ListPlus with a repeater, opened for edit with InsertAllowed false over a view that holds no row, with a filter on a Code, Integer, Boolean or Date FlowFilter field (beside what `blank-record-landing` already serves), lands on its blank record once after OnOpenPage, as BC does: the record is re-initialized (a handed record's buffer is dropped), every primary-key field whose filter allows one value takes it (with PopulateAllFields every such field), from a filter of any group, of SetTableView, a handed record, SourceTableView or OnOpenPage, and OnNewRecord and OnAfterGetCurrRecord run. Not served, so main's answer stays: a test filter after the open, a filter on a field of another type, a stamped value its table relation does not find, a page with a part, a part, a lookup. An OnNewRecord that raises there is refused, because no cell measures it.",
    tests: "al-runner issue 12826 (outside reporter's repro: a list without rows reads Rec in OnQueryClosePage).",
    probe: "Corpus PR 0000 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/pages/blank-record-key-filter, measured on a local BC.",
    awaiting: Awaiting {
        issues: &[12826],
        cases: &[r#"corpus-pr0000:"BKF Tests""#],
        since: "2027-01-01",
    },
}

MarkedOnlyAfterAction => {
    id: "marked-only-after-action",
    assumed: "A top-level page of type List with a source table, without parts or tree and without OnFindRecord and OnNextRecord, whose action turns Rec.MarkedOnly on and calls no CurrPage.Update (al-vm pages/marked_only_action.rs). The client then holds the marked rows: moves and OK see only them. A view without a marked row shows no row, Rec is blank, OnAfterGetCurrRecord runs once, OnAfterGetRecord does not run, and the OK action is not found. With OnAfterGetRecord the rows are held when Rec's row stays in the view and the marked rows are fewer than one load reads; with OnAfterGetCurrRecord alone alike.",
    tests: "No Microsoft test. The repro of al-runner issue 10550; corpus PR 2412 (merged), tests/al-language/pages/marked-only-modal/MarkedOnlyModal.al.",
    probe: "Corpus PR 2412 (merged, not yet in the pinned corpus), tests/al-language/pages/marked-only-modal/MarkedOnlyModal.al, \"MOM Marked Tests\": lists over a temporary Integer source with OnAfterGetRecord, OnAfterGetCurrRecord, both and neither, with 0, 1 and several marks.",
    awaiting: Awaiting {
        issues: &[10550],
        cases: &[r#"corpus-pr2412:"MOM Marked Tests""#],
        since: "2026-12-23",
    },
}

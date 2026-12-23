AgcrRowEditableAfterReadOn => {
    id: "agcr-row-editable-after-read-on",
    assumed: "On a list with OnAfterGetCurrRecord whose repeater has a control with an Editable or Enabled expression over the page's variables, Editable() and Enabled() of that control on the row the TestPage stands on answer with the variables as the row's OnAfterGetRecord and then its OnAfterGetCurrRecord left them, when the only OnAfterGetRecord after that is the read on of a tree's open or of its refresh after an action (assumption list-open-reads-on-editable-expression). Refused, as before: such a read after any other OnAfterGetRecord without OnAfterGetCurrRecord for the row (al-vm pages/format.rs `row_prop_bool`, pages.rs `agcr_prop_row`).",
    tests: "No Microsoft test. The partner test of assumption list-open-reads-on-editable-expression.",
    probe: "Corpus PR 2147 (merged), testpage/RowEditableAfterGetCurrRecord.al codeunit 69899 \"TP RE Agcr Tests\": the `_Moves_`, `_Walk_` and `_Expand_` tests read Editable() and Enabled() on the row the TestPage lands on; on page 69893, whose OnAfterGetCurrRecord turns the variable, the tree answers `H1:Yes/Yes/100` right after the open read the rows after H1 (AgcrInverseTreeTemp_Moves_EditableOfLandedRow `open`), on every supported major. Corpus PR 2190 (merged), testpage/EditableExpressionReadOnEdges.al codeunit 53960 \"TP RO Edge Tests\": TreeAction30_FlipEdit reads Editable() after the refresh of a tree that read on after its OnAfterGetCurrRecord, on every supported major.",
    awaiting: Awaiting {
        issues: &[5808, 10751],
        cases: &[r#"corpus-pr2147:"TP RE Agcr Tests""#, r#"corpus-pr2190:"TP RO Edge Tests"/TreeAction30_FlipEdit"#],
        since: "2026-12-11",
    },
}

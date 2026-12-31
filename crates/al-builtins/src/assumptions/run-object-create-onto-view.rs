RunObjectCreateOntoView => {
    id: "run-object-create-onto-view",
    assumed: "A page action with RunPageMode = Create whose target declares SourceTableView, or with RunPageOnRec onto a List, opens a new record as BC does: a target of page type Card, Document or List whose SourceTableView is absent, where clauses only or order(descending), a RunPageLink of field() entries only and a RunPageView of a where clause only (al-vm pages/runobject/create_onto_view.rs `measured`); every other such action keeps the refusal. With RunPageMode = Create, a RunPageView of a where clause only, without a RunPageLink and without RunPageOnRec, fills the fields of its single-value filters into Rec before OnOpenPage, onto a Card, Document or List with SourceTableView (`view_fills_rec`); a target without SourceTableView keeps blank fields there, which the cells RunPageModeCreate_CardNone_View and RunPageModeCreate_ListNone_View show to be wrong. On a Card, Document or List without parts that an action opened with Create, a SetValue that inserts the new row outside the filters, on a field without validation code, writes its value and then raises 'The view is filtered, and the entry is outside the filter' (al-vm pages/draft.rs `inserted_outside_view`); after it control values and Editable can be read and Close stores the value (`reads_outside_view`), every other call refuses. Once asserterror rolled the new row back, a later client call refuses (`end_reads_of_rolled_back_row`).",
    tests: "Corpus PR 3140 (aldevtools/BusinessCentral.AL.Language.Tests, open), objects/page/properties/runpagemode/RunPageModeCreateSourceTableView.al: 72 tests over twelve targets and the actions nothing, RunPageOnRec, RunPageLink, RunPageView, RunPageLink with RunPageView and RunPageLink with Edit, the same on the three supported majors by the author's measurement.",
    probe: "Open: corpus PR 3140, codeunit 92225 \"LT RCV Tests\".",
    awaiting: Awaiting {
        issues: &[11503],
        cases: &[r#"corpus-pr3140:"LT RCV Tests""#],
        since: "2026-12-31",
    },
}

RunObjectCreateOntoView => {
    id: "run-object-create-onto-view",
    assumed: "A page action with RunPageMode = Create whose target declares SourceTableView, or with RunPageOnRec onto a List, opens a new record as BC does: a target of page type Card, Document or List, a RunPageLink of field() entries only and a RunPageView of a where clause only (al-vm pages/runobject/create_onto_view.rs `measured`). Every other shape keeps the refusal.",
    tests: "Corpus PR 3140 (aldevtools/BusinessCentral.AL.Language.Tests, open), objects/page/properties/runpagemode/RunPageModeCreateSourceTableView.al: 72 tests over twelve targets and the actions nothing, RunPageOnRec, RunPageLink, RunPageView, RunPageLink with RunPageView and RunPageLink with Edit, the same on the three supported majors by the author's measurement.",
    probe: "Open: corpus PR 3140, codeunit 92225 \"LT RCV Tests\".",
    awaiting: Awaiting {
        issues: &[11503],
        cases: &[r#"corpus-pr3140:"LT RCV Tests""#],
        since: "2026-12-31",
    },
}

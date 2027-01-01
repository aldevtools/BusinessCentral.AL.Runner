RunPageActionOpenReads => {
    id: "run-page-action-open-reads",
    assumed: "In the OnOpenPage of a page opened by an action that writes RunPageMode = Create (a RunPageLink, a RunPageView, both or neither) or RunPageMode = Edit with a RunPageLink alone, never with RunPageOnRec, in the shapes of link, view, target and host that the assumption run-object-create-onto-view lists (al-vm pages/runobject/create_onto_view.rs `open_reads_measured`, `create_onto_measured`): when the link or view fills Rec, `RecordId` of Rec reads the primary key of the filled buffer (al-vm run_page_link_open.rs); `GetPosition` keeps the refusal. A by-value copy of Rec holds none of the filters the open gave Rec, those of the link, of the RunPageView and of the target's SourceTableView alike, when Rec's own code changed no filter (al-vm run_page_link_open/action_open.rs `action_open_rec_unchanged`): `GetFilters` of it reads '', and `RecordId`, `Count` of every row and `Get` of a row outside the filters run. The same copy of a RunPageView alone, of an action with RunPageMode = Create. Every other action keeps the refusals.",
    tests: "Corpus PR 3140 (aldevtools/BusinessCentral.AL.Language.Tests, open), objects/page/properties/runpagemode/RunPageModeCreateSourceTableView.al: the `open` value of the cells with RunPageLink, RunPageView, both, and RunPageLink with Edit, `rec id=LT RCV Row: First,\"\"` and `copy id=LT RCV Row: First,\"\" filters= count=5 get A1=Yes`, the same on the three supported majors by the author's measurement. Corpus PR 3192 (open): the host facts OpenView, FlowFilter and RefreshOnActivate and a target with RefreshOnActivate, for Create and for Edit with a link alone.",
    probe: "Open: corpus PR 3140, codeunit 92225 \"LT RCV Tests\"; corpus PR 3192, the codeunit \"RPM Create Host Axes\".",
    awaiting: Awaiting {
        issues: &[11503, 12785],
        cases: &[r#"corpus-pr3140:"LT RCV Tests""#, r#"corpus-pr3192:"RPM Create Host Axes""#],
        since: "2026-12-31",
    },
}

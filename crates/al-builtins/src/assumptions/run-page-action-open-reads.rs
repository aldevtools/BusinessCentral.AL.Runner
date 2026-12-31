RunPageActionOpenReads => {
    id: "run-page-action-open-reads",
    assumed: "In the OnOpenPage of a page an action opened with a RunPageLink that fills Rec, `RecordId` and `GetPosition` of Rec read the primary key of the filled buffer (al-vm run_page_link_open.rs). A by-value copy of Rec holds none of the filters the open gave Rec, those of the link, of the RunPageView and of the target's SourceTableView alike, when Rec's own code changed no filter (al-vm run_page_link_open/action_open.rs `action_open_rec_unchanged`): `GetFilters` of it reads '', and `RecordId`, `Count` of every row and `Get` of a row outside the filters run. The same copy of a RunPageView alone, of an action with RunPageMode = Create.",
    tests: "Corpus PR 3140 (aldevtools/BusinessCentral.AL.Language.Tests, open), objects/page/properties/runpagemode/RunPageModeCreateSourceTableView.al: the `open` value of the cells with RunPageLink, RunPageView, both, and RunPageLink with Edit, `rec id=LT RCV Row: First,\"\" position=Field1=0(0),Field2=0()` and `copy id=LT RCV Row: First,\"\" filters= count=5 get A1=Yes`, the same on the three supported majors by the author's measurement.",
    probe: "Open: corpus PR 3140, codeunit 92225 \"LT RCV Tests\".",
    awaiting: Awaiting {
        issues: &[11503],
        cases: &[r#"corpus-pr3140:"LT RCV Tests""#],
        since: "2026-12-31",
    },
}

HostNewEmptyPart => {
    id: "host-new-empty-part",
    assumed: "New() on a host page runs no trigger of its part that shows no row: none of the part page, of its page extensions or of its event subscribers. The host is a Card, Document, ListPlus, List or Worksheet page that is no part itself. The part is a ListPart that is linked by one field, const or filter entry, or not linked, without a Provider. The part page declares AutoSplitKey and DelayedInsert and has no temporary source. A part with a Provider, with a link of several entries, with OnFindRecord (its own or an extension's), without AutoSplitKey or DelayedInsert, on a temporary source, or a CardPart keeps the runner's earlier answer.",
    tests: "corpus PR 2952 (\"HNE Tests\", merged, not pinned yet): the NewRunsNoPartTrigger cases, by open route, host page type, link, FactBoxes area, OnFindRecord, page extension and subscribers.",
    probe: "Delete at the corpus bump that pins corpus PR 2952, when its cases pass.",
    awaiting: Awaiting {
        issues: &[12042],
        cases: &[
            r#"corpus-pr2952:"HNE Tests"/HostNew_Card_ViewActRow_NewRunsNoPartTrigger"#,
            r#"corpus-pr2952:"HNE Tests"/HostNew_Document_TypedNew_NewRunsNoPartTrigger"#,
        ],
        since: "2026-12-31",
    },
}

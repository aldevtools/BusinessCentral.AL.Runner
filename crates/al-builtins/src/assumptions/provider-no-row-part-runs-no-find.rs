ProviderNoRowPartRunsNoFind => {
    id: "provider-no-row-part-runs-no-find",
    assumed: "A linked part whose Provider shows no row, on a top-level Document or Card host that declares the chain itself and has no chain part added by a page extension: a ListPart with Editable = false, or with InsertAllowed, ModifyAllowed and DeleteAllowed all false, or a CardPart, without an action and without a control trigger, in the FactBoxes area or in the Content area of a host that is not new. Its AL code (page triggers, subscribers of its page events, calls through CurrPage) sees no link filter, until its link is built again. OnFindRecord does not run. OnNewRecord and OnAfterGetCurrRecord run once. Refused: First() on such a part with OnFindRecord once it stands on a row again.",
    tests: "No Microsoft test. The reporter's case of issue 12333 (Microsoft's page Workflow, whose part Workflow Response FactBox says InsertAllowed, ModifyAllowed and DeleteAllowed = false).",
    probe: "Open corpus pull request 0000, objects/page/properties/provider/.",
    awaiting: Awaiting {
        issues: &[12333],
        cases: &[r#"corpus-pr0000:"PGR Tests""#],
        since: "2026-12-28",
    },
}

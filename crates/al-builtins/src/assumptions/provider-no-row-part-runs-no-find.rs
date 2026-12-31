ProviderNoRowPartRunsNoFind => {
    id: "provider-no-row-part-runs-no-find",
    assumed: "A linked part whose Provider shows no row, on a top-level Document or Card host that declares the chain itself and has no chain part added by a page extension: a ListPart with Editable = false, or with InsertAllowed, ModifyAllowed or DeleteAllowed false, or a CardPart, without an action and without a control trigger, in the FactBoxes area or in the Content area of a host that is not new. Its AL code (page triggers, subscribers of its page events, calls through CurrPage) sees no link filter (field, const and filter entries of the SubPageLink alike), until its link is built again. OnFindRecord does not run. OnNewRecord and OnAfterGetCurrRecord run once. First() on such a part with OnFindRecord, standing on its first row, with no row before it in its view, once the Provider shows a row again, answers Yes and runs nothing.",
    tests: "No Microsoft test. The reporter's case of issue 12333 (Microsoft's page Workflow, whose part Workflow Response FactBox says InsertAllowed, ModifyAllowed and DeleteAllowed = false).",
    probe: "Open corpus pull request 3014 (codeunits PGR Provider Tests and PGR Provider Allowed Tests), objects/page/properties/provider/.",
    awaiting: Awaiting {
        issues: &[12333],
        cases: &[r#"corpus-pr3014:"PGR Provider Tests""#, r#"corpus-pr3014:"PGR Provider Allowed Tests""#],
        since: "2026-12-28",
    },
}

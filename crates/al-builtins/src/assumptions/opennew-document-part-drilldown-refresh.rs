OpenNewDocumentPartDrilldownRefresh => {
    id: "opennew-document-part-drilldown-refresh",
    assumed: "One successful Value scan on a saved OpenNew Document with a single Code key is followed by one successful PackageCode.AssertEquals and the linked CardPart drilldown, with zero Value reads and no other page calls between them. The measured cue modifies the header and requests Update(false) with propagation Both. The next test page call must be Value on that same editable, enabled, visible Text scan. The measured host row trigger, validation and worker, table triggers, field-only layout extension, two ListParts and unsubscribed pages and tables match the corpus bodies.",
    tests: "Corpus PR 2104 measures the drilldown and intervening scan control on all three supported BC majors.",
    probe: "Corpus PR 2104, tests/al-language/pages/parts/TestOpenNewCardPartDrilldown.al.",
    awaiting: Awaiting {
        issues: &[10663],
        cases: &[
            r#"corpus-pr2104:"PAG OpenNew Drilldown Tests"/LinkedDrilldownRefreshesHostBeforeValueWrite"#,
            r#"corpus-pr2104:"PAG OpenNew Drilldown Tests"/ValueWriteWithoutDrilldownUsesInitialPackage"#,
        ],
        since: "2026-12-10",
    },
}

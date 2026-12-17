OpenNewDocumentPartDrilldownRefresh => {
    id: "opennew-document-part-drilldown-refresh",
    assumed: "A linked same-table CardPart with UpdatePropagation Both writes the saved header of a Document opened with TestPage.OpenNew and requests Update(false). The host rereads that Code key before the next Value write to its own unbounded Text variable control with OnValidate, when the test wrote that control earlier. The row stays clean and the host has no subscribers or custom navigation.",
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

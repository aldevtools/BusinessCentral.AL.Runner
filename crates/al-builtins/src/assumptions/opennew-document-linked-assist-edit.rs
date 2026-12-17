OpenNewDocumentLinkedAssistEdit => {
    id: "opennew-document-linked-assist-edit",
    assumed: "A saved, unextended OpenNew Document has two consecutive successful SetValue writes, the positive Integer key then its non-key Code link of fewer than twenty uppercase ASCII letters or hyphens. The next page call is the part key AssistEdit. The empty CardPart has one linked key control with the measured AssistEdit insert, one marker control and one extension field. Both row triggers only copy fields to globals. The unsubscribed tables and pages match the probe. Only Before Assist can differ in the returned row, with the same non-null SystemId.",
    tests: "Corpus PR 2105 measures the primary-key and follow-up AssistEdit on all three supported BC majors.",
    probe: "Corpus PR 2105, tests/al-language/pages/parts/TestOpenNewCardPartAssistEdit.al.",
    awaiting: Awaiting {
        issues: &[10664],
        cases: &[
            r#"corpus-pr2105:"PAG OpenNew Assist Tests"/OpenNewAssistEditReceivesTheLinkedKey"#,
            r#"corpus-pr2105:"PAG OpenNew Assist Tests"/OpenNewTrackingAssistUsesReturnedDetail"#,
        ],
        since: "2026-12-10",
    },
}

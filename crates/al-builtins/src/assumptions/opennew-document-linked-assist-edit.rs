OpenNewDocumentLinkedAssistEdit => {
    id: "opennew-document-linked-assist-edit",
    assumed: "The key control's AssistEdit on an empty linked CardPart with InsertAllowed = false receives its single Code key after a directly opened Document has saved its OpenNew row. The filter and the current host key field must agree. The part and its extensions have no page triggers other than OnAfterGetCurrRecord, and no page subscribers. The part can adopt the sole linked row when the returned buffer identifies it by the same non-null SystemId.",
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

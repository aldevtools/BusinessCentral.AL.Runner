OpenNewDocumentLinkedAssistEdit => {
    id: "opennew-document-linked-assist-edit",
    assumed: "A saved, unextended OpenNew Document has two consecutive successful SetValue writes, the positive Integer key then its non-key Code link of one to twenty uppercase ASCII letters or hyphens. The next page call is the part key AssistEdit. The empty CardPart has one linked key control with the measured AssistEdit insert, one marker control and one extension field. Both row triggers only copy fields to globals. The unsubscribed tables and pages match the probe. Only Before Assist can differ in the returned row with the same non-null SystemId. It displays blank after the insert. The marker action uses the stored input and displays it after the update.",
    tests: "Corpus PRs 2105 and 2374 cover the stored and displayed input, 1, 8, 19 and 20 characters and leading and lone hyphens.",
    probe: "Corpus PRs 2105 and 2374, tests/al-language/pages/parts/TestOpenNewCardPartAssistEdit.al.",
    awaiting: Awaiting {
        issues: &[10664],
        cases: &[
            r#"corpus-pr2105:"PAG OpenNew Assist Tests"/OpenNewAssistEditReceivesTheLinkedKey"#,
            r#"corpus-pr2105:"PAG OpenNew Assist Tests"/OpenNewTrackingAssistUsesReturnedDetail"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_FirstCall_ShowsBlankWhileInputIsStored"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_SecondCall_PreservesStoredInput"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_SecondCall_DisplaysStoredInput"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_OneLetter_InsertsLinkedKey"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_NineteenLetters_InsertsLinkedKey"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_FullWidth_InsertsLinkedKey"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_LeadingHyphen_InsertsLinkedKey"#,
            r#"corpus-pr2374:"PAG OpenNew Assist Tests"/AssistEdit_HyphenOnly_InsertsLinkedKey"#,
        ],
        since: "2026-12-10",
    },
}

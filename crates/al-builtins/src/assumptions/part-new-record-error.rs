PartNewRecordError => {
    id: "part-new-record-error",
    assumed: "When the OnNewRecord trigger of a linked ListPart with one field link raises on the part's blank line or on its New(), and the host is an editable List or Card page a test opened with OpenEdit or RunModal: an error with the code Dialog (Error(text), Error('')) does not fail the step or the open; the blank line runs the trigger twice (New(): once) and no OnAfterGetCurrRecord of the part, the part and the host each count one validation error per run, and GetLastErrorText reads the text; after New() the part reads the host's rows again. A failing Get does not fail either: the blank line runs the trigger three times (New(): once), with no validation error. FieldError and TestField fail the step, and the part shows a blank line. A List host that stands on its new line keeps the raised Error, and Error(ErrorInfo) keeps main's answer.",
    tests: "No Microsoft test: al-runner issue 10688, an outside reporter's repro.",
    probe: "Corpus PR 2595 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/objects/page/properties/subpagelink/OAHPartNewRecordError.al (27 cells).",
    awaiting: Awaiting {
        issues: &[10688],
        cases: &[r#"corpus-pr2595:"OAH E Tests"/E04_ListEdit_NextPastLast_FailingGet"#, r#"corpus-pr2595:"OAH E Tests"/E10_ListEdit_OpenEmptyPart_Error"#],
        since: "2026-12-23",
    },
}

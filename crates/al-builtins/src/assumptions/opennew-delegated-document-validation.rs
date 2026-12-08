OpenNewDelegatedDocumentValidation => {
    id: "opennew-delegated-document-validation",
    assumed: "TestPage.OpenNew on an empty unfiltered Document with a Code[20] key assigned in OnInsert saves the header before variable validation delegates a same-app Record.Get and Modify. The page has the measured controls and call order. The refresh cell calls Update(false) after validation. The linked cell has one empty ListPart and one CardPart on the header.",
    tests: "The delegated Document validation probe and its existing-row and DelayedInsert controls.",
    probe: "Corpus PR 2063, pages/delegated-validation/TestDocumentDelegatedValidation.al, codeunit 69839.",
    awaiting: Awaiting {
        issues: &[10516],
        cases: &[
            r#"corpus-pr2063:"PAG Delegated Scan Tests"/TestPage_OpenNew_DelegatedValidationFindsStoredHeader"#,
            r#"corpus-pr2063:"PAG Delegated Scan Tests"/TestPage_OpenNew_DelegatedValidationWithUpdateFindsStoredHeader"#,
            r#"corpus-pr2063:"PAG Delegated Scan Tests"/TestPage_OpenNew_DelegatedValidationWithPartsFindsStoredHeader"#,
            r#"corpus-pr2063:"PAG Delegated Scan Tests"/TestPage_OpenNew_WithPartsAndFieldReadFindsStoredHeaderInValidation"#,
        ],
        since: "2026-12-08",
    },
}

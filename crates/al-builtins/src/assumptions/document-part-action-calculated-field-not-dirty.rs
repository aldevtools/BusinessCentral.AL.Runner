DocumentPartActionCalculatedFieldNotDirty => {
    id: "document-part-action-calculated-field-not-dirty",
    assumed: "An unedited top-level Document opened in view mode by a TestPage with GoToRecord followed by Invoke has one of the clean part layouts measured in corpus PRs 2089 and 2303. If the action commits the header through another record, and only one calculated field value on the original header buffer differs after the action, the page refreshes without saving the header again. The measured restored assignments leave every stored field unchanged.",
    tests: "Neutral Document with linked parts on all three supported native Business Central versions. CleanViewDocumentWithPartsAndModalKeepsCommittedWrite, CleanViewDocumentWithPartsKeepsCommittedWriteWithoutModal, CleanViewDocumentKeepsCommittedWriteAfterRestoringAField and DirtyDocumentWithPartsSavesEditBeforeAction.",
    probe: "PAGDocumentFlowFieldTests.Codeunit.al, codeunit 51723. PR 2089 originally used TestDocumentFlowFieldSave.al. PR 2303 measures a single list with zero or one CardPart, two lists with a CardPart, non-key matches and misses, a same-table list, a restored counter and a mixed Document with visible and hidden FactBoxes.",
    awaiting: Awaiting {
        issues: &[10566],
        cases: &[
            r#"corpus-pr2089:"PAG DocumentFlowField Tests"/CleanViewDocumentWithPartsAndModalKeepsCommittedWrite"#,
            r#"corpus-pr2089:"PAG DocumentFlowField Tests"/CleanViewDocumentWithPartsKeepsCommittedWriteWithoutModal"#,
            r#"corpus-pr2089:"PAG DocumentFlowField Tests"/CleanViewDocumentKeepsCommittedWriteAfterRestoringAField"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentOneCardPartKeepsCommittedWrite"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentTwoListPartsKeepsCommittedWrite"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentNonKeyLinkKeepsCommittedWrite"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentSameTableListKeepsCommittedWrite"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentNoCardPartsKeepsCommittedWrite"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentEmptyListKeepsCommittedWrite"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentRestoredCounterKeepsCommittedWrite"#,
            r#"corpus-pr2303:"PAG DocumentFlowField Tests"/DocumentMixedPartsKeepsCommittedWrite"#,
        ],
        since: "2026-12-10",
    },
}

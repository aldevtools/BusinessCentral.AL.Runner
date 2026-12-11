DocumentPartActionCalculatedFieldNotDirty => {
    id: "document-part-action-calculated-field-not-dirty",
    assumed: "An unedited top-level Document opened in view mode by a TestPage with GoToRecord followed by Invoke has a directly linked ListPart and no pending edits in its parts. If the action commits the header through another record, and only calculated field values on the original header buffer differ after the action, the page refreshes without saving the header again. An assignment which leaves a stored field at its original value does not make the header dirty.",
    tests: "Neutral Document with linked parts on all three supported native Business Central versions. CleanViewDocumentWithPartsAndModalKeepsCommittedWrite, CleanViewDocumentWithPartsKeepsCommittedWriteWithoutModal, CleanViewDocumentKeepsCommittedWriteAfterRestoringAField and DirtyDocumentWithPartsSavesEditBeforeAction.",
    probe: "Extend pages/currpage/TestDocumentFlowFieldSave.al with the Document carrying a linked ListPart and facts. Check the stored value, the update count and the displayed header after the action. Cover the modal and plain actions, an unchanged assignment, an assignment restored before the action returns, and the edited-host control.",
    awaiting: Awaiting {
        issues: &[10566],
        cases: &[
            r#"corpus-pr2089:"PAG DocumentFlowField Tests"/CleanViewDocumentWithPartsAndModalKeepsCommittedWrite"#,
            r#"corpus-pr2089:"PAG DocumentFlowField Tests"/CleanViewDocumentWithPartsKeepsCommittedWriteWithoutModal"#,
            r#"corpus-pr2089:"PAG DocumentFlowField Tests"/CleanViewDocumentKeepsCommittedWriteAfterRestoringAField"#,
        ],
        since: "2026-12-10",
    },
}

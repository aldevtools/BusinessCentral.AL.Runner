XmlGetrootWithoutRootUnused => {
    id: "xml-getroot-without-root-unused",
    assumed: "`Doc.GetRoot(E)` with its result unused, also written `Doc.GetRoot := E`, raises `The XML node is not set.` (code XmlNodeNotFound) and leaves E as it was, for every document that has no root element: emptied by RemoveNodes or by Remove on the root, or with only a comment, a declaration, a processing instruction or a document type. The created document that never had a node is pinned (corpus:\"Probe Property Assign Forms\"/Y29_XmlDocument_GetRoot_AssignForm) and flagged with them, because an emptied document is in the same state. Not measured but taken: a document with several of these nodes at once.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2737 (codeunit 69451, the GetRoot_ResultUnused_ tests of ProbePropertyAssignmentForms.al), measured on real BC in Docker, asserted in the pull request.",
    awaiting: Awaiting {
        issues: &[9465],
        cases: &[
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_Created_ElementAddedThenRemoveNodes_Raises"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_Read_RemoveNodes_Raises"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_Read_RootRemoved_Raises"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_ReadWithDeclaration_RemoveNodes_Raises"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_OnlyAComment_Raises"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_OnlyADeclaration_Raises"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_OnlyAProcessingInstruction_Raises"#,
            r#"corpus-pr2737:"Probe Property Assign Forms"/GetRoot_ResultUnused_OnlyADocumentType_Raises"#,
        ],
        since: "2026-12-24",
    },
}

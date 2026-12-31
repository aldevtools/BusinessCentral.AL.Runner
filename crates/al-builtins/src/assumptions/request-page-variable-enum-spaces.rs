RequestPageVariableEnumSpaces => {
    id: "request-page-variable-enum-spaces",
    assumed: "A text of spaces (not in a Variant) typed with TestField.SetValue (or assigned to TestField.Value, which does what SetValue does: corpus:\"Probe Test Page Forms\"/Value_AssignOnEditableField_VersusSetValue) into a report's own request page control over an Enum variable, or a reportextension's control over its own Enum variable (also one of its requestpage section), selects the member that shows blank, whatever its name, ordinal, position in the declaration and declaring object (the enum, or an enumextension of the same or another app; an extensible or a closed enum): the control shows ' ', OnValidate runs and the report reads the member's ordinal. Served only when that member has the caption ' ', no other member shows blank, the control has no property but ApplicationArea, Caption and ToolTip, no modify of an extension names it, it has no trigger but OnValidate, and the request page has no source record.",
    tests: "al-runner issue 12433: Base Application report 99001020 \"Carry Out Action Msg. - Plan.\" (ProdOrderChoice, AsmOrderChoice, PurchOrderChoice, TransOrderChoice). al-runner issue 12585: a reportextension's control over its own Enum variable.",
    probe: "corpus pull request 3039, pages/enum-setvalue-blank/EnumBlankRequestPage.al (codeunit \"LT RqBlank Tests\"); corpus pull request 3108, EnumBlankRequestBindings.al (codeunit \"LT RqBind Tests\").",
    awaiting: Awaiting {
        issues: &[12433, 12585],
        cases: &[r#"corpus-pr3039:"LT RqBlank Tests""#, r#"corpus-pr3108:"LT RqBind Tests""#],
        since: "2026-12-29",
    },
}

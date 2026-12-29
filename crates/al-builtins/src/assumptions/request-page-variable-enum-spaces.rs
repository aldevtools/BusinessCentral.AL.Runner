RequestPageVariableEnumSpaces => {
    id: "request-page-variable-enum-spaces",
    assumed: "One or two spaces (not in a Variant) typed with TestField.SetValue into a report's own request page control over an Enum variable, where exactly one member has a caption of spaces and that member has ordinal 0 or 1, select that member: the control shows the caption, OnValidate runs and the report reads the member's ordinal.",
    tests: "al-runner issue 12433: Base Application report 99001020 \"Carry Out Action Msg. - Plan.\" (ProdOrderChoice, AsmOrderChoice, PurchOrderChoice, TransOrderChoice).",
    probe: "corpus pull request 3039, pages/enum-setvalue-blank/EnumBlankRequestPage.al (codeunit \"LT RqBlank Tests\").",
}

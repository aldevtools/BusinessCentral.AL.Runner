RequestPageVariableEnumSpaces => {
    id: "request-page-variable-enum-spaces",
    assumed: "One or two spaces (not in a Variant) typed with TestField.SetValue into a report's own request page control over an Enum variable select the member that shows blank: the control shows ' ', OnValidate runs and the report reads the member's ordinal. Served only when that member has ordinal 0 or 1 and the caption ' ', no other member shows blank, the control has no property but ApplicationArea, Caption and ToolTip, no modify of an extension names it, it has no trigger but OnValidate, and the request page has no source record.",
    tests: "al-runner issue 12433: Base Application report 99001020 \"Carry Out Action Msg. - Plan.\" (ProdOrderChoice, AsmOrderChoice, PurchOrderChoice, TransOrderChoice).",
    probe: "corpus pull request 3039, pages/enum-setvalue-blank/EnumBlankRequestPage.al (codeunit \"LT RqBlank Tests\").",
    awaiting: Awaiting {
        issues: &[12433],
        cases: &[r#"corpus-pr3039:"LT RqBlank Tests""#],
        since: "2026-12-29",
    },
}

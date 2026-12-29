PageVariableEnumSpaces => {
    id: "page-variable-enum-spaces",
    assumed: "A text of spaces (not in a Variant) typed with TestField.SetValue (or assigned to TestField.Value, which does what SetValue does: corpus:\"Probe Test Page Forms\"/Value_AssignOnEditableField_VersusSetValue) into a control over an Enum page variable selects the member that shows blank, whatever its name, ordinal, position in the declaration and declaring object: the control shows ' ' and OnValidate runs. That the declaring object does not matter is measured on a request page (corpus pull request 3039). Served on a Card or List open for edit, with or without a source table, and without one also on a StandardDialog and a hosted CardPart or ListPart (a card with a row is pinned apart). Served only when that member has the caption ' ', no other member shows blank, the control has no property but ApplicationArea, no modify of an extension names it and it has no trigger but OnValidate.",
    tests: "al-runner issue 12520: corpus codeunit 94595, Y86_NoSourcePage_EnumAndOptionBlank and Y86_SourceList_EnumAndOptionBlank.",
    probe: "corpus pull request 3077, pages/enum-setvalue-blank/EnumBlankPageVariable.al (codeunit \"LT PvBlank Tests\").",
    awaiting: Awaiting {
        issues: &[12520],
        cases: &[r#"corpus-pr3077:"LT PvBlank Tests""#],
        since: "2026-12-29",
    },
}

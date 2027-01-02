PageVariableNoMemberInteger => {
    id: "page-variable-no-member-integer",
    assumed: "TestField.SetValue of an Integer (not in a Variant) that is no value of the Enum or Option, negative or between or past the ordinals, on a control over a page variable of a top-level card without a source table, open for edit (also run modally), raises the validation error that names the held ordinal, as on a card with a row. Served only when the control has no property but ApplicationArea, no modify of an extension names it and it has no trigger. Pinned for the values 5 and 7 above the range (corpus:\"LT Y86 TestPage Values\"/Y86_NoSourcePage_EnumAndOptionBlank).",
    tests: "al-runner issue 12520: corpus codeunit 94595, Y86_NoSourcePage_EnumAndOptionBlank.",
    probe: "corpus pull request 3077, pages/enum-setvalue-blank/EnumBlankPageVariable.al (codeunit \"LT PvBlank Tests\").",
    awaiting: Awaiting {
        issues: &[12520],
        cases: &[r#"corpus-pr3077:"LT PvBlank Tests""#],
        since: "2026-12-30",
    },
}

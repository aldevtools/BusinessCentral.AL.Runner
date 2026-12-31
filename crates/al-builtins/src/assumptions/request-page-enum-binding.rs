RequestPageEnumBinding => {
    id: "request-page-enum-binding",
    assumed: "TestField.SetValue (or an assignment to TestField.Value) with a Text not in a Variant that is the name of an enum member with no other caption, on a report's own request page control over an Enum field of a global record that is neither temporary nor a data item (the table field has no OnValidate), over an element of a global Enum array, or over an Enum variable of the requestpage section, selects that member: the control's OnValidate runs and reads its ordinal, and a variable of the requestpage section keeps it. Served only for a control that stands in groups, has no property but ApplicationArea, has an OnValidate and no other trigger, is not changed by an extension, on a request page with no source record and no SaveValues, opened without a parameters text. A request page with a control over an Enum variable of the requestpage section opens only when every such control has this shape, and a test that reads such a control is not served.",
    tests: "al-runner issues 12637 and 12638 (the reporter's own repro).",
    probe: "corpus pull request 3108, pages/enum-setvalue-blank/EnumBlankRequestBindings.al (codeunit \"LT RqBind Tests\").",
    awaiting: Awaiting {
        issues: &[12637, 12638],
        cases: &[r#"corpus-pr3108:"LT RqBind Tests""#],
        since: "2026-12-31",
    },
}

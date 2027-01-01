RequestPageControlBinding => {
    id: "request-page-control-binding",
    assumed: "A control of a report's own request page without a source record has the declared type of the variable it is bound to, whatever the binding: a field of a global record (temporary or not, no data item), an element of a one-dimensional global array with a number index, or a variable of the requestpage section behave as a report variable does. Served for Text, Code, Integer, BigInteger, Decimal, Boolean, Date, Time, DateTime, Duration, Guid, DateFormula, Option and Enum, whatever properties, triggers or extension changes the control has; a record field or array element takes this type on an entry only when the page, the control and its groups leave Editable, Enabled and Visible absent or true. A request page with a control over a variable of the requestpage section opens only when that variable has one of these types. AssertEquals of a Text on a Code control over a variable, a record field or an array element, also of a reportextension's variable, compares the letter case, also where Editable or Enabled is false or a modify block changes the control (measured on a local BC, the round 3 cells of al-runner PR 12658; a control with Visible false is not found). SaveValues stores and restores a record field and an array element on every route that restores a report variable. The parameters text names a variable of the requestpage section as declared and a record field of type Code, Integer, Enum, Date or Boolean by its source with the quotes kept, and sets them by the same name. DecimalPlaces, AutoFormatType, AutoFormatExpression and OptionCaption of the table field do not act on a control over a field of a global record; the control's own do. An Option control with its own OptionCaption refuses a member name that is no caption. After a refused entry on an Option control, AssertEquals of a Text compares the ordinal. A member name as Text in a Variant on an Enum control over a record field, an array element or a variable of the requestpage section fails to evaluate. Spaces entered on an Enum control are refused on these bindings.",
    tests: "al-runner issues 12637 and 12638 (the reporter's own repro).",
    probe: "corpus pull request 3134, pages/request-control-bindings/LTRqMBindingTests.al (codeunit \"LT RqM Tests\") and LTRqPSourceTests.al (codeunit \"LT PQ Source Tests\"). The letter case, Visible, AutoFormat and SaveValues cells are in LTRqPDecoTests.al (\"LT PQ Deco Tests\"), LTRqPFormatTests.al (\"LT PQ Format Tests\") and LTRqPKeptTests.al (\"LT PQ Kept Tests\"), commit eee7494e2, part of that pull request; its CI has not run them yet. Measured on a local BC of the 28 series only.",
    awaiting: Awaiting {
        issues: &[12637, 12638],
        cases: &[
            r#"corpus-pr3134:"LT RqM Tests""#,
            r#"corpus-pr3134:"LT PQ Source Tests""#,
            r#"corpus-pr3134:"LT PQ Deco Tests""#,
            r#"corpus-pr3134:"LT PQ Format Tests""#,
            r#"corpus-pr3134:"LT PQ Kept Tests""#,
        ],
        since: "2026-12-31",
    },
}

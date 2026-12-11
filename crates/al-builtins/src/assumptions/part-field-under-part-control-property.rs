PartFieldUnderPartControlProperty => {
    id: "part-field-under-part-control-property",
    assumed: "TestField.Editable() of a field of a part reads No while its part control's Editable (an expression, evaluated at the read) is false, and the field's own answer while it is true; Enabled() does the same with the part control's Enabled (an expression, or the literal Enabled = false); neither property changes the other read. Served on the shapes corpus PR 2143 measures beyond the pinned one (al-vm pages/part_field_gate.rs): a Card without a source table, a Document, a Card with a source table and an unlinked part, a CardPart; an expression that compares a Text page variable, negates a Boolean one, or reads a field of the host's Rec; the variable set by SetValue of a host field, the field's OnValidate, an action or OnOpenPage; each host opened by the test's own OpenEdit; Enabled() of a field behind a literal Editable = false on any of these hosts. OpenView only on a Card without a source table with an unlinked ListPart behind an Editable expression and no Enabled, and only while the expression is false (true is refused: BC answers the field's own Editable, which the runner does not serve in view mode). A part further down a chain of parts, another host or part page type, a literal true, and another open keep the earlier answer.",
    tests: "No Microsoft test is counted here. Tests-ERM sales and purchase document tests read fields of a lines part behind `Editable = IsSalesLinesEditable; Enabled = IsSalesLinesEditable;` on Document pages (ERM Sales Quotes BlankSalesQuoteLinesUneditable reads the answer No).",
    probe: "Corpus PR 2143, tests/al-language/pages/parts/PartEditableExprSources.al (codeunit 67251 \"LT PEX Part Editable Tests\"): the reporter's Card and one host per flipped fact, each read while the expression is false, once it is true and once it is false again.",
    awaiting: Awaiting {
        issues: &[10709],
        cases: &[r#"corpus-pr2143:"LT PEX Part Editable Tests""#],
        since: "2026-12-11",
    },
}

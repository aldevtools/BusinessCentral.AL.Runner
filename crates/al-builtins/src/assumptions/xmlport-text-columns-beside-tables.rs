XmlportTextColumnsBesideTables => {
    id: "xmlport-text-columns-beside-tables",
    assumed: "A VariableText export whose text element columns stand in two table elements side by side, or in a table element and the table element nested in it, writes them as it writes field columns: with or without a LinkTable between the two siblings, with the default or a declared table separator and field delimiter, and with the text columns in one or both of them. Two cases where a table element has no record are served only when every column of both is a text element and a LinkTable names the first: a second sibling without a record adds nothing, no table separator either, and a parent without a child record of a nested MinOccurs = Zero table element writes its own values, a field separator and the table separator. Every other state of a table element without a record keeps refusing.",
    tests: "No Microsoft test: an outside suite (al-runner issue 11492) has this shape.",
    probe: "Corpus PR 2051 (merged, not in the pinned corpus yet), tests/al-language/objects/xmlport/properties/minoccurs/XPXTMTests.Codeunit.al: XTM_TwoTablesText_HeaderOnce_ViewOneHeader, _ViewHeaderWithoutLines, _NoView, _DefaultTableSeparator_ViewOneHeader, _HeaderUnbounded_NoView, _DefaultDelimiter_ViewOneHeader, XTM_TwoTablesText_LineNotLinked_ViewOneHeader, XTM_TextInHeaderOnly_ViewOneHeader, XTM_TextInLineOnly_ViewOneHeader and XTM_NestedText_NoView, the same on every BC major the corpus covers.",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2051:"XP XTM Tests""#],
        since: "2026-12-24",
    },
}

XmlportTextTableWithoutRecord => {
    id: "xmlport-text-table-without-record",
    assumed: "A VariableText or FixedText export with two table elements side by side, or with one nested in the other, writes one separator that waits for the next value: the end of a column, of a record and of a table element each leave theirs, a stronger one replaces a weaker one that still waits, and the one that waits at the end of the export is not written. So a sibling or a nested table element without a record, or with every record skipped in OnAfterGetRecord, still ends with the table separator, whatever its MinOccurs, LinkTable and columns. A table element that a Break in OnAfterGetRecord ends writes no table separator, a Quit leaves what was written so far, and a Break in OnPreXmlItem of the first sibling leaves out the second one with its OnPreXmlItem.",
    tests: "No Microsoft test: an outside suite (al-runner issue 11492) has this shape.",
    probe: "Corpus PR 2678 (draft), tests/al-language/objects/xmlport/properties/minoccurs/XPXTOTests.Codeunit.al: the XTO_ cells.",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2678:"LT XTM Once Tests""#],
        since: "2026-12-24",
    },
}

XmlportTextTableWithoutRecord => {
    id: "xmlport-text-table-without-record",
    assumed: "A VariableText or FixedText export with two table elements side by side, or with one nested in the other, writes one separator that waits for the next value: the end of a column, of a record and of a table element each leave theirs, a stronger one replaces a weaker one that still waits, and the one that waits at the end of the export is not written. So a sibling or a nested table element without a record, or with every record skipped in OnAfterGetRecord, still ends with the table separator, whatever its MinOccurs, LinkTable and columns. A table element that a Break in OnAfterGetRecord ends writes no table separator, a Quit leaves what was written so far, and a Break in OnPreXmlItem of the first sibling leaves out the second one with its OnPreXmlItem. A TableSeparator set while the export runs is the one in force when a table element ends, not when its parent record started or the export ends; the record separator that end replaces is the one the records were written with. Separators of the same text are one to BC: a record without a value then leaves one separator, not two.",
    tests: "No Microsoft test: an outside suite (al-runner issue 11492) has this shape.",
    probe: "Corpus PR 2678 (draft), tests/al-language/objects/xmlport/properties/minoccurs/XPXTOTests.Codeunit.al: the XTO_ cells. Also tests/al-language/objects/xmlport/properties/minoccurs/textstates/: `LT XTS Occurs A Tests`, `LT XTS Occurs B Tests`, `LT XTS Separator Tests`, `LT XTS Sep Set Tests`, `LT XTS Sep Equal Tests` (the measured states).",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2678:"LT XTM Once Tests""#, r#"corpus-pr2678:"LT XTS Occurs A Tests""#, r#"corpus-pr2678:"LT XTS Occurs B Tests""#, r#"corpus-pr2678:"LT XTS Separator Tests""#, r#"corpus-pr2678:"LT XTS Sep Set Tests""#, r#"corpus-pr2678:"LT XTS Sep Equal Tests""#],
        since: "2026-12-24",
    },
}

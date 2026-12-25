XmlportTextColumnFlow => {
    id: "xmlport-text-column-flow",
    assumed: "Skip, Break and Quit in OnBeforePassVariable of a text element column of a VariableText export do what they do in OnBeforePassField of a field column, in any column position: Skip leaves the column and its field separator out of the record, Break ends the record before the column and leaves out the table element nested in it, Quit ends the export with what was written so far and without OnPostXmlPort. So, when the record and table separators have different text, a record with all its columns left out is an empty line. BreakUnbound there refuses.",
    tests: "No Microsoft test: found with al-runner issue 11492.",
    probe: "Corpus PR 2678 (draft), tests/al-language/objects/xmlport/properties/minoccurs/XPXTOTests.Codeunit.al: the XTO_ cells. Also tests/al-language/objects/xmlport/properties/minoccurs/textstates/: `LT XTS Separator Tests`, `LT XTS Sep Equal Tests` (left out columns).",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2678:"LT XTM Once Tests""#, r#"corpus-pr2678:"LT XTS Separator Tests""#, r#"corpus-pr2678:"LT XTS Sep Equal Tests""#],
        since: "2026-12-24",
    },
}

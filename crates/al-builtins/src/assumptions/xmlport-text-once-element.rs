XmlportTextOnceElement => {
    id: "xmlport-text-once-element",
    assumed: "A table element of a VariableText or FixedText export reads its next record with Next() on its own record, after OnAfterGetRecord and the columns and as the triggers left it: a record they deleted, changed, inserted or filtered away, or a Next() of their own, counts. So does a write to that record itself in OnAfterGetRecord or in OnBeforePassField: a key field set higher than every record, lower, to its own or to the last key without Modify, Rename to a higher or a middle key (the table keeps the new key, and a Rename to an existing key is an error), Reset (which also drops the SetTableView filter), SetCurrentKey and SetAscending. Nothing is restored, so an export whose write keeps giving the same next record does not end, on BC either; the test time limit stops it. It does so after a Skip as well, not after a Break or a Quit. With MaxOccurs = Once over more than one record the element stops after that one step: it writes the first record only, or nothing when that one is skipped, runs OnAfterGetRecord once, and then holds the second record, which OnPostXmlPort, a table element whose LinkTable names it and the next OnAfterGetRecord of a parent read. A nested one does so on each pass of its parent.",
    tests: "No Microsoft test: an outside suite (al-runner issue 11492) has this shape.",
    probe: "Corpus PR 2051 (merged, not in the pinned corpus yet), XPXTMTests.Codeunit.al: XTM_TwoTablesText_HeaderOnce_NoView; and corpus PR 2678 (draft), tests/al-language/objects/xmlport/properties/minoccurs/XPXTOTests.Codeunit.al: the XTO_ cells. Also tests/al-language/objects/xmlport/properties/minoccurs/textstates/: `LT XTS Occurs Tests` (every MaxOccurs and MinOccurs), `LT XTS Write Tests` (the writes to the element's record).",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2051:"XP XTM Tests""#, r#"corpus-pr2678:"LT XTM Once Tests""#, r#"corpus-pr2678:"LT XTS Occurs Tests""#, r#"corpus-pr2678:"LT XTS Write Tests""#],
        since: "2026-12-24",
    },
}

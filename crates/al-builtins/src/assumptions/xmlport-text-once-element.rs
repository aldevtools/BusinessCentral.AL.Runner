XmlportTextOnceElement => {
    id: "xmlport-text-once-element",
    assumed: "A table element of a VariableText or FixedText export reads its next record with Next() on its own record, after OnAfterGetRecord and the columns and as the triggers left it: a record they deleted, changed, inserted or filtered away, or a Next() of their own, counts. It does so after a Skip as well, not after a Break or a Quit. With MaxOccurs = Once over more than one record the element stops after that one step: it writes the first record only, or nothing when that one is skipped, runs OnAfterGetRecord once, and then holds the second record, which OnPostXmlPort, a table element whose LinkTable names it and the next OnAfterGetRecord of a parent read. A nested one does so on each pass of its parent.",
    tests: "No Microsoft test: an outside suite (al-runner issue 11492) has this shape.",
    probe: "Corpus PR 2051 (merged, not in the pinned corpus yet), XPXTMTests.Codeunit.al: XTM_TwoTablesText_HeaderOnce_NoView; and corpus PR 2678 (draft), tests/al-language/objects/xmlport/properties/minoccurs/XPXTOTests.Codeunit.al: the XTO_ cells. Also tests/al-language/objects/xmlport/properties/minoccurs/textstates/: `LT XTS Occurs A Tests`, `LT XTS Occurs B Tests` (every MaxOccurs and MinOccurs).",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2051:"XP XTM Tests""#, r#"corpus-pr2678:"LT XTM Once Tests""#, r#"corpus-pr2678:"LT XTS Occurs A Tests""#, r#"corpus-pr2678:"LT XTS Occurs B Tests""#],
        since: "2026-12-24",
    },
}

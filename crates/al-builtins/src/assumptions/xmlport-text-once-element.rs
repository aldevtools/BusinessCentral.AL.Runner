XmlportTextOnceElement => {
    id: "xmlport-text-once-element",
    assumed: "A VariableText or FixedText export of a table element with MaxOccurs = Once over more than one record writes the first record only and runs OnAfterGetRecord once. A top-level table element then holds the second record: OnPostXmlPort and a table element whose LinkTable names it read that one. A nested one takes the first child record on each pass of its parent. A record skipped in OnAfterGetRecord counts as the one record; a skipped header of a linked VariableText pair leaves an empty part before the table separator. After a Break the element holds the first record.",
    tests: "No Microsoft test: an outside suite (al-runner issue 6924) has this shape.",
    probe: "Corpus PR 2051 (merged, not in the pinned corpus yet), XPXTMTests.Codeunit.al: XTM_TwoTablesText_HeaderOnce_NoView; and corpus PR XTMONCEPR (draft), tests/al-language/objects/xmlport/properties/minoccurs/XPXTOTests.Codeunit.al: the XTO_ cells.",
    awaiting: Awaiting {
        issues: &[11492],
        cases: &[r#"corpus-pr2051:"XP XTM Tests""#, r#"corpus-prXTMONCEPR:"LT XTM Once Tests""#],
        since: "2026-12-24",
    },
}

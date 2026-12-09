XmlportRootOnceZeroLines => {
    id: "xmlport-root-once-zero-lines",
    assumed: "XmlPort export (Format = Xml, FormatEvaluate = Legacy, Direction = Export, no namespaces, no InlineSchema, no PreserveWhiteSpace, with or without Encoding = UTF8) whose root is a table element with MaxOccurs = Once and MinOccurs = Zero (OnAfterGetRecord its only trigger, the root body of `xmlport-root-once-zero-rows`) with leaf text elements and one linked line table element below it: the line has LinkFields, no SourceTableView or CalcFields, leaf text elements without MinOccurs or MaxOccurs, and an OnAfterGetRecord that is one assignment of constants and Format of its own fields to a text variable. The ports declare either the text elements with MaxOccurs = Once and the line with MinOccurs = Once and MaxOccurs = Unbounded, or none of them. The export is run through Xmlport.Export(Id, OutStream, Head) on a record of the root's table with SetRecFilter or no filter. The decoded text of the document (the cells pin decoded text, not the bytes of the UTF-16 output) is the same with and without the declarations, one root for the first head only, each line of that head as one line element, an empty line element for a head without lines, and the XML declaration alone for no head; only the encoding named in the declaration differs. A text element that was never set is written empty. Not measured and refused: MinOccurs = Zero or MaxOccurs = Once on the line, an element after the line, field elements in the line, an unlinked line, import, namespaces, a temporary line table, a root body or OnPostXmlPort other than the cells', three or more heads.",
    tests: "No Microsoft test. An outside report (al-runner issue 6924): the export ports `EDI Export Desadv` and `EDI Export Invoice` of a partner EDI app.",
    probe: "Corpus PR 2069 (merged on corpus master, not yet pinned), tests/al-language/xmlports/shapes-properties/XpRootTableOnceZeroExport.al, ROZL_* (xmlports 75207-75209 on the tables of XpNestedMinOnceExport.al): four filters (one head with two lines, one head without lines, no head, two heads with the first one without lines) on the port with the declarations and no Encoding, the same with Encoding = UTF8, and the control port without declarations, asserted, the same text on all three measured major versions (reporter's measuring run).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16MinOnce_OneHeadTwoLines"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16MinOnce_OneHeadNoLines"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16MinOnce_NoHead"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16MinOnce_TwoHeads"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf8MinOnce_OneHeadTwoLines"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf8MinOnce_OneHeadNoLines"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf8MinOnce_NoHead"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf8MinOnce_TwoHeads"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16Default_OneHeadTwoLines"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16Default_OneHeadNoLines"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16Default_NoHead"#,
            r#"corpus-pr2069:"XP ROZ Tests"/ROZL_Utf16Default_TwoHeads"#,
        ],
        since: "2026-12-09",
    },
}

XmlportRootOnceZeroLines => {
    id: "xmlport-root-once-zero-lines",
    assumed: "XmlPort export (Format = Xml, FormatEvaluate = Legacy, Direction = Export, no namespaces, no InlineSchema, no PreserveWhiteSpace, no request page, with or without Encoding = UTF8) whose root is a table element with MaxOccurs = Once and MinOccurs = Zero with leaf text elements and one linked line table element below it. The port holds two triggers and nothing else (no OnInitXmlPort, OnPreXmlPort or OnPostXmlPort, no procedure): the root's OnAfterGetRecord is one assignment of a field of the root record to a text element of the root, the line's OnAfterGetRecord is one assignment of constants and Format of the line's own fields to a text element of the line. The line has LinkFields, no SourceTableView, UseTemporary or CalcFields; its leaf text elements declare no MinOccurs or MaxOccurs. The ports declare either all of the following or none of it: the root's text elements with MinOccurs = Once and MaxOccurs = Once, and the line with MinOccurs = Once and MaxOccurs = Unbounded; a mix (one of them declared alone, or only some) is not measured. The export is the static Xmlport.Export(Id, OutStream, Head) with a record of the root's table that carries a filter selecting no head, one head or two (the cells: SetRecFilter, SetRange, SetFilter). The decoded text of the document (the cells pin decoded text, not the bytes of the UTF-16 output) is the same with and without the declarations, one root for the first head only, each line of that head as one line element, an empty line element for a head without lines, and the XML declaration alone for no head; only the encoding named in the declaration differs. A text element that was never set is written empty. Not measured and refused: MinOccurs = Zero or MaxOccurs = Once on the line, an element after the line, field elements in the line, an unlinked line, import, namespaces, a temporary line table, any other declaration mix, a line without OnAfterGetRecord, an assignment to another variable or to an element of the other table element, any other trigger, procedure or request page, the instance form of Export, a record without a filter, three or more heads.",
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

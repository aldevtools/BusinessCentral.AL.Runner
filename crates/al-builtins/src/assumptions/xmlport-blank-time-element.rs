XmlportBlankTimeElement => {
    id: "xmlport-blank-time-element",
    assumed: "XmlPort import, Format = Xml, with FormatEvaluate = Xml of a field element without text right below its table element into a Time field gives 00:00:00, not 0T, with and without OnAfterAssignField, also self-closing. An element of one space fails the schema check. Other white space, PreserveWhiteSpace, a text format, an element at another place and one with nodes below it keep main's 0T.",
    tests: "No Microsoft test is known to need it.",
    probe: "Corpus PR 2909 (open), tests/al-language/xmlports/import/XpAfterAssignValidatedField.al, the tests *_FTim_Blank, *_FTim_BlankSpace and *_FTim_SelfClosing: measured on a local BC of the middle supported major, the other majors by its CI.",
    awaiting: Awaiting {
        issues: &[11634],
        cases: &[
            r#"corpus-pr2909:"XP AAV Types Tests""#,
        ],
        since: "2026-12-26",
    },
}

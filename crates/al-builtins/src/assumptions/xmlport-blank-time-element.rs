XmlportBlankTimeElement => {
    id: "xmlport-blank-time-element",
    assumed: "XmlPort import with FormatEvaluate = Xml of a field element without text into a Time field gives 00:00:00, not 0T, with and without OnAfterAssignField. A blank field attribute leaves the field as it is.",
    tests: "No Microsoft test is known to need it.",
    probe: "Corpus PR 9999 (open), tests/al-language/xmlports/import/XpAfterAssignValidatedField.al, the tests *_FTim_Blank: measured on a local BC of the middle supported major, the other majors by its CI.",
    awaiting: Awaiting {
        issues: &[11634],
        cases: &[
            r#"corpus-pr9999:"XP AAV Types Tests""#,
        ],
        since: "2026-12-26",
    },
}

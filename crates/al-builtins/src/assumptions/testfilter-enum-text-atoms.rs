TestfilterEnumTextAtoms => {
    id: "testfilter-enum-text-atoms",
    assumed: "TestPage.Filter.SetFilter on an Enum field drops each atom of the text (split at '|') that is blank, another case of a value caption or name, a caption or name in quotes or with blanks around it, a name that is not the caption, '*', the start of a caption with '*', a caption in brackets, or '=Order' where Order is a caption (another member after '=' is not measured). An atom that is exactly a caption, an ordinal or an operator form of captions (<>C, C..C, >C, >=C, <C, <=C, C.., ..C, C&<>C) stays. When none stays no filter is set and no error is raised, else the filter is the kept atoms joined by '|' (al-vm pages/filter_enum_text.rs). Served only on a List or Worksheet the test opened with its own OpenView or OpenEdit, session language 1033, an Enum without an enumextension value, a CaptionML or a translation, a field with a control and no filter on it, not on a new row of New() or typing, an '=' atom only alone or with exact captions; and for a text that starts with '=' only where no record-read trigger, subscriber or extension of the page or its parts sees the reads after it. Every other text and shape keeps the earlier answer.",
    tests: "No Microsoft test run on BC for this shape here. The corpus run of the probe answers alike on every major of its CI.",
    probe: "Corpus PR 2406 (merged, not in the pin yet), tests/al-language/testpage/filters/FilterFactsTests.al, the Text_* tests: 43 texts on List and Worksheet pages over temporary and database sources.",
    awaiting: Awaiting {
        issues: &[8230],
        cases: &[r#"corpus-pr2406:"FFC Tests""#],
        since: "2026-12-24",
    },
}

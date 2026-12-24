TestfilterEnumTextAtoms => {
    id: "testfilter-enum-text-atoms",
    assumed: "TestPage.Filter.SetFilter on an Enum field reads each atom of the text (split at '|') on its own. An atom stays when it is exactly a value caption (a blank caption included: a space, or the empty atom), an ordinal of a value, or <>C, C..C, >C, >=C, <C, <=C, C.., ..C, C&<>C of non-blank captions. An atom is dropped when it is any other blank atom, a quoted blank, another case of a value caption or name, a caption or name in quotes or with blanks around it, a name that is not the caption, '*', the start of a caption with '*', a caption in brackets, or '=' before nothing, a blank, a quoted blank or a caption. When none stays no filter is set and no error is raised, else the filter is the kept atoms joined by '|'. When a kept atom is the empty caption and every kept atom is a caption, GetFilter reads the kept atoms as typed (al-vm pages/filter_enum_text.rs). Served only on a List or Worksheet the test opened with its own OpenView or OpenEdit, session language 1033, an Enum without an enumextension value, a CaptionML or a translation, a field with a control and no filter on it, not on a new row of New() or typing; a non-empty text; and for a text that starts with '=' only where no record-read trigger, subscriber or extension of the page or its parts sees the reads after it. Every other text and shape keeps the earlier answer.",
    tests: "No Microsoft test run on BC for this shape here. The corpus run of the probe answers alike on every major of its CI.",
    probe: "Corpus PR 2406 (merged, not in the pin yet), tests/al-language/testpage/filters/FilterFactsTests.al, the Text_* tests: 43 texts on List and Worksheet pages over temporary and database sources. Blank member captions: corpus PR 2713 (open), tests/al-language/testpage/filters/EnumBlankCaptionTextAtoms.al.",
    awaiting: Awaiting {
        issues: &[8230],
        cases: &[r#"corpus-pr2406:"FFC Tests""#, r#"corpus-pr2713:"ETA Tests""#],
        since: "2026-12-24",
    },
}

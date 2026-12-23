ConstPartShowsNoRow => {
    id: "const-part-shows-no-row",
    assumed: "A ListPart or a CardPart linked by const(..) entries does not apply the link while its Card or Document host stands on no record: Filter.GetFilter is empty, a row it inserts gets no const value, and it shows no row, also where lines match the link. A ListPart reaches no row of the table; a move between the lines the test made reads the line again and shows the part blank. A CardPart answers No to First() and Last() and reaches any line with Next() and GoToKey. CurrPage.Update saves what was typed and opens the part again. A host that gains its first record makes the part apply the link and read its rows. A field bound to the record of a CardPart that shows no row reads TestField.Editable() No, and so does an unlinked CardPart with a literal Editable = true on a Card without a source table. Served (al-vm pages/part_host_state/no_row.rs) on a part control outside the FactBoxes area without a property or with a literal Editable = true or Enabled = true, not added by a page extension, that no other part names as its Provider, on a host that has not switched its mode or been locked since it opened, opened by OpenEdit, OpenView, OpenNew, or Page.Run or a Page variable under a trap. Every other host, route, part, link or part control keeps the earlier answer.",
    tests: "No Microsoft test is counted here.",
    probe: "Corpus PR 2615 (open), tests/al-language/pages/parts/ConstPartNoHostRecord.al (codeunit 72669 \"LT CNH Tests\"); corpus PR 2588 (merged), tests/al-language/pages/parts/PartUnderGroupRowState.al (codeunit 81132 \"LT PGR Row Tests\").",
    awaiting: Awaiting {
        issues: &[11290],
        cases: &[r#"corpus-pr2615:"LT CNH Tests""#, r#"corpus-pr2588:"LT PGR Row Tests""#],
        since: "2026-12-23",
    },
}

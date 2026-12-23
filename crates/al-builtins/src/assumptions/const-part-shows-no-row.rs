ConstPartShowsNoRow => {
    id: "const-part-shows-no-row",
    assumed: "A ListPart or a CardPart linked by const(..) entries shows no row while its Card or Document host, opened by the test's OpenEdit or OpenView, stands on no record, also where lines match the link. A field bound to the record of a const-linked CardPart that shows no row reads TestField.Editable() No. The same Editable() read holds for an unlinked CardPart with a literal Editable = true that shows no row on a Card without a source table. Served (al-vm pages/part_host_state/no_row.rs) on a part control outside the FactBoxes area without a property or with a literal Editable = true or Enabled = true, not added by a page extension, on a host that has not switched its mode or been locked since it opened; the rows only for a host with a source table and a part page without OnFindRecord, OnNextRecord and OnNewRecord that no other part names as its Provider, the Editable() read on the routes OpenEdit, OpenView, OpenNew and Run of a trapped Page variable. Every other host, route, part, link or part control keeps the earlier answer.",
    tests: "No Microsoft test is counted here.",
    probe: "Corpus PR 2588 (merged), tests/al-language/pages/parts/PartUnderGroupRowState.al (codeunit 81132 \"LT PGR Row Tests\").",
    awaiting: Awaiting {
        issues: &[11290],
        cases: &[r#"corpus-pr2588:"LT PGR Row Tests""#],
        since: "2026-12-23",
    },
}

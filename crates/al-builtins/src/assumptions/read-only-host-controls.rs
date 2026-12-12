ReadOnlyHostControls => {
    id: "read-only-host-controls",
    assumed: "A page that says Editable = false makes its controls read Editable() No beyond the pinned List and Card: a page-variable control of a Document or a ListPlus (al-vm pages/format.rs `control_editable`), and every field of its parts. TestField.Editable() of a field of a ListPart or CardPart whose host page (a Card, a Document or a ListPlus that is no part, not in lookup mode, no page extension of host or part) says Editable = false reads No, whether the field is bound to a field of Rec, a page variable (also one whose control says Editable = true) or an element of a page array of a type corpus PR 2144 measured, by every route, under every part control and its properties, whatever the field control's properties and the part's and host's CurrPage.Editable(true) in OnOpenPage, and over every row (al-vm pages/read_only_host_part.rs). CurrPage.Editable(false) in the host's OnOpenPage and the test's OpenView are not this rule.",
    tests: "No Microsoft test run on BC for this shape here. Corpus PR 2144 (merged) asserts the part's page-variable and array-element cells No under a Card that says Editable = false, by OpenEdit and OpenView (OpenEdit_ReadOnlyCardHost_PartCells, OpenView_ReadOnlyCardHost_PartCells).",
    probe: "Corpus PR 2204, tests/al-language/pages/parts/ReadOnlyHostPartCells.al, codeunit 80792 LT RHP Tests: 34 tests in two rounds, the host made read-only by its Editable = false, by CurrPage.Editable(false), by OpenView, next to editable hosts; four hosts, five routes, three parts, five part controls, empty and second rows; round 2 the part control's, part page's and field control's properties and CurrPage.Editable(true) in the part's and the host's OnOpenPage, one at a time; the same on every major of the corpus CI.",
    awaiting: Awaiting {
        issues: &[10726],
        cases: &[r#"corpus-pr2204:"LT RHP Tests""#],
        since: "2026-12-12",
    },
}

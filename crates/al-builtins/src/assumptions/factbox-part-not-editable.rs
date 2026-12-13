FactboxPartNotEditable => {
    id: "factbox-part-not-editable",
    assumed: "A CardPart or a ListPart with a source table that its host declares in the FactBoxes area is not editable (al-vm pages/factbox_part_editable.rs): TestField.Editable() of a field bound to its record reads No and TestPart.Editable() reads No; a field bound to a page variable of the part reads No when the host opened for edit, on a ListPart, or behind a part control that says Editable = false, and keeps its own answer on a CardPart whose host opened for view or new, also after the Edit or View action. Served on a top Card, List, Document or ListPlus host opened by the test's OpenEdit, OpenView or OpenNew, by Run of a Page variable after SetRecord caught by TestPage.Trap, or by the static Page.RunModal(Id, Rec) answered by a ModalPageHandler, with the Edit or View action only after OpenEdit or OpenView, no lookup mode and no code that set the Editable of the host or the part; a part page that does not say Editable = false; a part control of the page or of a page extension with no property but ApplicationArea, SubPageLink (field(...) entries, no SubPageView), Provider and a literal Editable. Every other shape keeps the earlier answer.",
    tests: "No Microsoft test is known to read it. Measured on every Business Central major the probes run on, by corpus PR 2211 (run 49140576677) and corpus PR 2229.",
    probe: "Corpus PR 2211 (merged on corpus master, not yet in the pin), tests/al-language/pages/parts/FactBoxPartEditable.al, codeunit 80334 LT PFB FactBox Tests, every test; corpus PR 2229, tests/al-language/pages/parts/FactBoxPartNeighbours.al, codeunit 80481 LT PFN FactBox Neighbour Tests, every test; corpus PR 2206 (merged on corpus master), tests/al-language/pages/parts/CardPartNoRowNeighbours.al, the FactBox read of every Card test.",
    awaiting: Awaiting {
        issues: &[10797],
        cases: &[r#"corpus-pr2211:"LT PFB FactBox Tests""#, r#"corpus-pr2229:"LT PFN FactBox Neighbour Tests""#],
        since: "2026-12-13",
    },
}

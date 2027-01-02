ArrayElementControlEditable => {
    id: "array-element-control-editable",
    assumed: "Editable() of a page's own control bound to an element of a one-dimensional page array with a number index (`field(Cell1; CellData[1])`) answers as a control bound to a plain page variable does in the same state (al-vm pages/array_element_editable.rs). Served only where the probe measured it: an element of Decimal, Integer, Text, Code, Boolean, Date or Option; a ListPart or CardPart shown by a Card that is no part, has no source table and does not say Editable = false, its part control directly in the host's Content area (not a FactBox) with no property but ApplicationArea, Editable, Enabled and a Visible expression, or a Card or List that is no part; a stored row, an empty table (a new line only where the open itself landed on it), the line a New() call started on a List or ListPart by OpenEdit and not left since, a Card's new record after New() by OpenEdit, the unsaved record of OpenNew of a Card over a table (not in a page that says Editable = false); the test's own OpenEdit or OpenView (or OpenNew of a Card), the mode not switched, not in lookup mode, not a request page; no CurrPage.Editable assignment in the page code (OnInit of a part included) other than CurrPage.Editable(false) in OnOpenPage of a Card that is no part; no page extension of the page or its host. Every other state refuses.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 10710 ran the repro on a real Business Central container of the newest major (2 of 2 passed); Base App's matrix parts (page 9237 Resource Capacity Matrix, `field(Field1; MATRIX_CellData[1])`) have the shape.",
    probe: "Corpus PR 2144, tests/al-language/pages/array-element-fields/ArrayElementCellEditable.al, codeunit 78883 LT ACE Tests: 61 tests in two rounds, the array element next to a plain-variable twin; the two answer alike in every state on every major of the corpus CI.",
    awaiting: Awaiting {
        issues: &[10710],
        cases: &[r#"corpus-pr2144:"LT ACE Tests""#],
        since: "2026-12-11",
    },
}

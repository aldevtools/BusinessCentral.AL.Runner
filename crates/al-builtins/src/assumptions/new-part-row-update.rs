NewPartRowUpdate => {
    id: "new-part-row-update",
    assumed: "CurrPage.Update in the OnValidate of a control of a ListPart that stands on its new row, on a Card, Document or ListPlus host. Update(true) stores the typed row and the part stays on it: it reads the row (the blank line as xRec), the rows after it, the rows before it back to the first, the row twice and OnAfterGetCurrRecord. Update(false) without UpdatePropagation Both drops the typed row: the part reads its rows from the first, then comes back to a blank line (OnNewRecord, OnAfterGetCurrRecord); an empty part lands on the blank line three times. Update(false) with Both keeps the typed row unread. With Both the host reads its row before the part in every case; without Both it reads its row after the part, only when its stored row changed.",
    tests: "Tests that type a value into the new row of a list part whose control calls CurrPage.Update in its OnValidate.",
    probe: "Open corpus pull request 2710, codeunit \"NPR Tests\" (81 cells NewPartRow_*, BC 28.5).",
}

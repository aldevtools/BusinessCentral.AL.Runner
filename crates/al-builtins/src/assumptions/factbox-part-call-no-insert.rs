FactboxPartCallNoInsert => {
    id: "factbox-part-call-no-insert",
    assumed: "The first field read, First, Visible or Editable of a field-linked part in the FactBoxes area, or Visible or Editable of one of its fields, on a new, unchanged Card or Document row inserts nothing; the row is inserted at Close. This holds for a ListPart or CardPart and while the part shows a stored row of the blank key. A part of a Provider chain that a page extension added is not in this entry: it inserts at the call.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2515 (merged, not pinned yet), objects/page/properties/provider/ObjPlpProviderTests.Codeunit.al: OpenNew, then one call on a FactBoxes part, the host's insert traced at the call, after the key is typed and at Close. Corpus pull request 2546 (merged, not pinned yet), ObjPlrProviderTests.Codeunit.al beside it: a single FactBox part while a line with a blank host key is stored.",
    awaiting: Awaiting {
        issues: &[7748],
        cases: &[r#"corpus-pr2515:"OBJ PLP Provider Tests""#, r#"corpus-pr2546:"OBJ PLR Provider Tests""#],
        since: "2026-12-22",
    },
}

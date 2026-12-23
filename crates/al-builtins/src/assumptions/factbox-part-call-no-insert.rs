FactboxPartCallNoInsert => {
    id: "factbox-part-call-no-insert",
    assumed: "The first field read, First, Visible or Editable on a field-linked part in the FactBoxes area of a new, unchanged Card row inserts nothing; the Card inserts the row at Close. A part of a Provider chain that a page extension added is not in this entry: it inserts at the call.",
    tests: "No Microsoft test.",
    probe: "Open corpus pull request 2515, objects/page/properties/provider/ObjPlpProviderTests.Codeunit.al: OpenNew, then one call on a FactBoxes part, the host's insert traced at the call, after the key is typed and at Close.",
    awaiting: Awaiting {
        issues: &[7748],
        cases: &[r#"corpus-pr2515:"OBJ PLP Provider Tests""#],
        since: "2026-12-22",
    },
}

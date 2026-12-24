OverlongEntryHeldForSave => {
    id: "overlong-entry-held-for-save",
    assumed: "A TestPage SetValue of a text longer than the field fails at SetValue only if something validates the entry: a variable or global-record control, a FlowField, an OnValidate, a modify() validate trigger, a validate event subscriber or a TableRelation; a validated Code entry raises TestValidation. A Numeric table field checks the characters of the entry before its length. Else the SetValue succeeds, Value() reads the text (Code upper-cased), the row does not get it, and the next save of the page fails with the length message of the first held entry in page order. Close raises it with the code TestWrapped and a second Close succeeds. The moves, the Finds, a filter and New() leave the page on its row, an action does not run, and the page stores nothing any more. A modal page answers None, or LookupCancel after a Cancel. A new row whose key holds the entry is not inserted. A part keeps its entry while the host moves. On a ConfirmationDialog a step that leaves the row saves nothing, neither a valid edit nor a new row, and drops the held entry; Next and Previous that answer No keep both, New() on a stored row raises the entry and closes the page, Yes and No save the row. On the new line New() started below a row Next goes to the first row and Previous stays; on the untouched line OpenNew() opened Next goes to the second row and Previous shows the first, answering No. A FlowFilter control, a request page and the blank line of an empty view are not covered.",
    tests: "The repro of al-runner issue 11383.",
    probe: "Corpus PR 2633, tests/al-language/testpage/overlong-setvalue/OverlongSetValue.al, codeunits \"LT OVL Tests\" and \"LT OVH ... Tests\".",
    awaiting: Awaiting {
        issues: &[11383],
        cases: &[r#"corpus-pr2633:"LT OVL Tests""#, r#"corpus-pr2633:"LT OVH Row Tests""#, r#"corpus-pr2633:"LT OVH Part Tests""#, r#"corpus-pr2633:"LT OVH Shape Tests""#, r#"corpus-pr2633:"LT OVH Modal Tests""#, r#"corpus-pr2633:"LT OVH Conf Tests""#, r#"corpus-pr2633:"LT OVH Conf New Tests""#],
        since: "2026-12-23",
    },
}

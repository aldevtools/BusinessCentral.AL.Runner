OverlongEntryHeldForSave => {
    id: "overlong-entry-held-for-save",
    assumed: "A TestPage SetValue of a text longer than the field fails at SetValue only if something validates the entry: a variable or global-record control, an OnValidate, a modify() validate trigger, a validate event subscriber or a TableRelation. Else the SetValue succeeds, Value() reads the text (Code upper-cased), and the save of the page fails with the length message: Close raises it with the code TestWrapped and a second Close succeeds, the moves and New() leave the page on its row, an action does not run, a modal page's OK raises nothing. A Code entry that is validated raises TestValidation. A Numeric table field checks the characters of an overlong entry. A request page, a key field and a second held entry are not covered.",
    tests: "The repro of al-runner issue 11383.",
    probe: "Corpus PR 2633, tests/al-language/testpage/overlong-setvalue/OverlongSetValue.al, codeunit \"LT OVL Tests\".",
    awaiting: Awaiting {
        issues: &[11383],
        cases: &[r#"corpus-pr2633:"LT OVL Tests""#],
        since: "2026-12-23",
    },
}

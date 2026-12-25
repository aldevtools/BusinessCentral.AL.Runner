ModalBuiltinOkCancelShapes => {
    id: "modal-builtin-ok-cancel-shapes",
    assumed: "A modal List, Card, Worksheet or no-PageType page run by the static Page.RunModal of its id or by a Page variable's RunModal: Enabled() of a built-in OK and Cancel the page offers is true, and no page, table, field or page-extension trigger and no event subscriber of the probe changes that. Enabled() follows the lookup mode at the open, whatever CurrPage.LookupMode says in OnOpenPage: a page that opened as no lookup has no Cancel; whether OK() and Cancel() find the action follows the current mode (issue 11568). A lookup without a row has no OK on a List, Card or no-PageType page, also when OnFindRecord answers that there is none; a Worksheet keeps it unless its Editable or InsertAllowed property is false (al-vm pages/open/close.rs, builtin_enabled, lookup_ok_on_no_row). On a no-PageType page and a Worksheet a line the handler started with New() counts as a row. CurrPage.Editable(false) in OnOpenPage, the ModifyAllowed and DeleteAllowed properties and SourceTableView change nothing. Enabled() on a run outside the shapes of the pinned corpus codeunit runs under this entry.",
    tests: "No Microsoft test run on BC for this shape here. An outside suite has a modal page handler that asks Enabled() of OK.",
    probe: "Corpus PR 2700, tests/al-language/pages/run-modal/BuiltinActionEnabledLookupShapes.al (PGA BX L, C, W and N Tests: 288 cells, equal on the newest minor of the two newest majors) and BuiltinActionEnabledTriggers{L,C,W,N}.al (PGA BT L, C, W and N Tests: 108 tests, measured on one BC build).",
    awaiting: Awaiting {
        issues: &[11494],
        cases: &[
            r#"corpus-pr2700:"PGA BX L Tests""#,
            r#"corpus-pr2700:"PGA BX C Tests""#,
            r#"corpus-pr2700:"PGA BX W Tests""#,
            r#"corpus-pr2700:"PGA BX N Tests""#,
            r#"corpus-pr2700:"PGA BT L Tests""#,
            r#"corpus-pr2700:"PGA BT C Tests""#,
            r#"corpus-pr2700:"PGA BT W Tests""#,
            r#"corpus-pr2700:"PGA BT N Tests""#,
        ],
        since: "2026-12-24",
    },
}

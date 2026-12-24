ModalBuiltinOkCancelShapes => {
    id: "modal-builtin-ok-cancel-shapes",
    assumed: "Enabled() of the built-in OK and Cancel of a modal List, Card, Worksheet or no-PageType page, run by the static Page.RunModal or a Page variable's RunModal, is true wherever the page offers the action. The lookup mode at the open decides what it offers, whatever CurrPage.LookupMode says in OnOpenPage: a page that opened as no lookup has no Cancel, and a lookup List, Card or no-PageType page without a row has no OK; a Worksheet keeps it (al-vm pages/open/close.rs, builtin_enabled). Triggers, properties, extensions, subscribers and sources of the page that the probe does not have are assumed to change nothing. Every run of the page outside the shapes of the pinned corpus codeunit runs under this entry.",
    tests: "No Microsoft test run on BC for this shape here. An outside suite has a modal page handler that asks Enabled() of OK.",
    probe: "Corpus PR 2700, tests/al-language/pages/run-modal/BuiltinActionEnabledLookupShapes.al, codeunits PGA BX L, C, W and N Tests: 288 cells, equal on the newest minor of the two newest majors.",
    awaiting: Awaiting {
        issues: &[11494],
        cases: &[
            r#"corpus-pr2700:"PGA BX L Tests""#,
            r#"corpus-pr2700:"PGA BX C Tests""#,
            r#"corpus-pr2700:"PGA BX W Tests""#,
            r#"corpus-pr2700:"PGA BX N Tests""#,
        ],
        since: "2026-12-24",
    },
}

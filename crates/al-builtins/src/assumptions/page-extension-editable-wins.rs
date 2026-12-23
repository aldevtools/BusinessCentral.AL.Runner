PageExtensionEditableWins => {
    id: "page-extension-editable-wins",
    assumed: "The `Editable` property of one page extension wins over the page's own on a Card, List or Worksheet: a page with `Editable = false` and an extension with `Editable = true` is editable, and a page that does not say false and whose extension does is read-only, on every route. Flagged: such a page.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMa PresetsAndCreate\", Editable_PageAndPageExtensionDisagree_ByRoute.",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[r#"corpus-pr2511:"PAG OMa PresetsAndCreate""#],
        since: "2026-12-23",
    },
}

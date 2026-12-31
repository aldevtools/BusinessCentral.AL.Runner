ProviderUpdateRereadsPart => {
    id: "provider-update-rereads-part",
    assumed: "A host's page-variable field whose OnValidate calls Update once, with or without the save, on a part that is the Provider of CardParts in the FactBoxes area, on a top-level Card or Document the test opened with OpenEdit on a stored row: the part, an unlinked ListPart with InsertAllowed = false and not Editable = false, with no OnAfterGetRecord or OnAfterGetCurrRecord, with OnFindRecord and OnNextRecord or neither, without extension or subscriber, reads its rows again (`=>`, then `=><` when nothing is found; `=><` when it stood on no row) and the linked parts follow. A part the read leaves without a row passes none: a linked part shows no row, and First() on the Provider answers No and runs nothing.",
    tests: "No Microsoft test. The reporter's repro of al-runner issue 12635 passed on BC 27.5, 28.5 and 29.0.",
    probe: "Open corpus pull request 3129, codeunit \"FPE Provider Empty Tests\", objects/page/properties/provider/.",
    awaiting: Awaiting {
        issues: &[12635],
        cases: &[r#"corpus-pr3129:"FPE Provider Empty Tests""#],
        since: "2026-12-31",
    },
}

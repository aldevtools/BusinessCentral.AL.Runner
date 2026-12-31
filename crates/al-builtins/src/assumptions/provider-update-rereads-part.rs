ProviderUpdateRereadsPart => {
    id: "provider-update-rereads-part",
    assumed: "A host's page-variable field whose OnValidate calls Update once, with or without the save, and asks no Update of the host and no SaveRecord, on a shown part that is the Provider of one shown CardPart without extension, subscriber, parts of its own or parts linked to it, in the FactBoxes area, linked by field() entries, on a top-level Card or Document over a stored table without extension or subscriber that the test opened with OpenEdit and did not switch to another mode, on a stored row it holds no edit of: the part, an unlinked ListPart (no SubPageLink, SubPageView or Provider) with InsertAllowed = false and not Editable = false, on its primary key ascending, open, without a new or edited line or parts of its own, with no OnAfterGetRecord or OnAfterGetCurrRecord, with OnFindRecord and OnNextRecord or neither, without extension or subscriber, and not read by another rule first, holding at most four rows (with one row: standing on it; with more, on the first or on any of three, and on no row only as one row comes back after such a reread left it without one, both only for Update(false) on a Card host over a temporary part with OnFindRecord; without rows: only when it stood on one, whatever rows it held before), reads its rows again (`=>`, then `=><` when nothing is found; `=><` when it stood on no row) and the linked part follows; a linked part with OnFindRecord that showed no row finds `-` when rows come back. A part the read leaves without a row passes none: the linked part shows no row, and First() on the Provider answers No and runs nothing.",
    tests: "No Microsoft test. The reporter's repro of al-runner issue 12635 passed on real BC.",
    probe: "Corpus pull request 3129 and corpus pull request 3158, codeunit \"FPE Provider Empty Tests\", objects/page/properties/provider/.",
    awaiting: Awaiting {
        issues: &[12635],
        cases: &[r#"corpus-pr3129:"FPE Provider Empty Tests""#, r#"corpus-pr3158:"FPE Provider Empty Tests""#],
        since: "2026-12-31",
    },
}

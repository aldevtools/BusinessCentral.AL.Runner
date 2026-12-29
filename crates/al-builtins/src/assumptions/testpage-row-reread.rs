TestPageRowReread => {
    id: "testpage-row-reread",
    assumed: "The page reads its current row again (OnFindRecord `=` when declared, OnAfterGetRecord, OnAfterGetCurrRecord): (1) after the built-in View or Edit really changed the mode of a page without a repeater (its parts read their rows too), or View that of a list without a card opened for edit; a typed value is saved first, and when the stored row changed under it nothing is saved or read; (2) on a page the test opened, after the action or the control OnValidate of another page the test opened changed the stored row it stands on, also of a part. Before that action the typed value of another page is saved when the page and its table have no modify code. An unchanged row, a temporary source, the new line and a deleted row are not read by (2). Expression controls read after (1) are computed as they are then.",
    tests: "No Microsoft test. Two outside repros, al-runner issues 12427 and 12428.",
    probe: "The cells C, S, U, B, L, T, D and F of the probe app, measured on a local BC; the corpus pull request is being written.",
    awaiting: Awaiting {
        issues: &[12427, 12428],
        cases: &["no-open-probe:TestPageRowReread"],
        since: "2026-12-29",
    },
}

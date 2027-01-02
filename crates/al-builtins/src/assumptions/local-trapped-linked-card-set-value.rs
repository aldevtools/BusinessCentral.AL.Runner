LocalTrappedLinkedCardSetValue => {
    id: "local-trapped-linked-card-set-value",
    assumed: "A non-key SetValue on the blank-key draft of a trapped Card with two ListParts linked to the full primary key changes only the typed field. The next edit on another non-key control saves under the assigned key and relinks the parts before validation.",
    tests: "A neighboring shape is pinned by corpus:\"PAG TrappedCardBlankP Tests\". The corpus probe is PG Trapped Card Edit Tests, TestField_SetValue_SavedCardWithRelinkedParts_AcceptsNextEdit.",
    probe: "Measure a non-key draft edit, the next edit that saves the host under its assigned key, and the subsequent linked part read.",
    awaiting: Awaiting {
        issues: &[9902],
        cases: &[
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/TestField_SetValue_SavedCardWithRelinkedParts_AcceptsNextEdit"#,
        ],
        since: "2026-12-01",
    },
}

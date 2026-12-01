LocalTrappedLinkedCardSetValue => {
    id: "local-trapped-linked-card-set-value",
    assumed: "SetValue on a non-key field of a new unsaved multi-part Card caught by Trap after static Page.Run(Id, Rec) uses normal host field validation when a linked part shows rows of the blank key. After the host inserts under an assigned key and its parts relink, subsequent controls use the saved host.",
    tests: "A neighboring shape is pinned by TestTrappedCardBlankPart.al. The draft probe is PG Trapped Card Edit Tests, TestField_SetValue_SavedCardWithRelinkedParts_AcceptsNextEdit.",
    probe: "Measure repeated field validation with multiple linked parts on the draft, then save under its assigned key.",
    awaiting: Awaiting {
        issues: &[9902],
        cases: &[
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/TestField_SetValue_SavedCardWithRelinkedParts_AcceptsNextEdit"#,
        ],
        since: "2026-12-01",
    },
}

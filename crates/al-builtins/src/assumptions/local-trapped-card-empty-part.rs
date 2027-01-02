LocalTrappedCardEmptyPart => {
    id: "local-trapped-card-empty-part",
    assumed: "New() from a stored row of an editable, unextended Card caught by Trap after static Page.Run(Id, Rec) skips the declared current-record trigger of an empty, editable, directly linked ListPart. The Card has no SourceTableView, and its two ListParts have no subscriber, extension, OnNewRecord, AutoSplitKey or DelayedInsert.",
    tests: "A neighboring shape is pinned by corpus:\"PAG CardNewEmptyPartR Tests\". The corpus probe is PG Trapped Card Edit Tests, TestPage_New_EmptyLinkedParts_SkipsPartCurrentRecord.",
    probe: "Measure the part trigger trace when a trapped Card with two directly linked ListParts calls New from a stored row.",
    awaiting: Awaiting {
        issues: &[9902],
        cases: &[
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/TestPage_New_EmptyLinkedParts_SkipsPartCurrentRecord"#,
        ],
        since: "2026-12-01",
    },
}

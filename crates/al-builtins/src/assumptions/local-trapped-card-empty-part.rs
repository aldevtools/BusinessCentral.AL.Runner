LocalTrappedCardEmptyPart => {
    id: "local-trapped-card-empty-part",
    assumed: "New() on a trapped Card with its own new and current record triggers and multiple linked parts does not run the current record trigger of an empty directly linked ListPart during the New step.",
    tests: "A neighboring shape is pinned by TestCardNewEmptyPartRead.al. The draft probe is PG Trapped Card Edit Tests, TestPage_New_EmptyLinkedParts_SkipsPartCurrentRecord.",
    probe: "Compare the part trigger trace for a trapped static Page.Run(Id, Rec) Card with multiple parts, including an editable split-key ListPart.",
    awaiting: Awaiting {
        issues: &[9902],
        cases: &[
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/TestPage_New_EmptyLinkedParts_SkipsPartCurrentRecord"#,
        ],
        since: "2026-12-01",
    },
}

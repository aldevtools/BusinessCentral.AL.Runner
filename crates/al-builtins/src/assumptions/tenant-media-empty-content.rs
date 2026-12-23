TenantMediaEmptyContent => {
    id: "tenant-media-empty-content",
    assumed: "An automatic table event subscriber reads the description-only Tenant Media row by its null key. A statement CalcFields(Content) keeps the Blob empty, with HasValue false and Length zero.",
    tests: "No Microsoft test. Corpus PR 2343 measures direct, manual and automatic writers with automatic readers on all three supported versions.",
    probe: "Check statement CalcFields after Get, including a SingleInstance reader and a trigger-raised event.",
    awaiting: Awaiting {
        issues: &[10903],
        cases: &[
            r#"corpus-pr2343:"REC TenantMediaZeroGu Tests"/Record_CalcFields_AutoWriter_Empty"#,
            r#"corpus-pr2343:"REC TenantMediaZeroGu Tests"/Record_CalcFields_NullMediaIdSubscriber_ContentEmpty"#,
            r#"corpus-pr2343:"REC TenantMediaZeroGu Tests"/Record_CalcFields_DirectWriter_Empty"#,
            r#"corpus-pr2343:"REC TenantMediaZeroGu Tests"/Record_CalcFields_SingleReader_Empty"#,
            r#"corpus-pr2343:"REC TenantMediaZeroGu Tests"/Record_CalcFields_AfterInsertReader_Empty"#,
        ],
        since: "2026-12-17",
    },
}

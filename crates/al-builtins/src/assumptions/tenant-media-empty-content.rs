TenantMediaEmptyContent => {
    id: "tenant-media-empty-content",
    assumed: "An automatic table event subscriber reads the description-only Tenant Media row by its null key. A statement CalcFields(Content) keeps the Blob empty, with HasValue false and Length zero.",
    tests: "No Microsoft test. All three supported native BC versions, run 49943438323, TM Empty ID Tests.",
    probe: "Record_CalcFields_NullMediaIdSubscriber_ContentEmpty in TM Empty ID Tests.",
    awaiting: Awaiting {
        issues: &[10903],
        cases: &[r#"corpus-pr2343:"REC TenantMediaZeroGu Tests"/Record_CalcFields_NullMediaIdSubscriber_ContentEmpty"#],
        since: "2026-12-17",
    },
}

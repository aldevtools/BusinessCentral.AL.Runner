TenantMediaEmptyId => {
    id: "tenant-media-empty-id",
    assumed: "A statement Insert(false) on a fresh unfiltered Tenant Media row with a null ID, a nonempty Description and no other data keeps the null GUID as its key, from a test method or a manually bound table event subscriber.",
    tests: "No Microsoft test. All three supported native BC versions, run 49940755935, TM Empty ID Tests. Get by the null key reads the description and Delete removes that key.",
    probe: "Record_Insert_NullGuidDescription_ReadsBack and Record_Insert_EmptyMediaIdSubscriber_ReadsBack in TM Empty ID Tests, with a non-null GUID control.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:TenantMediaEmptyId"],
        since: "2026-12-17",
    },
}

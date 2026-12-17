TableIdMembershipBlankEnum => {
    id: "table-id-membership-blank-enum",
    assumed: "In an automatic table subscriber, the first var record parameter's Integer field in two distinct Database IDs and a parenthesized equality of its enum field to that field's blank ordinal zero means the conjunction of membership and equality.",
    tests: "No Microsoft test. Native BC run 49967478964, IP Membership Tests, all three supported versions.",
    probe: "Compare the ungrouped predicate with explicit grouping and expected results for the first ID, second ID and neither, with blank and selected enum values.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:TableIdMembershipBlankEnum"],
        since: "2026-12-17",
    },
}

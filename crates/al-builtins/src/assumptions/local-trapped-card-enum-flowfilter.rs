LocalTrappedCardEnumFlowFilter => {
    id: "local-trapped-card-enum-flowfilter",
    assumed: "TableRelation validation in a nested Record.Validate from a table field trigger on the saved host buffer of a trapped Card with two linked parts uses one exact group 2 SetRange on an Enum FlowFilter whose ordinals are its positions. The buffer value is blank and the active group is zero.",
    tests: "A neighboring shape is pinned by TestRecordEnumFlowFilterGroup.al. The corpus probe is PG Trapped Card Edit Tests, Record_Validate_NestedFromCard_AcceptsLinkedEnumMember and Record_Validate_NestedFromCard_RejectsOtherEnumMember.",
    probe: "Measure a nested validation on a saved trapped Card with a single-value enum FlowFilter set by the caller in group 2.",
    awaiting: Awaiting {
        issues: &[9902],
        cases: &[
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/Record_Validate_NestedFromCard_AcceptsLinkedEnumMember"#,
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/Record_Validate_NestedFromCard_RejectsOtherEnumMember"#,
        ],
        since: "2026-12-01",
    },
}

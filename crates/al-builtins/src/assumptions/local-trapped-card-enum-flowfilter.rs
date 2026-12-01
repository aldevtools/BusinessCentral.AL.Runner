LocalTrappedCardEnumFlowFilter => {
    id: "local-trapped-card-enum-flowfilter",
    assumed: "TableRelation validation while editing the row started by New on a multi-part Card caught by Trap, including a nested Validate on its same record buffer, uses one exact group 2 Enum FlowFilter with a blank buffer value and active group zero, whether supplied by SetRange or the page view.",
    tests: "A neighboring shape is pinned by TestRecordEnumFlowFilterGroup.al. The draft probe is PG Trapped Card Edit Tests, Record_Validate_NestedFromCard_AcceptsLinkedEnumMember and Record_Validate_NestedFromCard_RejectsOtherEnumMember.",
    probe: "Compare direct and nested non-key field validations on a trapped multi-part Card with an enum FlowFilter set by the source view and by SetRange.",
    awaiting: Awaiting {
        issues: &[9902],
        cases: &[
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/Record_Validate_NestedFromCard_AcceptsLinkedEnumMember"#,
            r#"corpus-pr1797:"PG Trapped Card Edit Tests"/Record_Validate_NestedFromCard_RejectsOtherEnumMember"#,
        ],
        since: "2026-12-01",
    },
}

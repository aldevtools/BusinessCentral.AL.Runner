RelationConditionQuoteValue => {
    id: "relation-condition-quote-value",
    assumed: "On a stored (not FlowField) Code field whose TableRelation is one arm with one condition, on the field itself, that condition `filter(<> '...')`, whose AL string holds quote characters only and is itself a quoted filter value, compares with the value of that quoted value: the AL string is read first, then the filter grammar (al-vm relations.rs `quoted_not_equal`). So `filter(<> '''''''''''''')` does not hold for two quote characters. Holds for Record.Validate with a value, a TestPage SetValue, FieldRef.Relation and a rename of the related row only. Flagged only where this changes the answer. Another field type, operator, string or relation shape, another route, a FlowField, Validate without a value and a blank Validate keep the text as written.",
    tests: "No Microsoft test. al-runner issue 12356: tests of an application with this field shape pass on real BC.",
    probe: "Corpus PR 3009 (merged, not in the corpus pin), tests/al-language/objects/table/properties/tablerelation/LTTableRelationQuotes.Codeunit.al, QC_ tests: conditions of 0, 1, 2 and 3 quote characters, Validate of 0, 1, 2, 3, 4, 6 and 8 quote characters and of a missing code, FieldRef.Relation, TestPage SetValue and a rename of the target.",
    awaiting: Awaiting {
        issues: &[12356],
        cases: &[
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_EqualTwoQuotes_ValidateChecksOnlyTwoQuotes"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqualBlank_ValidateChecksEveryNonBlankValue"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqualOneQuote_ValidateAcceptsOneQuote"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqualThreeQuotes_ValidateAcceptsThreeQuotes"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqualTwoQuotes_PageSetValueSavesTwoQuotes"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqualTwoQuotes_RelationIsZeroOnlyForTwoQuotes"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqualTwoQuotes_ValidateAcceptsTwoQuotes"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqual_RenameCodeTargetFollowsWhereConditionHolds"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqual_RenameOneQuoteTargetFollowsWhereConditionHolds"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqual_RenameThreeQuotesTargetFollowsWhereConditionHolds"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_NotEqual_RenameTwoQuotesTargetFollowsWhereConditionHolds"#,
        ],
        since: "2026-12-28",
    },
}

RelationConditionOwnField => {
    id: "relation-condition-own-field",
    assumed: "On a stored (not FlowField) Code field, a `filter(...)` condition that names the field being validated, alone in the first arm of a TableRelation that has at most an else arm besides, is tested with the new value, not with the value the record still holds (al-vm relations.rs `first_arm_that_applies`): Validate and a TestPage SetValue, when AL hands Record.Validate a value or a TestPage sets the field. Flagged only where the answer differs from the stored value's. A filter text with quote characters next to each other inside a value (other than the whole condition of a relation with no else arm, `'...'` or `<> '...'` of quote characters only), Validate without a value, another field type, class or route (FieldRef.Validate, the runner's own validations), several conditions or conditional arms, a blank new value, a `const(...)` condition on the validated field and a relation that table extensions mix keep the stored value.",
    tests: "No Microsoft test. al-runner issue 12356: tests of an application with such a field pass on real BC.",
    probe: "Corpus PR 3009 (merged, not in the corpus pin), tests/al-language/objects/table/properties/tablerelation/LTTableRelationQuotes.Codeunit.al, QC_OwnField_ tests: from a blank, an ordinary and a two-quote-character value, Validate of each on four conditions (one with an else arm), and a TestPage SetValue over a held value.",
    awaiting: Awaiting {
        issues: &[12356],
        cases: &[
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_OwnField_EqualTwoQuotes_ValidateTestsTheNewValue"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_OwnField_NotEqualCode_ValidateTestsTheNewValue"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_OwnField_NotEqualTwoQuotes_ValidateTestsTheNewValue"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_OwnField_PageSetValueTestsTheNewValue"#,
            r#"corpus-pr3009:"LT Table Relation Quotes"/QC_OwnField_TwoArms_ValidateTestsTheNewValue"#,
        ],
        since: "2026-12-28",
    },
}

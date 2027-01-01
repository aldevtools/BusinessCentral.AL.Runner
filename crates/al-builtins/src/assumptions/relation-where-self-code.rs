RelationWhereSelfCode => {
    id: "relation-where-self-code",
    assumed: "GetLastErrorCode after a failed Record.Validate(Field, Value) of a Normal Code field of a record with no ChangeCompany call, never read or inserted and not temporary, answers DB:PrimRecordNotFound where the one where() condition of the arm is a non-empty alphanumeric constant on the related field itself, which the relation names as a field, not the table alone (measured: ZZZ; the text of the constant is taken not to matter), that field being the whole Code primary key of a normal table: `where(Code = const('ZZZ'))` in a relation without conditions or in the else arm after one arm with no where() to the same table and related field whose one condition is a const() on another Normal Code field or a filter() on the field itself without quote characters next to each other inside a value, and `where(Code = filter('ZZZ'))` in a relation without conditions (al-vm relations.rs `where_self_code_shape`). Every other reader of the error keeps DB:RecordNotFound. Another route, an if arm, more arms, several conditions, a filter() in an else arm, a blank or compound constant, a temporary, read, inserted or other-company record, a temporary target, a relation that names only the table, another first condition and a relation that table extensions mix keep DB:RecordNotFound.",
    tests: "No Microsoft test. al-runner issue 12766.",
    probe: "Corpus PR 3249 (merged as 6249ac2, not in the corpus pin), tests/al-language/objects/table/properties/tablerelation/LTRelationWhereSelfConst.Codeunit.al: the three shapes with and without a target row of the constant. Corpus PR 3009 (merged, not in the corpus pin): the else arm of QC_OwnField_TwoArms_ValidateTestsTheNewValue.",
    awaiting: Awaiting {
        issues: &[12766],
        cases: &[r#"corpus-pr3249:"LT Relation Where Self Const""#, r#"corpus-pr3009:"LT Table Relation Quotes"/QC_OwnField_TwoArms_ValidateTestsTheNewValue"#],
        since: "2027-01-01",
    },
}

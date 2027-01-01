RelationWhereSelfCode => {
    id: "relation-where-self-code",
    assumed: "A failed Record.Validate(Field, Value) of a Code field gives the error code DB:PrimRecordNotFound where the one where() condition of the arm is a plain constant on the related field itself, that field being the whole primary key: `where(Code = const('ZZZ'))` in a relation without conditions or in an else arm, and `where(Code = filter('ZZZ'))` in a relation without conditions (al-vm relations.rs `where_names_related_code`). Flagged only where the code is read. Another route, an if arm, several conditions, a filter() in an else arm, a blank or compound constant and a relation that table extensions mix keep DB:RecordNotFound.",
    tests: "No Microsoft test. al-runner issue 12766.",
    probe: "Corpus PR 3249 (merged as 6249ac2, not in the corpus pin; BC 27.5, 28.5 and 29.0), tests/al-language/objects/table/properties/tablerelation/LTRelationWhereSelfConst.Codeunit.al: the three shapes with and without a target row of the constant. Corpus PR 3009 (merged, not in the corpus pin): the else arm of QC_OwnField_TwoArms_ValidateTestsTheNewValue.",
    awaiting: Awaiting {
        issues: &[12766],
        cases: &[r#"corpus-pr3249:"LT Relation Where Self Const""#, r#"corpus-pr3009:"LT Table Relation Quotes""#],
        since: "2027-01-01",
    },
}

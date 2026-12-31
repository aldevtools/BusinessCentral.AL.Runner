RelationConditionOwnField => {
    id: "relation-condition-own-field",
    assumed: "On a Code field, a `filter(...)` condition that names the field being validated, alone in its TableRelation arm, is tested with the new value, not with the value the record still holds (al-vm relations.rs `first_arm_that_applies`): Validate and a TestPage SetValue, with or without an else arm. Flagged only where the two values answer differently. Another field type, an arm with several conditions, a `const(...)` condition on the validated field and a relation that table extensions mix keep the stored value.",
    tests: "No Microsoft test. al-runner issue 12356: tests of an application with such a field pass on real BC.",
    probe: "Corpus PR 3009 (open), tests/al-language/objects/table/properties/tablerelation/LTTableRelationQuotes.Codeunit.al, QC_OwnField_ tests: from a blank, an ordinary and a two-quote-character value, Validate of each on four conditions (one with an else arm), and a TestPage SetValue over a held value.",
    awaiting: Awaiting {
        issues: &[12356],
        cases: &[r#"corpus-pr3009:"LT Table Relation Quotes""#],
        since: "2026-12-28",
    },
}

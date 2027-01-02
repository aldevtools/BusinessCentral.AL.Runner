OneCharFieldValidateEvents => {
    id: "one-char-field-validate-events",
    assumed: "A table field whose name has one character (one UTF-16 code unit) raises no OnBeforeValidateEvent and no OnAfterValidateEvent of its table: no subscriber of either runs, static or bound, whatever parameters it declares, for the field in the table or added by a table extension (also an extension of another app's table). The field's own OnValidate and the value assignment are unchanged, as are the triggers table extensions add with modify, the page's validate events and the control's name. A test with a subscriber that would have been called for such a field is flagged (al-vm records.rs `listened`).",
    tests: "No Microsoft test. Corpus PR 3298 (tests/al-language/datatypes/record/validate/VEOneCharNameTests.al): codeunit \"VE One Char Name Tests\", Validate of a table extension field and of an Integer field, FieldRef.Validate, a TestPage SetValue, the control name, the name _.",
    probe: "Corpus PR 3298; the first finding is in corpus PR 1864. Corpus PR 3308 (VEOneCharOtherAppTests.al): another app's table, the name Ü, subscribers with xRec and CurrFieldNo, a temporary record, Validate and FieldRef.Validate without a value, an XmlPort import. Also corpus PR 3308: the other field types, a digit and a percent sign as the name (OneCharacterFieldsOfEveryType_RaiseNoEvents), FlowField and FlowFilter classes (OneCharacterFlowFields_RaiseNoEvents), page filters and a part link on a new row, an XmlPort import with OnAfterAssignField into a field with a TableRelation (PlatformValidation_OneCharacterRaisesNoEvents).",
    awaiting: Awaiting {
        issues: &[10092],
        cases: &[r#"corpus-pr3298:"VE One Char Name Tests""#, r#"corpus-pr3308:"VE One Char Other App Tests""#],
        since: "2027-01-02",
    },
}

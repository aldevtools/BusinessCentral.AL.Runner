FieldrefOptionText => {
    id: "fieldref-option-text",
    assumed: "Under GlobalLanguage 1033, a text of letters and blanks that names a member of an Option or Enum field (its name or its caption, in any case, the blank caption included), given to `FieldRef.Validate` of the field, or to `FieldRef.Value :=` of an Enum field, raises `The value \"<text>\" can't be evaluated into type Option.` with code Evaluate:Format on the two newer majors and `The type NavOption is unknown.` with code NotSupportedType on the oldest (al-version `member_text_into_option_evaluate_error`), and the field keeps its value; the text `-1` through `FieldRef.Validate` into an Option field stores the ordinal -1 (al-vm `fieldref_option_text`). Every other text, and every text under another language, keeps main's path.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al ValidateText_OptionField, ValidateText_OptionFieldNoCaption, ValidateText_EnumField, AssignText_OptionAndEnumField (corpus PR 1861): member names, captions, other case, `Nonsense`, blank, a space, `-1`, on an Option field with and without OptionCaption and on an Enum field, on the three majors of the corpus CI matrix.",
    awaiting: Awaiting {
        issues: &[10058],
        cases: &[
            r#"corpus-pr1861:"LT OT Validate Tests"/ValidateText_OptionField"#,
            r#"corpus-pr1861:"LT OT Validate Tests"/ValidateText_OptionFieldNoCaption"#,
            r#"corpus-pr1861:"LT OT Validate Tests"/ValidateText_EnumField"#,
            r#"corpus-pr1861:"LT OT Validate Tests"/AssignText_OptionAndEnumField"#,
        ],
        since: "2026-12-02",
    },
}

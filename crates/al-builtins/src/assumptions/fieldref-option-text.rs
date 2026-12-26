FieldrefOptionText => {
    id: "fieldref-option-text",
    assumed: "Under GlobalLanguage 1033, given to `FieldRef.Validate` of the field, or to `FieldRef.Value :=` of an Enum field, a text of letters and blanks that names a member of an Enum field or of an Option field without OptionCaption in another case than declared, or a blank member, raises the pinned Evaluate error of a name as written (corpus:\"LT OT Validate Tests\"/ValidateText_EnumField, al-version `member_text_into_option_evaluate_error`) and the field keeps its value; the text `-1` through `FieldRef.Validate` into an Option field without OptionCaption stores the ordinal -1, as on one with OptionCaption (al-vm `fieldref_option_text`). Every other text, and every text under another language, keeps main's path.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al ValidateText_EveryText_* and AssignText_EveryText_Enum: every member name and caption as declared, in lower and upper case, blanks, `-1` and `99`, on Option fields with and without OptionCaption and on an Enum field; measured on two local BC versions (corpus PR 2879).",
    awaiting: Awaiting {
        issues: &[10058],
        cases: &[
            r#"corpus-pr2879:"LT OT Validate Tests"/ValidateText_EveryText_NoOptionCaption"#,
            r#"corpus-pr2879:"LT OT Validate Tests"/ValidateText_EveryText_NoOptionCaptionNoBlank"#,
            r#"corpus-pr2879:"LT OT Validate Tests"/ValidateText_EveryText_Enum"#,
            r#"corpus-pr2879:"LT OT Validate Tests"/AssignText_EveryText_Enum"#,
        ],
        since: "2026-12-26",
    },
}

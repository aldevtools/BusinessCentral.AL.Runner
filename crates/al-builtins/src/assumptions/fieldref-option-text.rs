FieldrefOptionText => {
    id: "fieldref-option-text",
    assumed: "Under GlobalLanguage 1033, given to `FieldRef.Validate` of the field, or to `FieldRef.Value :=` of an Enum field, a text of letters and blanks that names a member raises the pinned Evaluate error of a name as written (corpus:\"LT OT Validate Tests\"/ValidateText_EnumField, al-version `member_text_into_option_evaluate_error`) and the field keeps its value; the text `-1` through `FieldRef.Validate` into an Option field stores the ordinal -1. The pins hold these cells: every such text on an Option field with OptionCaption and a blank first member (corpus:\"LT OT Validate Tests\"/ValidateText_OptionField), and a name or caption as written on an Enum field without a blank value and on an Option field without OptionCaption whose first member is blank; the assumption covers another case and a blank there, `-1` on a field without OptionCaption, every text on an Enum field with a blank value, and every text on an Option field without a blank first member (none, or one at another place) or with OptionCaptionML (al-vm `fieldref_option_text`, `pinned`). Every other text, and every text under another language, keeps main's path.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al ValidateText_EveryText_* and AssignText_EveryText_Enum: every member name and caption as declared, in lower and upper case, blanks, `-1` and `99`, on Option fields with and without OptionCaption and on an Enum field; measured on two local BC versions (corpus PR 2879).",
    awaiting: Awaiting {
        issues: &[10058],
        cases: &[
            r#"corpus-pr2879:"LT OT Validate Tests"/ValidateText_EveryText_OptionCaptionNoBlank"#,
            r#"corpus-pr2879:"LT OT Validate Tests"/ValidateText_EveryText_NoOptionCaption"#,
            r#"corpus-pr2879:"LT OT Validate Tests"/ValidateText_EveryText_NoOptionCaptionNoBlank"#,
            r#"corpus-pr2879:"LT OT Validate Tests"/ValidateText_EveryText_Enum"#,
            r#"corpus-pr2879:"LT OT Validate Tests"/AssignText_EveryText_Enum"#,
        ],
        since: "2026-12-26",
    },
}

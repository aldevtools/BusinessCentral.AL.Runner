OptionCaptionFilter => {
    id: "option-caption-filter",
    assumed: "SetFilter under GlobalLanguage 1033 on an Option field whose OptionCaption differs from its members (no OptionCaptionML; no caption names another member; a blank member only with a blank caption), through Record.SetFilter in the measured shape or FieldRef.SetFilter without placeholder arguments: a caption names its member also in another case, in a `..` range and after `<>`, on a field with a blank first member, and through FieldRef.SetFilter; a word of letters that names no member, as the whole filter text, raises `The filter \"<text>\" is not valid for the <field> field on the <table> table. '<word>' is not an option. The existing options are: <captions>` (code Filter:CSide) on such a field with a blank first member and through FieldRef.SetFilter, and such a word, or words of letters with one blank between them, as the whole filter text raises it with the member list on a field without OptionCaption whose first member is blank (al-vm `records/option_caption_filter.rs`, `records/option_filter_error.rs`). Other texts (wildcards, other operators), callers and languages parse as main did.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al FilterRecord_OptionBlankFirstMember, FilterRecord_OptionNoOptionCaptionAndEnum, FilterFieldRef_OptionAndEnum (corpus PR 1861): caption, name, ordinal, other case, `|`, `..`, `<>`, an unknown word, on a field with a blank first member and OptionCaption, Record and FieldRef, on the three majors of the corpus CI matrix.",
    awaiting: Awaiting {
        issues: &[10056],
        cases: &[
            r#"corpus-pr1861:"LT OT Filter Tests"/FilterRecord_OptionBlankFirstMember"#,
            r#"corpus-pr1861:"LT OT Filter Tests"/FilterRecord_OptionNoOptionCaptionAndEnum"#,
            r#"corpus-pr1861:"LT OT Filter Tests"/FilterFieldRef_OptionAndEnum"#,
        ],
        since: "2026-12-02",
    },
}

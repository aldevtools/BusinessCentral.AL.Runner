OptionCaptionFilter => {
    id: "option-caption-filter",
    assumed: "SetFilter under GlobalLanguage 1033 on an Option field whose OptionCaption differs from its members (no OptionCaptionML; no caption names another member; a blank member only with a blank caption), through Record.SetFilter in the measured shape or FieldRef.SetFilter without placeholder arguments: a caption names its member as in the pinned shapes also in these combinations (al-vm `records/option_caption_filter.rs`): on a field without a blank member in another case, in a `..` range and after `<>`; on a field with a blank member at another place than the first in every form; on a field with a blank first member in another case in a `|` list, in a range and after `<>`, and in every form with a blank beside an operator or at an end of the text; through FieldRef.SetFilter in another case, with a blank at an end, in a list, in a range, after `<>`, and in every form on a field without a blank first member. Through FieldRef.SetFilter a word of letters that names no member, as the whole filter text, raises the pinned error of Record.SetFilter (which rests on this entry on a field with a blank member at another place than the first) also on a field without OptionCaption (words of letters with one blank between them when its first member is blank) and on one with OptionCaption and no blank first member (al-vm `records/option_filter_error.rs`). Other texts (wildcards, other operators), callers and languages parse as main did.",
    tests: "No Microsoft test found.",
    probe: "OptionEnumTextConversion.al Filter_EveryForm_* and Filter_Unknown_*: captions as declared, in another case and beside a name, alone, in lists, ranges, after `<>`, with blanks and quotes, and texts that name no member, on four Option fields, Record and FieldRef; measured on two local BC versions (corpus PR 2879).",
    awaiting: Awaiting {
        issues: &[10056],
        cases: &[
            r#"corpus-pr2879:"LT OT Filter Tests"/Filter_EveryForm_OptionCaption_Captions"#,
            r#"corpus-pr2879:"LT OT Filter Tests"/Filter_EveryForm_OptionCaption_OtherCase"#,
            r#"corpus-pr2879:"LT OT Filter Tests"/Filter_EveryForm_OptionCaptionNoBlank_Captions"#,
            r#"corpus-pr2879:"LT OT Filter Tests"/Filter_EveryForm_OptionCaptionNoBlank_OtherCase"#,
            r#"corpus-pr2879:"LT OT Filter Tests"/Filter_Unknown_OptionCaptionNoBlank_FieldRef"#,
            r#"corpus-pr2879:"LT OT Filter Tests"/Filter_Unknown_NoOptionCaption_FieldRef"#,
            r#"corpus-pr2879:"LT OT Filter Tests"/Filter_Unknown_NoOptionCaptionNoBlank_FieldRef"#,
        ],
        since: "2026-12-26",
    },
}

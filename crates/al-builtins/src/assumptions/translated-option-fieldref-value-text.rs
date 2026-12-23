TranslatedOptionFieldrefValueText => {
    id: "translated-option-fieldref-value-text",
    assumed: "`FieldRef.Value` of an Option field with an OptionCaption and no OptionCaptionML, whose table's app ships a translation file, used directly or held by a Variant, shows the caption in the language in force when it is read: the translation unit of that language, or the source caption under language 1033 (al-builtins `conv/option_field_variant.rs`). The readers: `StrSubstNo`, `Error` and `Message` with the value as a placeholder argument; `Format` with a length and no format, or with the format string `<Text>` or `<Standard Format,0>`; `Format` in the pinned forms when the language changed after the read; a by-value Text parameter without a length of a local procedure of the same object; and `FieldRef.Value :=` of a Text or Code field. A run marks this entry only where the caption differs from the name the value was read with. An OptionCaption without a unit, a language without a file and every other reader keep the name the value was read with",
    tests: "No Microsoft test found.",
    probe: "TranslatedOptionValueReadersDa.al ReadersDanish, ReadersEnglish, MessageAndError, LanguageSwitchAfterRead, StoredRowAndWrites (corpus PR 2594), on the three majors of the corpus CI matrix.",
    awaiting: Awaiting {
        issues: &[10064, 10095],
        cases: &[r#"corpus-pr2594:"LT DK Value Readers""#],
        since: "2026-12-23",
    },
}

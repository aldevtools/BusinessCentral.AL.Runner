TranslatedOptionFieldrefValueText => {
    id: "translated-option-fieldref-value-text",
    assumed: "Said of an Option field with an OptionCaption and no OptionCaptionML whose table's app ships a translation file. (1) Its `FieldRef.Value`, used directly or held by a Variant, shows the caption in the language in force when it is read (the translation unit of that language, else the source caption) to: `StrSubstNo`, `Error` and `Message` as a placeholder argument; `Format` with a length and no format, or with the format string `<Text>`, `<Number>` or `<Standard Format,0>`; `Format` in the pinned forms when the language changed after the read; every Text or Code target (assignment, parameter, exit, field, `FieldRef.Value :=`); and `SetRange`, `SetFilter` and `Validate` of a Text or Code field on a Record or FieldRef, which keep that text (al-builtins `conv/option_field_variant.rs`). (2) `GetFilter` and `GetFilters` of a Record or RecordRef show a filter on the field with the captions in force at the call, however it was set, and `SetFilter(F, '%1..%2', X, X)` with both ends (al-vm `views.rs`). (3) `GetFilters` of a Record or RecordRef names any filtered field with its caption in the language in force where a translation gives one. A run marks this entry only where the text differs from what the names give. Every other reader and shape keeps those names and texts",
    tests: "No Microsoft test found.",
    probe: "TranslatedOptionValueReadersDa.al ReadersDanish, ReadersEnglish, MessageAndError, LanguageSwitchAfterRead, StoredRowAndWrites, and the codeunits of TranslatedOptionFiltersDa.al, TranslatedOptionConversionsDa.al and TranslatedOptionDialogsDa.al (corpus PR 2594, head 12ab59b88), on the three majors of the corpus CI matrix.",
    awaiting: Awaiting {
        issues: &[10064, 10095],
        cases: &[
            r#"corpus-pr2594:"LT DK Value Readers""#,
            r#"corpus-pr2594:"LT DK Value Filters""#,
            r#"corpus-pr2594:"LT DK Value Conversions""#,
            r#"corpus-pr2594:"LT DK Value Dialogs""#,
        ],
        since: "2026-12-23",
    },
}

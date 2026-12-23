TranslatedOptionFieldrefValueText => {
    id: "translated-option-fieldref-value-text",
    assumed: "The text of an Option value is the caption in force when it is read. (1) Which text: the OptionCaption unit of the language of the app that last declared or modified OptionCaption; for a `modify` without one, the base declaration's app's unit; else the English text, which is the deciding app's en-US file unit or the source. A language without a file reads as 1033. A member with no entry or an empty one shows its member name. The same for a table's own, table extension (own or other app) and modified field (al-vm `option_captions.rs`). (2) Readers: `Format` and `StrSubstNo` of the field, of its `FieldRef.Value`, of a Variant or Variant parameter holding either; `Error` and `Message` as a placeholder argument; every Text or Code target of such a Variant or `FieldRef.Value`; `SetRange`, `SetFilter` and `Validate` of a Text or Code field, which keep that text. (3) `GetFilter` and `GetFilters` show a filter on an Option field with those captions, and `SetFilter(F, '%1..%2', X, X)` of an Option field with both ends, in apps with and without a translation file (al-vm `views.rs`). (4) `GetFilters` names a filtered field with its caption in force, also a field an extension of the table's own app declares, and the en-US file's where the language has none. (5) An enum value of an enum no extension extends reads the en-US file where the language in force reads as 1033, and `SetRange` of a Text or Code field takes a held Enum value as that caption. A run marks this entry where the text shown is not a pinned one; a held value put into a Text field outside en-US marks it in every case, where main refused. Measured on the 28 series, minor 5; the 27 and 29 series are not measured. Not measured: a field with OptionCaptionML; a field two table extensions modify; a language file that lacks a unit the en-US file has; `FieldRef.OptionCaption` and `Evaluate` of an extended or modified field (they keep the older rule); `'X..X'` written without arguments",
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

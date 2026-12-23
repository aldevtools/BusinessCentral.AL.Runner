TranslatedOptionFieldrefValueText => {
    id: "translated-option-fieldref-value-text",
    assumed: "The text of an Option value is the caption in force when it is read. (1) Which text: the OptionCaption unit of the language of the app that last declared or modified OptionCaption; for a `modify` without one, the base declaration's app's unit; else the English text, which is the deciding app's en-US file unit or the source. A language without a file reads as 1033. A member with no entry or an empty one shows its member name. The same for a table's own, table extension (own or other app) and modified field (al-vm `option_captions.rs`). (2) Readers: `Format` and `StrSubstNo` of the field, of its `FieldRef.Value`, of a Variant or Variant parameter holding either; `Error` and `Message` as a placeholder argument; a Text or Code target or parameter given `FieldRef.Value` itself (`T := FR.Value`); `SetRange`, `SetFilter`, `Validate` and `FieldRef.Value :=` of a Text or Code field given such a Variant or `FieldRef.Value`, which keep that text. (3) `GetFilter` and `GetFilters` show a filter on an Option field with those captions, and `SetFilter(F, '%1..%2', X, X)` of an Option field with both ends, in apps with and without a translation file (al-vm `views.rs`). (4) `GetFilters` names a filtered field with its caption in force, also a field an extension of the table's own app declares, and the en-US file's where the language has none. (5) An enum value of an enum no extension extends reads the en-US file where the language in force reads as 1033, and `SetRange` of a Text or Code field takes a held Enum value as that caption. (6) A Text or Code variable, parameter or field that takes a Variant variable holding such a value raises TypeConversion. Outside language 1033 the error has the measured text under 1030 (into Text and into Code) and under 1031 into a Text. In every other language and target it has no text, and a run that reads the text is refused; that includes 1031 into a Code, where the English text stood before and a test asserting it under German would have passed falsely (issue 11388). A run marks this entry where the text shown is not a pinned one; a held value put into a Text field outside en-US marks it in every case, where main refused. Measured on the 28 series, minor 5; the 27 and 29 series are not measured. Not measured: a field with OptionCaptionML; a field two table extensions modify; a language file that lacks a unit the en-US file has; the TypeConversion text outside the languages and targets of (6); `'X..X'` written without arguments. Refused, as before this rule: `FieldError` of a held value that is not a text, `Evaluate` of a field whose caption list has another number of entries than it has members, and `TestField` under 1030 on a field with an OptionCaption (issue 11388)",
    tests: "No Microsoft test found.",
    probe: "TranslatedOptionValueReadersDa.al ReadersDanish, ReadersEnglish, MessageAndError, LanguageSwitchAfterRead, StoredRowAndWrites, and the codeunits of TranslatedOptionFiltersDa.al, TranslatedOptionConversionsDa.al and TranslatedOptionDialogsDa.al, TranslatedOptionCaptionValuesDa.al, TranslatedOptionCaptionFiltersDa.al, TranslatedOptionCaptionEvaluateDa.al and TranslatedOptionSwitchDa.al (corpus PR 2594, head db114295a), on the three majors of the corpus CI matrix.",
    awaiting: Awaiting {
        issues: &[10064, 10095],
        cases: &[
            r#"corpus-pr2594:"LT DK Value Readers""#,
            r#"corpus-pr2594:"LT DK Value Filters""#,
            r#"corpus-pr2594:"LT DK Value Conversions""#,
            r#"corpus-pr2594:"LT DK Value Dialogs""#,
            r#"corpus-pr2594:"LT DK Value Switch""#,
            r#"corpus-pr2594:"LT OC Values""#,
            r#"corpus-pr2594:"LT OC Filters""#,
            r#"corpus-pr2594:"LT OC Evaluate""#,
        ],
        since: "2026-12-23",
    },
}

FormatRecordTranslatedOption => {
    id: "format-record-translated-option",
    assumed: "Format of a whole record (a Record, a RecordRef or a Variant holding one) shows an Option field without OptionCaptionML, where the older rule refuses (a translation file or a table extension) or a translation file gives the field another caption list in the language in force (the en-US file's too), with the caption Format(Rec.Field) shows, also for a table extension field and for a field whose OptionCaption an extension modifies. Format of a FieldRef of such a field keeps the earlier rules, as does every other shape.",
    tests: "An outside reporter's repro, issue 6924.",
    probe: "Corpus PR 3040, tests/al-language/localization/app-xliff/TranslatedOptionFormatRecordDa.al (LT OC Format Record and LT OC Format Compare: 22 tests), green on the newest minor of each tested major; corpus PR 3050 (open) adds a record with a modified option caption and a modified field caption.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr3040:"LT OC Format Record""#,
            r#"corpus-pr3040:"LT OC Format Compare""#,
            r#"corpus-pr3050:"LT OC Format Record""#,
        ],
        since: "2026-12-29",
    },
}

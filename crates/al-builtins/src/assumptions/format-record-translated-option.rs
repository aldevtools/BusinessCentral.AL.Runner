FormatRecordTranslatedOption => {
    id: "format-record-translated-option",
    assumed: "Format of a whole record (a Record, a RecordRef or a Variant holding one) shows an Option field without OptionCaptionML, whose captions the older rule does not give (a translation file or a table extension), with the caption Format of that field shows in the language in force. Every other shape keeps the earlier rules.",
    tests: "An outside reporter's repro, issue 6924.",
    probe: "Corpus PR 3040, tests/al-language/localization/app-xliff/TranslatedOptionFormatRecordDa.al (LT OC Format Record and LT OC Format Compare: 22 tests), green on the newest minor of each tested major.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr3040:"LT OC Format Record""#, r#"corpus-pr3040:"LT OC Format Compare""#],
        since: "2026-12-29",
    },
}

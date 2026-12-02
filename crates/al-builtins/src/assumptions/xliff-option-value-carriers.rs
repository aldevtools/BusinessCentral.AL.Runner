XliffOptionValueCarriers => {
    id: "xliff-option-value-carriers",
    assumed: "Under GlobalLanguage 1030, the Option value of a table field whose OptionCaption the app's da-DK file translates keeps the translated captions when it is read through FieldRef.Value, a Variant that holds FieldRef.Value, or a Variant that holds the field: Format gives the translated caption in formats 0 and 1, the ordinal in 2 and 9. Any other language keeps main's answer.",
    tests: "No Microsoft test reads this shape; the outside reporter measured it on BC 28.4 with a da-DK file (al-runner issue 10064).",
    probe: "corpus PR 1862 (branch probe-sshadows-t2, tests/al-language/localization/app-xliff/TranslatedCaptionsDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured on BC 27.5, 28.5 and 29.0 by a standalone app, the same results on all three. OptionFieldFormats: Format(Row.Opt), Format(FieldRef.Value), Format(Variant := FieldRef.Value) and Format(Variant := Row.Opt) give `Bogført` in formats 0 and 1 and `1` in 2 and 9 under 1030.",
    awaiting: Awaiting {
        issues: &[10064],
        cases: &[r#"corpus-pr1862:"LT TC Tests"/OptionFieldFormats"#],
        since: "2026-12-02",
    },
}

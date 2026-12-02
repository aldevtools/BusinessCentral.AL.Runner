XliffEnumFieldRefCaptions => {
    id: "xliff-enum-fieldref-captions",
    assumed: "Under GlobalLanguage 1030, FieldRef.OptionCaption, GetEnumValueCaption and GetEnumValueCaptionFromOrdinalValue of an Enum field read the captions of the app's da-DK file (the step 2 lookup of enum value captions); an index past the end gives an empty text and an Integer ordinal without a value gives the number, as in 1033. Other FieldRef methods and other languages keep main's answer.",
    tests: "No Microsoft test reads this shape; the outside reporter measured it on BC 28.4 with a da-DK file (al-runner issue 10067).",
    probe: "corpus PR 1862 (branch probe-sshadows-t2, tests/al-language/localization/app-xliff/TranslatedCaptionsDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured on BC 27.5, 28.5 and 29.0 by a standalone app, the same results on all three. EnumFieldCaptions: `Lav,Høj`, index 2 `Høj`, index 1 `Lav`, ordinal 1 `Høj`, ordinal 0 `Lav`, index 3 an empty text, ordinal 5 `5` under 1030; source captions under 1033.",
    awaiting: Awaiting {
        issues: &[10067],
        cases: &[r#"corpus-pr1862:"LT DK Tests"/EnumFieldCaptions"#],
        since: "2026-12-02",
    },
}

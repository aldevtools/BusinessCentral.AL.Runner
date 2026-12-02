XliffEvaluateOptionTranslated => {
    id: "xliff-evaluate-option-translated",
    assumed: "Under GlobalLanguage 1030, Evaluate with its result used into an Option field whose OptionCaption the app's da-DK file translates accepts a translated caption, a member name and an ordinal (any case), and answers false for a text that only a source caption names, leaving the field unchanged. A blank text, a text nothing names, a result not used, a format other than 0 and any other language keep main's answer.",
    tests: "No Microsoft test reads this shape; the outside reporter measured it on BC 28.4 with a da-DK file (al-runner issue 10068).",
    probe: "corpus PR 1862 (branch probe-sshadows-t2, tests/al-language/localization/app-xliff/TranslatedCaptionsDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured on BC 27.5, 28.5 and 29.0 by a standalone app, the same results on all three. EvaluateIntoOption: `Posted Cap` false|0, `Posted` true|1, `Bogført` true|1, `1` true|1, `posted` true|1, `bogført` true|1, `Kladde` true|0, `Draft Cap` false|0 under 1030; under 1033 the source captions.",
    awaiting: Awaiting {
        issues: &[10068],
        cases: &[r#"corpus-pr1862:"LT TC Tests"/EvaluateIntoOption"#],
        since: "2026-12-02",
    },
}

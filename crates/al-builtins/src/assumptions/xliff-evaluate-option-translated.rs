XliffEvaluateOptionTranslated => {
    id: "xliff-evaluate-option-translated",
    assumed: "Under GlobalLanguage 1030, Evaluate in format 0 with its result used into a table field with a plain OptionCaption that the app's da-DK file translates reads three texts against the translated captions: a member name in any case that no caption names gives that member and true; the digits of an ordinal of a member that nothing else names give that member and true; a text only a source caption names gives false and leaves the field unchanged. A translated caption keeps main's pinned answer (its member). A blank text, a text nothing names, a result not used, a format other than 0, a text two lists name, and any other language keep main's answer.",
    tests: "No Microsoft test reads this shape; the outside reporter measured it on BC 28.4 with a da-DK file (al-runner issue 10068).",
    probe: "corpus PR 1862 (branch probe-sshadows-t2, tests/al-language/localization/app-xliff/TranslatedCaptionsDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured on BC 27.5, 28.5 and 29.0 by a standalone app, the same results on all three. EvaluateIntoOption: `Posted Cap` false|0, `Posted` true|1, `Bogført` true|1, `1` true|1, `posted` true|1, `bogført` true|1, `Kladde` true|0, `Draft Cap` false|0 under 1030; under 1033 the source captions.",
    awaiting: Awaiting {
        issues: &[10068],
        cases: &[r#"corpus-pr1862:"LT DK Tests"/EvaluateIntoOption"#],
        since: "2026-12-02",
    },
}

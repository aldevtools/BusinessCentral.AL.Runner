XliffCaptionMlWithoutUnit => {
    id: "xliff-captionml-without-unit",
    assumed: "Under GlobalLanguage 1030, a table field with CaptionML (no Caption, no CaptionClass, caption not modified by an extension, its table not extended) of an app that ships a da-DK file without a unit for the field reads its DAN entry, else its ENU entry, else the field name, in FieldCaption and FieldRef.Caption. A field with a unit and any other language keep main's answer (refused).",
    tests: "No Microsoft test reads this shape; the outside reporter measured it on BC 28.4 with a da-DK file (al-runner issue 10066).",
    probe: "corpus PR 1862 (branch probe-sshadows-t2, tests/al-language/localization/app-xliff/TranslatedCaptionsDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured on BC 27.5, 28.5 and 29.0 by a standalone app, the same results on all three. CaptionMLBesideTranslationFile: ENU and DAN give `ML Felt`, ENU only gives the ENU text, DEU only gives the field name under 1030; under 1033 ENU, ENU and the field name.",
    awaiting: Awaiting {
        issues: &[10066],
        cases: &[r#"corpus-pr1862:"LT TC Tests"/CaptionMLBesideTranslationFile"#],
        since: "2026-12-02",
    },
}

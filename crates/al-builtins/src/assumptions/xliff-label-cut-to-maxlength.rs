XliffLabelCutToMaxLength => {
    id: "xliff-label-cut-to-maxlength",
    assumed: "Under GlobalLanguage 1030, a Label with MaxLength whose da-DK unit is longer than MaxLength reads the first MaxLength characters of the unit's target. A target no longer than MaxLength, a Label without MaxLength and any other language keep main's answer (the whole target).",
    tests: "No Microsoft test reads this shape; the outside reporter measured it on BC 28.4 with a da-DK file (al-runner issue 10065).",
    probe: "corpus PR 1862 (branch probe-sshadows-t2, tests/al-language/localization/app-xliff/TranslatedCaptionsDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured on BC 27.5, 28.5 and 29.0 by a standalone app, the same results on all three. LabelsWithMaxLength: MaxLength 3 with `Abcdef` gives `Abc`, MaxLength 6 with a 7-character target gives its first 6, exactly 6 and shorter targets stay, a Label without a unit keeps its source; under 1033 the sources.",
    awaiting: Awaiting {
        issues: &[10065],
        cases: &[r#"corpus-pr1862:"LT TC Tests"/LabelsWithMaxLength"#],
        since: "2026-12-02",
    },
}

XliffImplicitFieldCaption => {
    id: "xliff-implicit-field-caption",
    assumed: "Under GlobalLanguage 1030, a field of a table (no Caption, no CaptionML, no CaptionClass; not declared by a table extension; its table not extended) of an app whose da-DK translation file has the unit `Table <table> - Field <field> - Property Caption` reads that unit's target in FieldCaption and FieldRef.Caption (`UdenTekst` for a Code field, also an Option and an Enum field). Without the unit, in any other language, or in any other shape, the field name stays (main's answer).",
    tests: "No Microsoft test reads this shape; the outside reporter measured it on BC 28.4 with a da-DK file (al-runner issue 10063).",
    probe: "corpus PR 1862 (branch probe-sshadows-t2, tests/al-language/localization/app-xliff/TranslatedCaptionsDa.al and Translations/AL Language Coverage Tests.da-DK.xlf), measured on BC 27.5, 28.5 and 29.0 by a standalone app, the same results on all three. FieldCaptions: FieldCaption and FieldRef.Caption of NoCap, Opt and St under 1030 give the unit's target; FieldRef.Name stays the field name; under 1033 the field name.",
    awaiting: Awaiting {
        issues: &[10063],
        cases: &[r#"corpus-pr1862:"LT TC Tests"/FieldCaptions"#],
        since: "2026-12-02",
    },
}

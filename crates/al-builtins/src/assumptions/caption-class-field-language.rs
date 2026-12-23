CaptionClassFieldLanguage => {
    id: "caption-class-field-language",
    assumed: "A table field's non-empty CaptionClass is resolved under the session language and its result wins over the field's Caption and its translation, also after GlobalLanguage changed. The relation, FieldError and TestField error texts name the field by the same text. They name a literal CaptionClass with no comma by that text. A '3,' Boolean control's refused entry says it is not an acceptable Boolean value. An empty result gives the translated Caption in FieldCaption, FieldRef.Caption and those error texts, and the empty text for '3,' on a page control; an empty CaptionClass property gives the translated Caption. Under de-CH and de-AT the de-DE file gives a field caption and a Label. A translated field caption also comes from: the Change unit of another app's single modify of Caption; the unit under the table's id for a same-app extension field.",
    tests: "No Microsoft test. 211 cells on the 27 series, minor 5, and the 28 and 29 series, equal on all three; the error texts on the 28 series, minor 5.",
    probe: "corpus PR 2612 (LtCaptionClassLanguage.al, codeunit 70485, 29 tests).",
    awaiting: Awaiting {
        issues: &[11286],
        cases: &[r#"corpus-pr2612:"LT CapLang Caption""#],
        since: "2026-12-23",
    },
}

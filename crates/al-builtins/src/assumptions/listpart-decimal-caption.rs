ListpartDecimalCaption => {
    id: "listpart-decimal-caption",
    assumed: "A test opens a filtered Document with PopulateAllFields and one field link to delayed AutoSplitKey lines. Resolve the two literal own-area Decimal field classes in field order at the first fill. Typed Decimal SetValue on both rows reuses those translations in the same caption context. No explicit Caption read is served by this path.",
    tests: "The standalone repro of al-runner issue 10875 passed on native BC 27.5, 28.5 and 29.0. No Microsoft test is claimed.",
    probe: "Corpus PR 2307, tests/al-language/datatypes/record/fieldcaption/RECLiteralFieldCaptiTests.Codeunit.al, ListPart_SetValue_SecondDecimalRow_NoRepeatResolution. The subscriber log after header entry and each row distinguishes initial resolution from repeated resolution. Both stored rows are checked.",
    awaiting: Awaiting {
        issues: &[10875],
        cases: &[r#"corpus-pr2307:"REC LiteralFieldCapti Tests"/ListPart_SetValue_SecondDecimalRow_NoRepeatResolution"#],
        since: "2026-12-15",
    },
}

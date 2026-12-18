MixedCaptionDocument => {
    id: "mixed-caption-document",
    assumed: "On a filtered Document opened new with PopulateAllFields, a field-linked AutoSplitKey and DelayedInsert ListPart resolves its six related sets of literal Decimal, edited Decimal and Boolean field captions in field order by header entry. Direct typed writes to the first two edited Decimal fields reuse their translations in the same caption context. No Boolean write or explicit caption read uses this result.",
    tests: "The standalone repro of al-runner issue 10877 passed on all three supported native BC majors. No Microsoft test claimed.",
    probe: "Corpus PR 2308, tests/al-language/datatypes/record/fieldcaption/RECLiteralFieldCaptiTests.Codeunit.al, ListPart_SetValue_MixedCaptionFields_ResolvesOnce. The static subscriber records all eighteen expressions before line input and no repeats during the two writes per line. Both rows and their flags are checked.",
    awaiting: Awaiting {
        issues: &[10877],
        cases: &[r#"corpus-pr2308:"REC LiteralFieldCapti Tests"/ListPart_SetValue_MixedCaptionFields_ResolvesOnce"#],
        since: "2026-12-15",
    },
}

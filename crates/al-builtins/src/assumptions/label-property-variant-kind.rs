LabelPropertyVariantKind => {
    id: "label-property-variant-kind",
    assumed: "A Label declared with Locked or Comment goes into a Variant as a TextConstant, as a Label without them does: IsTextConstant is true and IsText is false. Every other reader of the Variant gets its text.",
    tests: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2825 (open, not yet pinned). types/variant/LabelInVariantSources.al, codeunit BV2 Label Variant: Label_GlobalLocked, Label_LocalLocked and Label_GlobalComment (assigned), Label_ArgumentToVariant_Locked (an argument).",
    probe: "Pin corpus PR 2825 with the next corpus bump.",
    awaiting: Awaiting {
        issues: &[7987],
        cases: &[r#"corpus-pr2825:"BV2 Label Variant""#],
        since: "2026-12-25",
    },
}

TextConstantLeftOfInRaises => {
    id: "text-constant-left-of-in-raises",
    assumed: "A Label or a TextConst held in a Variant as the tested value of `in [...]` raises the error `Unable to compare operands of type NavVariant with NavVariant.`, code `InvalidComparison`, with Text, Integer, range and Variant labels.",
    tests: "Local BC of the middle of the three supported majors, standalone app: a Label and a TextConst in the Variant, each of the four label kinds.",
    probe: "Corpus pull request 2825 (open, al-runner issue 7987). Every other value in the Variant keeps the answer for a Text.",
    awaiting: Awaiting {
        issues: &[7987],
        cases: &[r#"corpus-pr2825:"BV2 Label Readers"/Read_VariantIn"#],
        since: "2026-12-26",
    },
}

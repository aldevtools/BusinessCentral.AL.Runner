EmptyGlobalVariantVarIsOneVariable => {
    id: "empty-global-variant-var-is-one-variable",
    assumed: "A global Variant that is empty when it is passed by `var` to a procedure of its own instance is one variable with the parameter: a value written to either is read through both while the call runs. The run is flagged only when one of the two holds a value at a point where the other takes it.",
    tests: "Local BC of the middle of the three supported majors, standalone app: an empty, an Integer, a Label and a TextConst start value, a Text and a Label written to the parameter or to the global, in a procedure of the same codeunit and of another one. Another instance is refused.",
    probe: "Corpus pull request 2825 (open, al-runner issue 7987).",
    awaiting: Awaiting {
        issues: &[7987],
        cases: &[r#"corpus-pr2825:"BV2 Label Readers"/Alias_OwnProcedure"#],
        since: "2026-12-26",
    },
}

ClearVariantArray => {
    id: "clear-variant-array",
    assumed: "`Clear` of a whole array of Variant leaves every element empty, whatever it held (an Integer, a Record, a Codeunit): al-vm `var_option.rs` `cleared_array`. What another variable holds of the same record or codeunit stays. Measured for a local and a global array, a `var` array parameter (the caller's array is empty), a by-value one (the caller's array stays), an array of two dimensions and one row of it, and an array filled again after the Clear. An array whose elements are all empty already carries no mark.",
    tests: "The neighbor app tests/neighbors/9890-element-of-returned-array-review-r10, the Var_ tests.",
    probe: "Corpus PR 2672 (open), tests/al-language/collections/array-result-element/ReturnedArrayClear.al.",
    awaiting: Awaiting {
        issues: &[9890, 11508],
        cases: &[r#"corpus-pr2672:"COL RAClr Tests""#],
        since: "2026-12-25",
    },
}

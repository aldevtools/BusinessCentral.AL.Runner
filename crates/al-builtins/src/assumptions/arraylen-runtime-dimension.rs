ArrayLenRuntimeDimension => {
    id: "arraylen-runtime-dimension",
    assumed: "ArrayLen(Array, Dimension) with an Integer dimension that is not a constant (a local, a parameter, an expression), or one typed Decimal that holds an Integer when the call runs (Abs(-3): Abs keeps the type of its argument), is evaluated when the call runs: a dimension from 1 to the number of dimensions of the array answers the length of that dimension; any other value raises OutsidePermittedRange with the text 'The value of ARRAYLEN parameter 2 is outside of the permitted range. The current value is: <dimension>. The permitted range is: from 1 to <number of dimensions>.' (al-sema lower/array_len.rs, al-builtins native/strings.rs `array_len`). Covered: an array that is a local or a global variable of 1, 2 or 3 dimensions of Integer, Text, Code or Record, and a parameter of one dimension (the length of the caller's array, as ArrayLen(A)). Refused: a Decimal value as the dimension (when the call runs), a dimension of another type, a multi-dimensional array parameter, and an array that is not a variable (a procedure result).",
    tests: "No Microsoft test. al-runner issue 10152: the reporter's repro (a local 2-D array with the dimension 2, 3 and 0 in a local, a 1-D array with the dimension 2) gives 4 and raises on Business Central 28.4.",
    probe: "Corpus PR 1881 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/collections/ArrayLenRuntimeDim.al: ArrayLen_LocalDim_Integer, _Text, _Code and _Record (dimensions -1 to n+1 of 1-D, 2-D and 3-D local arrays, values, error texts and codes), ArrayLen_DimForms (the dimension as a parameter and as an expression, Abs(-3) of a 3-D array, far values) and ArrayLen_DimError_Uncaught.",
    awaiting: Awaiting {
        issues: &[10152],
        cases: &[r#"corpus-pr1881:"LT ArrayLen Runtime Dim""#],
        since: "2026-12-03",
    },
}

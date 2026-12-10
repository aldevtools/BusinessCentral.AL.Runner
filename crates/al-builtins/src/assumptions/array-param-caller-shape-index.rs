ArrayParamCallerShapeIndex => {
    id: "array-param-caller-shape-index",
    assumed: "A parameter (var or by value) declared with two or more dimensions that the caller passed an array of another shape, with the same number of dimensions and the same number of elements, is indexed by the caller's shape: M[i, j] and M[i, j, k] read and write the caller's element at those coordinates (array[4, 3] or array[2, 6] passed to array[3, 4]; array[4, 3, 2] passed to array[2, 3, 4]; the rule reads no rank: the cells of two and of three dimensions follow it alike, so it is served for every number of dimensions from two). An index of 0 or past the caller's length of that dimension raises IndexOutOfBounds with 'Index out of bounds.', even when it is inside the declared length. A write through a var parameter changes the caller's element; through a by-value parameter it changes only the callee's copy. Every other shape keeps the declared shape: another number of elements or of dimensions, and a row of the parameter (an index with fewer positions than dimensions).",
    tests: "No Microsoft test. al-runner issue 10215 (indexing an array parameter of another shape).",
    probe: "Corpus PR 1900 (aldevtools/BusinessCentral.AL.Language.Tests, open), measured on local Business Central 27, 28 and 29 (the newest minor of each) with the same values: tests/al-language/collections/ArrayParamIndex2D.al (ArrayIdx_Param2D_Var_Caller4x3_Reads, _Writes, _Caller2x6_Reads, _Writes, ArrayIdx_Param2D_Value_Caller4x3_Reads, _Writes, _Caller2x6_Reads, _Writes) and tests/al-language/collections/ArrayParamIndex3D.al (ArrayIdx_Param3D_Var_Caller4x3x2_Reads, _Writes, ArrayIdx_Param3D_Value_Caller4x3x2_Reads, _Writes).",
    awaiting: Awaiting {
        issues: &[10215],
        cases: &[r#"corpus-pr1900:"LT Array Param Index 2D""#, r#"corpus-pr1900:"LT Array Param Index 3D""#],
        since: "2026-12-03",
    },
}

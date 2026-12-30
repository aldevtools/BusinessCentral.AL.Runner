FieldRefTextIntoTemporal => {
    id: "fieldref-text-into-temporal",
    assumed: "FieldRef.Validate and FieldRef.Value := of a Text or Code value into a Date, Time or DateTime field, en-US, from the 28 series: the error of Evaluate (code Evaluate:Conversion; a Date names its device date settings), whatever the text says, a valid clock text too. The 28 series is not measured and takes the 29 series reading. Other session languages keep the earlier answer.",
    tests: "No Microsoft test. An outside report (al-runner issue 12364) with its own repro, measured on the 27 and 29 series: clock texts, a Code, a Variant holding either.",
    probe: "The cells are those of the outside report until the corpus probe of them is open.",
}

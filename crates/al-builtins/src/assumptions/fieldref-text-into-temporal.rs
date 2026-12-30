FieldRefTextIntoTemporal => {
    id: "fieldref-text-into-temporal",
    assumed: "FieldRef.Validate and FieldRef.Value := of a Text or Code value into a Date, Time or DateTime field, en-US, from the 28 series: the error of Evaluate (code Evaluate:Conversion; a Date names its device date settings), whatever the text says, a valid clock text too. Other session languages keep the earlier answer.",
    tests: "No Microsoft test. An outside report (al-runner issue 12364) with its own repro, measured on the 27 and 29 series: clock texts, a Code, a Variant holding either.",
    probe: "Corpus PR 3118 (open), tests/al-language/testpage/clock-text/TestPageClockText.al: a Text and a Code into a Time field and a Text into a DateTime field, measured on the 28 series. Other texts into a Date field are pinned (corpus:\"LT Y67 FV Tests\"/Validate_Into_D_B1); clock texts into one are those of the outside report.",
    awaiting: Awaiting {
        issues: &[12364],
        cases: &[r#"corpus-pr3118:"CTX TestPage Clock Text Tests""#],
        since: "2026-12-30",
    },
}

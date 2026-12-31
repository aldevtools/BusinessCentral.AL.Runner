FieldRefTextIntoTemporal => {
    id: "fieldref-text-into-temporal",
    assumed: "FieldRef.Validate, FieldRef.Value := and Record.Validate with a Variant, of a Text or Code value into a Date, Time or DateTime field, en-US: no date or clock is read, whatever the text says. From the 28 series the error of Evaluate (code Evaluate:Conversion; a Date names its device date settings), in the 27 series `Unable to convert from <.NET type of the Text or Code> to System.DateTime.` (code Conversion). Other session languages and SetRange keep their earlier answer.",
    tests: "No Microsoft test. An outside report (al-runner issue 12364) with its own repro, measured on the 27 and 29 series: clock texts, a Code, a Variant holding either.",
    probe: "Corpus PR 3118 (open), tests/al-language/testpage/clock-text/TestPageClockText.al and TestPageClockRoute.al: Text and Code into Date, Time and DateTime fields, measured on the 28 series. Other texts into a Date field are pinned (corpus:\"LT Y67 FV Tests\"/Validate_Into_D_B1).",
    awaiting: Awaiting {
        issues: &[12364],
        cases: &[r#"corpus-pr3118:"CTX TestPage Clock Text Tests""#, r#"corpus-pr3118:"CTX Clock Route Tests""#],
        since: "2026-12-30",
    },
}

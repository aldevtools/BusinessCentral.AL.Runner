EvaluateTimeSeparatedForms => {
    id: "evaluate-time-separated-forms",
    assumed: "Evaluate of a text into a Time with format number 0 reads hours, minutes and seconds of up to two digits each (al-builtins `evaluate/separated_time.rs`). Hours and minutes may have `. - , ; :` or a blank between them ('12.34', '12 34'). With seconds the measured pairs are two points, a colon then a point, nothing then a point ('012.34' is 01:02:34) and a point then nothing ('12.345' is 12:34:05). Three digits of milliseconds follow a third point. ' PM' follows hours and minutes with a point. '24.00', '12.60', '12.', '12.34.' and '.34' are rejected. Texts main already reads are not touched, and every other text stays refused.",
    tests: "No Microsoft test. Al-runner issue 12218, an outside report.",
    probe: "Corpus PR 2963 (open): datatypes/system/evaluate/FMEvalTimeDotted.al, session language 1033, measured on local service tiers of the 28 series and the 29 series.",
    awaiting: Awaiting {
        issues: &[12218],
        cases: &[r#"corpus-pr2963:"PKF Evaluate Time Dotted""#],
        since: "2026-12-27",
    },
}

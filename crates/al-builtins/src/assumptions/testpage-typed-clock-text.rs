TestPageTypedClockText => {
    id: "testpage-typed-clock-text",
    assumed: "TestPage SetValue (or Value :=) of a clock text that the control's own readers leave out, en-US, into a Time control, or into a DateTime control after an m/d/y date and one blank in the clock shapes 9, 9 PM, 9999, 99.99, 99,99, 99-99, 9.99 PM, 99:99 and 99:99:99.999 (9 = one digit): the value is the one Evaluate with format number 0 reads (al-builtins `evaluate.rs`, `time_of_clock_text`). A text Evaluate rejects, refuses or leaves empty keeps the control's own answer, and so does every other session language. A field of a table stores the value rounded as every write does.",
    tests: "No Microsoft test. An outside report (al-runner issue 12364) with its own repro: BC accepts on the TestPage the clock forms that Evaluate accepts, the same on the 27 and 29 series.",
    probe: "Corpus PR 3118 (open), tests/al-language/testpage/clock-text/TestPageClockText.al: card field, page variable and part, measured on the 28 series. Corpus PR 2990 (open) holds the same clock forms of Evaluate.",
    awaiting: Awaiting {
        issues: &[12364],
        cases: &[r#"corpus-pr3118:"CTX TestPage Clock Text Tests""#],
        since: "2026-12-30",
    },
}

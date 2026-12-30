TestPageTypedClockText => {
    id: "testpage-typed-clock-text",
    assumed: "TestPage SetValue (or Value :=) of a clock text that the control's own readers leave out, en-US, into a Time control or as the clock after an m/d/y date into a DateTime control: the value is the one Evaluate with format number 0 reads (al-builtins `evaluate.rs`, `time_of_clock_text`). A text Evaluate rejects, refuses or leaves empty keeps the control's own answer, and so does every other session language. A field of a table stores the value rounded as every write does.",
    tests: "No Microsoft test. An outside report (al-runner issue 12364) with its own repro: BC accepts on the TestPage the clock forms that Evaluate accepts, the same on the 27 and 29 series.",
    probe: "Corpus PR 2990 (open) holds the clock forms of Evaluate: datatypes/system/evaluate/FMEvalTimeForms.al. The TestPage cells are those of the outside report until the corpus probe of them is open.",
}

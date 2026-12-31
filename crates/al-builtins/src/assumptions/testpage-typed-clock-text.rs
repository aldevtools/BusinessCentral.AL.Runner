TestPageTypedClockText => {
    id: "testpage-typed-clock-text",
    assumed: "A clock text entered on a TestPage (SetValue or Value :=), en-US. Time control: the clock forms that the control's own readers leave out read as Evaluate with format number 0 reads them; `12.34.` and `25:00` are refused with their measured reason. DateTime control: an m/d/y or ISO date, one to three blanks and a text the Time control reads; 1/1/0001 0 is a blank DateTime and 1/1/0002 0 is accepted. A text without a date: `9` is that day of the work date's month, the other measured forms are refused. A table cannot store 1/1/0002 0: the close of a card, list repeater or list part raises the storage error with code TestWrapped and the stored value stays. Lookup() on a Time or DateTime control whose OnLookup returns a text: a request page refuses the entry without a reason, and on another page the runner refuses the call (BC raises a .NET cast error that AL cannot trap).",
    tests: "No Microsoft test. An outside report (al-runner issue 12364) with its own repro: BC accepts on the TestPage the clock forms that Evaluate accepts, the same on the 27 and 29 series.",
    probe: "Corpus PR 3118 (open), tests/al-language/testpage/clock-text/TestPageClockText.al and TestPageClockRoute.al: card field, list repeater, part, page variable and request page, measured on the 28 series. Corpus PR 2990 (open) holds the same clock forms of Evaluate.",
    awaiting: Awaiting {
        issues: &[12364],
        cases: &[r#"corpus-pr3118:"CTX TestPage Clock Text Tests""#, r#"corpus-pr3118:"CTX Clock Route Tests""#],
        since: "2026-12-30",
    },
}

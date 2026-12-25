CardStatementKeyMiss => {
    id: "card-statement-key-miss",
    assumed: "GoToKey or GoToRecord whose result is not used, for a key no row has, on a page of PageType Card without a repeater, without page triggers and not a part, raises The row does not exist on the TestPage. (TestRowNotFound).",
    tests: "al-runner pull request 11800.",
    probe: "Corpus pull request 2779 (open). The same answers on a local BC of the 28 series, minor 5 (2026-12-25).",
    awaiting: Awaiting {
        issues: &[7614],
        cases: &[

        ],
        since: "2026-12-25",
    },
}

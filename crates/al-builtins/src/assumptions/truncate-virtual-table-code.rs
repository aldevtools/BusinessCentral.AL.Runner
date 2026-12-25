TruncateVirtualTableCode => {
    id: "truncate-virtual-table-code",
    assumed: "The error of a Truncate on the Integer or AllObj table (The table does not support truncation.) has the code DB:Ok, raised or left by a call whose result is used, inside a TryFunction or not. Marked where GetLastErrorCode reads it.",
    tests: "al-runner pull request 11800.",
    probe: "Corpus pull request 2779 (open). The same answers on a local BC of the 28 series, minor 5 (2026-12-25).",
    awaiting: Awaiting {
        issues: &[11182],
        cases: &[

        ],
        since: "2026-12-25",
    },
}

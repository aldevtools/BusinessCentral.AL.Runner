FindFieldOriginDeleted => {
    id: "find-field-origin-deleted",
    assumed: "A FindFirstField, FindNextField or FindPreviousField that misses while the row the page stood on has been deleted (PageType List with a repeater, opened to view, or PageType Card without one, opened to view or to edit; no page trigger, not a part, not a temporary source): a list that looked at a row shows the deleted row again; a card that looked at a row stands on the last row of its view; a FindFirstField whose result is not used raises the row error also when there was no row to look at.",
    tests: "al-runner pull request 11800.",
    probe: "Corpus pull request 2779 (open). The same answers on a local BC of the 28 series, minor 5 (2026-12-25).",
    awaiting: Awaiting {
        issues: &[7614],
        cases: &[

        ],
        since: "2026-12-25",
    },
}

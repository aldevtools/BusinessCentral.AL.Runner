FindFieldOriginDeleted => {
    id: "find-field-origin-deleted",
    assumed: "A FindFirstField, FindNextField or FindPreviousField that misses while the row the page stood on has been deleted (PageType List with a repeater or PageType Card without one, opened to view or to edit, no page trigger, not a part, not a temporary source). After a search that looked at a row: a list opened to view shows the deleted row again, after each of the three; a list opened to edit does so after FindPreviousField; a card stands on the last row of its view. FindFirstField whose result is not used raises the row error also when there was no row to look at, and then a card and a list opened to edit show no row.",
    tests: "al-runner pull request 11800.",
    probe: "Corpus pull request 2779 (open). The same answers on a local BC of the 28 series, minor 5 (2026-12-25).",
    awaiting: Awaiting {
        issues: &[7614],
        cases: &[

        ],
        since: "2026-12-25",
    },
}

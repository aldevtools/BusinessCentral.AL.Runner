AutoSplitKeyListedLines => {
    id: "auto-split-key-listed-lines",
    assumed: "AutoSplitKey numbers a new line from the rows the client lists around it that are still stored when the line gets its first value, and from its place among the consecutive blank lines there: lower + place * min(10000, (upper - lower) div (blanks + 1)); a taken number goes halfway to the next stored row, or 10000 after the last one. The line the page saved last stays where it was typed until an action runs, whatever its key, and its number counts also after a rollback. Without room for the line New() raises, and the page then stands on the listed row right below, without the blank lines above it (a page whose reads no trigger sees, a whole key that is not negative); marked when the test uses the page after that error. Otherwise marked only where the listed rows, the blank lines or a taken number give another number than the rows stored at the insert.",
    tests: "No Microsoft test: al-runner issues 11855, 11463 and 8344.",
    probe: "Corpus PR 2824 (open, branch probe-autosplitkey-numbering), tests/al-language/objects/page/properties/autosplitkey: blank lines in a row, rows stored or deleted while the line is blank, taken numbers, a two-field key, an action that fills an empty list, New() without room and the row the page stands on after it, New() after a line the page saved, with an action, a rollback or a move between them. Measured on the 28 series, minor 5; the other versions come from the run of that pull request.",
    awaiting: Awaiting {
        issues: &[8344, 11463, 11855],
        cases: &[r#"corpus-pr2824:"ASN Numbering List""#, r#"corpus-pr2824:"ASN Numbering Card Part""#, r#"corpus-pr2824:"ASN Numbering Two Key List""#],
        since: "2026-12-25",
    },
}

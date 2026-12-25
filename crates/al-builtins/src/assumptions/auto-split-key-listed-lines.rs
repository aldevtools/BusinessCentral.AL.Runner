AutoSplitKeyListedLines => {
    id: "auto-split-key-listed-lines",
    assumed: "AutoSplitKey numbers a new line from the rows the client lists around it that are still stored when the line gets its first value, and from its place among the consecutive blank lines there: lower + place * min(10000, (upper - lower) div (blanks + 1)); a taken number goes halfway to the next stored row, or 10000 after the last one. Marked only where the listed rows, the blank lines or a taken number give another number than the rows stored at the insert.",
    tests: "No Microsoft test: al-runner issues 11855, 11463 and 8344.",
    probe: "Corpus PR 2824 (open, branch probe-autosplitkey-numbering), tests/al-language/objects/page/properties/autosplitkey: blank lines in a row, rows stored or deleted while the line is blank, taken numbers, a two-field key, an action that fills an empty list. Measured on the 28 series, minor 5; the other versions come from the run of that pull request.",
}

FileSeekWriteLands => {
    id: "file-seek-write-lands",
    assumed: "A text-mode `File.Write` after `File.Seek(File.Len())` appends the text at the end: the shape a test framework's log uses. A write after a seek to any other position refuses: overwriting content and the gap past the end are not measured. The seek itself is pinned by corpus:\"LT P110 File Read Seek\"/P110_Seek: 0, a middle offset, the length and a position beyond the length set the position, the length does not change, and a negative position raises code `StreamIO:IO` (the cell cuts the text at its first quote, so the text is raised as unpinned). On a file that is not open `File.Seek` raises `The file is not open.` with code `FileNotOpened` (corpus:\"LT P110 File Errors\"/P110_ClosedFileUse, P110_NeverOpenedUse). That cell reads after the seek, so a write at the position is not measured.",
    tests: "No Microsoft test. al-runner issue 10455: a test framework's log opens a UTF-8 text file, seeks to `File.Len` and writes the next line; the refusal stopped 889 of the suite's 1145 tests before they ran. corpus:\"LT P110 File Read Seek\"/P110_Seek is not run yet: it reads and asks `File.Pos`, neither of which is implemented.",
    probe: "Not opened (no corpus pull request yet): text and binary mode, `Seek` to 0, to a middle offset and to `File.Len`, each followed by a `Write`, observing the file's bytes and `File.Len`; a `Write` after `Seek(File.Len() + 10)` for the gap.",
    awaiting: Awaiting {
        issues: &[10455],
        cases: &["no-open-probe:FileSeekWrite"],
        since: "2026-12-09",
    },
}

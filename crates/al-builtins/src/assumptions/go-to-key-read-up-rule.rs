GoToKeyReadUpRule => {
    id: "go-to-key-read-up-rule",
    assumed: "GoToKey on a modal list in a key other than the primary key that opened on the last row of its descending view (al-vm pages/go_to_key_read_up.rs) follows the same steps for every count of rows, every target and a key the view does not have: the client reads the rows above the top row it holds, from that row up to the row before the first one of the view, one read each; then it moves down from the first row one row at a time, each move reading the row three times and running OnAfterGetCurrRecord, and stops on the row with the key (Yes) or, when the view has none, on the last row after every row (No). The corpus pins seven cells of it (30, 5, 45 and 60 rows, the first row, a row above the rows held and a row inside them) and those run without this entry. Measured, identical on every BC major the runner tests: 125 tests of 20, 21, 22, 30, 31, 40 to 46, 59 to 62 and 100 rows, each to the first row, a row above and inside the rows held, the last row and a key the view does not have. After that GoToKey, Next reads the next row of the view as the walk reads a row (three reads and OnAfterGetCurrRecord) and answers No on the last row, and a second GoToKey onto a row below the cursor walks down the same way and onto the first row from the last row reads that row once (measured: 15 of the 125 tests). Every other move after it, a second GoToKey for another key or for the row the cursor stands on stay refused.",
    tests: "No Microsoft test. The pinned cases are corpus:\"LT WD Modal GoToKey Desc\" (7 tests).",
    probe: "Corpus branch probe-gotokey-read-up-matrix (local; the corpus pull request is not opened yet): testpage/GoToKeyReadUpMatrix.al, codeunit ids 75572 to 75575, 125 tests.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:GoToKeyReadUpMatrix"],
        since: "2026-12-18",
    },
}

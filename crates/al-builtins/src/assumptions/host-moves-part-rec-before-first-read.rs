HostMovesPartRecBeforeFirstRead => {
    id: "host-moves-part-rec-before-first-read",
    assumed: "A ListPart whose host's OnAfterGetRecord moved the part's Rec with a procedure of the part before the part's first read: Rec comes back to the row the part's OnOpenPage left, one OnAfterGetRecord of the part runs on that row, and the part's open read starts there (al-vm pages/host_moved_part_rec.rs `part_rec_back_to_open_row`). Flagged: only the measured shape, each fact by equality: the cell's host page 68781, part page 68773, table 68770 and every procedure they call (the part's MoveToSecond, the log codeunit's Add, Fill, Position, Insert, Find and Next) line for line under other names, with no extension and no subscriber; the log's Mode FirstRow; the host opened by the test with OpenView and standing on a row; the part's view its primary key, ascending, with no filter and no mark, of exactly three rows; its OnOpenPage left Rec on the first of them, as stored; and the procedure's `Rec.Get` left Rec on the second of the three rows, as stored. Every other move (other code, table, property or log mode, another number of rows, another row, a filter, a Next or FindLast) of the part's Rec before its first read keeps main's path.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2072 (merged as e5f2752, not in the corpus pin): tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al at e5f2752, codeunit 68775 \"LT OFR Tests\", :1027 HostMovesPartToSecond_OpenView_PartFirstRow (host page 68781, part page 68773): `P:R2=Yes;R:R1;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, current R1, the same on the three supported majors (corpus CI run 48528175352).",
    awaiting: Awaiting {
        issues: &[10668],
        cases: &[r#"corpus-pr2072:"LT OFR Tests"/HostMovesPartToSecond_OpenView_PartFirstRow"#],
        since: "2026-12-10",
    },
}

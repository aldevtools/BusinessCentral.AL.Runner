HostMovesPartRecBeforeFirstRead => {
    id: "host-moves-part-rec-before-first-read",
    assumed: "A ListPart whose host's OnAfterGetRecord moved the part's Rec with a `Rec.Get` in a procedure of the part before the part's first read: off the row the part's OnOpenPage left, Rec comes back to that row, one OnAfterGetRecord of the part runs on it (a `Get` onto that row itself moves nothing and runs none), and the part's open read starts there, asking OnFindRecord `=>` (al-vm pages/host_moved_part_rec.rs `part_rec_back_to_open_row`). Flagged: only the measured shapes, each fact by equality: one probe's host page, part page and table line for line under other names, the part's procedure the host calls with its signature, and the one log codeunit the pages call, whole (its properties, globals, and every procedure with its signature), with no extension and no subscriber; the log in a mode that probe ran the move in; the host opened by the test with OpenView and standing on a row; the part's view its primary key, ascending, with no filter and no mark; its OnOpenPage left Rec on the first row of the view, as stored; and the procedure's `Rec.Get` left Rec, as stored, on a position that probe measured: with log 68771 of corpus PR 2072 (mode FirstRow) the second of three rows; with log 68834 of corpus PR 2141 (modes FirstRow and FourRows) the first (named by the `Get`), second or third of three or of four rows. Every other move (other code or signatures, table, property or log mode, another number of rows, another row, a filter, a Next or FindLast) of the part's Rec before its first read keeps main's path.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2072 (merged as e5f2752, not in the corpus pin): tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al at e5f2752, codeunit 68775 \"LT OFR Tests\", :1027 HostMovesPartToSecond_OpenView_PartFirstRow (host page 68781, part page 68773): `P:R2=Yes;R:R1;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, current R1, the same on the three supported majors (corpus CI run 48528175352). Corpus PR 2141 (merged as 9a79f35, not in the corpus pin): tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowCopyAndMoves.al at 9a79f35, codeunit 68849 \"LT OFC Tests\", :1015 HostMovesPartToThird_OpenView_PartFirstRow, :1053 HostMovesPartToSecond_OpenView_PartFirstRow_FourRows, :1072 HostMovesPartToThird_OpenView_PartFirstRow_FourRows and :996 HostMovesPartToSecond_OpenView_PartFirstRow (hosts 68839, 68840 and 68841, part 68837): `P:R<n>=Yes;R:R1;` (:977 and :1034 HostMovesPartToFirst: `P:R1=Yes;`) and then the plain host's read from R1 (:939, :958), current R1, the same on the three supported majors (observe run 48755324115).",
    awaiting: Awaiting {
        issues: &[10668, 11293],
        cases: &[
            r#"corpus-pr2072:"LT OFR Tests"/HostMovesPartToSecond_OpenView_PartFirstRow"#,
            r#"corpus-pr2141:"LT OFC Tests"/HostMovesPartToFirst_OpenView_PartFirstRow"#,
            r#"corpus-pr2141:"LT OFC Tests"/HostMovesPartToFirst_OpenView_PartFirstRow_FourRows"#,
            r#"corpus-pr2141:"LT OFC Tests"/HostMovesPartToSecond_OpenView_PartFirstRow"#,
            r#"corpus-pr2141:"LT OFC Tests"/HostMovesPartToThird_OpenView_PartFirstRow"#,
            r#"corpus-pr2141:"LT OFC Tests"/HostMovesPartToSecond_OpenView_PartFirstRow_FourRows"#,
            r#"corpus-pr2141:"LT OFC Tests"/HostMovesPartToThird_OpenView_PartFirstRow_FourRows"#,
        ],
        since: "2026-12-10",
    },
}

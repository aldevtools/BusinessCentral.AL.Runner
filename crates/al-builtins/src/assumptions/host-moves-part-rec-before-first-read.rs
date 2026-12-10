HostMovesPartRecBeforeFirstRead => {
    id: "host-moves-part-rec-before-first-read",
    assumed: "A ListPart whose host's OnAfterGetRecord moved the part's Rec with a procedure of the part before the part's first read: Rec comes back to the row the part's OnOpenPage left, one OnAfterGetRecord of the part runs on that row, and the part's open read starts there (al-vm pages/host_moved_part_rec.rs `part_rec_back_to_open_row`). Flagged: only the measured shape, each fact by equality: an unextended ListPart over a temporary source with no subscriber, declaring OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord and no other trigger, the only part of its host and without a SubPageLink; its view its primary key, ascending, with no filter and no mark, of exactly three rows; its OnOpenPage left Rec on the first of them, as stored; the host an unextended Card of its own over a temporary source with no subscriber, opened by the test with OpenView and standing on a row, whose controls are fields bound to Rec with no trigger or expression property and the part, whose OnOpenPage inserts its row and whose OnAfterGetRecord only calls a procedure of the part that logs the answer of one `Rec.Get` that leaves Rec on the second of the three rows, as stored. Every other move (another number of rows, another row, a filter, a Next or FindLast) of the part's Rec before its first read keeps main's path.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2072 (merged as e5f2752, not in the corpus pin): tests/al-language/pages/onopenpage-moves-rec/OpenFirstRowWhich.al at e5f2752, codeunit 68775 \"LT OFR Tests\", :1027 HostMovesPartToSecond_OpenView_PartFirstRow (host page 68781, part page 68773): `P:R2=Yes;R:R1;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;`, current R1, the same on the three supported majors (corpus CI run 48528175352).",
    awaiting: Awaiting {
        issues: &[10668],
        cases: &[r#"corpus-pr2072:"LT OFR Tests"/HostMovesPartToSecond_OpenView_PartFirstRow"#],
        since: "2026-12-10",
    },
}

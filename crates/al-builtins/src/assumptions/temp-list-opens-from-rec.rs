TempListOpensFromRec => {
    id: "temp-list-opens-from-rec",
    assumed: "A List over a temporary table that, as it opens, stands on the stored row OnOpenPage left Rec on (OnFindRecord, if declared, keeps Rec there) reads that row and up to 19 rows after it, reads it again when rows followed it, then reads up to 20 rows above it and nothing more, stands on that row, and First() goes to the first row of the view; First() and Last() past the rows held read the row the page stands on first when another row was read last, then every row left unread on that side; Previous() on the top row held with rows unread above reads up to 20 of them, and moves only when they are the first block read upward and number 20, else stays and answers false; the Next() onto the bottom row held with rows unread below reads from the row before it and up to 20 rows below, and reads on in the same way after a block of 20; a page with OnFindRecord is asked '=>' also on the first row, chosen before its body runs (al-vm pages/rows_above.rs, temp_list_opens_from_rec). Served only for a page with Editable = false and no SourceTableView (a sorting view: assumption testfilter-find-temp-list-view-or-rec-copy), tree repeater, part, page extension or event subscriber, opened by the test with OpenView, with OnOpenPage, with OnAfterGetRecord that sets neither Rec (a by-value hand-on to a codeunit procedure that only reads its fields is no set) nor a value shown outside the repeater, with no OnNextRecord and no OnAfterGetCurrRecord, with SourceTableTemporary = true, with an OnFindRecord only when every path of it answers what Find(Which) on Rec answers, in primary key order with no filter or mark. Every other shape keeps the earlier answer.",
    tests: "No Microsoft test run on BC for this shape here. The issue's repro passed on the three measured versions.",
    probe: "Corpus PR 3075 (open), tests/al-language/pages/list-key-navigation/GfTempFindListGoToAfterFilter.al, the *Open_* tests: plain and OnFindRecord lists of 1, 2, 10 and 30 rows with Rec on several of them. Moves past the rows held: corpus PR 3089 (merged), TleTempListOpenEdges.al, codeunit \"LT TE Temp List Edge Tests\", 5 to 80 rows, and corpus PR 3112 (open), its cells with 1, 10, 19, 20, 21 and 40 rows unread past an edge (10 and 19 above only), and corpus PR 3149 (merged), its *_45Rows_* cells (Rec on row 1 of 45 too), and in TleTempListOpenEdges.al its Find_{21,45}Rows_RecOnRow1_* cells (the same moves on a list with OnFindRecord and no view or hand-on) and its Plain_{21,45}Rows_RecOnRow1_* cells (without OnFindRecord the same reads); the GoToRecord and GoToKey cells of corpus PR 3089 and 3112 are not served. Corpus PR 3223 (merged), its Call_* cells, and corpus PR 3260 (merged), its Forget_* cells, measure a row-1 open without OnFindRecord: a GoToKey, GoToRecord or read of Visible leaves the unread rows as they are (a GoTo that reaches the end of the view leaves none); an action (empty, one that only logs, one that does Rec.Get of row 30) reads the current row first when another row was read last, and reads at most 20 rows above the row it leaves in Rec. Corpus PR 3268 (open), its Edge_* cells: on 45 and 65 rows a GoToKey or GoToRecord onto the last row held, with rows unread below, reads on as the Next() onto that row does.",
    awaiting: Awaiting {
        issues: &[12438, 12770],
        cases: &[
            r#"corpus-pr3075:"LT GF GoTo After Filter Tests""#,
            r#"corpus-pr3089:"LT TE Temp List Edge Tests""#,
            r#"corpus-pr3112:"LT TE Temp List Edge Tests""#,
            r#"corpus-pr3149:"LT GV GoTo After Filter Tests""#,
            r#"corpus-pr3149:"LT TE Temp List Edge Tests""#,
            r#"corpus-pr3223:"LT TE Temp List Edge Tests""#,
            r#"corpus-pr3260:"LT TE Temp List Edge Tests""#,
            r#"corpus-pr3268:"LT TE Temp List Edge Tests""#,
        ],
        since: "2026-12-29",
    },
}

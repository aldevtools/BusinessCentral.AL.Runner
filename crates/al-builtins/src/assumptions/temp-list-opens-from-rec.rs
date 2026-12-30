TempListOpensFromRec => {
    id: "temp-list-opens-from-rec",
    assumed: "A List over a temporary table that, as it opens, stands on the stored row OnOpenPage left Rec on (OnFindRecord, if declared, keeps Rec there) reads that row and up to 19 rows after it, reads it again when rows followed it, then reads up to 20 rows above it and nothing more, stands on that row, and First() goes to the first row of the view; First() and Last() past the rows held read the row the page stands on first when another row was read last; a page with OnFindRecord is asked '=>' also on the first row, chosen before its body runs (al-vm pages/rows_above.rs, temp_list_opens_from_rec). Served only for a page with Editable = false and no SourceTableView, tree repeater, part, page extension or event subscriber, opened by the test with OpenView, with OnOpenPage, with OnAfterGetRecord that sets neither Rec nor a value shown outside the repeater, with no OnNextRecord and no OnAfterGetCurrRecord, with SourceTableTemporary = true, with an OnFindRecord only when every path of it answers what Find(Which) on Rec answers, in primary key order with no filter or mark. Every other shape keeps the earlier answer.",
    tests: "No Microsoft test run on BC for this shape here. The issue's repro passed on the three measured versions.",
    probe: "Corpus PR 3075 (open), tests/al-language/pages/list-key-navigation/GfTempFindListGoToAfterFilter.al, the *Open_* tests: plain and OnFindRecord lists of 1, 2, 10 and 30 rows with Rec on several of them.",
    awaiting: Awaiting {
        issues: &[12438],
        cases: &[r#"corpus-pr3075:"LT GF GoTo After Filter Tests""#],
        since: "2026-12-29",
    },
}

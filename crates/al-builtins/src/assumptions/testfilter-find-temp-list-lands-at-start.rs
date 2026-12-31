TestfilterFindTempListLandsAtStart => {
    id: "testfilter-find-temp-list-lands-at-start",
    assumed: "After TestPage.Filter.SetFilter a List over a temporary table that declares OnFindRecord as a Find of Rec and OnAfterGetRecord is asked OnFindRecord('-') and stands on the first row it answers, for any number of matching rows and from any row the page stands on (al-vm pages/filter.rs, find_temp_list_lands_at_start). Served only for a page with Editable = false and no SourceTableView (a sorting view: assumption testfilter-find-temp-list-view-or-rec-copy), tree repeater, part, page extension or event subscriber, opened by the test with OpenView, with an OnFindRecord that reads no field of Rec and calls no other object, with an OnAfterGetRecord that sets neither Rec (a by-value hand-on to a codeunit procedure that only reads its fields is no set) nor a value shown outside the repeater, with no OnNextRecord and no OnAfterGetCurrRecord, when only SetFilter and GoToRecord were called before but reads, and one plain non-blank value on a stored Code field outside the primary key is the only filter or mark, in primary key order and with Rec's current filter group 0. Every other shape keeps '=><'.",
    tests: "No Microsoft test run on BC for this shape here. The issue's repro passed on the three measured versions.",
    probe: "Corpus PR 3038 (merged, not pinned yet), tests/al-language/pages/list-key-navigation/GfTempFindListGoToAfterFilter.al, codeunit \"LT GF GoTo After Filter Tests\": the PlainFind_* tests (OnFindRecord as exit(Rec.Find(Which))) with 0, 1, 2, 3, 5, 19, 20 and 60 matching rows, Rec on several rows, a second SetFilter and a GoToRecord before the filter; the tests that log OnFindRecord show it asked '-'.",
    awaiting: Awaiting {
        issues: &[12431],
        cases: &[r#"corpus-pr3038:"LT GF GoTo After Filter Tests""#],
        since: "2026-12-29",
    },
}

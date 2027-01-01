TestfilterCardPartLandsAtStart => {
    id: "testfilter-card-part-lands-at-start",
    assumed: "A TestPage Filter.SetFilter on an unlinked ListPart with OnFindRecord and OnNextRecord (row triggers both or neither), the only part of a Card or Document page without source table and triggers, opened with OpenEdit, reads the part again from the start of its view (OnFindRecord('-'), no OnNextRecord(-1)) and stands on the first row, also when the row it stood on is still in the view; First() as the next call on the part then answers Yes and runs nothing. Measured only: the first call on the part sets its one filter and drops the row (or, on the Card part named below, keeps it as the view's first row); after it and a First() the filter is taken off (on that Card part also without the First(), or after a SetValue); or after a First() it is changed, on a Card part without row triggers over a temporary table with a where view. Primary key, ascending, into a view with a row; only ApplicationArea on the part control, no page or table extension or subscriber. Later calls read the window that landing left as on any page; no cell measures them after a move.",
    tests: "The reporter's repro of al-runner issue 12840 passes on real BC.",
    probe: "Corpus PR 3216, tests/al-language/testpage/parts/PartClearFilterFirst.al (TP PCF Part Clear Filter Tests).",
    awaiting: Awaiting {
        issues: &[12840],
        cases: &[r#"corpus-pr3216:"TP PCF Part Clear Filter Tests""#],
        since: "2027-01-01",
    },
}

TestfilterCardPartLandsAtStart => {
    id: "testfilter-card-part-lands-at-start",
    assumed: "A TestPage Filter.SetFilter on an unlinked ListPart with OnFindRecord or OnNextRecord (row triggers only as a pair beside both), the only part of a Card or Document page without source table and triggers, opened with OpenEdit, reads the part again from the start of its view (OnFindRecord('-') when declared, no OnNextRecord(-1)) and stands on the first row, whatever row it stood on; First() as the next call on the part then answers Yes and runs nothing. The same for the Card part page with both triggers, a where view and a temporary table opened as the page itself. Measured only: the first call sets the one filter; after it and a First() the filter is taken off (on that Card part also without the First(), or after a SetValue); or, on that Card part, it is set again after a First(), the same text too. Primary key, ascending, into a view with a row; only ApplicationArea on the part control, no page or table extension or subscriber. Later calls read the window that landing left as on any page; no cell measures them after a move.",
    tests: "The reporter's repro of al-runner issue 12840 passes on real BC.",
    probe: "Corpus PR 3216 (TP PCF Part Clear Filter Tests, merged) and corpus PR 3266 (TP PCF Filter History Tests).",
    awaiting: Awaiting {
        issues: &[12840],
        cases: &[
            r#"corpus-pr3216:"TP PCF Part Clear Filter Tests""#,
            r#"corpus-pr3266:"TP PCF Filter History Tests""#,
        ],
        since: "2027-01-01",
    },
}

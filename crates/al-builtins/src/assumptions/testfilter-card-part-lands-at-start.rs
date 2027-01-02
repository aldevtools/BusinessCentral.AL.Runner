TestfilterCardPartLandsAtStart => {
    id: "testfilter-card-part-lands-at-start",
    assumed: "A TestPage Filter.SetFilter on an unlinked ListPart with OnFindRecord or OnNextRecord (row triggers only as a pair beside both), the only part of a Card page without source table and triggers, opened with OpenEdit, reads the part again from the start of its view (OnFindRecord('-') when declared, no OnNextRecord(-1)) and stands on the first row; First() as the next call on the part then answers Yes and runs nothing. Find shape (both triggers, no row trigger, a where view, a temporary table): also on a Document page, over a stored table (on a Card), and as the Card part page opened as the page itself. Measured only: the first call sets the one filter; after it and a First() the filter is taken off. On any but a Card part of the Find shape, the part stood on the first row and the filter left it out; on that one, any row, kept or not, and the filter taken off also without the First() or after a SetValue, or set again after a First(), the same text too. Primary key, ascending, into a view with a row; only ApplicationArea on the part control, no page or table extension or subscriber. Later calls read the window that landing left as on any page; no cell measures them after a move.",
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

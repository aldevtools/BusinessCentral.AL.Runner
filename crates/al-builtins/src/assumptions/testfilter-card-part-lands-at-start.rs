TestfilterCardPartLandsAtStart => {
    id: "testfilter-card-part-lands-at-start",
    assumed: "A TestPage Filter.SetFilter on an unlinked ListPart with OnFindRecord, OnNextRecord or both (row triggers only as a pair beside both), the only part of a Card or Document page without source table and triggers, opened with OpenEdit, reads the part again from the start of its view (OnFindRecord('-') when declared, no OnNextRecord(-1)) and stands on the first row, also when the row it stood on is still in the view; First() as the next call on the part then answers Yes and runs nothing. Measured in the primary key, ascending, from a part on a row, into a view with a row, over fields of Rec without triggers, with no page or table extension or subscriber; a filter that stays set and keeps the row only with both triggers, a view with a where, a temporary table and a Card. Calls after a move are not measured.",
    tests: "The reporter's repro of al-runner issue 12840 passes on BC 27.5, 28.5 and 29.0.",
    probe: "Corpus PR 3216, tests/al-language/testpage/parts/PartClearFilterFirst.al (TP PCF Part Clear Filter Tests).",
    awaiting: Awaiting {
        issues: &[12840],
        cases: &[r#"corpus-pr3216:"TP PCF Part Clear Filter Tests""#],
        since: "2027-01-01",
    },
}

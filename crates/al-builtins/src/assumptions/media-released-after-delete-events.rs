MediaReleasedAfterDeleteEvents => {
    id: "media-released-after-delete-events",
    assumed: "Media and MediaSet items go after the code that runs behind a write (al-vm `records/media_release.rs`). A Delete() or Delete(true) of one row (Record variable, RecordRef, a page action) releases after the table extensions' OnAfterDelete and OnAfterDeleteEvent: the media and the set items are present in every subscriber and trigger of that Delete. Who holds them is asked then: a row that a subscriber inserted as a copy, or re-inserted, keeps the media and the set items. An error before that point releases nothing. A released set also loses its members (MediaSet.Count is 0 on every variable that holds the set id). A Modify that replaced a Media releases the old one after OnAfterModifyEvent. A DeleteAll() or DeleteAll(true) of AL code on a Record variable with delete event subscribers, or (DeleteAll(true)) a table extension's OnAfterDelete, releases after its last row as `delete-all-media-set-first-row` says, for a table with one Media field, one MediaSet field, or one of each. Not covered, as before: a RecordRef DeleteAll, a DeleteAll over a FlowField filter, and any DeleteAll `delete-all-media-set-first-row` leaves out release at each row's delete; a Delete of a row whose set another row holds at the delete stays refused.",
    tests: "No Microsoft test. An outside report (al-runner issue 12828) has Media.HasValue true in OnAfterDeleteEvent on BC.",
    probe: "Corpus PR 3100 (open), tests/al-language/record/crud/MediaDuringDeleteTests.al.",
    awaiting: Awaiting {
        issues: &[12828],
        cases: &[r#"corpus-pr3100:"LT MDD Tests""#],
        since: "2027-01-01",
    },
}

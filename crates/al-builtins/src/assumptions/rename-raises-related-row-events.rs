RenameRaisesRelatedRowEvents => {
    id: "rename-raises-related-row-events",
    assumed: "When a `Rename` rewrites a row that relates to the renamed one, BC raises an event of the related table for that row, after its write and before the renamed table's `OnAfterRenameEvent`: `OnAfterModifyEvent` when the relation field is no key field, with `xRec` holding the new value, `OnAfterRenameEvent` when the key changes, with `xRec` holding the old one. `RunTrigger` is false, `Rec.CurrentCompany()` is the row's company, `CompanyName()` the session's, and the related table's own `OnModify` and `OnRename` do not run. al-runner raises the event row by row, field by field of the related tables in object order. A pass is marked with this entry only when the related table has a subscriber of the before event of the same write (`OnBeforeModifyEvent` outside the key, `OnBeforeRenameEvent` in it): whether BC raises it is not measured, and al-runner does not raise it. A related table with no such subscriber runs unmarked: its after-event subscribers now run and their passes are clean, though no pinned case says so. Before this entry al-runner raised no event for a related row. Not measured either, marked or not: an error in an after-event subscriber (al-runner rolls the Rename back as for any error); a subscriber that writes a related row (al-runner reads each row again before it rewrites it and leaves one that no longer holds the old value); which other related rows are already rewritten when a subscriber runs.",
    tests: "No Microsoft test. al-runner issue 12231.",
    probe: "Corpus PR 2687 (open), codeunit \"WB7 Rename Cascade Tests\": Triggers_ChangeCompany, Triggers_RecordRefOpen and Triggers_OwnCompany, measured on a local BC on 28 series, minor 5, and on 29.0.",
    awaiting: Awaiting {
        issues: &[12231],
        cases: &[r#"corpus-pr2687:"WB7 Rename Cascade Tests""#],
        since: "2026-12-27",
    },
}

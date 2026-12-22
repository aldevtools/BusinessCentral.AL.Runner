XRecRecOneView => {
    id: "xrec-rec-one-view",
    assumed: "Rec and its xRec have one view (al-vm `records/xrec_view_to_rec.rs`): SetRange, SetFilter, FilterGroup, SetCurrentKey, Ascending, Mark, MarkedOnly and Reset through one of the two show on the other, in both directions, when the two had the same view before the call. The pairs: the Rec and xRec of a table's OnInsert, OnModify, OnDelete, OnRename and field OnValidate, of the triggers a table extension adds to them, of the subscribers of the table events that pass an xRec, of a page's triggers, and of a procedure of the table or of a table extension called on a record variable. The record is not temporary and no RecordRef method started the operation. Rename: after the store step Rec and xRec have the view the caller had before the Rename, so what OnBeforeRenameEvent, OnBeforeRename and OnRename did to the view is gone in OnAfterRename, in OnAfterRenameEvent and at the caller. The assumption is recorded when the view that was copied is read, not when it is copied.",
    tests: "No Microsoft test. al-runner issue 11122 and review round 2 of al-runner PR 11105.",
    probe: "Corpus PR PENDING (aldevtools/BusinessCentral.AL.Language.Tests, open), measured on a local BC of the 28 series, minor 5, 360 cells: in every dump xRec and Rec have the same filters in groups 0 and 2, filter group, key, direction and MarkedOnly. Not measured, main's answer: a temporary record, an operation started through a RecordRef, a whole assignment to Rec in a trigger, a page's OnDeleteRecord, DeleteAll and ModifyAll.",
    awaiting: Awaiting {
        issues: &[11122],
        cases: &[],
        since: "2026-12-22",
    },
}

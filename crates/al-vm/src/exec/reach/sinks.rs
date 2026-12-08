//! What a builtin call site does with its operands, for the reach marks (`reach.rs` `Reach::step`): whether they decide
//! a raise or which rows are written (a sink: the test is flagged at the instruction), whether an argument is only
//! read, and whether the call reads the last error.

use crate::exec::BuiltinSite;
use al_builtins::builtin_id::BuiltinId;

/// Whether builtin `id` reads the last error (`GetLastErrorText`, `GetLastErrorCode`, `GetLastErrorCallStack`,
/// `GetLastErrorObject`).
pub(super) fn reads_last_error(id: BuiltinId) -> bool {
    id.method().starts_with("GetLastError")
}

/// A statement-form builtin call that raises when it fails (its result unused): its operands decide whether it raises.
pub(super) fn raises_unless_used(site: &BuiltinSite) -> bool {
    !site.ret_used
        && matches!(
            site.id.method(),
            "Get"
                | "GetBySystemId"
                | "Find"
                | "FindFirst"
                | "FindLast"
                | "FindSet"
                | "Insert"
                | "Modify"
                | "Delete"
                | "Rename"
                | "Evaluate"
                | "Run"
                | "SelectToken"
                | "ReadFrom"
        )
}

/// A write whose operands pick the rows it writes and which does not raise when it writes none: `ModifyAll` under its
/// filter, `Modify` and `Insert` with a used result under their key. The rows it leaves alone carry no mark, so the
/// operands flag the test here, as at a jump (review round 1 of PR 10360, M1; neighbor rows G3 and E1 to E5 of
/// `tests/neighbors/c3-step3-reach-redesign-r1`).
pub(super) fn picks_rows_to_write(site: &BuiltinSite) -> bool {
    use al_builtins::builtin_id::ids;
    match site.id {
        ids::RECORD_MODIFYALL_1 => true,
        ids::RECORD_MODIFY_1
        | ids::RECORDREF_MODIFY_1
        | ids::RECORD_INSERT_1
        | ids::RECORD_INSERT_2
        | ids::RECORD_INSERT_3
        | ids::RECORDREF_INSERT_1
        | ids::RECORDREF_INSERT_2
        | ids::RECORDREF_INSERT_3 => site.ret_used,
        _ => false,
    }
}

/// A record field store through a builtin: `Record.Validate` with its value, `FieldRef.Validate` and `FieldRef.Value` with
/// theirs. The value and the field's type and length decide whether it raises, as for the `Op::Convert` lowering puts
/// before a direct field store.
pub(super) fn stores_into_field(site: &BuiltinSite) -> bool {
    use al_builtins::builtin_id::ids;
    match site.id {
        ids::RECORD_VALIDATE_1 => site.args.len() == 2,
        ids::FIELDREF_VALIDATE_1 | ids::FIELDREF_VALUE_1 => site.args.len() == 1,
        _ => false,
    }
}

/// A record or array argument the builtin takes but only reads: the runtime writes only the target, never this source.
/// The source of `TransferFields` (`recmeta.rs` `Session::transfer_fields` borrows only the receiver mutably; the source
/// keeps its Blob, streams/BlobValueCopyShapes.al:252-275 E4b), of `CopyFilters` (`views.rs` `copy_filters` clones the
/// source's filters into the receiver) and of `CopyArray` (al-builtins `stream.rs` `copy_array` borrows only the target
/// mutably), of a record's `Copy` (`recmeta.rs` `record_copy` reads a clone of the source's state) and the record of
/// `RecordRef.GetTable` (`refs.rs`: the RecordRef takes a copy, the record is left alone,
/// recordref-fieldref/recordref/TestRecordRefGetSetTableContracts.al:30-60). A source that is also the target
/// (`CopyArray(A, A, ..)`) takes the marks as the target.
pub(super) fn reads_only(id: Option<BuiltinId>, k: usize) -> bool {
    use al_builtins::builtin_id::ids;
    let Some(id) = id else { return false };
    matches!(
        (id, k),
        (
            ids::RECORD_TRANSFERFIELDS_1
                | ids::RECORD_TRANSFERFIELDS_2
                | ids::RECORD_COPYFILTERS_1
                | ids::RECORD_COPY_1
                | ids::RECORDREF_GETTABLE_1,
            0
        ) | (ids::SYSTEM_COPYARRAY_1, 1)
    )
}

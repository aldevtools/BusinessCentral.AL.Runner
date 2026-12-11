//! Where the row a record variable holds came from (`RecordState::row_source`, [`RowSource`]): the fact of the hand-on of
//! assumption `by-value-validate-hand-on` that names the read or write which left the row (corpus PR 2060,
//! record/filters/ByValueHandOnView.al, open: `A_Validate_HopRead_*` :4394-5168 over FindLast, Find('+'), Find('>'),
//! Find('<'), Find('-'), FindFirst then Next, FindLast then Next, SetRecFilter with and without a read and CalcFields, on a
//! stored and a temporary Rec, with and without a group-0 filter; the cells of :1630-3868 over a failed find and Init,
//! FindFirst, Get, Insert, Modify, Copy, `:=`, FindSet loops, SetFilter, Reset, Clear, TestField and Validate). Set after
//! every record method AL code calls, on a Record or a RecordRef, by [`after_method`] (from `insert_buffer.rs`
//! `record_op_of_al`), by the whole-record writers (`nested_validate.rs` `replace_record_fields`, the assignment in
//! `interp.rs`) and carried by `Record.Copy` (`recmeta.rs`); read by `by_value_view/hand_on.rs` `validate_rec_measured`. The
//! methods the platform runs on a record (a page's loads of its rows) are not counted: the page's own route is read through
//! the page (`PageState::opened_by_a_stored_hand_on_cell_route`).
#![deny(clippy::wildcard_enum_match_arm)]

use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RowSource, Value};

/// Whether `r` is a read that found a row: a Boolean true (Get, Find, FindFirst, FindLast, FindSet, GetBySystemId) or a Next
/// that moved.
fn found(r: &Result<Value, Signal>) -> bool {
    matches!(r, Ok(Value::Boolean(true))) || matches!(r, Ok(Value::Integer(n)) if *n != 0)
}

/// The source of the row after `method` called with `args` found a row, `prev` the source before. A read the cells have
/// loads every field of its row, so the row is the read's whatever came before: Get, FindFirst, FindLast, FindSet (with no
/// argument or the ForUpdate flag, `A_Validate_Proc_HelperCodeunit_FindSetForUpdateLoop` :2762) and Find with one of the four
/// directions of `A_Validate_HopRead_*` ('+', '-', '>', '<'). A Next with no count moves from the row it left, so it keeps
/// `prev`. Every other read (the other Find directions, GetBySystemId, a Next with a count) is no cell's.
// Called for the seven reads of [`after_method`] only: GetBySystemId is the one read left for the last arm.
#[allow(clippy::wildcard_enum_match_arm)]
fn found_read(method: RecordOp, args: &[Value], prev: RowSource) -> RowSource {
    let direction = matches!(args, [Value::Text(w)] if matches!(w.as_str(), "+" | "-" | ">" | "<"));
    match method {
        RecordOp::Get | RecordOp::FindFirst | RecordOp::FindLast => RowSource::Measured,
        RecordOp::FindSet if args.len() <= 1 => RowSource::Measured,
        RecordOp::Find if direction => RowSource::Measured,
        RecordOp::Next if args.is_empty() => prev,
        _ => RowSource::Unmeasured,
    }
}

/// What record method `method` called with `args` that returned `r` does to the source of the row `s` holds. A read that finds
/// no row, and every method that leaves the row alone, leave the source alone. A `Clear` gives the variable a new one's.
/// A method that writes or moves the row in a way no cell does before the hand-on (Rename, Delete, TransferFields, ...) leaves
/// [`RowSource::Unmeasured`]. The match names every method: one added later fails to compile until it is classified.
pub(crate) fn after_method(s: &mut RecordState, method: RecordOp, args: &[Value], r: &Result<Value, Signal>) {
    let prev = s.row_source;
    s.row_source = match method {
        RecordOp::Clear => RowSource::Measured,
        RecordOp::Get
        | RecordOp::FindFirst
        | RecordOp::FindLast
        | RecordOp::FindSet
        | RecordOp::Find
        | RecordOp::Next
        | RecordOp::GetBySystemId => {
            if found(r) {
                found_read(method, args, prev)
            } else {
                prev
            }
        }
        RecordOp::CalcSums
        | RecordOp::Delete
        | RecordOp::DeleteAll
        | RecordOp::ModifyAll
        | RecordOp::Rename
        | RecordOp::SetPosition
        | RecordOp::TransferFields
        | RecordOp::Truncate => RowSource::Unmeasured,
        RecordOp::AddLink
        | RecordOp::AddLoadFields
        | RecordOp::AreFieldsLoaded
        | RecordOp::Ascending
        | RecordOp::CalcFields
        | RecordOp::ChangeCompany
        | RecordOp::ClearMarks
        | RecordOp::Consistent
        | RecordOp::Copy
        | RecordOp::CopyFilter
        | RecordOp::CopyFilters
        | RecordOp::CopyLinks
        | RecordOp::Count
        | RecordOp::CountApprox
        | RecordOp::CurrentCompany
        | RecordOp::CurrentKey
        | RecordOp::DeleteLink
        | RecordOp::DeleteLinks
        | RecordOp::FieldActive
        | RecordOp::FieldCaption
        | RecordOp::FieldError
        | RecordOp::FieldName
        | RecordOp::FieldNo
        | RecordOp::FilterGroup
        | RecordOp::GetAscending
        | RecordOp::GetFilter
        | RecordOp::GetFilters
        | RecordOp::GetPosition
        | RecordOp::GetRangeMax
        | RecordOp::GetRangeMin
        | RecordOp::GetView
        | RecordOp::HasFilter
        | RecordOp::HasLinks
        | RecordOp::Init
        | RecordOp::Insert
        | RecordOp::IsDirty
        | RecordOp::IsEmpty
        | RecordOp::IsTemporary
        | RecordOp::LoadFields
        | RecordOp::LockTable
        | RecordOp::Mark
        | RecordOp::MarkedOnly
        | RecordOp::Modify
        | RecordOp::ReadConsistency
        | RecordOp::ReadIsolation
        | RecordOp::ReadPermission
        | RecordOp::RecordId
        | RecordOp::RecordLevelLocking
        | RecordOp::Relation
        | RecordOp::Reset
        | RecordOp::SecurityFiltering
        | RecordOp::SetAscending
        | RecordOp::SetAutoCalcFields
        | RecordOp::SetBaseLoadFields
        | RecordOp::SetCurrentKey
        | RecordOp::SetFilter
        | RecordOp::SetLoadFields
        | RecordOp::SetRange
        | RecordOp::SetRecFilter
        | RecordOp::SetView
        | RecordOp::TableCaption
        | RecordOp::TableName
        | RecordOp::TestField
        | RecordOp::Validate
        | RecordOp::WritePermission => prev,
    };
}

/// A whole record written into the variable's state `s` by a writer that is no record method
/// (`Session::replace_record_fields`): an assignment keeps the source for the caller to put in (from the source record's
/// state), every other writer (`TransferFields`, `RecordRef.SetTable`, `Page.GetRecord`, `Page.SetSelectionFilter`) leaves
/// [`RowSource::Unmeasured`]: no cell has one before the hand-on.
pub(crate) fn after_whole_write(s: &mut RecordState, assignment: bool) {
    if !assignment {
        s.row_source = RowSource::Unmeasured;
    }
}

//! The source of the row a record variable holds (`RecordState::row_source`, [`RowSource`]) for the hand-on of assumption
//! `by-value-validate-hand-on` (corpus PR 2060 at c8127ce14: `A_Validate_TabRead_*` :923-1697, `A_Validate_HopRead_*`
//! :4394-5168 and the cells :1630-3868). [`after_method`] sets it after every record method AL code calls (from
//! `insert_buffer.rs` `record_op_of_al`; the platform's own loads of a page's rows are not counted), the whole-record writers
//! set it (`nested_validate.rs` `replace_record_fields`, the assignment in `interp.rs`) and `Record.Copy` carries it
//! (`recmeta.rs`); `by_value_view/hand_on.rs` `validate_rec_measured` reads it.
#![deny(clippy::wildcard_enum_match_arm)]

use crate::Session;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RowSource, Value};

/// Whether `r` is a read that found a row: a Boolean true (Get, Find, FindFirst, FindLast, FindSet, GetBySystemId) or a Next
/// that moved.
fn found(r: &Result<Value, Signal>) -> bool {
    matches!(r, Ok(Value::Boolean(true))) || matches!(r, Ok(Value::Integer(n)) if *n != 0)
}

/// The source of the row after `method` called with `args` found a row, `prev` the source before. A read the cells have
/// loads every field of its row, so the row is the read's whatever came before: Get, FindLast, Find with one of the four
/// directions of `A_Validate_HopRead_*` ('+', '-', '>', '<') are [`RowSource::Measured`]; FindFirst and FindSet (no argument
/// or the ForUpdate flag, `A_Validate_Proc_HelperCodeunit_FindSetForUpdateLoop` :2780) are [`RowSource::Forward`], the reads
/// the cells move with Next (`_FindFirstThenNext`, the FindSet loops). A Next with no count keeps `Forward`. A counted
/// Integer Next that moved after a forward read has evidence for the validation pair only, also on later moves (corpus PRs 3027 and 3078). After any other
/// read no cell has a Next that moves (a Get or Find('<') then Next), so it is `Unmeasured`.
// Called for the seven reads of [`after_method`] only: GetBySystemId is the one read left for the last arm.
#[allow(clippy::wildcard_enum_match_arm)]
fn found_read(method: RecordOp, args: &[Value], prev: RowSource, pair_view: bool) -> RowSource {
    let forward = if pair_view {
        RowSource::Forward
    } else {
        RowSource::ForwardOutsidePair
    };
    let direction = matches!(args, [Value::Text(w)] if matches!(w.as_str(), "+" | "-" | ">" | "<"));
    match method {
        RecordOp::Get | RecordOp::FindLast => RowSource::Measured,
        RecordOp::FindFirst => forward,
        RecordOp::FindSet if args.len() <= 1 => forward,
        RecordOp::Find if matches!(args, [Value::Text(w)] if w.as_str() == "=") => RowSource::ValidationPair,
        RecordOp::Find if direction => RowSource::Measured,
        RecordOp::Next
            if pair_view
                && matches!(prev, RowSource::Forward | RowSource::ForwardValidationPair)
                && matches!(args, [Value::Integer(_)]) =>
        {
            RowSource::ForwardValidationPair
        }
        RecordOp::Next if pair_view && prev == RowSource::ForwardValidationPair && args.is_empty() => prev,
        RecordOp::Next if args.is_empty() && prev == RowSource::Forward => forward,
        RecordOp::Next
            if args.is_empty() && matches!(prev, RowSource::ForwardOutsidePair | RowSource::PageXRecForward) =>
        {
            prev
        }
        _ => RowSource::Unmeasured,
    }
}

/// What record method `method` called with `args` that returned `r` does to the source of the row `s` holds. A read that finds
/// no row, and every method that leaves the row alone, leave the source alone. A `Clear` gives the variable a new one's.
/// A successful Rename of a measured row or a same-table TransferFields from a measured permanent source gives
/// [`RowSource::ValidationPair`]. Neither page Rec nor page xRec qualifies. Other unprobed writes leave [`RowSource::Unmeasured`].
/// The match names every method: one added later fails to compile until it is classified.
pub(crate) fn after_method(
    session: &Session,
    s: &mut RecordState,
    method: RecordOp,
    args: &[Value],
    r: &Result<Value, Signal>,
) {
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
                // PR 3078 uses the unfiltered primary ascending view at the initial
                // read and at every move. A later SetRange before Validate cannot
                // recover that evidence. Ordinary plain Next still works as on main.
                let pair_view =
                    s.filters.is_empty() && !s.marked_only && s.key == 0 && s.ascending && s.field_descending == 0;
                found_read(method, args, prev, pair_view)
            } else {
                prev
            }
        }
        // Corpus PR 3027, P92SetTable.al. These rows have evidence only for
        // the pair passed from OnValidate. They remain unmeasured for ordinary hand-ons.
        RecordOp::Rename if prev.can_supply_pair() && found(r) => RowSource::ValidationPair,
        RecordOp::TransferFields if r.is_ok() && session.measured_transfer_source(s, args) => RowSource::ValidationPair,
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

impl Session {
    fn measured_transfer_source(&self, dest: &RecordState, args: &[Value]) -> bool {
        let [Value::Record(src)] = args else { return false };
        // The destination is already borrowed, so a transfer from itself cannot qualify.
        let Ok(source) = src.try_borrow() else { return false };
        source.table == dest.table
            && !source.temporary
            && source.row_source.can_supply_pair()
            && self.every_page_holding_image(src, true, |_| false)
    }

    /// Keep main's source for the general hand-on. Page Rec copies are unmeasured.
    /// A copy of page xRec loses only the evidence for the paired validation path.
    pub(crate) fn row_source_carried(&self, src: &Rec) -> RowSource {
        if !self.every_page_holding_rec(src, |_| false) {
            return RowSource::Unmeasured;
        }
        let source = src.borrow().row_source;
        if self.every_page_holding_image(src, true, |_| false) {
            return source;
        }
        match source {
            RowSource::Measured | RowSource::PageXRec => RowSource::PageXRec,
            RowSource::Forward | RowSource::ForwardOutsidePair | RowSource::PageXRecForward => {
                RowSource::PageXRecForward
            }
            RowSource::ValidationPair | RowSource::ForwardValidationPair | RowSource::Unmeasured => {
                RowSource::Unmeasured
            }
        }
    }
}

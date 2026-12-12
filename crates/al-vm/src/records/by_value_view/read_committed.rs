//! The caller's ReadIsolation = ReadCommitted of a by-value copy (assumption `by-value-read-committed-view`, al-runner issues
//! 10125 and 8814): the copy has the default view, as without the level, and what `ReadIsolation()` reads on it is not
//! measured. Entry: [`read_committed_view`], asked by `Session::by_value_view` after the arm of [`measured_view`]; the copy's
//! `RecordState::read_isolation_unpinned` makes its ReadIsolation getter refuse (`recmeta.rs`).
//!
//! The probe is the four `JobShape_*` tests of corpus PR 2154 (open, at 6ca747f0), record/filters/ByValueRecordViewOwnTrigger.al
//! (`BVN Job Shape Tests`): a record with `ReadIsolation(IsolationLevel::ReadCommitted)`, a declared key or SystemRowVersion
//! as the key and one filter in group 0, handed to `Codeunit.Run(Row)` or to a procedure with a `var` record, which walks it
//! with `FindSet` / `Next` and hands each row by value to a procedure of its own codeunit; `Entry(Row)` reads the copy's view
//! (`f={} n=4 key=Id asc=Yes grp=0`, the view of a fresh record) and hands it by value to a second procedure
//! (`Dup.Copy(Row)` copies no filter, the key is Id). Another level than ReadCommitted, and every other caller, callee
//! or view state, keep main's answer.

use super::*;
use crate::recmeta::ISOLATION_READ_COMMITTED;

/// Whether the by-value copy of `s` gets the default view under `by-value-read-committed-view`: the callee is a codeunit's
/// procedure called by name from a codeunit's code (`measured == Pinned` of [`Session::measured_callee`]), and `s` holds
/// ReadCommitted, every filter in filter group 0 with the caller in group 0, ascending, no field sorted descending, no marks,
/// MarkedOnly off, no SetAutoCalcFields, no SetLoadFields, and no mark of an earlier copy. The key is a declared key
/// (`JobShape_DeclaredKey_ReadIsolation_Run`) or the ad hoc key SystemRowVersion (`JobShape_RowVersionKey_*`); the copy's key is
/// the primary key either way. Each fact by equality.
pub(super) fn read_committed_view(
    s: &RecordState,
    measured: Option<Evidence>,
    callee_kind: ObjKind,
    from_codeunit: bool,
) -> bool {
    measured == Some(Evidence::Pinned)
        && callee_kind == ObjKind::Codeunit
        && from_codeunit
        && s.read_isolation == ISOLATION_READ_COMMITTED
        && s.unpinned_buffer.is_none()
        && s.auto_calc.is_empty()
        && s.load.list.request().is_none()
        && s.filters.iter().all(|f| f.group == 0)
        && s.filter_group == 0
        && s.ascending
        && s.field_descending == 0
        && s.marks.is_empty()
        && !s.marked_only
}

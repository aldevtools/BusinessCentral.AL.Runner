//! The state of the record at a `FieldRef.Value` write into a Date field of the primary key, as the cells of corpus PRs 2220 (at
//! c697211c), 2259 (at 902c51a2), 2273 (open, at 46a8f720) and 2276 (open, at 71073498) have it.

use al_builtins::filter::FilterExpr;
use al_builtins::record_op::RecordOp;
use al_builtins::ref_steps::{RefReads, RefWrites};
use al_builtins::value::RecordState;

/// How a cell built its record. The calls are those of FvcIntegerIntoPrimaryKeyDateRoutes.al:1000-2749 (corpus PR
/// 2259), FvcIntegerIntoPkDateStoredRows.al:257-7762 (corpus PR 2273) and FvcIntegerIntoPkDateKeyRouteWrites.al:261-6309 (corpus PR
/// 2276).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Built {
    /// `RR.Open(...)` and nothing else: every field blank.
    Opened,
    /// `RR.Field(n).SetRange(2); RR.FindFirst();`, the filter on the Id field of the cell.
    FindFirst,
    /// `Row.Get(...); RR.GetTable(Row);`, with `Row.SetCurrentKey(...)` before it for a secondary key.
    Get,
    /// `RR.FindSet(); RR.Next();`, the `Next` on another row.
    FindSetNext,
    /// `RR.Init(); RR.Field(n).Value := 9;`, n the Id field of the cell: every other field blank, in a table where no
    /// field has an `InitValue`.
    NewRecord,
}

impl Built {
    /// How `r` was built, by its exact method trail, the steps through its RecordRef (`RefSteps`), its filters and what it last
    /// read (`RecordState::dirty_base`). `None` for any other record. `date`: the position of the Date field, not blank on a
    /// stored row. `id`: whether a position can be the Id field of the cell. `init_value`: whether a field of the table has one.
    pub(super) fn of(r: &RecordState, date: usize, id: impl Fn(usize) -> bool, init_value: bool) -> Option<Built> {
        let view = crate::records::declared_view_but_key(r)
            && (r.temporary, r.change_company_called, r.fields_from_other) == (false, false, false);
        let steps = r.methods.refs;
        // Only the new record of the cells has a write before the one measured: that of its Id.
        let new_record = match steps.writes {
            RefWrites::None => None,
            RefWrites::One(i) if id(i) && !init_value => Some(i),
            _ => return None,
        };
        if !view {
            return None;
        }
        let blank = |v| matches!(crate::recmeta::is_blank(v), Ok(true));
        let unwritten = r.dirty_base.as_ref().is_some_and(|base| {
            base.len() == r.fields.len() && base.iter().zip(r.fields.iter()).all(|(a, b)| a.identical(b))
        });
        let read = r.position.is_some() && (r.touched, r.assigned) == (false, false) && !blank(&r.fields[date]);
        let ran = |ops: &[RecordOp]| r.methods.others_are(ops);
        let get: &[RecordOp] = match r.key {
            0 => &[RecordOp::Get],
            _ => &[RecordOp::SetCurrentKey, RecordOp::Get],
        };
        let built = match r.filters.as_slice() {
            [f] => {
                let one_value = matches!(&f.expr, FilterExpr::Range(Some(a), Some(b)) if a.identical(b));
                let filter = (id(f.field), f.group, one_value) == (true, 0, true);
                (filter && read && unwritten && ran(&[RecordOp::SetRange, RecordOp::FindFirst]))
                    .then_some(Built::FindFirst)
            }
            [] if crate::records::ran_nothing(r) => {
                (r.key == 0 && unwritten && r.fields.iter().all(blank)).then_some(Built::Opened)
            }
            [] if ran(&[RecordOp::FindSet, RecordOp::Next]) => {
                (read && unwritten && steps.reads == RefReads::FindSetNext).then_some(Built::FindSetNext)
            }
            // The ref itself read nothing.
            [] if ran(get) => (read && r.dirty_base.is_none()).then_some(Built::Get),
            [] if ran(&[RecordOp::Init]) => {
                let written: Vec<usize> = (0..r.fields.len()).filter(|&i| !blank(&r.fields[i])).collect();
                (r.position.is_none() && written.as_slice() == new_record.as_slice()).then_some(Built::NewRecord)
            }
            _ => None,
        };
        built.filter(|b| new_record.is_some() == (*b == Built::NewRecord))
    }
}

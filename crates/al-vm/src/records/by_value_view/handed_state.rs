//! The view states of a caller's record that the cells hand by value from a report or a codeunit to its own procedure,
//! and that the older rules of `by_value_view` do not name (`Session::handed_state_fresh`, al-runner issue 12371). Each
//! cell's parameter got the view of a fresh record, the same as in every other by-value cell. Assumption
//! `by-value-report-procedure`.

use super::{ByValueCall, Dispatch, Rec, declared_view, fetched_row, load_after_read};
use crate::Session;
use crate::reports::ITEM_VIEW_GROUP;
use al_builtins::value::RecordState;
use al_ir::ObjKind;

impl Session {
    /// Whether the copy of `s` (the state of `source`), handed by `call` to a callee `measured_callee` names, gets the view
    /// of `fresh_copy`: a call by name to a procedure of the calling object itself, with a state that a cell of
    /// record/filters/ByValueRefSetTable.al (corpus PR 3021, open) hands. From a report: the data item's `where()` handed
    /// from a procedure below its `OnAfterGetRecord`, a field sorted descending by SetAscending, a filter in filter group 3,
    /// SetAutoCalcFields (`measured_auto_calc`; the copy keeps the value) or a SetLoadFields and a fetched row in the plain
    /// view `declared_view` names (the copy keeps the loaded fields). From a codeunit: the field sorted descending only
    /// (`CodeunitProcedure_SetAscending`). Filters in group 1 are every record's of the table and stay refused.
    pub(super) fn handed_state_fresh(&self, source: &Rec, s: &RecordState, call: &ByValueCall) -> bool {
        let item_view = s.filters.iter().any(|f| f.group == ITEM_VIEW_GROUP) && self.item_view_handed_below(source);
        let cell_of_caller = match self.engine.program.objects[call.callee].kind {
            ObjKind::Report => true,
            ObjKind::Codeunit => {
                s.field_descending != 0
                    && !load_after_read(s)
                    && s.auto_calc.is_empty()
                    && s.filters.iter().all(|f| f.group != 3)
            }
            _ => false,
        };
        call.dispatch == Dispatch::Direct
            && self.frames.last() == Some(&call.callee)
            && cell_of_caller
            && s.filters
                .iter()
                .all(|f| matches!(f.group, -1 | 0 | 2 | 3 | 4) || (item_view && f.group == ITEM_VIEW_GROUP))
            && matches!(s.filter_group, 0 | 2)
            && (!load_after_read(s) || (fetched_row(s) && declared_view(s, item_view)))
            && (s.auto_calc.is_empty() || self.measured_auto_calc(s))
            && (s.read_isolation.assigned() == 0 || !s.filters.is_empty())
    }
}

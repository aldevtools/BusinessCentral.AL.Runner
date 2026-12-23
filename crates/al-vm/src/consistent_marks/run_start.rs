//! A guarded `Codeunit.Run(Id[, Rec])` that starts while the caller holds a Consistent(false) mark: BC raises the
//! inconsistency error naming the marked table before OnRun runs (the log of OnRun stays empty), whether OnRun would
//! fail, end, or mark a table itself (errors/ConsistentGuardedRunRecArg.al, codeunit 99574 "GRA Tests": NoRec_CallerMarks_Ends
//! :3378, NoRec_CallerMarks_Fails :3393, NoRec_CallerMarksReleasedByB_Ends :3423, NoRec_CallerMarksReleasedByB_Fails :3438,
//! NoRec_CallerMarksTemp_Ends :3453, RecZTwo_CallerMarks_Fails :1944, RecZTwo_CallerMarks_Ends :1959,
//! RecZ_CallerMarksReleasedByB_Fails :2052, RecZ_CallerMarksReleasedByB_Ends :2067, RecZ_CallerMarksTemp_Fails :2082,
//! RecZ_CallerMarksTemp_Ends :2097, RecZ_CallerMarksReleasedByB_StartX_Ends :3513, RecZ_CallerMarksTemp_StartX_Fails :3528).
//! Every other start keeps main's answer: the end check of `guarded_run_end_marks`.
//!
//! Entry point: `Session::raise_caller_mark_at_run_start` (by `codeunit_run`).

use super::page_args::ArgFields;
use super::{ConsistentMark, MarkState};
use crate::Session;
use al_builtins::builtin_id::ids;
use al_builtins::filter::FieldFilter;
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, Value};
use al_ir::BuiltinId;

/// The one caller mark of the measured starts: set by a database variable (`CallerX.Consistent(false)`, mode `mark`) or a
/// temporary one (`TempCallerX.Consistent(false)`, mode `tmpmark`) and held, or set by a database variable and released by
/// another database variable (`CallerXB.Consistent(true)`, mode `markrelb`; :988-1015).
fn measured_caller_mark(m: &ConsistentMark) -> bool {
    match m.state {
        MarkState::Marked => true,
        MarkState::ReleasedByAnother => m.by_database,
        MarkState::MarkedAgainByAnother | MarkState::Unmeasured => false,
    }
}

/// The record argument of the measured starts (`RunRec`, :918-985): none (kind `n`, `Codeunit.Run(Codeunit::"GRA Inner N")`),
/// or a database record of a table no mark names (kind `z`, the row 'caller' of GRA Z) with no filter, no marked row and
/// filter group 0, or with the `two` filters of `PrepareZ` (:882-886): `SetRange` to one value on the one field of a one-field
/// primary key and `SetRange` to one value on a field of FieldClass Normal outside it, both in filter group 0.
fn measured_arg(r: &RecordState, marked: u32, fields: &ArgFields) -> bool {
    let unmarked = !r.marked_only && r.marks.is_empty();
    let filters = match r.filters.as_slice() {
        [] => true,
        [a, b] => {
            let one = |f: &FieldFilter| f.group == 0 && fields.one_value(f);
            one(a) && one(b) && fields.key_field(a) && fields.other_than_key(b)
        }
        _ => false,
    };
    !r.temporary && r.table != marked && r.filter_group == 0 && unmarked && filters
}

impl Session {
    /// Raises the inconsistency error of a guarded `Codeunit.Run(Id[, Rec])` as it starts, before OnRun runs, when the start is
    /// one of the measured ones (see the module header); else the run goes on. `record_arg` is the value the caller passes.
    pub(crate) fn raise_caller_mark_at_run_start(
        &mut self,
        id: BuiltinId,
        guarded: bool,
        record_arg: Option<&Value>,
    ) -> Result<(), Signal> {
        // Every measured run is by id, not in a page background worker.
        if !(guarded && id == ids::CODEUNIT_RUN_3 && self.pages.bg_worker.is_none()) {
            return Ok(());
        }
        let Some(error) = self.caller_mark_error_at_run_start(record_arg) else {
            return Ok(());
        };
        self.note_sequence_tx_run(false, true);
        Err(error)
    }

    fn caller_mark_error_at_run_start(&self, record_arg: Option<&Value>) -> Option<Signal> {
        // Every measured run is top level: nested runs are not measured (:86).
        let top_level = self.tx.guarded_runs.is_empty();
        let [mark] = self.tx.open.inconsistent.as_slice() else {
            return None;
        };
        let arg = match record_arg {
            None => true,
            Some(Value::Record(r)) => {
                let r = r.borrow();
                let fields = ArgFields::of(r.table, &self.engine.field_facts, &self.engine.tables);
                measured_arg(&r, mark.table, &fields)
            }
            Some(_) => false,
        };
        if !(top_level && measured_caller_mark(mark) && arg) {
            return None;
        }
        Some(self.inconsistent_error(mark.table as usize))
    }
}

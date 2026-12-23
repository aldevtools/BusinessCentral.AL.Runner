//! A guarded `Codeunit.Run` that starts while a Consistent(false) mark is held raises DB:TableInConsistent before OnRun,
//! naming the table marked first; no mark is left (errors/ConsistentGuardedRunRecArg.al, codeunit 99574 "GRA Tests":
//! NoRec_CallerMarks_Ends :3378, RecZTwo_CallerMarks_Fails :1944; assumption `guarded-run-consistent-start` for the shapes
//! only corpus PR 2622 measures: any start form, inner codeunit, argument, nesting and mark history).
//! Keeps main's answer (the end check of `guarded_run_end_marks`): a page background worker, install and upgrade code, and a
//! mark `Session::held_mark` does not give. An uncommitted write with a mark is refused before this check.
//!
//! Entry point: `Session::raise_held_mark_at_run_start` (by `codeunit_run`).

use super::{ConsistentMark, MarkState};
use crate::Session;
use al_builtins::assumptions::{assume, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;

/// The starts the merged corpus pins, which pass clean: a test's own run of a codeunit with OnRun, one caller mark, and no
/// record argument or a database record of another table ("GRA Tests" above).
fn pinned(mark: &ConsistentMark, record_arg: Option<&Value>) -> bool {
    let arg = match record_arg {
        None => true,
        Some(Value::Record(r)) => {
            let r = r.borrow();
            !r.temporary && r.table != mark.table
        }
        Some(_) => false,
    };
    matches!(mark.state, MarkState::Marked | MarkState::ReleasedByAnother) && arg
}

impl Session {
    /// The mark marked first that is held for certain: only Consistent(true) by the variable that set a mark lifts it
    /// (`lift_mark`). `None` without a mark, or when a variable that marked it released it and no probe measured what stays.
    pub(crate) fn held_mark(&self) -> Option<&ConsistentMark> {
        self.tx.open.inconsistent.first().filter(|m| !m.marker_released)
    }

    pub(crate) fn raise_held_mark_at_run_start(
        &mut self,
        guarded: bool,
        has_on_run: bool,
        record_arg: Option<&Value>,
    ) -> Result<(), Signal> {
        if !guarded || self.pages.bg_worker.is_some() || self.in_install_scope() {
            return Ok(());
        }
        let Some(mark) = self.held_mark() else {
            return Ok(());
        };
        let alone = self.tx.open.inconsistent.len() == 1 && self.tx.guarded_runs.is_empty();
        if !(has_on_run && alone && pinned(mark, record_arg)) {
            assume(Assumption::GuardedRunConsistentStart);
        }
        let error = self.inconsistent_error(mark.table as usize);
        self.tx.open.inconsistent.clear();
        // The run begins and ends here.
        self.note_sequence_tx_run(true, true);
        Err(error)
    }
}

//! What a Consistent(false) mark that is still held does to a guarded `Codeunit.Run` as it starts, and to a Commit.
//!
//! A guarded run raises DB:TableInConsistent before OnRun, naming the table marked first; no mark is left, except
//! while a TryFunction whose result is used is running (not one called as a statement), on the versions `al_version::try_used_run_keeps_held_mark` gives, where it stays held
//! (errors/ConsistentGuardedRunRecArg.al, codeunit 99574 "GRA Tests": NoRec_CallerMarks_Ends :3378,
//! RecZTwo_CallerMarks_Fails :1944; assumption `guarded-run-consistent-start` for the starts only corpus PR 2622 measures).
//! Keeps main's answer (the end check of `guarded_run_end_marks`): a page background worker, install and upgrade code, and a
//! mark `Session::held_mark` does not give. An uncommitted write with a mark is refused before this check.
//!
//! Entry points: `Session::raise_held_mark_at_run_start` (by `codeunit_run`), `Session::commit_mark_error` (by
//! `commit_builtin`).

use super::page_args::ArgFields;
use super::{ConsistentMark, MarkState};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_builtins::builtin_id::ids;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, Value};
use al_ir::BuiltinId;
use std::rc::Weak;

/// The one caller mark of the pinned starts: held as set by a database or a temporary variable, or set by a database variable
/// and released by another database variable.
fn pinned_mark(m: &ConsistentMark) -> bool {
    match m.state {
        MarkState::Marked => true,
        MarkState::ReleasedByAnother => m.by_database,
        MarkState::MarkedAgainByAnother | MarkState::Unmeasured => false,
    }
}

/// Whether mark `m` is held for certain: no variable that marked it released it, or the one release is by the variable that
/// marked it again, on a mark no third variable touched (corpus PR 2622, GCMStart.Codeunit.al M_ffrelb_y).
fn held_for_certain(m: &ConsistentMark) -> bool {
    let second_marker_released = m.state == MarkState::MarkedAgainByAnother
        && m.released_by.ptr_eq(&Weak::new())
        && matches!(m.after_again.as_slice(), [(false, _)]);
    !m.marker_released || second_marker_released
}

/// The record argument of the pinned starts ("GRA Tests" `RunRec`, :921): a database record of a table no mark names, holding
/// a row it read, in the primary key's ascending order and filter group 0, with no marked row and either no filter or the
/// `two` filters of `PrepareZ` (:868): one value on the one field of a one-field primary key, then one value on a Normal field
/// outside it, both in filter group 0.
fn pinned_arg(r: &RecordState, marked: u32, fields: &ArgFields) -> bool {
    let order = r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0;
    let view = r.company.is_none() && r.filter_group == 0 && !r.marked_only && r.marks.is_empty();
    // The row it read: `position` without a filter (a `SetRange` clears it), else the buffer holding each filter's value.
    let held = |f: &FieldFilter| matches!(&f.expr, FilterExpr::Range(Some(v), _) if r.fields.get(f.field).is_some_and(|x| x.identical(v)));
    let filters = match r.filters.as_slice() {
        [] => r.position.is_some(),
        [a, b] => {
            let one = |f: &FieldFilter| f.group == 0 && fields.one_value(f) && held(f);
            one(a) && one(b) && fields.key_field(a) && fields.other_than_key(b)
        }
        _ => false,
    };
    !r.temporary && r.table != marked && order && view && filters
}

impl Session {
    /// The mark marked first, when it is held for certain (`held_for_certain`): only Consistent(true) by the variable that set
    /// a mark lifts it (`lift_mark`). `None` without a mark, or when no probe measured what stays of the first one. Only the
    /// first mark is read: a later held mark is not looked at when the first is not held for certain.
    pub(crate) fn held_mark(&self) -> Option<&ConsistentMark> {
        self.tx.open.inconsistent.first().filter(|m| held_for_certain(m))
    }

    /// Whether the merged corpus pins this start, which then passes clean ("GRA Tests"): a run by id, not inside a guarded
    /// run or a TryFunction, of a codeunit with OnRun, one caller mark, and either a codeunit without TableNo run without a
    /// record or one with TableNo run with a pinned record.
    fn pinned_start(&self, id: BuiltinId, has_on_run: bool, table_no: bool, record_arg: Option<&Value>) -> bool {
        let [mark] = self.tx.open.inconsistent.as_slice() else {
            return false;
        };
        let top_level = self.tx.guarded_runs.is_empty() && self.tx.try_depth == 0;
        if !(id == ids::CODEUNIT_RUN_3 && has_on_run && top_level && pinned_mark(mark)) {
            return false;
        }
        match record_arg {
            None => !table_no,
            Some(Value::Record(r)) => {
                let r = r.borrow();
                let fields = ArgFields::of(r.table, &self.engine.field_facts, &self.engine.tables);
                table_no && pinned_arg(&r, mark.table, &fields)
            }
            Some(_) => false,
        }
    }

    /// Raises the inconsistency error of a guarded `Codeunit.Run` as it starts, before OnRun runs, while a mark is held.
    /// Every start `pinned_start` does not give is flagged.
    pub(crate) fn raise_held_mark_at_run_start(
        &mut self,
        id: BuiltinId,
        guarded: bool,
        has_on_run: bool,
        table_no: bool,
        record_arg: Option<&Value>,
    ) -> Result<(), Signal> {
        if !guarded || self.pages.bg_worker.is_some() || self.in_install_scope() {
            return Ok(());
        }
        let Some(mark) = self.held_mark() else {
            return Ok(());
        };
        let table = mark.table as usize;
        if !self.pinned_start(id, has_on_run, table_no, record_arg) {
            assume(Assumption::GuardedRunConsistentStart);
        }
        let error = self.inconsistent_error(table);
        if !self.start_error_keeps_marks() {
            self.tx.open.inconsistent.clear();
        }
        // The run begins and ends here.
        self.note_sequence_tx_run(true, true);
        Err(error)
    }

    /// Whether the marks stay held after that error: while a TryFunction whose result is used is running, on the versions whose
    /// BC keeps them (corpus PR 2622, GCMStart.Codeunit.al T_tryused_*; assumption `guarded-run-consistent-start`, which every such start runs through).
    fn start_error_keeps_marks(&self) -> bool {
        let target = self.engine.target.as_ref();
        self.used_try_running() && inherited_in(target, al_version::try_used_run_keeps_held_mark(target))
    }

    /// The error of a Commit while a mark is set, `None` without one (corpus:"LT CU Commit Tests"/Consistent_False_ThenCommit). After
    /// `Consistent(true)` on another variable the Commit raises it too (ConsistentGuardedRunEnd.al
    /// Commit_FalseOnOneVariable_TrueOnAnother, Commit_StateStartedAndStopped), and so after every other call that leaves
    /// the mark held (corpus PR 2622, GCMStart.Codeunit.al M_*_u); a mark `held_mark` does not give is refused.
    pub(crate) fn commit_mark_error(&self) -> Option<Signal> {
        let first = self.tx.open.inconsistent.first()?;
        let Some(m) = self.held_mark() else {
            return Some(Signal::unsupported(format!(
                "Commit after another variable of table {} called Consistent on its Consistent(false) mark (not measured)",
                self.table_name(first.table)
            )));
        };
        match m.state {
            MarkState::Marked => {}
            MarkState::ReleasedByAnother => assume(Assumption::GuardedRunConsistentEnd),
            MarkState::MarkedAgainByAnother | MarkState::Unmeasured => assume(Assumption::GuardedRunConsistentStart),
        }
        Some(self.inconsistent_error(m.table as usize))
    }
}

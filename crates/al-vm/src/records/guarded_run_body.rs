//! What the body of a guarded `Codeunit.Run` did, for the stale-buffer rule after its rollback (al-runner issue 7795).
//!
//! The corpus measures a write through the caller's buffer after one failed guarded run only: a static
//! `Codeunit.Run(Id, Rec)` of a TableNo codeunit whose OnRun changes fields of Rec, calls `Rec.Modify()`, then `Commit()`,
//! then `Error('literal')` (corpus:"CRT Runner"/OnRun CRT Runner, corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenHandler,
//! corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenModify; BC 27.5, 28.5, 29.0). Each guarded run that is running holds a `GuardedBody`
//! (`TxState::guarded_bodies`) that follows these steps. A record method, a Commit, a `Codeunit.Run` or an asserterror that is
//! not the next pinned step makes the body `Other`, and the rollback of such a run is one the stale-buffer rule does not
//! know (`stale_rule.rs` refuses a write through a stale buffer after it, as before the pin).
//!
//! what the body of a running guarded `Codeunit.Run` did (al-runner issue 7795;
//! corpus:"CRT Runner"/OnRun, corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenHandler, corpus:"CRT Codeunit Run Tests"/Guarded_ModifyCommitError_ThenModify): only a static `Codeunit.Run(Id, Rec)`
//! whose run did `Rec.Modify()`, `Commit()` and `Error('literal')` is a rollback the stale rule
//! knows; any other step or form is refused after it. Entry points: `guarded_body_begin`,
//! `guarded_run_rollback` (by `codeunit_run`), `guarded_body_record_op` (after each record operation,
//! `records.rs`), `guarded_body_commit` (by `commit_transaction`).

use super::*;

/// How far the body of a guarded run got along the pinned steps.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Step {
    /// No record method, Commit or run yet.
    Start,
    /// `Rec.Modify()` wrote the row of the record passed to the run.
    Modified,
    /// `Commit()` after that Modify, and nothing since.
    Committed,
    /// Anything else.
    Other,
}

/// The body of one guarded `Codeunit.Run` that is running.
#[derive(Debug)]
pub(crate) struct GuardedBody {
    /// The record a static `Codeunit.Run(Id, Rec)` passed (its address and its table); `None` for the instance form or
    /// without a record.
    rec: Option<(usize, u32)>,
    step: Step,
    /// A guarded run nested in this one failed and dropped its Consistent(false) marks (`consistent_marks.rs`).
    pub(crate) marks_dropped_inside: bool,
    /// How the cells of corpus PR 2340 serve the drop (`consistent_marks/nested_drop.rs`).
    pub(crate) drop_cells: crate::consistent_marks::DropCells,
    /// The CommitBehavior scope in effect when this run started: a scope opened above the run is not the cell's shape.
    pub(crate) commit_behavior_at_start: crate::transactions::CommitBehavior,
    /// A guarded run started inside this one (read by `consistent_marks/page_view.rs`: a nested run's raise and an inner
    /// Commit's error end the run alike).
    pub(crate) runs_inside: bool,
    /// The Consistent(false) marks a `Consistent(true)` lifted while this run ran (`Session::set_consistent`), with who set,
    /// released and marked them again: `consistent_marks/arg_facts.rs` reads what the record argument did to them.
    pub(crate) lifted: Vec<crate::consistent_marks::ConsistentMark>,
    /// What variables that had called `Consistent` on a mark did after it while this run ran: record methods and buffer
    /// writes (`consistent_marks/set_site.rs`, `note_method_after_consistent`, `note_write_after_consistent`).
    pub(crate) marker_uses: crate::consistent_marks::MarkerUses,
    /// `Session::frames` length as this run began: the frames from there up are the run's.
    pub(crate) frames_at_start: usize,
    /// Every `Consistent` call and every noted use while this run ran was made with only frames of Microsoft's apps above
    /// its start (`consistent_marks/posting_entry.rs`, `note_use_frames`).
    pub(crate) microsoft_code_only: bool,
    /// What variables that never marked did after a mark was set in this run (`consistent_marks/other_vars.rs`).
    pub(crate) other_uses: crate::consistent_marks::OtherUses,
    /// Whether those variables did only what the write cells run, from the start of this run
    /// (`consistent_marks/write_cells.rs`).
    pub(crate) write_cells: crate::consistent_marks::WriteCells,
}

impl GuardedBody {
    /// The address of the record a static `Codeunit.Run(Id, Rec)` passed.
    pub(crate) fn arg_address(&self) -> Option<usize> {
        self.rec.map(|(at, _)| at)
    }

    /// The table of that record.
    pub(crate) fn arg_table(&self) -> Option<u32> {
        self.rec.map(|(_, table)| table)
    }
}

impl Session {
    /// A `Codeunit.Run` begins its OnRun: every guarded run around it leaves the pinned steps, and a guarded one gets a body of
    /// its own. `static_form` is `Codeunit.Run(Id, ...)`; `rec` is the Record value it passed.
    pub(crate) fn guarded_body_begin(&mut self, guarded: bool, static_form: bool, rec: Option<&Value>) {
        self.guarded_bodies_leave_pin();
        if guarded {
            for b in &mut self.tx.guarded_bodies {
                b.runs_inside = true;
            }
            let rec = match rec {
                Some(Value::Record(rc)) if static_form && !rc.borrow().temporary => {
                    Some((Rc::as_ptr(rc) as usize, rc.borrow().table))
                }
                _ => None,
            };
            self.tx.guarded_bodies.push(GuardedBody {
                rec,
                step: Step::Start,
                marks_dropped_inside: false,
                drop_cells: crate::consistent_marks::DropCells::No,
                commit_behavior_at_start: self.tx.commit_behavior,
                runs_inside: false,
                lifted: Vec::new(),
                marker_uses: crate::consistent_marks::MarkerUses::NONE,
                frames_at_start: self.frames.len(),
                microsoft_code_only: true,
                other_uses: Default::default(),
                write_cells: Default::default(),
            });
        }
    }

    /// A record method of `rec` just ended with `result` (`record_op_unprofiled` calls this after every record method).
    #[inline]
    pub(crate) fn guarded_body_record_op(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        result: &Result<Value, Signal>,
    ) {
        if self.tx.guarded_bodies.is_empty() {
            return;
        }
        self.guarded_body_record_op_cold(method, rec, args, result);
    }

    #[cold]
    fn guarded_body_record_op_cold(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        result: &Result<Value, Signal>,
    ) {
        self.note_method_after_consistent(method, rec, args);
        if result.is_err() {
            // A record method that raised (its trigger's `Error()` too) is in no write cell.
            self.note_outside_write_cells();
        }
        let Some(body) = self.tx.guarded_bodies.last_mut() else {
            return;
        };
        // `Rec.Modify()` (corpus:"CRT Runner"/OnRun): no RunTrigger argument, on the record the run got, written.
        let pinned_modify = method == RecordOp::Modify
            && args.is_empty()
            && result.is_ok()
            && body.step == Step::Start
            && body.arg_address() == Some(Rc::as_ptr(rec) as usize);
        body.step = if pinned_modify { Step::Modified } else { Step::Other };
    }

    /// `Commit` (`commit_transaction`): the pinned step after the Modify (corpus:"CRT Runner"/OnRun).
    pub(crate) fn guarded_body_commit(&mut self) {
        if let Some(body) = self.tx.guarded_bodies.last_mut() {
            body.step = if body.step == Step::Modified {
                Step::Committed
            } else {
                Step::Other
            };
        }
    }

    /// A `Codeunit.Run` or an asserterror inside a guarded run: no pinned body has one.
    pub(crate) fn guarded_bodies_leave_pin(&mut self) {
        for body in &mut self.tx.guarded_bodies {
            body.step = Step::Other;
        }
    }

    /// The rollback of a failed guarded `Codeunit.Run` whose run raised `e` and whose body was `body` (`codeunit_run`). Only a
    /// run with the pinned body, ended by an `Error` with a literal text (:79), as the first rollback of its transaction, is a
    /// rollback the stale-buffer rule knows.
    pub(crate) fn guarded_run_rollback(
        &mut self,
        e: &al_builtins::native::AlError,
        body: Option<GuardedBody>,
    ) -> Result<(), Signal> {
        let pinned = body.is_some_and(|b| b.rec.is_some() && b.step == Step::Committed)
            && e.exception == al_builtins::native::ExceptionKind::Dialog
            && !e.message.is_empty()
            && !self.tx.rolled_back;
        self.trapped_error_rollback(e, TrappedRollback::GuardedRun)?;
        if !pinned {
            self.tx.rollback_unpinned = self.tx.rollback_unpinned.or(Some(
                "after a failed guarded Codeunit.Run other than a static Codeunit.Run(Id, Rec) whose run did Rec.Modify(), Commit and Error with a literal text",
            ));
        }
        Ok(())
    }
}

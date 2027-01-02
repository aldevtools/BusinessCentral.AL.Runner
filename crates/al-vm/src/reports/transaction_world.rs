//! The platform's transaction-world decision for a report run: [`Session::report_enter_world`], and the moments of the open
//! transaction it is measured at ([`Moment`]).
//!
//! whether a report run enters a transaction world (request page, TransactionType against the
//! session's type, AutoRollback, a pending write), and the moments of the open transaction an Update
//! report without its request page is measured at (`Moment`: the test method's start or an AL Commit,
//! the CurrentTransactionType set, reads and runs since). Entry points: `report_enter_world` (from
//! Run, RunModal, RunRequestPage, Execute and Print). The session's type itself
//! (`Database.CurrentTransactionType`, kept by a Commit and carried into the next test method) is
//! `transaction_type.rs`.

use super::Schema;
use crate::state::RequestPagePhase;
use crate::transaction_type::{AfterReport, TRANSACTION_TYPE_UPDATE_NO_LOCKS as UPDATE_NO_LOCKS, TxSteps};
use crate::transactions::{TxModel, TxPhase};
use crate::{Session, Signal};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::unsupported;

/// Members of the TransactionType option (corpus:"Probe System Enum Members"/TransactionType_MembersAndOrdinals).
const UPDATE: i32 = 1;
const SNAPSHOT: i32 = 2;
const BROWSE: i32 = 3;
const REPORT: i32 = 4;

/// `RunningReport::typed_world` of a run of `schema`: its own TransactionType when it `enters` a world, Update or Snapshot (any other is
/// refused by [`Session::report_enter_world`]).
pub(super) fn typed_world(schema: &Schema, enters: bool, world: usize) -> Option<(i32, usize)> {
    match schema.report().transaction_type.as_deref() {
        Some("update") if enters => Some((UPDATE, world)),
        Some("snapshot") if enters => Some((SNAPSHOT, world)),
        _ => None,
    }
}

impl crate::state::RunningReport {
    /// The run entered the world of its `TransactionType = Snapshot`.
    pub(super) fn is_snapshot(&self) -> bool {
        matches!(self.typed_world, Some((SNAPSHOT, _)))
    }
}

impl Session {
    /// Sets who has control in the request page of the innermost report run and returns who had it.
    pub(crate) fn request_page_phase(&mut self, phase: RequestPagePhase) -> RequestPagePhase {
        match self.report.report_running.last_mut() {
            Some(run) => std::mem::replace(&mut run.request_page, phase),
            None => RequestPagePhase::Closed,
        }
    }

    /// The request page of the innermost run closed and the report goes on: what its page wrote is committed when the report's
    /// TransactionType is Snapshot, so it stays when the report's own code is refused later (corpus PR 2472,
    /// ReportSnapshotWritePlaces.al: Snapshot_OpenPageThenDataItem_*). Without a TransactionType a run that fails commits nothing
    /// (corpus:"Test TxModel Report Run"/TxReportRun_Test12_RequestPageReportThatFailsCommitsNothing).
    pub(super) fn commit_snapshot_page(&mut self) -> Result<(), Signal> {
        let typed = self.report.report_running.last().and_then(|r| r.typed_world);
        if typed != Some((SNAPSHOT, self.tx.tx_world)) || !self.in_write_transaction()? {
            return Ok(());
        }
        if self.tx.try_depth > 0 {
            return unsupported(
                "a report of TransactionType = Snapshot inside a TryFunction whose request page wrote (whether it commits is not pinned)",
            );
        }
        assumptions::assume(Assumption::TransactionTypeReadOnlyWrites);
        self.commit_world();
        Ok(())
    }
}

/// Where the open transaction began, and which of the steps the corpus cells vary have run in it since: the moment an
/// Update report without its request page runs at (`OpenTx::moment`). The start of a test method and an AL `Commit` in the
/// code of a test (the test method and codeunit procedures it calls: not a trigger, a subscriber, a handler, a TryFunction, a
/// Codeunit.Run or a report) open it; a step no cell has ends it, and so do a Codeunit.Run, a report run that enters a world
/// and the end of the transaction.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct Moment {
    start: MomentStart,
    /// The AL call depth of the code that committed or set the type: the set and the report run come from that code, its
    /// database calls from it or the procedures it calls; anything else is a step no cell has.
    depth: Option<usize>,
    /// The `CurrentTransactionType` set that took effect since, before any database call.
    set: Option<i32>,
    /// A read call ran since.
    read: bool,
    /// Report runs since that entered no transaction world; nothing ran between them.
    runs: u8,
    /// Nothing but the set ran before the first of them.
    first_run_clean: bool,
    /// The phase the kept steps gave the transaction: a call that changed it otherwise (an isolated storage write, say) is a
    /// step no cell has.
    phase: TxPhase,
    /// The call serial (`CallFrame::serial`) of the code whose Commit began it; 0 at the test's start.
    serial: u64,
}

/// The call that runs a report, as the transaction-world decision reads it: the cells after a Commit or a set run a report
/// variable's Run or RunModal.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum ReportCall {
    VariableRun,
    VariableRunModal,
    /// RunRequestPage, of a variable or static.
    RequestPage,
    /// The static `Report.RunModal(Id)`, with the id alone.
    StaticRunModal,
    /// The static `Report.Run(Id)`, with the id alone.
    StaticRun,
    /// Any other call: a static Run or a static RunModal with more arguments, Execute, SaveAs or Print.
    Other,
}

impl ReportCall {
    /// The static `Report.Run` or `Report.RunModal`.
    pub(crate) fn of_static(modal: bool, id_alone: bool) -> Self {
        match (modal, id_alone) {
            (true, true) => ReportCall::StaticRunModal,
            (false, true) => ReportCall::StaticRun,
            _ => ReportCall::Other,
        }
    }

    pub(crate) fn variable(modal: bool) -> Self {
        if modal {
            ReportCall::VariableRunModal
        } else {
            ReportCall::VariableRun
        }
    }
}

/// What began a [`Moment`].
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum MomentStart {
    TestStart,
    Commit,
}

impl Moment {
    pub(crate) fn at(start: MomentStart) -> Self {
        Moment {
            start,
            depth: None,
            set: None,
            read: false,
            runs: 0,
            first_run_clean: false,
            phase: TxPhase::Fresh,
            serial: 0,
        }
    }

    /// The moment at the test's start the corpus pins with no set (corpus:"Test TxModel Report Run"/TxReportRun_Test07_TransactionTypeUpdateReportCommitsItsOwnWrites, corpus:"Test TxModel Report Run"/TxReportRun_Test08_TransactionTypeUpdateReportWithPendingWriteIsRefused).
    fn pinned_test_start(&self) -> bool {
        self.start == MomentStart::TestStart && self.set.is_none() && self.runs == 0
    }
}

/// What the platform does with an Update report run without its request page at a measured moment.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Cell {
    NoWorld,
    World,
}

impl Moment {
    /// The moment without whether a read ran since it began.
    pub(crate) fn but_read(self) -> Self {
        Moment { read: false, ..self }
    }
}

impl Session {
    /// Whether a step of `m` runs in the code its steps run in; the first step after the test's start decides it.
    fn moment_depth(&self, m: &mut Moment) -> bool {
        *m.depth.get_or_insert(self.depth) == self.depth
    }

    /// A test method starts: the moment its start opens (`transaction_type.rs` `start_test_transaction`).
    pub(crate) fn moment_at_test_start(&mut self) {
        self.tx.open.moment = Some(Moment::at(MomentStart::TestStart));
    }

    /// An AL `Commit` ran (`transactions.rs`): it opens a moment in the code of a test, as the cells commit: in the test
    /// method or a codeunit procedure it calls (TxTypeUpdateReport.al TxU01's library codeunit), with nothing between them but
    /// such procedures, so not in a trigger, an event subscriber, a handler, a TryFunction, a Codeunit.Run, a report or a page
    /// operation.
    pub(crate) fn moment_after_commit(&mut self) {
        self.tx.open.moment = self.in_own_code_of_test().then(|| Moment {
            depth: Some(self.depth),
            serial: self.call_stack.last().map_or(0, |c| c.serial),
            ..Moment::at(MomentStart::Commit)
        });
    }

    /// [`Self::in_test_code`], and in the transaction of the test method: no report, Codeunit.Run or TryFunction runs.
    pub(crate) fn in_own_code_of_test(&self) -> bool {
        self.report.report_running.is_empty()
            && self.tx.tx_world == 0
            && self.tx.try_depth == 0
            && self.tx.guarded_runs.is_empty()
            && self.in_test_code()
    }

    /// The running code is a test method, or codeunit procedures without attributes that it called, with no trigger, event
    /// subscriber, handler or other routine between. The test runner's frames lie below the test method.
    pub(crate) fn in_test_code(&self) -> bool {
        let objects = &self.engine.program.objects;
        let frames = || self.frames.iter().zip(&self.call_stack);
        let Some(test) = frames().position(|(&o, f)| self.is_test_method(o, f.routine)) else {
            return false;
        };
        self.frames.len() == self.call_stack.len()
            && frames().skip(test + 1).all(|(&o, f)| {
                let obj = &objects[o];
                !f.event
                    && obj.kind == al_ir::ObjKind::Codeunit
                    && obj
                        .routines
                        .get(f.routine)
                        .is_some_and(|r| !r.is_trigger && r.attributes.is_empty())
            })
    }

    /// A database call of AL code on a record that is not temporary (`records/op_inner.rs`), before a write sets the phase.
    /// A report's own calls are not steps of the moment its run was decided at. At the test's start without a set a read
    /// ends the pinned moment and writes keep it; after a set or a Commit only the calls of the cells keep it:
    /// record/TxTypeUpdateReport.al TxU01 to TxU06, TxU27 to TxU32 (after the Update set: Get, FindFirst, FindSet and Next,
    /// Count and IsEmpty, Insert, Modify, Delete, reads before writes), TxU10 and TxU33 (one Insert or one FindFirst after
    /// the set at the test's start), TxU08, TxU12 and TxU20 (Inserts at UpdateNoLocks).
    pub(crate) fn moment_db_call(&mut self, method: al_builtins::record_op::RecordOp, write: bool) {
        use al_builtins::record_op::RecordOp::{Count, Delete, FindFirst, FindSet, Get, Insert, IsEmpty, Modify, Next};
        if !self.report.report_running.is_empty() {
            return;
        }
        let Some(mut m) = self.tx.open.moment else { return };
        let kept = if m.pinned_test_start() {
            true
        } else {
            let after_write = self.tx.phase == TxPhase::Write;
            // The code of the moment and the procedures it calls (TxU06 inserts through a local procedure); not code it
            // returned to, and not a page operation's triggers.
            m.depth.is_none_or(|d| self.depth >= d)
                && self.tx.tx_world == 0
                && m.runs == 0
                && match (m.start, m.set) {
                    (MomentStart::Commit, Some(UPDATE)) => {
                        if write {
                            matches!(method, Insert | Modify | Delete)
                        } else {
                            !after_write && matches!(method, Get | FindFirst | FindSet | Next | Count | IsEmpty)
                        }
                    }
                    // One call: nothing ran before it (a read call has already started the transaction here).
                    (MomentStart::TestStart, Some(UPDATE)) => {
                        !m.read && !after_write && matches!(method, Insert | FindFirst)
                    }
                    (MomentStart::Commit, None | Some(UPDATE_NO_LOCKS)) => write && method == Insert,
                    _ => false,
                }
        };
        m.read |= !write;
        // A write sets the phase after this call (`records/op_inner.rs`); a read has set it already.
        m.phase = if write { TxPhase::Write } else { self.tx.phase };
        self.tx.open.moment = kept.then_some(m);
    }

    /// A `CurrentTransactionType` set to `new` (`transactions.rs`); `fresh` when no database call has run in the
    /// transaction, so the set takes effect. The cells set the type once, before any database call, in the code of the
    /// moment: any other set ends it.
    pub(crate) fn moment_type_set(&mut self, new: i32, fresh: bool) {
        self.tx.open.moment = match self.tx.open.moment {
            Some(mut m) if fresh && m.set.is_none() => {
                self.moment_depth(&mut m).then_some(Moment { set: Some(new), ..m })
            }
            _ => None,
        };
    }

    /// The platform's decision, made before the request page is shown: a run enters a transaction world when it shows the
    /// request page or its TransactionType differs from the session's (`UpdateNoLocks` excepted), and a test under
    /// `TransactionModel::AutoRollback` is exempt (the file header of corpus:"Test TxModel Report Run", the file header of corpus:"Test TxModel Report Exec").
    /// Entering one is refused while the caller holds an uncommitted write (corpus:"Test TxModel Report Exec"/TxReportExec_Test04_RunRequestPageWithoutPendingWriteShowsTheRequestPage, corpus:"Test TxModel Report Exec"/TxReportExec_Test05_AutoRollbackRunRequestPageWithPendingWriteRuns, corpus:"Test TxModel Report Exec"/TxReportExec_Test06_ExecuteUpdateReportWithPendingWriteIsRefused Test04/05/08;
    /// TestTxModelReportExec.al:77-102, 138-150, 214-239). An Update report without its request page runs only at a moment a
    /// cell measures ([`Self::update_report_cell`]); `call` says which call runs it (the cells after a Commit or a set run a
    /// report variable). Returns whether a world is entered.
    pub(super) fn report_enter_world(
        &mut self,
        schema: &Schema,
        shows_page: bool,
        call: ReportCall,
    ) -> Result<bool, Signal> {
        let report = schema.report();
        let processing_or_layout =
            report.processing_only || matches!(report.default_layout_kind.as_str(), "rdlc" | "word");
        self.note_report_call(processing_or_layout && report.transaction_type.is_none());
        // Every report run ends the moment it ran at; a run that enters no world keeps it, counted (`Moment::runs`).
        let moment = self.tx.open.moment.take();
        let (differs, update_report) = match schema.report().transaction_type.as_deref() {
            None => (false, false),
            Some("update") => (true, true),
            // Snapshot runs when no write is pending (corpus:"Probe Report Contracts":
            // 509-525). A write pending in the caller or from the report's own OnInitReport stops it, under AutoCommit
            // (corpus PR 2472, ReportSnapshotWritePlaces.al: Snapshot_InitReport_*, Snapshot_PendingWrite_ReportRun_*).
            Some("snapshot") => {
                if self.in_write_transaction()? {
                    if self.tx_model == TxModel::AutoCommit {
                        assumptions::assume(Assumption::TransactionTypeReadOnlyWrites);
                        return Err(self.transaction_stopped());
                    }
                    return unsupported(format!(
                        "TransactionType = snapshot on report \"{}\" with a pending write (not pinned)",
                        schema.name()
                    ));
                }
                (true, false)
            }
            Some(other) => {
                return unsupported(format!(
                    "TransactionType = {other} on report \"{}\" (only Update and Snapshot are pinned)",
                    schema.name()
                ));
            }
        };
        if shows_page || !update_report {
            use ReportCall::{StaticRun, VariableRun, VariableRunModal};
            let measured = matches!(call, VariableRun | VariableRunModal | StaticRun) && report.processing_only;
            let plain = measured && !shows_page && report.transaction_type.is_none() && report.items.is_empty();
            let after_commit = moment.filter(|m| plain && m.start == MomentStart::Commit && m.runs == 0);
            self.note_type_at_report(after_commit.map(|m| (schema.object, m.set.is_some())));
        }
        if !(shows_page || differs) {
            return Ok(false);
        }
        if update_report && !shows_page {
            // The decision reads the session's type: a type that is not known refuses with that reason.
            self.transaction_type_seen()?;
            match self.update_report_cell(moment, call, report.processing_only) {
                None => {
                    return unsupported(format!(
                        "TransactionType = Update report \"{}\" run without its request page at a moment no corpus cell \
                         measures (they run it at the test method's start, or after a Commit with at most one \
                         CurrentTransactionType set, under AutoCommit)",
                        schema.name()
                    ));
                }
                Some(Cell::NoWorld) => {
                    let first = self.tx_steps() == TxSteps::Nothing;
                    self.note_type_at_report(None);
                    if first {
                        self.tx.after_report = AfterReport::UpdateReport;
                    }
                    let clean = self.tx.phase == TxPhase::Fresh && moment.is_some_and(|m| !m.read);
                    self.tx.open.moment = moment.map(|m| Moment {
                        runs: m.runs + 1,
                        first_run_clean: if m.runs == 0 { clean } else { m.first_run_clean },
                        ..m
                    });
                    return Ok(false);
                }
                Some(Cell::World) => self.note_type_at_report(None),
            }
        }
        if self.tx_model == TxModel::AutoRollback {
            // A report declaring a TransactionType needs a type change, which BC refuses once a
            // transaction has started; AutoRollback exempts the world, not that rule
            // (corpus:"Test TxModel Report Exec"/TxReportExec_Test12_AutoRollbackExecuteUpdateReportRuns, Test12).
            if differs && self.in_write_transaction()? {
                return unsupported(
                    "a TransactionType = Update report under AutoRollback with a pending write (not pinned)",
                );
            }
            return Ok(false);
        }
        // A run with the request page after an uncommitted insert raises before the page opens (reports/bare-report-member/
        // corpus:"LT Y36 BRM Tests"/Y36_BareGetter_InsideRun_RequestWindow, Report.Run(Id, true) in a test; the handler is not called).
        if self.in_write_transaction()? {
            let unwritten = !self.store.has_uncommitted();
            // The save of a page before an action of another page, with no row written yet: the report runs where a cell has it
            // (`pages/modify_code_reports.rs`). Only the page's own Modify started the write; the transaction goes on.
            if unwritten && !self.tx.open.locks.any() && self.report_held_beside_action(call) {
                return Ok(false);
            }
            self.pages.stopped_before_any_write = unwritten;
            return Err(self.transaction_stopped());
        }
        // Inside a TryFunction, with nothing to commit, the run goes on as outside one (misc/lt-y14-triage/
        // corpus:"LT Y14 Rep Tests"/RunRequestPage_Swap_After_HandlerB RunRequestPage, corpus:"LT Y14 Rep Tests"/Run_Swap_HandlerA Run and RunModal, after a Commit, corpus master). A run that
        // writes there is refused when its world would commit ([`Self::report_in_world`]).
        Ok(true)
    }

    /// The cell of an Update report run without its request page at `moment`, `None` when no corpus cell measures it.
    /// At the start of the test method at UpdateNoLocks, with nothing before the run but writes, it enters a world:
    /// corpus:"Test TxModel Report Run"/TxReportRun_Test07_TransactionTypeUpdateReportCommitsItsOwnWrites, corpus:"Test TxModel Report Run"/TxReportRun_Test08_TransactionTypeUpdateReportWithPendingWriteIsRefused Test07/Test08, corpus:"Test TxModel Report Exec"/TxReportExec_Test06_ExecuteUpdateReportWithPendingWriteIsRefused, corpus:"Test TxModel Report Exec"/TxReportExec_Test07_ExecuteUpdateReportCommitsItsOwnWrites Test06/Test07, corpus:"Test TxModel Report Exec"/TxReportExec_Test10_StaticExecuteUpdateReportWithPendingWriteIsRefused, corpus:"Test TxModel Report Exec"/TxReportExec_Test11_PrintUpdateReportWithPendingWriteIsRefused
    /// Test10/Test11 under AutoCommit, corpus:"Test TxModel Report Exec"/TxReportExec_Test12_AutoRollbackExecuteUpdateReportRuns Test12 under AutoRollback. The other cells are corpus:"TxU Update Report Tx": no
    /// world while the session's type is Update, a world for every other type. A run that is not the exact one of a cell
    /// ([`Self::update_report_pinned`]) rests on `update-report-by-session-type`.
    fn update_report_cell(&self, moment: Option<Moment>, call: ReportCall, processing_only: bool) -> Option<Cell> {
        use MomentStart::{Commit, TestStart};
        use TxPhase::{Fresh, Read, Write};
        let mut m = moment?;
        let session_type = self.transaction_type_seen().ok()?;
        if m.pinned_test_start() && !m.read && session_type == UPDATE_NO_LOCKS {
            let model = matches!(self.tx_model, TxModel::AutoCommit | TxModel::AutoRollback);
            return (matches!(self.tx.phase, Fresh | Write) && model).then_some(Cell::World);
        }
        // Every other cell runs a report variable under AutoCommit, in the code of the moment, with no lock.
        let plain = matches!(call, ReportCall::VariableRun | ReportCall::VariableRunModal)
            && self.tx_model == TxModel::AutoCommit
            && self.tx.tx_world == 0
            && self.tx.try_depth == 0
            && self.tx.guarded_runs.is_empty()
            && !self.tx.open.locks.any()
            && self.moment_depth(&mut m);
        if !plain || (m.runs > 0 && !m.first_run_clean) || (m.runs == 0 && self.tx.phase != m.phase) {
            return None;
        }
        let cell = match (m.start, m.set, self.tx.phase, m.read, m.runs) {
            // The type is Update: no world, whatever measured call ran after the set (`moment_db_call`).
            // TxTypeUpdateReport.al:269 TxU04 and :233 TxU02 (nothing), :218 TxU01, :247 TxU03 and :288 TxU05 (a Get), :633
            // TxU27, :652 TxU28 and :673 TxU29 (FindFirst, FindSet and Next, Count and IsEmpty), :308 TxU06, :693 TxU30 and
            // :714 TxU31 (Insert, Modify, Delete), :734 TxU32 (a Get, then an Insert); RunModal and Run.
            (Commit, Some(UPDATE), _, _, 0) => Cell::NoWorld,
            // :510 TxU18: a second run right after the first, with nothing before the first.
            (Commit, Some(UPDATE), _, _, 1) => Cell::NoWorld,
            // The set at the test's start: :357 TxU09 (nothing), :371 TxU10 (an Insert), :754 TxU33 (a FindFirst).
            (TestStart, Some(UPDATE), Fresh | Write, false, 0) | (TestStart, Some(UPDATE), Read, true, 0) => {
                Cell::NoWorld
            }
            // Update the test before left, at the test's start: session-system/TxTypeNextTestMethod.al TxN12.
            (TestStart, None, Fresh, false, 0) if session_type == UPDATE => Cell::NoWorld,
            // Another type: a world. :327 TxU07 and :531 TxU19 (the UpdateNoLocks a Commit kept), :341 TxU08
            // and :548 TxU20 (with an Insert, so the run is refused).
            (Commit, None, Fresh | Write, false, 0) if session_type == UPDATE_NO_LOCKS => Cell::World,
            // :389 TxU11, :404 TxU12 (UpdateNoLocks, also with an Insert).
            (Commit, Some(UPDATE_NO_LOCKS), Fresh | Write, false, 0) => Cell::World,
            // :420 TxU13, :435 TxU14, :450 TxU15 (Snapshot, Report, Browse).
            (Commit, Some(SNAPSHOT | REPORT | BROWSE), Fresh, false, 0) => Cell::World,
            _ => return None,
        };
        // The world cells run inside an asserterror too. The no-world cells run outside one; inside one only
        // the steps of the library cells run.
        if cell == Cell::NoWorld && !self.tx.assert_frames.is_empty() {
            if !self.library_steps_in_one_assert_error(&m, call) {
                return None;
            }
            assumptions::assume(Assumption::UpdateReportLibraryInAssertError);
        }
        if !(processing_only && self.update_report_pinned(&m, call)) {
            assumptions::assume(Assumption::UpdateReportBySessionType);
        }
        Some(cell)
    }

    /// Whether the run of an Update report at `m` is one a pinned cell makes: the same start, set, calls before it and call that
    /// runs it, and, where a pending write refuses it, an asserterror around the run alone. Each arm names its cells of
    /// corpus:"TxU Update Report Tx"; the Update a test before left is
    /// corpus:"TxU Type Next Test"/TxN12_StartsWithUpdateAndAnUpdateReportJoinsTheTransaction.
    fn update_report_pinned(&self, m: &Moment, call: ReportCall) -> bool {
        use MomentStart::{Commit, TestStart};
        use TxSteps::{CountIsEmpty, Delete, Find, FindSetNext, Get, GetInsert, Insert, Modify, Nothing, UpdateReport};
        let steps = self.tx_steps();
        let modal = call == ReportCall::VariableRunModal;
        let trapped = !self.tx.assert_frames.is_empty();
        if trapped && self.tx.assert_entry_steps != steps {
            return false;
        }
        match (m.start, m.set, steps, trapped) {
            // TxU01 and TxU03, TxU02 and TxU04; TxU05, TxU18.
            (Commit, Some(UPDATE), Get | Nothing, false) => true,
            // TxU18, TxU27 to TxU29, TxU06, TxU30 to TxU32.
            (
                Commit,
                Some(UPDATE),
                UpdateReport
                | Find {
                    used: false,
                    filtered: true,
                }
                | FindSetNext
                | CountIsEmpty
                | Insert
                | Modify
                | Delete
                | GetInsert,
                false,
            ) => !modal,
            // TxU09, TxU10, TxU33.
            (
                TestStart,
                Some(UPDATE),
                Nothing
                | Insert
                | Find {
                    used: true,
                    filtered: false,
                },
                false,
            ) => !modal,
            // TxN12 at Update; at UpdateNoLocks the start without a set has its own cells.
            (TestStart, None, Nothing, false) => !modal,
            // TxU07 and TxU19, TxU08 and TxU20.
            (Commit, None, Nothing, false) | (Commit, None, Insert, true) => true,
            // TxU11, TxU12, TxU13 to TxU15.
            (Commit, Some(UPDATE_NO_LOCKS), Nothing, false)
            | (Commit, Some(UPDATE_NO_LOCKS), Insert, true)
            | (Commit, Some(SNAPSHOT | REPORT | BROWSE), Nothing, false) => !modal,
            _ => false,
        }
    }

    /// The library steps of the asserterror cells (record/TxTypeUpdateReportAssertError.al:226 TxA01 and :268 TxA03, corpus
    /// pull request 1725 at 15bf86f3f, `update-report-library-in-asserterror`): the test method calls a procedure of a
    /// codeunit that declares no Subtype inside the one asserterror it opens; in that one call a Commit, one
    /// CurrentTransactionType(Update) set, no database call, then a report variable's RunModal, the first run since.
    fn library_steps_in_one_assert_error(&self, m: &Moment, call: ReportCall) -> bool {
        let n = self.frames.len();
        if n < 2 || n != self.call_stack.len() {
            return false;
        }
        let (library, test) = (self.frames[n - 1], self.frames[n - 2]);
        self.is_test_method(test, self.call_stack[n - 2].routine)
            // The asserterror opened in the test method's frame, and it is the only one open.
            && self.tx.assert_frames == [n - 1]
            && self.engine.program.objects[library].kind == al_ir::ObjKind::Codeunit
            && self.declared_subtype(library).is_none()
            // The Commit ran in this call, not in another call at the same depth.
            && m.start == MomentStart::Commit
            && m.serial == self.call_stack[n - 1].serial
            && m.set == Some(UPDATE)
            && !m.read
            && m.runs == 0
            // `update_report_cell` has required the moment's phase before the first run.
            && self.tx.phase == TxPhase::Fresh
            && call == ReportCall::VariableRunModal
    }
}

//! Transactions as AL code sees them: `Codeunit.Run` (guarded and unguarded), the test
//! method's `TransactionModel`, `Commit` under `AutoRollback` and `[CommitBehavior]`, and
//! `Database.IsInWriteTransaction`.
//!
//! What counts as "a write transaction is open" is "the store holds a change since the last
//! commit" (`MemStore::has_uncommitted`). Every rule below is pinned by a corpus test, cited
//! where it is applied; what the corpus does not pin is refused (`Signal::Unsupported`) and
//! listed in docs/probes-needed.md.
//!
//! Entry points: `TxModel`, `CommitBehavior`, `codeunit_run`, `commit_transaction` (every commit and
//! what it ends).

use crate::caught_errors::TrappedBy;
use crate::consistent_marks::{ArgRecord, DropCells, MarkerUses, RunArg, RunEnd, RunStart};
use crate::storage_checkpoint::NotKept;
use crate::transaction_type::TxSteps;
use crate::used_try_name::TryScope;
use crate::{AlError, Session, Signal};
use al_builtins::builtin_id::ids;
use al_builtins::native::unsupported;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;

/// The transaction model of the running test method (`[TransactionModel(...)]`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum TxModel {
    /// The default: the test's work is committed when it passes.
    #[default]
    AutoCommit,
    /// The test's work is rolled back when it finishes; `Commit` is refused.
    AutoRollback,
    /// The test body runs with no transaction at all.
    None,
}

/// The error code of a write inside a TryFunction whose result is used (corpus:"LT CU Try Tests").
pub(crate) const TRY_FUNCTION_WRITE: &str = "TryFunctionWrite";
/// The error code of a Commit that TransactionModel AutoRollback refuses.
pub(crate) const TEST_EXPLICIT_COMMIT_NOT_ALLOWED: &str = "TestExplicitCommitNotAllowed";

/// Where a Commit of [`Session::auto_rollback_commit_pinned`] runs ([`Session::commit_place`]).
enum CommitPlace {
    TestMethod,
    Procedure,
    TryFunction,
    GuardedRun,
}

/// A TryFunction call on the call stack whose result is used (`Session::enter_used_try`).
pub(crate) struct UsedTry {
    /// What the TryFunctionWrite error names; `None` where it is not pinned.
    scope: Option<TryScope>,
    /// `tx_world` when the call began.
    pub(crate) world: usize,
    /// `Codeunit.Run` calls begun inside the call that have not ended.
    runs: usize,
    /// The number of frames when the call began: the TryFunction's own frame is at this index.
    frame: usize,
    /// The TryFunction called (object, routine).
    routine: (usize, usize),
}

impl UsedTry {
    /// The index of the TryFunction's own frame.
    pub(crate) fn frame(&self) -> usize {
        self.frame
    }
}

/// The `[CommitBehavior(...)]` in force for the dynamic extent of a procedure.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub(crate) enum CommitBehavior {
    #[default]
    Allow,
    Ignore,
    Error,
}

impl TxModel {
    /// The model named by a `[TransactionModel(TransactionModel::X)]` attribute's source text.
    pub fn from_attribute(text: &str) -> Option<TxModel> {
        let t = text.to_ascii_lowercase();
        let (_, value) = t.split_once("::")?;
        match value.trim_end_matches([')', ']', ' ']) {
            "autocommit" => Some(TxModel::AutoCommit),
            "autorollback" => Some(TxModel::AutoRollback),
            "none" => Some(TxModel::None),
            _ => None,
        }
    }
}

impl CommitBehavior {
    /// The behavior inside a procedure that declares `inner`, called where `self` is in force: an outer `Error` stays,
    /// an inner `Error` wins over an outer `Ignore` (corpus:"LT CU Commit Tests"/Nested_ErrorOuter_IgnoreInner, corpus:"LT CU Commit Tests"/Nested_IgnoreOuter_ErrorInner,
    /// Nested_ErrorOuter_IgnoreInner and Nested_IgnoreOuter_ErrorInner).
    pub(crate) fn nested(self, inner: CommitBehavior) -> CommitBehavior {
        if self == CommitBehavior::Error {
            CommitBehavior::Error
        } else {
            inner
        }
    }

    /// The behaviour named by a `[CommitBehavior(CommitBehavior::X)]` attribute's source text.
    pub(crate) fn from_attribute(text: &str) -> Option<CommitBehavior> {
        let t = text.to_ascii_lowercase();
        let (_, value) = t.split_once("::")?;
        match value.trim_end_matches([')', ']', ' ']) {
            "ignore" => Some(CommitBehavior::Ignore),
            "error" => Some(CommitBehavior::Error),
            _ => None,
        }
    }
}

/// Refusal of a guarded `Codeunit.Run` while the caller holds an uncommitted write: the full text
/// and the code `DB:Ok` are pinned by corpus:"Probe Codeunit Run Texts"/CodeunitRun_TestCodeunitFromTest_Unguarded_FullTextAndCode, corpus:"Probe Codeunit Run Texts"/CodeunitRun_TestCodeunitFromTest_Guarded_FullTextAndCode.
/// The same text refuses a guarded XmlPort
/// import and a report run with a write pending.
pub(crate) const TRANSACTION_STOPPED: &str =
    "An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.";
const TRANSACTION_STOPPED_CODE: &str = "DB:Ok";

impl Session {
    /// The refusal of a run that needs a transaction of its own while the caller holds a write. Every raise of it is here,
    /// so a failed session knows whether its last one was a guarded `Codeunit.Run`'s ([`Self::guarded_run_stopped`]).
    pub(crate) fn transaction_stopped(&self) -> Signal {
        self.bg_note_other_stop();
        al_error_code(TRANSACTION_STOPPED, TRANSACTION_STOPPED_CODE)
    }
}

/// record/TestTransactionModelAutoRollback.al:ExplicitCommitNotAllowedErr.
const COMMIT_UNDER_AUTO_ROLLBACK: &str =
    "Tests cannot call the Commit function if TransactionModel property is set to AutoRollback.";

/// The error of a Commit under AutoRollback. The text is pinned (corpus:"Test TxModel AutoRollback"/Test04_AutoRollbackRefusesAnExplicitCommit),
/// and so is the code `TestExplicitCommitNotAllowed` of a Commit of the cells (`code_pinned`, [`Session::auto_rollback_commit_pinned`]);
/// for any other `GetLastErrorCode` marks assumption `autorollback-commit-error-code` (`AlError::code_read_hit`).
fn commit_under_auto_rollback(code_pinned: bool) -> Signal {
    use al_builtins::assumptions::Assumption;
    Signal::Error(Box::new(AlError {
        message: COMMIT_UNDER_AUTO_ROLLBACK.to_string(),
        code: TEST_EXPLICIT_COMMIT_NOT_ALLOWED.to_string(),
        code_read_hit: (!code_pinned).then_some(Assumption::AutorollbackCommitErrorCode),
        ..Default::default()
    }))
}

/// corpus:"Probe Commit Behavior Err Text"/CommitBehaviorError_Commit_FullTextAndCode: the full text, with code `DB:Ok`.
const COMMIT_PROHIBITED: &str =
    "Commit is prohibited in the current scope. The operation cannot continue. Contact your system administrator.";

/// corpus:"Test Write Tx Test Boundary"/WriteTxBoundary_Test09_NoneTestCannotWriteDirectly (Insert);
/// corpus:"Probe Write Tx None Model"/NoneModel_Test02_Modify_IsRefused, corpus:"Probe Write Tx None Model"/NoneModel_Test03_Delete_IsRefused, corpus:"Probe Write Tx None Model"/NoneModel_Test04_DeleteAll_IsRefused, corpus:"Probe Write Tx None Model"/NoneModel_Test05_ModifyAll_IsRefused, corpus:"Probe Write Tx None Model"/NoneModel_Test06_Rename_IsRefused, corpus:"Probe Write Tx None Model"/NoneModel_Test07_Truncate_IsRefused pins the same text and the code `DB:BWTMissing`
/// for Modify, Delete, DeleteAll, ModifyAll, Rename and Truncate.
pub(crate) const NO_TRANSACTION: &str = "A transaction must be started before changes can be made to the database.";
const NO_TRANSACTION_CODE: &str = "DB:BWTMissing";

/// The error of a write, or a LockTable, that finds no transaction.
pub(crate) fn no_transaction_error() -> Signal {
    al_error_code(NO_TRANSACTION, NO_TRANSACTION_CODE)
}

/// corpus:"Probe Codeunit Run Texts"/Count, corpus:"Probe Codeunit Run Texts"/CodeunitRun_TestCodeunitFromTest_Unguarded_FullTextAndCode, corpus:"Probe Codeunit Run Texts"/CodeunitRun_TestCodeunitFromTest_Guarded_FullTextAndCode, corpus:"Probe Codeunit Run Texts"/CodeunitRun_GuardedWithPendingWrite_FullTextAndCode: the two sentences joined by
/// one space, with the code `TestCodeUnitNestedInvocation`.
fn nested_test_codeunit(id: u32, name: &str) -> Signal {
    al_error_code(
        &format!(
            "You cannot nest the execution of test codeunits. Test codeunit {id} {name} was called from another test codeunit."
        ),
        "TestCodeUnitNestedInvocation",
    )
}

/// How far the open transaction has started (`TxState::phase`).
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub(crate) enum TxPhase {
    /// Nothing of the transaction has run yet.
    #[default]
    Fresh,
    /// A read call has started the transaction.
    Read,
    /// A write call has started the transaction.
    Write,
}

pub(crate) fn al_error_code(message: &str, code: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message: message.to_string(),
        code: code.to_string(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

impl Session {
    /// Whether the open transaction holds a change a rollback takes back: rows, or a write call that changed no table row,
    /// such as `IsolatedStorage.Set` (`isolated_storage_op` sets the phase). A lock alone is none.
    pub(crate) fn writes_pending(&self) -> bool {
        self.store.has_uncommitted() || self.tx.phase == TxPhase::Write
    }

    /// Whether the session holds an open write transaction
    /// (codeunits/TestWriteTxTestBoundary.al:Test02/Test03, `Database.IsInWriteTransaction`).
    ///
    /// A page background worker runs in a session of its own, outside the caller's write
    /// transaction, and cannot write to a table (`bg_refuse_write`): its transaction never holds
    /// a change, whatever the caller has pending (corpus:"Test Page BgTask Tx Tests":
    /// RunPageBackgroundTask_WorkerIsOutsideCallersWriteTransaction).
    ///
    /// A lock starts it too (`TxLocks::lock_tx`, corpus:"Test Codeunit Run Write Tx"/RN_LockTable_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_LockTable_Temporary_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_ReadIsolation_WriteTransactionState); after a lock whose
    /// effect is not pinned (`TxLocks::lock_unpinned`) the answer is refused unless a write or a pinned lock opened it.
    pub(crate) fn in_write_transaction(&self) -> Result<bool, Signal> {
        // A write call starts the transaction even when it changes nothing (corpus:"PA RecordRef Contracts":
        // WriteTransaction_State: a DeleteAll or ModifyAll of no row).
        if self.pages.bg_worker.is_some() {
            return Ok(false);
        }
        if self.writes_pending() || self.tx.open.locks.lock_tx || self.tx.open.locks.recref_lock_tx {
            return Ok(true);
        }
        // In the company open a locking RecordRef.ReadIsolation read of an earlier subscriber leaves a write transaction
        // (corpus-pr2655:"LT COS Tests", assumption `company-open-pending-transaction`).
        if self.opening_company
            && (self.tx.open.locks).first_unpinned_is(crate::state::UnpinnedLock::RecordRefReadIsolation)
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CompanyOpenPendingTransaction);
            return Ok(true);
        }
        // Only reads under a locking isolation set in an earlier transaction whose effect is pinned: no write transaction
        // (corpus:"LT NP4 Misc Tests" Y9_*_SetBeforeCommit_FirstRead, corpus PR 896).
        let unpinned = match self.tx.open.locks.lock_unpinned {
            Some(crate::state::UnpinnedLock::LockingRead) if !self.tx.open.locks.locking_read_tx_unpinned => None,
            other => other.map(crate::state::UnpinnedLock::text),
        };
        match unpinned {
            Some(what) => Err(Signal::unsupported(format!(
                "whether {what} starts a write transaction (not pinned)"
            ))),
            // A ReadUncommitted read opens none either (corpus:"LT Y70 Probes"/ReadUncommitted_NoWriteTransaction, corpus:"LT Y70 Probes"/FeatureKey_Modify).
            None => Ok(false),
        }
    }

    /// Whether the running test method has no transaction: `TransactionModel::None` outside
    /// anything that begins a transaction of its own (a `Codeunit.Run`, a page).
    pub(crate) fn no_transaction(&self) -> bool {
        self.tx_model == TxModel::None && self.tx.tx_world == 0
    }

    /// `Commit()`. The next transaction keeps the type until a set changes it ([`Self::keep_type_at_commit`]). A
    /// `[CommitBehavior(Ignore)]` scope turns it into a no-op, and exempts it from
    /// the `AutoRollback` refusal (record/TestTransactionModelAutoRollback.al:Test07); the
    /// `AutoRollback` refusal outranks `[CommitBehavior(Error)]` (:Test08).
    pub(crate) fn commit_builtin(&mut self) -> Result<(), Signal> {
        if let Some(tally) = self.pages.action_tally.as_mut() {
            tally.note_commit();
        }
        self.bg_refuse_transaction_call("Commit")?;
        if self.tx.commit_behavior == CommitBehavior::Ignore {
            return Ok(());
        }
        // A Commit that raises is a step no cell of corpus PRs 2260 and 2286 has beside a draw: a used TryFunction can catch
        // its error and the test passes (pull request 10827, review round 2), so it is noted however it raised.
        if let Err(e) = self.commit_raises() {
            self.runner_log_other_step(NotKept::CommitRaised);
            return Err(e);
        }
        let (type_pinned, way) = (self.commit_keeps_type_pinned(), self.way_after_commit());
        self.commit_as(crate::CommitBy::Statement);
        // A Commit puts LockTimeout back on (corpus:"LT PnB WriteTx Guid"/LastUsedRowVersion_AndLockTimeout
        // `lockTimeoutAfterCommit`). The timeout duration is not pinned.
        self.tx.lock_timeout = true;
        // The next transaction has not started (see `TxState::phase`).
        self.tx.phase = TxPhase::Fresh;
        self.keep_type_at_commit(type_pinned);
        self.tx.type_origin.way = way;
        self.moment_after_commit();
        self.tx.open.calls = crate::transaction_type::TxCalls::started();
        self.tx.open.quiet_since = Some(al_data::memory::store_ops());
        self.set_tx_steps(TxSteps::Nothing);
        Ok(())
    }

    /// Whether the cells read the error code of a Commit that AutoRollback refuses here, with no lock before it. In an asserterror
    /// of the test method that is its first step: in the block with nothing written
    /// corpus:"LT DB Duplicate Buffer"/TxAutoRollback_NothingWrittenThenCommit, after an Insert
    /// corpus:"LT DB Duplicate Buffer"/TxAutoRollback_PlainInsertThenCommit, with the error of an Insert still deferred
    /// corpus:"LT DB Duplicate Buffer"/TxAutoRollback_DupThenCommit and corpus:"LT DB Duplicate Buffer"/TxAutoRollback_SqlRangeDateThenCommit;
    /// after an Insert in a procedure it calls corpus:"LT DB Duplicate Buffer"/TxAutoRollback_PlainInsertThenCommitInCallee, also one of
    /// `[CommitBehavior(Error)]` corpus:"LT DB Duplicate Buffer"/TxAutoRollback_PlainInsertThenCommitUnderErrorBehavior. Without an
    /// asserterror and with nothing written in a TryFunction corpus:"LT DB Duplicate Buffer"/TxAutoRollback_CommitInTryFunction and the
    /// OnRun of a guarded `Codeunit.Run(Codeunit::X)` corpus:"LT DB Duplicate Buffer"/TxAutoRollback_CommitInCodeunitRun.
    fn auto_rollback_commit_pinned(&self) -> bool {
        let trapped = match self.tx.assert_frames.len() {
            0 => false,
            1 if self.tx.assert_entry_steps == TxSteps::Nothing => true,
            _ => return false,
        };
        let (steps, deferred) = (self.tx_steps(), self.tx.open.deferred_insert.is_some());
        let caller = self.commit_place();
        !self.tx.open.locks.any()
            && self.report.report_running.is_empty()
            && match caller {
                Some(CommitPlace::TestMethod) => {
                    trapped
                        && match steps {
                            TxSteps::Nothing | TxSteps::Insert => true,
                            TxSteps::TwoInserts => deferred,
                            _ => false,
                        }
                }
                Some(CommitPlace::Procedure) => trapped && steps == TxSteps::Insert && !deferred,
                Some(CommitPlace::TryFunction | CommitPlace::GuardedRun) => !trapped && steps == TxSteps::Nothing,
                None => false,
            }
    }

    /// Where the code of a test that runs stands: the test method, or a codeunit routine it called itself (`None`: elsewhere).
    fn commit_place(&self) -> Option<CommitPlace> {
        let above = self.frames_after_test()?;
        if above == 0 {
            return Some(CommitPlace::TestMethod);
        }
        let (&object, frame) = (self.frames.last()?, self.call_stack.last()?);
        let obj = &self.engine.program.objects[object];
        let routine = obj.routines.get(frame.routine)?;
        if above != 1 || frame.event || obj.kind != al_ir::ObjKind::Codeunit {
            return None;
        }
        if routine.is_trigger {
            let run =
                routine.name.eq_ignore_ascii_case("OnRun") && !self.tx.guarded_runs.is_empty() && self.tx.static_run;
            return run.then_some(CommitPlace::GuardedRun);
        }
        match routine.attributes.as_slice() {
            [] => Some(CommitPlace::Procedure),
            [a] if a.name.eq_ignore_ascii_case("TryFunction") => Some(CommitPlace::TryFunction),
            [a] if a.name.eq_ignore_ascii_case("CommitBehavior") => Some(CommitPlace::Procedure),
            _ => None,
        }
    }

    /// The errors of a `Commit()` outside a `[CommitBehavior(Ignore)]` scope, in BC's order ([`Self::commit_builtin`]).
    fn commit_raises(&mut self) -> Result<(), Signal> {
        if self.tx_model == TxModel::AutoRollback {
            return Err(commit_under_auto_rollback(self.auto_rollback_commit_pinned()));
        }
        if self.tx.commit_behavior == CommitBehavior::Error {
            return Err(al_error_code(COMMIT_PROHIBITED, "DB:Ok"));
        }
        // Inside a TryFunction whose result is used, after the `[CommitBehavior]` checks (misc/lt-cu-odd-leads/
        // CuCommitTests.al:203-264 TryFunction_WithCommitBehavior, :361-381 Commit_InTryFunction).
        self.gate_used_try_write("COMMIT")?;
        // A table `Consistent(false)` marked fails the Commit (corpus:"LT CU Commit Tests"/Consistent_False_ThenCommit
        // Consistent_False_ThenCommit); `Consistent(true)` lifts the mark (corpus:"LT CU Commit Tests"/Consistent_FalseThenTrue_ThenCommit).
        if let Some(e) = self.commit_mark_error() {
            return Err(e);
        }
        // A deferred duplicate-key Insert comes out here (corpus:"Probe Record Texts":
        // Record_Insert_DuplicateKey_WithoutBlobField_IsDeferred_...: "raised by Commit").
        match self.tx.open.deferred_insert.take() {
            Some(d) => Err(Signal::Error(Box::new(d.error))),
            None => Ok(()),
        }
    }

    /// The table of a duplicate-key `Insert` whose error is still deferred: the next access to the table or a `Commit`
    /// raises it (corpus:"Probe Record Texts"/Record_Insert_DuplicateKey_WithoutBlobField_IsDeferred_AndSurfacesAtTheNextAccess). `None` when there is none.
    pub fn deferred_insert_table(&self) -> Option<String> {
        self.tx
            .open
            .deferred_insert
            .as_ref()
            .map(|d| self.engine.program.objects[d.table].name.clone())
    }

    /// Takes the error of a duplicate-key `Insert` that is still deferred, for the test runner at the end of a test.
    pub fn take_deferred_insert_error(&mut self) -> Option<AlError> {
        self.tx.open.deferred_insert.take().map(|d| d.error)
    }

    /// A call of TryFunction `routine` of `object` whose result the running routine uses begins.
    pub(crate) fn enter_used_try(&mut self, object: usize, routine: usize) {
        let scope = self.used_try_scope();
        self.tx.used_tries.push(UsedTry {
            scope,
            world: self.tx.tx_world,
            runs: 0,
            frame: self.frames.len(),
            routine: (object, routine),
        });
    }

    /// The routine running now is a TryFunction whose result its caller uses: the current frame is the frame the innermost such
    /// call made, of the routine it called (not a trigger the call ran before it, `first_use`), and no `asserterror` body is
    /// running.
    pub(crate) fn in_own_used_try(&self) -> bool {
        let top = (self.frames.last().copied()).zip(self.call_stack.last().map(|c| c.routine));
        self.tx.assert_frames.is_empty()
            && (self.tx.used_tries.last()).is_some_and(|t| t.frame + 1 == self.frames.len() && top == Some(t.routine))
    }

    /// Whether frame `d` runs `routine` as a TryFunction whose result its caller uses.
    pub(crate) fn is_used_try_frame(&self, d: usize, routine: (usize, usize)) -> bool {
        (self.tx.used_tries.iter()).any(|t| t.frame == d && t.routine == routine)
    }

    /// Whether routine `r` of object `o` is a `[Test]` method of a test codeunit.
    pub(crate) fn is_test_method(&self, o: usize, r: usize) -> bool {
        self.declared_subtype(o).is_some_and(|s| s.eq_ignore_ascii_case("Test"))
            && self.engine.program.objects[o].routines[r]
                .attributes
                .iter()
                .any(|a| a.name.eq_ignore_ascii_case("Test"))
    }

    /// The `Subtype` object `o` declares, trimmed; `None` when it declares none.
    pub(crate) fn declared_subtype(&self, o: usize) -> Option<&str> {
        declared_subtype(&self.engine.program.objects[o].properties)
    }

    pub(crate) fn leave_used_try(&mut self) {
        self.tx.used_tries.pop();
    }

    /// A write `function` (as BC names it, `INSERT`) inside a TryFunction whose result is used fails with
    /// TryFunctionWrite (corpus:"LT CU Try Tests", corpus:"LT CU Commit Tests"/Commit_InTryFunction); the try does not trap
    /// it (`finish_call`). Inside a `Codeunit.Run` that began in the try it is not pinned and refused.
    pub(crate) fn gate_used_try_write(&self, function: &str) -> Result<(), Signal> {
        let Some(t) = self.tx.used_tries.last() else {
            return Ok(());
        };
        if let Some(r) = self.allowed_try_write() {
            return r;
        }
        // Install code has no test runner around it: a Commit in a TryFunction there commits and the code goes on
        // (corpus:"LT CM Install Leads"/Item41_InstallCode_CallsInATryFunction, corpus:"LT CM Install"/OnInstallAppPerCompany). Other writes there are not pinned.
        if self.install_without_client {
            if function == "COMMIT" {
                return Ok(());
            }
            return Err(Signal::unsupported(format!(
                "{function} inside a TryFunction whose result is used, in install code (not pinned)"
            )));
        }
        if self.tx.xp_export_try_world == Some(self.tx.tx_world) && function != "INSERT" && function != "MODIFY" {
            return Err(Signal::unsupported(format!(
                "{function} in an XmlPort export started inside a TryFunction whose result is used (only Insert and Modify are pinned)"
            )));
        }
        if let Some(r) = self.used_try_nested_world()? {
            return r;
        }
        if self.tx_model == TxModel::AutoRollback {
            return Err(Signal::unsupported(format!(
                "{function} inside a TryFunction whose result is used, under TransactionModel::AutoRollback (not pinned)"
            )));
        }
        Err(match &t.scope {
            Some(scope) => Signal::Error(Box::new(AlError {
                message: format!(
                    "Call to the function '{function}' is not allowed inside the call to '{}' when it is used as a TryFunction.",
                    scope.name()
                ),
                code: TRY_FUNCTION_WRITE.into(),
                read_hits: scope.read_hits(),
                ..Default::default()
            })),
            None => Signal::Error(Box::new(AlError {
                code: TRY_FUNCTION_WRITE.into(),
                ..al_builtins::native::unpinned_error_for("TryFunctionWrite scope name")
            })),
        })
    }

    /// An Insert or a Modify of a database table inside a TryFunction whose result is used. Whether the check comes before the
    /// table's own code is not pinned: subscribers and table-extension triggers that would see the order are refused. The
    /// table's own trigger is kept: the pinned table has one (corpus:table:"LT CU Row"/OnInsert), and refusing it would
    /// lose 85310 TryInsertThenError_ExpressionForm, TryInsertThenError_IfNotForm and TryInsertOnly_ExpressionForm. Insert is
    /// named INSERT (corpus:"LT CU Try Tests"), Modify MODIFY, also for a row that does not exist
    /// (errors/Y68Small.al:263-267, TryModifyOnly).
    pub(crate) fn gate_used_try_row_write(
        &mut self,
        t: &al_data::TableDef,
        method: al_builtins::record_op::RecordOp,
    ) -> Result<(), Signal> {
        // NavApp.LoadPackageData inside a TryFunction whose result is used loads its rows and the try returns true (corpus
        // corpus:"LT Y88 Package Data": every load of codeunit 94682 runs in TryLoad, and the log says
        // `ok` with the rows there, Y88_Events_LoadRaisesNoTableEvent, Y88_Option_UndefinedOrdinal).
        if self.package_load {
            return Ok(());
        }
        let (function, what, events, triggers) = match method {
            al_builtins::record_op::RecordOp::Modify => (
                "MODIFY",
                "Modify",
                ["onbeforemodifyevent", "onaftermodifyevent"],
                ["OnBeforeModify", "OnModify", "OnAfterModify"],
            ),
            _ => (
                "INSERT",
                "Insert",
                ["onbeforeinsertevent", "onafterinsertevent"],
                ["OnBeforeInsert", "OnInsert", "OnAfterInsert"],
            ),
        };
        if self.used_try_write_applies()
            && !self.engine.write_in_try_allowed
            && (self.listened(t, events[0], None)?
                || self.listened(t, events[1], None)?
                || triggers.iter().any(|n| !self.ext_triggers(t, n).is_empty()))
        {
            return Err(Signal::unsupported(format!(
                "{what} inside a TryFunction whose result is used, on a table with {} event subscribers or table-extension {} triggers (whether they run before the TryFunctionWrite error is not pinned)",
                what.to_lowercase(),
                what.to_lowercase()
            )));
        }
        self.gate_used_try_write(function)
    }

    /// With DisableWriteInsideTryFunctions off (`Engine::write_in_try_allowed`, al-runner issue 7143, Business Central online)
    /// a write of a TryFunction whose result is used runs like any write: Insert, Modify, Delete, DeleteAll, ModifyAll, Rename
    /// and Commit change the rows, the TryFunction returns true, and an error after the write makes it return false without
    /// undoing the write (corpus:"LT TW Allowed Tests"/TryWrite, corpus:"LT TW Allowed Tests"/Probe, corpus:"LT TW Allowed Tests"/Insert_InTryFunction_Succeeds, corpus:"LT TW Allowed Tests"/Insert_InTryFunction_ErrorAfter, corpus:"LT TW Allowed Tests"/Modify_InTryFunction_Succeeds, corpus:"LT TW Allowed Tests"/Modify_InTryFunction_ErrorAfter, corpus:"LT TW Allowed Tests"/Delete_InTryFunction_Succeeds, corpus:"LT TW Allowed Tests"/Delete_InTryFunction_ErrorAfter, corpus:"LT TW Allowed Tests"/DeleteAll_InTryFunction_Succeeds, corpus:"LT TW Allowed Tests"/DeleteAll_InTryFunction_ErrorAfter, corpus:"LT TW Allowed Tests"/ModifyAll_InTryFunction_Succeeds, corpus:"LT TW Allowed Tests"/ModifyAll_InTryFunction_ErrorAfter, corpus:"LT TW Allowed Tests"/Rename_InTryFunction_Succeeds, corpus:"LT TW Allowed Tests"/Rename_InTryFunction_ErrorAfter, measured on 27.5, 28.5 and 29.0
    /// in the corpus CI job "BC TryWrites"). The table's triggers run as for any write (the table there, LT CU Row, has OnInsert
    /// and OnModify: corpus:table:"LT CU Row"/OnInsert, corpus:table:"LT CU Row"/OnModify). The same holds in install code: OnInstallAppPerDatabase writing DataPerCompany =
    /// false tables, also after NavApp.GetResource and Media.ImportStream (trywrite-allowed/TryWriteInstall.al:52-372, al-runner issue
    /// 7348). `None` in the default mode. Still refused: a write inside a `Codeunit.Run` the try started (`used_try_nested_world`).
    fn allowed_try_write(&self) -> Option<Result<(), Signal>> {
        if !self.engine.write_in_try_allowed {
            return None;
        }
        if let Err(e) = self.used_try_nested_world() {
            return Some(Err(e));
        }
        Some(Ok(()))
    }

    /// Delete, DeleteAll, ModifyAll and Rename of a database table inside a TryFunction whose result is used raise
    /// TryFunctionWrite named DELETE, DELETEALL, MODIFYALL and RENAME, before any row changes; DeleteAll also on an empty
    /// table (corpus:"LT R7143 Try Write Deny", corpus PR 1156, measured on 27.5, 28.5 and 29.0;
    /// al-runner issue 7143). Whether the check comes before
    /// the table's own triggers and the subscribers is not pinned: a table that has any is refused. Other writes keep
    /// `refuse_used_try_write`.
    pub(crate) fn gate_used_try_other_write(&mut self, t: &al_data::TableDef, method: RecordOp) -> Result<(), Signal> {
        let (function, events, triggers): (&str, &[&str], &[&str]) = match method {
            RecordOp::Delete | RecordOp::DeleteAll => (
                if method == RecordOp::Delete {
                    "DELETE"
                } else {
                    "DELETEALL"
                },
                &["onbeforedeleteevent", "onafterdeleteevent"],
                &["OnBeforeDelete", "OnDelete", "OnAfterDelete"],
            ),
            RecordOp::ModifyAll => (
                "MODIFYALL",
                &["onbeforemodifyevent", "onaftermodifyevent"],
                &["OnBeforeModify", "OnModify", "OnAfterModify"],
            ),
            RecordOp::Rename => (
                "RENAME",
                &["onbeforerenameevent", "onafterrenameevent"],
                &["OnBeforeRename", "OnRename", "OnAfterRename"],
            ),
            _ => return self.refuse_used_try_write(method),
        };
        if !self.used_try_write_applies()
            || self.tx.xp_export_try_world == Some(self.tx.tx_world)
            || self.engine.write_in_try_allowed
        {
            return self.refuse_used_try_write(method);
        }
        let mut code = false;
        for e in events {
            code |= self.listened(t, e, None)?;
        }
        code |= triggers
            .iter()
            .any(|n| self.table_trigger(t, n).is_some() || !self.ext_triggers(t, n).is_empty());
        if code {
            return Err(Signal::unsupported(format!(
                "{} inside a TryFunction whose result is used, on a table with triggers or event subscribers for it (whether they run before the TryFunctionWrite error is not pinned)",
                method.name()
            )));
        }
        self.gate_used_try_write(function)
    }

    /// Whether a write here is a write of a TryFunction whose result is used (`gate_used_try_write` would raise).
    pub(crate) fn used_try_write_applies(&self) -> bool {
        self.tx
            .used_tries
            .last()
            .is_some_and(|t| t.runs == 0 && t.world == self.tx.tx_world)
    }

    /// Writes other than Insert inside a TryFunction whose result is used are not pinned (docs/probes-needed.md).
    pub(crate) fn refuse_used_try_write(&self, method: RecordOp) -> Result<(), Signal> {
        // Truncate has a refusal of its own inside any try function (`autoinc.rs`).
        if self.tx.used_tries.is_empty() || method == RecordOp::Truncate {
            return Ok(());
        }
        if let Some(r) = self.allowed_try_write() {
            return r;
        }
        if self.tx.xp_export_try_world == Some(self.tx.tx_world) && method != RecordOp::Modify {
            return Err(Signal::unsupported(format!(
                "{} in an XmlPort export started inside a TryFunction whose result is used (only Insert and Modify are pinned)",
                method.name()
            )));
        }
        if let Some(r) = self.used_try_nested_world()? {
            return r;
        }
        Err(Signal::unsupported(format!(
            "{} of a database table inside a TryFunction whose result is used (only Insert, Modify and Commit are pinned)",
            method.name()
        )))
    }

    /// A write inside an XmlPort import or a report the try function started (their own transaction world) is not a
    /// write of the try: BC lets it happen (corpus:"Test XmlPort Object"/TryImportUniversalXmlPort, corpus:"Test XmlPort Object"/TryStaticImportUniversalXmlPort, corpus:"Test XmlPort Object"/TryStaticImportUniversalXmlPortWithRecord TryImportUniversalXmlPort and the
    /// tests that use it, corpus:"LT P136 Report Tests"/TryRunOne, corpus:"LT P136 Report Tests"/TryRunTwo TryRunOne and TryRunTwo). Inside a `Codeunit.Run` the try started it
    /// is not pinned and refused. `None` when the write is the try's own.
    fn used_try_nested_world(&self) -> Result<Option<Result<(), Signal>>, Signal> {
        let Some(t) = self.tx.used_tries.last() else {
            return Ok(Some(Ok(())));
        };
        if t.runs > 0 {
            return Err(Signal::Unsupported(
                "a write inside a Codeunit.Run inside a TryFunction whose result is used (not pinned)".into(),
            ));
        }
        Ok((self.tx.tx_world != t.world).then_some(Ok(())))
    }

    /// A TestPage operation inside a TryFunction whose result is used is a call of the page client, not of the try:
    /// the writes its triggers make are allowed (corpus:"LT Z Page Ext Props Tests"/TryD1, corpus:"LT Z Page Ext Props Tests"/ZDeleteAllowed_1
    /// ZDeleteAllowed_1, corpus:"LT CF Page Leads"/FlowFieldRelation_OpenNew, baseline cases). So are the writes
    /// of a report merger's subscribers (`reports.rs`, the custom layout SaveAs).
    pub(crate) fn outside_used_tries<T>(
        &mut self,
        body: impl FnOnce(&mut Session) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        if self.tx.used_tries.is_empty() {
            return body(self);
        }
        let saved = std::mem::take(&mut self.tx.used_tries);
        self.tx.set_aside_tries += saved.len();
        let r = body(self);
        self.tx.set_aside_tries -= saved.len();
        self.tx.used_tries = saved;
        r
    }

    /// Whether the innermost TryFunction whose result is used runs in the transaction world of the running code, not around a run that
    /// started a world of its own.
    pub(crate) fn used_try_in_this_world(&self) -> bool {
        (self.tx.used_tries.last()).is_some_and(|t| t.world == self.tx.tx_world)
    }

    /// Whether a TryFunction whose result is used is running, also one `outside_used_tries` set aside: it still traps
    /// an error raised inside (a TestPage action or a report merger subscriber called from it).
    pub(crate) fn used_try_running(&self) -> bool {
        !self.tx.used_tries.is_empty() || self.tx.set_aside_tries > 0
    }

    /// `Codeunit.Run(id)` in its statement form, as the test runner's own AL code calls it (an error is not trapped).
    pub fn run_codeunit_by_id(&mut self, id: u32) -> Result<(), Signal> {
        let n = i32::try_from(id).map_err(|_| Signal::unsupported(format!("codeunit id {id} out of range")))?;
        self.codeunit_run(ids::CODEUNIT_RUN_3, None, &[Value::Integer(n)], false)
            .map(|_| ())
    }

    /// `Codeunit.Run`: `Codeunit.Run#1` is the instance form, `#3` the static form by id. The
    /// call is guarded when its result is used (`ret_used`).
    pub(crate) fn codeunit_run(
        &mut self,
        id: al_ir::BuiltinId,
        receiver: Option<Value>,
        args: &[Value],
        guarded: bool,
    ) -> Result<Value, Signal> {
        self.note_run_form(id, args.len());
        if let Some(tally) = self.pages.action_tally.as_mut() {
            tally.note_codeunit_run();
        }
        // Only the guarded form is pinned inside a page background worker
        // (corpus:"Test Page BgTask Tx Tests"/RunPageBackgroundTask_WorkerIsOutsideCallersWriteTransaction).
        if !guarded {
            self.bg_refuse_transaction_call("Codeunit.Run")?;
        }
        let (inst, record_arg) = match (id, receiver) {
            (ids::CODEUNIT_RUN_1, Some(Value::Codeunit(rc))) => (self.shared_instance(rc), args.first()),
            (ids::CODEUNIT_RUN_3, None) => {
                let Some(Value::Integer(n)) = args.first() else {
                    return unsupported("Codeunit.Run with an id that is not an integer");
                };
                let id = u32::try_from(*n).ok();
                let Some(object) = self.engine.compiled_codeunit(id) else {
                    // A codeunit of a dependency app that nothing reached is not compiled (ADR-013);
                    // BC has it, so this is not the missing-object error. (With no compiled codeunit of the id, the
                    // first codeunit object of the id is a shell.)
                    if self.engine.codeunit_object(id).is_some() {
                        return unsupported(format!(
                            "Codeunit.Run of codeunit {n}, which belongs to a dependency app and was not compiled (no code the workspace reaches uses it)"
                        ));
                    }
                    // The object is resolved before the run begins, so the guarded form raises
                    // too (corpus:"Test Codeunit Run Missing"). Text and code:
                    // corpus:"Probe Codeunit Run Texts"/CodeunitRun_MissingId_TextShapeAndCode, corpus:"Probe Codeunit Run Texts"/CodeunitRun_MissingId_Guarded_SameCode.
                    return Err(self.missing_object_of_run(
                        crate::missing_object::RunById::CodeunitRun { guarded },
                        i64::from(*n),
                        args.len(),
                    ));
                };
                let fresh = self.instance(object);
                (self.shared_instance(fresh), args.get(1))
            }
            (other, _) => return unsupported(format!("builtin {other} with this receiver")),
        };
        let object = inst.borrow().object as usize;
        // A codeunit with no OnRun still runs (and its properties count): `--affected` notes it as entered.
        self.note_entered(object);
        let engine = self.engine.clone();
        let obj = &engine.program.objects[object];
        let has_property = |name: &str| obj.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(name));

        // The nested-run refusal comes from the platform before the run begins, so the guarded
        // form does not trap it (codeunits/TestCodeunitRunNestedTestCodeunit.al:
        // CodeunitRun_TestCodeunitFromTest_Guarded_StillThrows, ...VariableFromTest_Throws).
        let is_test = obj
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Test"));
        if is_test && self.in_test_codeunit {
            return Err(nested_test_codeunit(crate::object_ids::declared_id(obj.id)?, &obj.name));
        }
        // ADR-066 decision 1: from a test runner codeunit's OnRun, the run of a test codeunit is the test runner's
        // (al-testrun), when one is installed.
        if is_test {
            if let Some(result) = self.run_for_runner(object, guarded) {
                return result;
            }
        }
        // Codeunit.Run of a codeunit with Subtype = Upgrade fails before it runs, with or without upgrade triggers
        // (corpus:"LT P Upgrade Triggers"/PUpgrade_RunWithTriggers line 121, PUpgrade_RunWithoutTriggers line 134; both by id).
        if obj
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("Upgrade"))
        {
            return Err(al_error_code(
                &format!(
                    "Upgrade codeunit '{}' cannot be invoked outside the schema synchronization process.",
                    crate::object_ids::declared_id(obj.id)?
                ),
                "UpgradeCodeunitOnRunCall",
            ));
        }
        // A record passed to a codeunit without TableNo is not touched
        // (corpus:"Test Codeunit Run Contracts"/Codeunit_Run_WithRecord_PassesRecord).
        //
        // A codeunit with TableNo reads the record as its Rec
        // (corpus:"TPAROK Tests"/ProbeControlEachTargetRecordsItsOwnExecution,
        // corpus:"TPAROK Tests"/ProbeControlEachTargetRecordsItsOwnExecution, reads Rec.Descr in OnRun). The record is passed by reference: a change OnRun
        // makes to Rec reaches the caller's variable, in the guarded and the statement form
        // (corpus:"Probe Codeunit Run Texts"/CodeunitRun_TableNoCodeunit_RunReceivesTheCallersRecord, corpus:"Probe Codeunit Run Texts"/AutoRollback_Test01_ClearsTheFixture). What Rec holds when no record is passed is not pinned and is refused
        // before the run (docs/probes-needed.md).
        let mut record_ref_row = None;
        let mut caller_rec = None;
        let mut body_rec = None;
        if has_property("TableNo") {
            let Some(slot) = obj.rec_slot else {
                return unsupported(format!(
                    "Codeunit.Run of {} (its TableNo table is outside the workspace)",
                    obj.name
                ));
            };
            // A Variant that holds an open RecordRef: Rec is the RecordRef's row with its filters, and a change OnRun makes reaches
            // the RecordRef (corpus:"LT RRVar To Record", QP_CodeunitRun_* tests; it
            // compiles, a RecordRef itself does not: must-not-compile 1786/1787). Microsoft's Batch Processing Mgt. passes one.
            // Anything else a Variant holds (an unopened RecordRef included) is not pinned.
            if let Some(v) = record_arg {
                if !matches!(v, Value::Record(_)) {
                    let rr = match v {
                        Value::Library(_, l) => match &*l.borrow() {
                            al_builtins::value::LibraryValue::RecordRef(rs) => Some(rs.clone()),
                            _ => None,
                        },
                        _ => None,
                    };
                    match rr {
                        Some(rs) => record_ref_row = Some(Value::Record(rs)),
                        None => {
                            let what = match v {
                                Value::Library(n, _) if n.eq_ignore_ascii_case("RecordRef") => {
                                    "a RecordRef that is not open".to_string()
                                }
                                other => format!("a {}", crate::value_kind(other)),
                            };
                            return unsupported(format!(
                                "Codeunit.Run of {} (TableNo) with a Variant that holds {what} (what Rec holds is not pinned)",
                                obj.name
                            ));
                        }
                    }
                }
            }
            let record_arg = record_ref_row.as_ref().or(record_arg);
            // Without a record Rec is a blank record; a temporary one is handed over by reference like any other
            // (corpus:"PA Misc Contracts"/CodeunitRun_TableNo_NoRecord, CodeunitRun_TableNo_TemporaryRecord).
            self.ensure_initialized(&inst);
            // A record of another table fails before the run, and the guarded form does not trap it
            // (session-system/isolated-storage/CuWriteTxTests.al:203-233, codeunits/TestCodeunitRunErrorTextsAndModels.al:273-297).
            if let (Some(Value::Record(rc)), Value::Record(own)) = (record_arg, &inst.borrow().globals[slot]) {
                let (given, wanted) = (rc.borrow().table as usize, own.borrow().table as usize);
                if given != wanted {
                    let id = |o: usize| crate::object_ids::declared_id(engine.program.objects[o].id);
                    return Err(al_error_code(
                        &format!(
                            "Record({}) is not compatible with Codeunit.Run(Record({})).",
                            id(given)?,
                            id(wanted)?
                        ),
                        "InvalidType",
                    ));
                }
            }
            if let Some(Value::Record(rc)) = record_arg {
                inst.borrow_mut().globals[slot] = Value::Record(rc.clone());
            }
            if guarded {
                caller_rec = crate::run_restore::caller_record(record_arg);
                body_rec = record_ref_row.is_none().then(|| record_arg.cloned()).flatten();
            }
        }

        if guarded {
            // The guarded form needs a transaction world of its own, which BC refuses to open
            // while the caller holds an uncommitted write
            // (corpus:"Test Codeunit Run Write Tx"/GuardedRun_WithUncommittedWrite_IsRefused_AndCodeunitNeverRuns).
            // (in_write_transaction is false in a page background worker.)
            if self.in_write_transaction()? {
                // The same refusal under AutoRollback, and inside a TryFunction, which traps it
                // and returns false (corpus:"Probe Codeunit Run Texts"/CodeunitRun_GuardedWithPendingWrite_FullTextAndCode, corpus:"Probe Codeunit Run Texts"/CodeunitRun_GuardedOfCodeunitWithoutOnRun_WithPendingWrite_IsRefusedLikeAnyOther, corpus:"Probe Codeunit Run Texts"/CodeunitRun_GuardedOfCodeunitWithoutOnRun_NoPendingWrite_ReturnsTrue, corpus:"Probe Codeunit Run Texts"/CodeunitRun_GuardedInsideTryFunction_NoPendingWrite_ReturnsTrue, corpus:"Probe Codeunit Run Texts"/CodeunitRun_GuardedInsideTryFunction_WithPendingWrite_TryFunctionFailsWithTheRefusal, corpus:"Probe Codeunit Run Texts"/TryGuardedRun, corpus:"Probe Codeunit Run Texts"/CodeunitRun_MissingId_TextShapeAndCode and
                // corpus:"Probe Codeunit Run Texts"/AutoRollback_Test03_SuccessfulGuardedRun_WritesWithoutCommitting, corpus:"Probe Codeunit Run Texts"/AutoRollback_Test04_SuccessfulGuardedRun_RowSurvivesTheTestBoundary). With a Consistent(false) mark it is refused (consistent_marks.rs).
                self.refuse_write_and_mark_at_run_start()?;
                return Err(self.guarded_run_stopped());
            }
        }

        // A run ends the moment an Update report without its request page is measured at (`OpenTx::moment`).
        self.tx.open.moment = None;
        let on_run = obj
            .routines
            .iter()
            .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"));
        self.raise_held_mark_at_run_start(id, guarded, on_run.is_some(), has_property("TableNo"), record_arg)?;
        // A codeunit without an OnRun runs as a no-op and succeeds
        // (corpus:"Test Language Edge Cases"/CodeunitRun_Success_ReturnsTrue,
        // corpus:"Test Codeunit Run Contracts"/Codeunit_Run_SetsErrorTextOnFailure).
        self.note_sequence_tx_run(true, on_run.is_none());
        let Some(on_run) = on_run else {
            self.note_run_without_on_run();
            return Ok(if guarded { Value::Boolean(true) } else { Value::Null });
        };

        // Codeunit.Run begins a transaction of its own, so a write is allowed inside it even
        // under TransactionModel::None, and the transaction ends with the run
        // (codeunits/TestWriteTxTestBoundary.al:Test10_ARunCodeunitMayWriteUnderNone).
        // So it is in the own code of a request page handler: the run's row stays when the handler's own write is refused later
        // (corpus PR 2472, ReportSnapshotWritePlaces.al: Snapshot_Handler_CodeunitRunThenInsert_*).
        let from_handler = self.in_request_handler();
        let began_world = from_handler || self.no_transaction();
        let marks_before = if guarded { self.mark_snapshot() } else { Vec::new() };
        let commits_before = self.commits;
        let run_arg = RunArg::of(record_arg, &self.engine.field_facts, &self.engine.tables);
        let arg_record = guarded.then(|| ArgRecord::of(record_arg)).flatten();
        self.tx.tx_world += 1;
        if let Some(t) = self.tx.used_tries.last_mut() {
            t.runs += 1;
        }
        if guarded {
            self.tx.guarded_runs.push(self.call_stack.len());
        }
        self.guarded_body_begin(guarded, id == ids::CODEUNIT_RUN_3, body_rec.as_ref());
        // A test runner codeunit's OnRun under an installed host: its test codeunit runs go to the host (ADR-066).
        let runner = self.has_test_codeunit_host()
            && obj
                .properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("Subtype") && v.trim().eq_ignore_ascii_case("TestRunner"));
        if runner {
            self.runner_log_other_step(NotKept::TestRunnerRun);
            self.enter_test_runner(object, inst.clone());
        }
        let caller_frame = self.frames.len();
        let result = self.call_as(crate::EffectRole::OnRun, object, on_run, inst, Vec::new());
        self.note_sequence_tx_run(false, true);
        if runner {
            self.leave_test_runner();
        }
        let body = if guarded {
            self.tx.guarded_runs.pop();
            self.tx.guarded_bodies.pop()
        } else {
            None
        };
        if let Some(t) = self.tx.used_tries.last_mut() {
            t.runs -= 1;
        }
        self.tx.tx_world -= 1;
        self.tx.steps = TxSteps::Other;
        // What the run does with Consistent(false) marks as it ends (consistent_marks.rs); an inner refusal keeps its own reason.
        if let Some(end) = RunEnd::of(&result).filter(|_| guarded && self.pages.bg_worker.is_none()) {
            let start = RunStart {
                marks: &marks_before,
                commits: commits_before,
                arg: run_arg,
                arg_record: arg_record.as_ref(),
                marks_dropped_inside: body.as_ref().is_some_and(|b| b.marks_dropped_inside),
                drop_cells: body.as_ref().map_or(DropCells::No, |b| b.drop_cells),
                runs_inside: body.as_ref().is_some_and(|b| b.runs_inside),
                marker_uses: body.as_ref().map_or(MarkerUses::NONE, |b| b.marker_uses),
                microsoft_code_only: body.as_ref().is_some_and(|b| b.microsoft_code_only),
                other_uses: body.as_ref().map(|b| &b.other_uses),
                lifted: body.as_ref().map_or(&[], |b| b.lifted.as_slice()),
                caller_frame,
                run_object: object,
            };
            if let Some(e) = self.guarded_run_end_marks(start, end)? {
                return Err(e);
            }
        }

        match result {
            Ok(_) if guarded => {
                // A successful guarded run commits its own transaction
                // (corpus:"Test Codeunit Run Write Tx"/GuardedRun_LeavingUncommittedWrite_CommitsItWithTheRunsOwnTransaction).
                // Under AutoRollback it commits too: the run's row survives the test, and only the
                // test's own writes roll back (corpus:"Probe Codeunit Run Texts":
                // 247-275, AutoRollback_Test03/Test04).
                // The refusal above guarantees nothing of the test's own is pending here.
                //
                // In a page background worker the run's transaction is the worker's own and holds
                // no change, so there is nothing to commit: the caller's pending rows stay pending
                // (corpus:"Test Page BgTask Tx Tests"/RunPageBackgroundTask_WorkerCommitLeavesCallersRowsUncommitted).
                // A duplicate-key Insert that was deferred comes out of that commit: the run fails with its error
                // (corpus:"LT XpT Import Basic"/Import_DuplicateKeyExisting, through a guarded run).
                if let Some(d) = self.tx.open.deferred_insert.take() {
                    let mut e = Box::new(d.error);
                    self.add_top_frame(&mut e);
                    if self.pages.bg_worker.is_none() {
                        self.rollback_failed_commit();
                    }
                    // No cell of `runner_rollback::statements_kept` has a run that fails at its commit.
                    self.catch_error(*e, TrappedBy::FailedCommit)?;
                    if let Some(c) = caller_rec.take() {
                    self.restore_caller(c);
                }
                    return Ok(Value::Boolean(false));
                }
                if self.pages.bg_worker.is_none() {
                    self.commit_as(crate::CommitBy::GuardedRun);
                }
                Ok(Value::Boolean(true))
            }
            Ok(_) => {
                if began_world {
                    if from_handler && self.in_write_transaction()? {
                        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RequestPageHandlerNoTransaction);
                    }
                    self.refuse_inconsistent_end("Codeunit.Run")?;
                    self.commit_as(crate::CommitBy::Other);
                }
                Ok(Value::Null)
            }
            // A guarded run traps a TryFunctionWrite error from its OnRun: false, the error text and code set, the run's rows
            // undone (errors/Y68Small.al:221-225, 249-267). Where the error text is not pinned (the scope
            // name), it is not trapped here.
            Err(Signal::Error(e)) if guarded && e.code == TRY_FUNCTION_WRITE && al_builtins::native::text_unpinned(&e) => {
                Err(Signal::Unsupported(
                    "a guarded Codeunit.Run whose run fails with TryFunctionWrite and an unpinned scope name (not pinned)"
                        .into(),
                ))
            }
            // The license error of a Device Insert is not trapped (corpus:"LT PT OnPrem Tables"/Device_InsertModifyDelete).
            Err(Signal::Error(e)) if guarded && e.message == crate::records::DEVICE_LICENSE_ERROR => {
                Err(Signal::Error(e))
            }
            Err(Signal::Error(mut e)) if guarded => {
                self.trap_in_guarded_run(&mut e);
                // The run's writes since its last Commit are undone, the error becomes the last
                // error and the call returns false (corpus:"Test Codeunit Run Guard"/GuardedRun_TrapsInnerError_ReturnsFalse,
                // :GuardedRun_InstanceForm_CommitThenError_KeepsCommittedRowOnly).
                // (Nothing to undo in a page background worker: the caller's rows are not its own.)
                if self.pages.bg_worker.is_none() {
                    self.guarded_run_rollback(&e, body)?;
                }
                self.catch_error(*e, TrappedBy::GuardedRun)?;
                if let Some(c) = caller_rec.take() {
                    self.restore_caller(c);
                }
                Ok(Value::Boolean(false))
            }
            // An unguarded run lets the error through (:UnguardedRun_PropagatesInnerError).
            Err(other) => Err(other),
        }
    }

    /// Refuses a write to a persistent table while the test body has no transaction. Only
    /// `Insert` is pinned (codeunits/TestWriteTxTestBoundary.al:Test09_NoneTestCannotWriteDirectly);
    /// the other writes are refused as unsupported rather than given a guessed outcome.
    pub(crate) fn gate_write(&self, method: RecordOp) -> Result<(), Signal> {
        if !self.no_transaction() && !self.request_handler_refuses_write(method) {
            return Ok(());
        }
        if method == RecordOp::Insert && self.isolated_subscriber_in_used_try() {
            return Ok(());
        }
        match method {
            RecordOp::Insert
            | RecordOp::Modify
            | RecordOp::Delete
            | RecordOp::DeleteAll
            | RecordOp::ModifyAll
            | RecordOp::Rename
            | RecordOp::Truncate => Err(no_transaction_error()),
            m => unsupported(format!(
                "{} under TransactionModel::None (the refusal is not pinned)",
                m.name()
            )),
        }
    }

    /// Runs a TestPage operation. A page begins a transaction of its own, so under
    /// `TransactionModel::None` its writes are allowed and the transaction ends with the
    /// operation (codeunits/TestWriteTxTestBoundary.al:Test13, Test13c, Test13d). That each
    /// operation, not the whole open-to-close sequence, ends it is an assumption
    /// (docs/probes-needed.md).
    pub(crate) fn in_page_transaction<T>(
        &mut self,
        body: impl FnOnce(&mut Session) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let began_world = self.no_transaction();
        self.tx.tx_world += 1;
        let r = body(self);
        self.tx.tx_world -= 1;
        if began_world && r.is_ok() {
            self.refuse_inconsistent_end("A TestPage operation")?;
            self.commit_world();
        }
        r
    }

    /// The transaction of an isolated event's subscriber that raised is gone with its writes (corpus
    /// al-language/codeunits/TestIsolatedEventSubscriberError.al:47, asserted :56), and so are its writes of demo tables
    /// (al-runner issue 9277). The store, the demo rows and the tasks are put back as `restored` holds them: the save at the last Commit
    /// that ran while the subscriber ran, or at its start (`Session::isolated_subscriber_restore`).
    ///
    /// This end does not pass [`Session::note_tx_end`]: it tells only the record events (al-runner issue 10894 part 3) and
    /// the Restarts ([`Session::note_restarts_rolled_back`]), so `tx_log` and `settle_tx_changes` see what they saw before. It is the one transaction end outside that owner, the gap
    /// ADR-087 names as risk 2 ("an effect that does not reach the log"); moving it there belongs to ADR-087.
    pub(crate) fn undo_isolated_subscriber(&mut self, restored: crate::isolated_commit::Saved, phase: TxPhase) {
        let (store, demo_written, tasks, isolated) = restored;
        self.store = store;
        if let Some(isolated) = isolated {
            self.isolated_storage = isolated;
        }
        self.tasks.put_back(tasks);
        self.demo_written.put_back(demo_written);
        self.tx.phase = phase;
        // What the subscriber called says nothing about the calls that set the caller's phase.
        self.note_other_tx_call();
        self.note_restarts_rolled_back();
        self.cap_tx_end(crate::TxEndOp::Rollback, Some(crate::TxEndBy::IsolatedSubscriber));
    }

    /// Before a step of OnCompanyOpenCompleted in the company the test session opens: unlike OnCompanyOpen's
    /// subscribers, which share one transaction and its type, it starts with no write transaction, no lock, no started
    /// transaction and the type UpdateNoLocks, what was pending committed (corpus-pr2655:"LT COS Tests", assumption
    /// `company-open-pending-transaction`).
    pub fn commit_before_completed_step(&mut self) {
        use al_builtins::assumptions::{Assumption, assume};
        if self.tx.phase == TxPhase::Write || self.tx.open.locks.any() {
            assume(Assumption::CompanyOpenPendingTransaction);
            self.commit_transaction();
        }
        // A read alone leaves nothing to commit: only the start it made ends.
        self.tx.open.read_started = false;
        if self.tx.transaction_type != crate::transaction_type::TRANSACTION_TYPE_UPDATE_NO_LOCKS {
            self.set_company_open_type(crate::transaction_type::TRANSACTION_TYPE_UPDATE_NO_LOCKS);
        }
    }

    /// A Codeunit.Run begins: `id` with `args` arguments.
    fn note_run_form(&mut self, id: al_ir::BuiltinId, args: usize) {
        self.runner_log_run();
        self.tx.static_run = id == ids::CODEUNIT_RUN_3 && args == 1;
    }

    /// A codeunit without an OnRun ran: no cell of `runner_rollback::statements_kept` or of the transaction types has one.
    fn note_run_without_on_run(&mut self) {
        self.runner_log_other_step(NotKept::RunWithoutOnRun);
        self.tx.steps = TxSteps::Other;
    }

    /// Makes every change so far durable (and a Truncate of this transaction final).
    pub fn commit_transaction(&mut self) {
        // The commit is no step of the test: a test's end asks what ran before it (`Session::note_type_left`).
        let steps = self.tx_steps();
        self.note_commit_for_version_entries();
        self.note_row_locks_commit();
        self.note_commit_for_query_cache();
        self.guarded_body_commit();
        self.send_pending_inserts();
        self.send_queues_at_commit();
        let before = self.store.change_counter();
        al_data::Store::commit(&mut self.store);
        self.effect_log.tx_end(true, before, self.store.change_counter());
        self.crm_committed();
        self.commits += 1;
        self.bg_note_commit();
        self.sequence_tx_commit();
        self.note_tx_end(true);
        self.sql.committed();
        self.truncate_undo.clear();
        // Rows at or below this rowversion are durable: a buffer older than one of them is stale.
        self.tx.committed_row_version = self.next_row_version;
        self.note_restamped_committed();
        // A transaction a lock opened counts as one that wrote: MinimumActiveRowVersion after it is not pinned.
        self.tx.last_commit_wrote = self.tx.phase == crate::transactions::TxPhase::Write
            || self.tx.open.locks.lock_tx
            || self.refused_line_save_open();
        self.tx.last_commit = Some(crate::state::LastCommit {
            ended: self.tx.ended + 1,
            statement: false,
            writes: std::mem::take(&mut self.tx.open.writes),
        });
        self.end_open_transaction();
        self.set_tx_steps(steps);
        self.tx.runner_tx_rolled_back = false;
        self.tx.rolled_back = false;
        self.tx.rollback_unpinned = None;
        self.tx.rollback_kind = None;
        self.isolated_committed = self.isolated_storage.clone();
        self.demo_written.commit();
        self.pages.saved_values_committed = self.pages.saved_values.clone();
        self.tasks.commit();
        let removed = std::mem::take(&mut self.media_removed.0);
        self.media_removed.1.extend(removed);
    }
}

/// The `Subtype` an object with these properties declares, trimmed; `None` when it declares none.
pub(crate) fn declared_subtype(properties: &[(String, String)]) -> Option<&str> {
    properties
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case("Subtype"))
        .map(|(_, v)| v.trim())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_transaction_model_attribute_names_its_model() {
        // The three models the corpus uses (corpus:"Test TxModel AutoRollback", corpus:"Test Write Tx Test Boundary").
        assert_eq!(
            TxModel::from_attribute("[TransactionModel(TransactionModel::AutoCommit)]"),
            Some(TxModel::AutoCommit)
        );
        assert_eq!(
            TxModel::from_attribute("[TransactionModel(TransactionModel::AutoRollback)]"),
            Some(TxModel::AutoRollback)
        );
        assert_eq!(
            TxModel::from_attribute("[TransactionModel(TransactionModel::None)]"),
            Some(TxModel::None)
        );
        assert_eq!(
            TxModel::from_attribute("[transactionmodel(transactionmodel::autorollback )]"),
            Some(TxModel::AutoRollback)
        );
        // Anything else, or no member at all, is not a model.
        assert_eq!(
            TxModel::from_attribute("[TransactionModel(TransactionModel::Other)]"),
            None
        );
        assert_eq!(TxModel::from_attribute("[TransactionModel]"), None);
    }

    #[test]
    fn a_commit_behavior_attribute_names_ignore_or_error_only() {
        assert_eq!(
            CommitBehavior::from_attribute("[CommitBehavior(CommitBehavior::Ignore)]"),
            Some(CommitBehavior::Ignore)
        );
        assert_eq!(
            CommitBehavior::from_attribute("[CommitBehavior(CommitBehavior::Error)]"),
            Some(CommitBehavior::Error)
        );
        assert_eq!(
            CommitBehavior::from_attribute("[CommitBehavior(CommitBehavior::Allow)]"),
            None
        );
        assert_eq!(CommitBehavior::from_attribute("[CommitBehavior]"), None);
    }
}

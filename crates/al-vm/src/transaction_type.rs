//! `Database.CurrentTransactionType`: the session's transaction type, what a set does at each point of a transaction, what a
//! Commit and the start of a test method do to it, and what the type rests on when no corpus case pins it
//! (`TxState::type_origin`). The Update report decision that reads it lives in `reports/transaction_world.rs`.
//! Entry points: `current_transaction_type` (from `sessionops.rs`), `transaction_type_seen` (every reader of the type).

use crate::globaltriggers::GlobalOp;
use crate::reports::transaction_world::Moment;
use crate::transactions::{TxPhase, al_error_code};
use crate::{Session, Signal, TxModel};
use al_builtins::assumptions::Assumption;
use al_builtins::native::unsupported;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;

/// `TxState::transaction_type` of a session's start: the TransactionType member UpdateNoLocks
/// (corpus:"Probe System Enum Members").
pub(crate) const TRANSACTION_TYPE_UPDATE_NO_LOCKS: i32 = 0;
/// The other members of TransactionType (corpus:"Probe System Enum Members"/TransactionType_MembersAndOrdinals).
const UPDATE: i32 = 1;
const SNAPSHOT: i32 = 2;
const BROWSE: i32 = 3;
const REPORT: i32 = 4;

/// The read of the cells at a type that does not write: `if Row.FindFirst() then;` on a record without a filter.
const FIND_AS_CONDITION: TxSteps = TxSteps::Find {
    used: true,
    filtered: false,
};

/// The members of the TransactionType option, by ordinal.
fn type_members() -> std::sync::Arc<[String]> {
    al_builtins::sysenum::option_members("TransactionType")
        .expect("a system option")
        .into()
}

/// The error of a set to `new` in a transaction that has started at `from`.
fn cannot_change_type(from: i32, new: i32) -> Signal {
    let members = type_members();
    let name = |t: i32| members.get(t as usize).cloned().unwrap_or_default();
    al_error_code(
        &format!(
            "The transaction type cannot be changed after a transaction has started.\\\\A transaction starts when the first database operation, such as FIND, NEXT, INSERT, DELETE, MODIFY, SUM, or COUNT, is run.\\\\The error occurred because the transaction type was changed from {} to {}.",
            name(from),
            name(new)
        ),
        "DB:CannotChangeTransactionType",
    )
}

/// What the session's transaction type rests on when no corpus case pins it (`TxState::type_origin`). The default: a pinned
/// value.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub(crate) struct TypeOrigin {
    /// The assumptions the value went through, every one of them (a carried type a Commit then kept rests on both).
    pub(crate) marks: al_builtins::assumptions::HitBits,
    /// How far the running test method is in the statements of the cells that leave a type ([`Session::note_type_left`]).
    pub(crate) way: TypeWay,
}

/// The statements of corpus:"TxU Type Next Test" that leave a type to the next test method, each in the code of the test and outside
/// an asserterror, with no step between them.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub(crate) enum TypeWay {
    /// Statements no cell has, or no test method runs.
    #[default]
    Other,
    /// The test method began.
    Started,
    /// Its first step was a Commit.
    Committed,
    /// A set followed it.
    Set,
    /// A Commit after that set to Snapshot and one FindFirst as a condition.
    SnapshotKept,
}

/// What ran since the last Commit statement or the test method's start (`TxState::steps`): each state is the exact calls of a
/// pinned cell, and everything else is `Other`. A read counts in the form of its cells (`used`: its result is used, `filtered`:
/// on a record with a filter), a write as a statement.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub(crate) enum TxSteps {
    /// Calls no cell has, or the start was not seen: a rollback, a report, a Codeunit.Run that ended, a builtin that needs the
    /// session ([`Session::note_other_tx_call`]), a database call of a trigger or a subscriber.
    #[default]
    Other,
    Nothing,
    Find {
        used: bool,
        filtered: bool,
    },
    Get,
    FindSet,
    /// A FindSet and its Next calls.
    FindSetNext,
    Count,
    CountIsEmpty,
    Insert,
    TwoInserts,
    InsertGet,
    GetInsert,
    Modify,
    Delete,
    /// An Update report that entered no transaction world, with nothing before it.
    UpdateReport,
    /// A run of [`AfterReport::Later`] that has made no step yet.
    InPlainReport,
}

impl TxSteps {
    /// The steps after a call of `method` in the code of the test.
    fn then(self, method: RecordOp, used: bool, filtered: bool) -> TxSteps {
        use TxSteps::{Count, CountIsEmpty, FindSet, FindSetNext, Get, Insert, Nothing};
        match (self, method, used, filtered) {
            (Nothing, RecordOp::FindFirst, ..) => TxSteps::Find { used, filtered },
            (Nothing, RecordOp::Get, false, false) => Get,
            (Nothing, RecordOp::FindSet, true, true) => FindSet,
            (FindSet | FindSetNext, RecordOp::Next, true, true) => FindSetNext,
            (Nothing, RecordOp::Count, true, true) => Count,
            (Count, RecordOp::IsEmpty, true, true) => CountIsEmpty,
            (Nothing, RecordOp::Insert, false, false) => Insert,
            (Insert, RecordOp::Insert, false, false) => TxSteps::TwoInserts,
            (Insert, RecordOp::Get, false, false) => TxSteps::InsertGet,
            (Get, RecordOp::Insert, false, false) => TxSteps::GetInsert,
            (Nothing, RecordOp::Modify, false, false) => TxSteps::Modify,
            (Nothing, RecordOp::Delete, false, false) => TxSteps::Delete,
            _ => TxSteps::Other,
        }
    }
}

/// What a report that runs does to the type, the steps and the moment (`TxState::after_report`, [`Session::with_type_of_report`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub(crate) enum AfterReport {
    #[default]
    Nothing,
    /// A report that sets the type ([`Session::later_report_sets_type`]), with the moment it runs at when it is the first step
    /// of the code of the test there.
    Later(Option<Moment>),
    /// [`TxSteps::UpdateReport`].
    UpdateReport,
}

/// What tells a record call written in the test from one the platform makes for it (a page, an XmlPort, a TableRelation check): no
/// cell has those.
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct OwnCalls {
    /// The count of store operations after the last step `TxState::steps` knows of.
    ops: u64,
    /// The record method AL code calls now, until [`Session::tx_call_begins`] takes it.
    al_call: Option<RecordOp>,
    /// The record method that runs is that one.
    running: bool,
    /// Routine calls made to ask the global trigger setup in it ([`Session::global_setup`]).
    asked: u64,
}

/// A test method that ended, taken before the test runner's step after it (`TxState::left`). The default: one that did not begin.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub(crate) struct TypeLeft {
    model: TxModel,
    /// The type it left and what it rests on, when it ended as the cells do.
    pinned: Option<(i32, TypeOrigin)>,
}

/// Which database calls ran in the open transaction (`OpenTx::calls`): whether a CurrentTransactionType set after them is the
/// cell of corpus:"TxS Set After Call". Only a transaction seen from its start to the set, with the one call of the cells and
/// nothing else that may have reached the database, is [`TxCalls::Cell`]. Two things tell that something else ran: the count of
/// store operations of the thread (`al_data::memory::store_ops`), and a call of a builtin that needs the session, whatever it does
/// (`Session::note_other_tx_call`: a number sequence, the isolated storage, a query). Outside the call the count must not move (a
/// TableRelation check, a page), and the call itself is exactly one operation: a read that reads more inside the call (a FlowField
/// it filters on or calculates) is another call.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub(crate) enum TxCalls {
    /// Something else than the call of the cells ran, or the transaction's start was not seen.
    #[default]
    Other,
    /// Nothing ran since the transaction began at this count of store operations: a Commit statement or a test's start.
    Started(u64),
    /// The call of the cells is running, on this table (object index).
    InCell(u32),
    /// The one call the cells write or read with ran on this table, and ended at this count of store operations: an Insert or a
    /// FindFirst statement without RunTrigger on a record variable of an application table with nothing set on it, no filter
    /// either (corpus:"TxS Set After Call"/SetAfterCall).
    Cell { table: u32, ops: u64 },
}

impl TxCalls {
    /// A transaction that begins now.
    pub(crate) fn started() -> TxCalls {
        TxCalls::Started(al_data::memory::store_ops())
    }
}

/// The start of a record method ([`Session::tx_call_begins`]).
#[derive(Clone, Copy)]
pub(crate) struct TxCallStart {
    /// The serial of the last routine call.
    serial: u64,
    /// The count of store operations.
    ops: u64,
    /// AL code calls it.
    own: bool,
}

impl Session {
    /// Something that is not the call of the cells of corpus:"TxS Set After Call" ran and may have reached the database.
    pub(crate) fn note_other_tx_call(&mut self) {
        self.tx.open.calls = TxCalls::Other;
        self.tx.open.quiet_since = None;
        self.tx.steps = TxSteps::Other;
    }

    /// A builtin that needs the session runs: a step of no cell but for CompanyName after an Insert under AutoRollback
    /// (corpus:"LT DB Duplicate Buffer"/TxAutoRollback_DupThenCommit and TxAutoRollback_SqlRangeDateThenCommit).
    pub(crate) fn note_session_step(&mut self, id: al_ir::BuiltinId) {
        use al_builtins::builtin_id::ids::{DATABASE_COMPANYNAME_1, DATABASE_USERID_1};
        let (steps, quiet_since) = (self.tx_steps(), self.tx.open.quiet_since);
        self.note_other_tx_call();
        if matches!(id, DATABASE_COMPANYNAME_1 | DATABASE_USERID_1)
            || crate::sessionops::number_sequence_method(id).is_some()
        {
            self.tx.open.quiet_since = quiet_since;
        }
        if id == DATABASE_COMPANYNAME_1
            && self.tx_model == TxModel::AutoRollback
            && matches!(steps, TxSteps::Insert | TxSteps::TwoInserts)
        {
            self.set_tx_steps(steps);
        }
    }

    /// What ran since the last Commit statement or the test method's start: `Other` too when the store was asked outside the
    /// record calls of the test.
    pub(crate) fn tx_steps(&self) -> TxSteps {
        if self.tx.open.own_calls.ops == al_data::memory::store_ops() {
            self.tx.steps
        } else {
            TxSteps::Other
        }
    }

    /// The steps up to now are `steps`.
    pub(crate) fn set_tx_steps(&mut self, steps: TxSteps) {
        self.tx.steps = steps;
        self.tx.open.own_calls.ops = al_data::memory::store_ops();
    }

    /// AL code calls a record method (`al_record`).
    pub(crate) fn note_al_record_call(&mut self, method: Option<RecordOp>) {
        self.tx.open.own_calls.al_call = method;
    }

    /// A method of a page or a test page, or an XmlPort call, runs: a step of no cell, whatever it asks the database.
    pub(crate) fn note_page_or_xmlport_step(&mut self) {
        self.tx.open.quiet_since = None;
        self.tx.steps = TxSteps::Other;
    }

    /// Runs the ask of the global trigger setup: no step of the code that writes. The first writes of the cells ran with it
    /// (corpus:"TxF AssertErrorWrite Update"/AssertErrorWrite_SetUpdate_TakesEffect).
    pub(crate) fn beside_tx_steps<V>(&mut self, ask: impl FnOnce(&mut Self) -> V) -> V {
        let (steps, calls) = (self.tx_steps(), self.calls_made);
        let out = ask(self);
        self.set_tx_steps(steps);
        self.tx.open.own_calls.asked += self.calls_made - calls;
        out
    }

    /// A record method begins (`record_op_inner`); [`Self::tx_call_ends`] takes the answer.
    pub(crate) fn tx_call_begins(&mut self, method: RecordOp) -> TxCallStart {
        self.tx.steps = self.tx_steps();
        let calls = &mut self.tx.open.own_calls;
        calls.running = calls.al_call.take() == Some(method);
        calls.asked = 0;
        let own = calls.running;
        let ops = al_data::memory::store_ops();
        if matches!(self.tx.open.calls, TxCalls::Started(at) if at != ops) {
            self.note_other_tx_call();
        }
        TxCallStart {
            serial: self.calls_made,
            ops,
            own,
        }
    }

    /// Notes a database call of a record that is not temporary (`records/op_inner.rs`) before it sets the phase.
    pub(crate) fn note_tx_call(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        args: &[Value],
    ) {
        let cell = matches!(method, RecordOp::Insert | RecordOp::FindFirst)
            && args.is_empty()
            && !self.ret_used
            && self.tx.phase == TxPhase::Fresh
            && crate::records::plain_view(&rec.borrow())
            && rec.borrow().filters.is_empty()
            && !rec.borrow().read_isolation.found_for_update()
            && self.variable_of_application_table(t, rec);
        self.tx.open.calls = match self.tx.open.calls {
            TxCalls::Started(_) if cell => TxCalls::InCell(t.object),
            _ => TxCalls::Other,
        };
        // The code of the test calls it on a record variable, with no argument but the key of a Get, on a table without an
        // extension, and with nothing set on the record but a filter.
        let own = self.tx.open.own_calls.running
            && self.in_test_code()
            && self.report.report_running.is_empty()
            && args.len() == usize::from(method == RecordOp::Get)
            && crate::records::plain_view(&rec.borrow())
            && !rec.borrow().read_isolation.found_for_update()
            && self.variable_of_application_table(t, rec)
            && !self.extended(t.object as usize);
        let filtered = !rec.borrow().filters.is_empty();
        self.tx.steps = match own {
            true => self.tx.steps.then(method, self.ret_used, filtered),
            false => TxSteps::Other,
        };
    }

    /// The record method that began at `start` ends: the call of the cells is one store operation, runs no AL code and stores its
    /// row. An Insert whose error is deferred to a later statement (a duplicate key) stored none.
    pub(crate) fn tx_call_ends(&mut self, start: TxCallStart, done: bool) {
        if start.own {
            self.tx.open.own_calls.ops = al_data::memory::store_ops();
            // No cell runs AL code in a call but the ask of the global trigger setup.
            if self.calls_made != start.serial + self.tx.open.own_calls.asked {
                self.tx.steps = TxSteps::Other;
            }
        }
        if let TxCalls::InCell(table) = self.tx.open.calls {
            let ops = al_data::memory::store_ops();
            let stored = done && self.tx.open.deferred_insert.is_none();
            self.tx.open.calls = if stored && self.calls_made == start.serial && ops == start.ops + 1 {
                TxCalls::Cell { table, ops }
            } else {
                TxCalls::Other
            };
        }
    }

    /// Whether the cells' one call is all that ran in the open transaction up to now, on a table without a table extension (the
    /// table of the cells has none).
    fn only_the_cell_ran(&self) -> bool {
        matches!(self.tx.open.calls, TxCalls::Cell { table, ops }
            if ops == al_data::memory::store_ops() && !self.extended(table as usize))
    }

    /// Whether `rec` is a record variable (no RecordRef) of an application table: not a system or virtual table, not one of a
    /// table connection, and without an AutoIncrement field.
    fn variable_of_application_table(&self, t: &al_data::TableDef, rec: &crate::records::Rec) -> bool {
        let obj = &self.engine.program.objects[t.object as usize];
        let auto_increment = obj
            .table
            .as_ref()
            .is_some_and(|s| s.fields.iter().any(|f| f.auto_increment));
        !rec.borrow().crm && !self.through_recordref && obj.id.is_none_or(|id| id < 2_000_000_000) && !auto_increment
    }

    /// `Database.CurrentTransactionType`, read with no argument and set with one (corpus:"Probe System Enum Members":
    /// 60-161; TestClearAllTransactionTypeContracts.al:224-253):
    /// - a test starts as UpdateNoLocks, and a set before any database call takes effect;
    /// - a Commit keeps the type ([`Self::transaction_type_seen`]), and a set takes effect again;
    /// - once the transaction has started, [`Self::set_after_start`] says what a set does.
    pub(crate) fn current_transaction_type(&mut self, args: &[Value]) -> Result<Value, Signal> {
        use al_builtins::describe::Describe;
        let new = match args.first() {
            None | Some(Value::Null) => return Ok(Value::Option(self.transaction_type_seen()?, type_members())),
            Some(Value::Option(t, _)) => *t,
            Some(other) => return unsupported(format!("CurrentTransactionType set to {}", other.describe())),
        };
        // The steps before the set, for what it leaves to the next test method and for the report it may run in.
        let way = std::mem::take(&mut self.tx.type_origin.way);
        if self.tx.steps == TxSteps::InPlainReport {
            self.tx.steps = TxSteps::Other;
        }
        // After a Record.LockTable and no write, at UpdateNoLocks, the set is as after a write (`Self::set_after_lock`).
        // After another lock (corpus:"Test Codeunit Run Write Tx"/RN_ReadIsolation_WriteTransactionState) the set is not
        // pinned outside the company open (`Self::company_open_set`).
        let locked = self.tx.phase != TxPhase::Write && self.tx.open.locks.any();
        if let Some(done) = self.company_open_set(new) {
            self.moment_type_set(new, false);
            return done.map(|()| Value::Null);
        }
        let measured_lock =
            self.tx.open.only_lock_table() && self.tx.transaction_type == TRANSACTION_TYPE_UPDATE_NO_LOCKS;
        if locked && !measured_lock {
            return unsupported(
                "Database.CurrentTransactionType set after a locking ReadIsolation or a RecordRef.LockTable, or after a \
                 LockTable at another type than UpdateNoLocks (not pinned)",
            );
        }
        // At the start of a codeunit's first test method the test runner's transaction may have started (the description of
        // corpus pull request 1520): until a Commit or the rollback of an asserterror in the code of the test ends it, a set is
        // one after the start.
        let fresh = !locked && self.tx.phase == TxPhase::Fresh && !self.tx.open.runner_tx;
        // The set is a step of the moment an Update report is measured at (`OpenTx::moment`).
        self.moment_type_set(
            new,
            fresh || (!locked && self.tx.phase == TxPhase::Fresh && new == self.tx.transaction_type),
        );
        if fresh {
            // After the rollback of an asserterror in a codeunit's first test method the set takes effect as after a Commit
            // (`Self::runner_tx_ended_by_asserterror`).
            let mut marks = al_builtins::assumptions::HitBits::default();
            if self.tx.runner_tx_rolled_back {
                al_builtins::assumptions::assume(Assumption::FirstTestRollbackEndsRunnerTransaction);
                marks = marks.with(Assumption::FirstTestRollbackEndsRunnerTransaction);
            }
            self.set_type(new, marks);
            if way == TypeWay::Committed && self.tx_steps() == TxSteps::Nothing && self.outside_asserterror() {
                self.tx.type_origin.way = TypeWay::Set;
            }
            return Ok(Value::Null);
        }
        if locked {
            self.set_after_lock(new)?;
        } else {
            self.set_after_start(new)?;
        }
        Ok(Value::Null)
    }

    /// A set to `new` while the test session opens the company, after a read or a lock and no write (`None`: the rules
    /// of every other place decide). Measured by the cells of corpus-pr2655:"LT COS Tests", assumption
    /// `company-open-pending-transaction`:
    /// - the transaction has started after a locking ReadIsolation or a LockTable on a database table, and after a read
    ///   of [`Self::note_company_open_read`]. After every other read the set takes effect, any number of times;
    /// - started at UpdateNoLocks: Update and Snapshot raise, the others have no effect; at Update: UpdateNoLocks and
    ///   Browse have no effect; at Browse, Snapshot or Report: UpdateNoLocks and Update raise. No cell: `None`.
    fn company_open_set(&mut self, new: i32) -> Option<Result<(), Signal>> {
        let open = &self.tx.open;
        let pending = self.tx.phase == TxPhase::Read || (self.tx.phase == TxPhase::Fresh && open.locks.any());
        if !(self.opening_company && pending) {
            return None;
        }
        let from = self.tx.transaction_type;
        let started = open.locks.any() || open.read_started;
        let done = match (started, from, new) {
            (false, ..) => {
                self.set_company_open_type(new);
                Ok(())
            }
            (true, TRANSACTION_TYPE_UPDATE_NO_LOCKS, UPDATE | SNAPSHOT)
            | (true, BROWSE | SNAPSHOT | REPORT, TRANSACTION_TYPE_UPDATE_NO_LOCKS | UPDATE) => {
                Err(cannot_change_type(from, new))
            }
            (true, TRANSACTION_TYPE_UPDATE_NO_LOCKS, TRANSACTION_TYPE_UPDATE_NO_LOCKS | BROWSE | REPORT)
            | (true, UPDATE, TRANSACTION_TYPE_UPDATE_NO_LOCKS | BROWSE) => Ok(()),
            _ => return None,
        };
        al_builtins::assumptions::assume(Assumption::CompanyOpenPendingTransaction);
        Some(done)
    }

    /// The type the company open sets or resets to: only a reader of the type is flagged.
    pub(crate) fn set_company_open_type(&mut self, new: i32) {
        let marks = al_builtins::assumptions::HitBits::default().with(Assumption::CompanyOpenPendingTransaction);
        self.set_type(new, marks);
    }

    /// Sets the type, which rests on `marks` alone.
    fn set_type(&mut self, new: i32, marks: al_builtins::assumptions::HitBits) {
        (self.tx.transaction_type, self.tx.type_origin) = (
            new,
            TypeOrigin {
                marks,
                ..Default::default()
            },
        );
        self.tx.one_type = new;
    }

    /// A report runs (`report_enter_world`). `plain`: it declares no TransactionType and runs without its request page, and the
    /// moment it runs at. The first report of any kind that runs in a test codeunit starts the transaction itself and keeps the
    /// type; a later one sets it as it begins ([`Self::later_report_sets_type`]). OnInitReport has run.
    pub(crate) fn note_type_at_report(&mut self, plain: Option<Option<Moment>>) {
        // Install and login code leaves no mark: each test codeunit has its own first report.
        let first = self.frames_after_test().is_some() && !std::mem::replace(&mut self.tx.report_ran, true);
        let sets_type = !first && self.later_report_sets_type();
        if first {
            self.tx.open.quiet_since = None;
        }
        let own_first_step =
            self.tx_steps() == TxSteps::Nothing && self.tx_model == TxModel::AutoCommit && self.outside_asserterror();
        self.tx.after_report = match plain.filter(|_| sets_type) {
            Some(moment) => AfterReport::Later(moment.filter(|_| own_first_step)),
            None => AfterReport::Nothing,
        };
        self.tx.steps = TxSteps::Other;
    }

    /// Runs the report `report_enter_world` decided on, and what it does to the type and the moment.
    pub(crate) fn with_type_of_report<T>(
        &mut self,
        run: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let after = std::mem::take(&mut self.tx.after_report);
        let moment = match after {
            AfterReport::Later(moment) => {
                self.set_type_of_report();
                moment
            }
            _ => None,
        };
        if moment.is_some() {
            self.set_tx_steps(TxSteps::InPlainReport);
        }
        let ran = run(self);
        let no_step = self.tx_steps() == TxSteps::InPlainReport;
        if no_step {
            self.tx.steps = TxSteps::Other;
        }
        let ran = ran?;
        match after {
            AfterReport::UpdateReport => self.set_tx_steps(TxSteps::UpdateReport),
            // An Update report right after it runs at the type it set (ReportStartType.al, `ReportType_ThenUpdateReport_AtUpdate_CommitsItsRow`).
            _ if no_step => self.tx.open.moment = moment.map(Moment::at_type_of_report),
            _ => {}
        }
        Ok(ran)
    }

    /// Whether the open transaction has started, or something ran in it that no cell tells it of.
    fn transaction_may_have_started(&self) -> bool {
        let open = &self.tx.open;
        self.tx.phase != TxPhase::Fresh
            || open.locks.any()
            || open.runner_tx
            || open.quiet_since != Some(al_data::memory::store_ops())
    }

    /// A later report without a TransactionType begins, before its OnPreReport: it sets UpdateNoLocks while the open transaction has
    /// not started. What it contains and what starts it do not matter: Run and RunModal of a variable, the static forms, Execute
    /// and a SaveAs as Xml, in a procedure, a TryFunction, an asserterror, a table trigger, an event subscriber or a Codeunit.Run
    /// that is not guarded, under AutoCommit and AutoRollback. A database call, a lock, a query, a test page or an isolated
    /// storage call before it starts the transaction, and the type stays; a number sequence call, CompanyName and UserId do not
    /// (session-system/transaction-type/ReportStartType.al, branch `10765-report-start-type` of the corpus fork). Main's type stays
    /// where a cell says so or no cell could be read: under TransactionModel None and in a guarded Codeunit.Run, in a report, after
    /// any other session call, and outside a test.
    fn later_report_sets_type(&self) -> bool {
        self.tx.transaction_type != TRANSACTION_TYPE_UPDATE_NO_LOCKS
            && !self.transaction_may_have_started()
            && self.tx_model != TxModel::None
            && self.tx.guarded_runs.is_empty()
            && self.report.report_running.is_empty()
            && self.frames_after_test().is_some()
    }

    fn set_type_of_report(&mut self) {
        let (from, one_type) = (self.tx.transaction_type, self.tx.one_type);
        let marks = al_builtins::assumptions::HitBits::default();
        self.set_type(
            TRANSACTION_TYPE_UPDATE_NO_LOCKS,
            marks.with(Assumption::PlainReportResetsTransactionType),
        );
        self.tx.one_type = one_type;
        // A write raises at the other types, so what the report does there rests on the new type even when no code reads it.
        if from != UPDATE {
            al_builtins::assumptions::assume(Assumption::PlainReportResetsTransactionType);
        }
    }

    /// The running code is the code of the test ([`Self::in_own_code_of_test`]), in no asserterror.
    fn outside_asserterror(&self) -> bool {
        self.tx.assert_frames.is_empty() && self.in_own_code_of_test()
    }

    /// After a read of a database table while the test session opens the company: whether it started the transaction.
    /// The one list of the reads that did every time (corpus-pr2655:"LT COS Tests"): a Find('-') and a FindSet that
    /// return a row, at every type, and a Get that returns a row at Browse, Snapshot or Update. A Get at UpdateNoLocks
    /// or Report and an IsEmpty never did; Count, FindFirst, FindLast, CalcFields and a FindSet of no row did or did not
    /// with the server's data cache, and the runner has none: they start nothing here.
    pub(crate) fn note_company_open_read(&mut self, method: RecordOp, args: &[Value], read: &Result<Value, Signal>) {
        if !self.opening_company || !matches!(read, Ok(Value::Boolean(true))) {
            return;
        }
        let first = matches!(args.first(), Some(Value::Text(w)) if w.as_str() == "-");
        self.tx.open.read_started |= match (method, self.tx.transaction_type) {
            (RecordOp::FindSet, _) => true,
            (RecordOp::Find, _) => first,
            (RecordOp::Get, BROWSE | SNAPSHOT | UPDATE) => true,
            _ => false,
        };
    }

    /// A set to `new` after a Record.LockTable with no write, at UpdateNoLocks: as after a write. Update and Snapshot
    /// raise, every other set has no effect (corpus-pr2655:"LT COS Tests", assumption
    /// `transaction-type-set-after-locktable`).
    fn set_after_lock(&mut self, new: i32) -> Result<(), Signal> {
        let from = self.transaction_type_seen()?;
        al_builtins::assumptions::assume(Assumption::TransactionTypeSetAfterLocktable);
        match new {
            UPDATE | SNAPSHOT => Err(cannot_change_type(from, new)),
            TRANSACTION_TYPE_UPDATE_NO_LOCKS | BROWSE | REPORT => Ok(()),
            _ => unsupported(format!(
                "Database.CurrentTransactionType set to ordinal {new} after a lock"
            )),
        }
    }

    /// A set to `new` once the transaction may have started: after a database call, or at the start of a codeunit's first
    /// test method (`OpenTx::runner_tx`). Pinned by corpus:"TxS Set After Call", TxS01 to TxS15
    /// (the cases named at each arm), for the one Insert or FindFirst they run ([`TxCalls::Cell`]). After any other call the same answer
    /// rests on `transaction-type-set-after-start`, but for the sets another case pins (a DeleteAll of no row at UpdateNoLocks
    /// and a set to Report, corpus:"Probe System Enum Members"/CurrentTransactionType_AfterDeleteAllOfNoRows; a DeleteAll at
    /// Update and a set to Snapshot, corpus:"Probe ClearAll TxType"/CurrentTransactionType_AfterAWrite_IsUpdate_AndASetIsIgnored)
    /// and those that ran unmarked before the probe: after a write every set at UpdateNoLocks, and Update at Update:
    /// - a set to the type the transaction has has no effect;
    /// - after a write: at UpdateNoLocks a set to Update or Snapshot raises DB:CannotChangeTransactionType and a set to
    ///   Browse or Report has no effect; at Update no set has an effect;
    /// - after a read call, whether the read started the transaction depends on the server's data cache, and at a first test
    ///   method's start whether the test runner's transaction has started depends on the runner and on what ran before it
    ///   (corpus pull request 1520: a set to Update raised after another codeunit on a local container, and took effect
    ///   when the codeunit ran alone and on the BC 27.5 leg), so every other set is refused, but the pinned Report after a
    ///   read at Update.
    fn set_after_start(&mut self, new: i32) -> Result<(), Signal> {
        let from = self.transaction_type_seen()?;
        let members = type_members();
        let name = |t: i32| members.get(t as usize).cloned().unwrap_or_default();
        let decided = self.tx.phase == TxPhase::Write;
        if self.tx.phase == TxPhase::Fresh {
            // A set to the type it has leaves the type as it is whether the test runner's transaction has started or not
            // (corpus pull request 1488, record/TxTypeUpdateReport.al TxU00 sets UpdateNoLocks there).
            if new == from {
                return Ok(());
            }
            return unsupported(format!(
                "Database.CurrentTransactionType set to {} at the start of a test codeunit's first test method (whether the \
                 test runner's transaction has started there depends on the runner and on what ran before it: not pinned)",
                name(new)
            ));
        }
        self.note_set_after_other_call(decided, from, new);
        match (decided, from, new) {
            // After a write corpus:"TxS Set After Call"/TxS01_NoLocksWrite_SetUpdateNoLocks_NoEffect and TxS07, after a read TxS11
            // to TxS15, one per type.
            _ if new == from => Ok(()),
            // A set to Report after a read at the Update the test before left (corpus:"Probe System Enum Members"/CurrentTransactionType_SetAfterReadOnlyAndAfterCommit).
            (false, UPDATE, REPORT) => Ok(()),
            (false, ..) => unsupported(format!(
                "Database.CurrentTransactionType set to {} after a read call while the type is {} (whether the read \
                 started the transaction depends on the server's data cache: not pinned)",
                name(new),
                name(from)
            )),
            // corpus:"TxS Set After Call"/TxS02_NoLocksWrite_SetUpdate_Raises, corpus:"TxS Set After Call"/TxS03_NoLocksWrite_SetSnapshot_Raises.
            (true, TRANSACTION_TYPE_UPDATE_NO_LOCKS, UPDATE | SNAPSHOT) => Err(cannot_change_type(from, new)),
            // corpus:"TxS Set After Call"/TxS04_NoLocksWrite_SetBrowse_NoEffect and TxS05; at Update corpus:"TxS Set After Call"/TxS06_UpdateWrite_SetUpdateNoLocks_NoEffect
            // and TxS08 to TxS10.
            (true, TRANSACTION_TYPE_UPDATE_NO_LOCKS, BROWSE | REPORT)
            | (true, UPDATE, TRANSACTION_TYPE_UPDATE_NO_LOCKS | SNAPSHOT | BROWSE | REPORT) => Ok(()),
            // A write at another type raises (`gate_read_only_type`), so it cannot have started the transaction.
            _ => unsupported(format!(
                "Database.CurrentTransactionType set to {} after a database call while the type is {} (not pinned)",
                name(new),
                name(from)
            )),
        }
    }

    /// Marks a set of [`Self::set_after_start`] that has no effect after a call the cells do not make, and the type it leaves.
    fn note_set_after_other_call(&mut self, after_write: bool, from: i32, new: i32) {
        let probed = if after_write {
            from == UPDATE && matches!(new, TRANSACTION_TYPE_UPDATE_NO_LOCKS | BROWSE | REPORT)
        } else {
            new == from
        };
        if probed && (!self.only_the_cell_ran() || self.tx.open.locks.any()) {
            al_builtins::assumptions::assume(Assumption::TransactionTypeSetAfterStart);
            let origin = &mut self.tx.type_origin;
            origin.marks = origin.marks.with(Assumption::TransactionTypeSetAfterStart);
        }
    }

    /// Before the rollback of an asserterror: whether it ends the transaction the test runner may have started before a
    /// codeunit's first test method (`OpenTx::runner_tx`): an asserterror in the code of the test does; the rollback of a guarded
    /// Codeunit.Run, of a report's world and of an XmlPort import keep it (`Session::rollback_transaction`).
    pub(crate) fn asserterror_ends_runner_tx(&self) -> bool {
        self.tx.open.runner_tx && self.tx.tx_world == 0 && self.tx.try_depth == 0 && self.in_test_code()
    }

    /// Whether the asserterror that traps `e` now is the one of the cells: in the test method, as its first step, with an `Error` of a
    /// string literal there and nothing or one Insert before it in the block, under TransactionModel AutoCommit. One per type a set
    /// gives after it, without a write
    /// corpus:"TxF AssertError Update"/AssertError_SetUpdate_TakesEffect, corpus:"TxF AssertError Snapshot"/AssertError_SetSnapshot_TakesEffect,
    /// corpus:"TxF AssertError Browse"/AssertError_SetBrowse_TakesEffect and corpus:"TxF AssertError Report"/AssertError_SetReport_TakesEffect,
    /// with one corpus:"TxF AssertErrorWrite Update"/AssertErrorWrite_SetUpdate_TakesEffect,
    /// corpus:"TxF AssertErrorWrite Snapshot"/AssertErrorWrite_SetSnapshot_TakesEffect,
    /// corpus:"TxF AssertErrorWrite Browse"/AssertErrorWrite_SetBrowse_TakesEffect and
    /// corpus:"TxF AssertErrorWrite Report"/AssertErrorWrite_SetReport_TakesEffect. Asked before the rollback, when the
    /// asserterror has left `assert_frames`.
    pub(crate) fn first_test_rollback_pinned(&self, e: &al_builtins::native::AlError) -> bool {
        e.bare_literal
            && e.frames().is_empty()
            && self.tx.assert_entry_steps == TxSteps::Nothing
            && matches!(self.tx_steps(), TxSteps::Nothing | TxSteps::Insert)
            && self.tx.open.deferred_insert.is_none()
            && !self.tx.open.locks.any()
            && self.tx_model == TxModel::AutoCommit
            && self.tx.assert_frames.is_empty()
            && self.frames_after_test() == Some(0)
    }

    /// How many routines run above the test method (`None`: no test method runs).
    pub(crate) fn frames_after_test(&self) -> Option<usize> {
        let test = (self.frames.iter().zip(&self.call_stack)).position(|(&o, f)| self.is_test_method(o, f.routine))?;
        Some(self.frames.len() - test - 1)
    }

    /// The rollback of an asserterror ended the test runner's transaction ([`Self::asserterror_ends_runner_tx`]). After one that
    /// is not `pinned` ([`Self::first_test_rollback_pinned`]) a set rests on `first-test-rollback-ends-runner-transaction`.
    pub(crate) fn runner_tx_ended_by_asserterror(&mut self, pinned: bool) {
        self.tx.open.runner_tx = false;
        self.tx.runner_tx_rolled_back = !pinned;
    }

    /// A write of a record that is not temporary (`records/op_inner.rs`, before the events and triggers of the call), at a
    /// type that does not write: Snapshot, Browse and Report raise DB:TransActionIsReadOnly in the shapes of
    /// corpus:"TxS Set After Call"/WriteAtType, TxS16 to TxS34, checked by [`Self::read_only_write_measured`]; where
    /// [`Self::read_only_write_pinned`] says no, through `transaction-type-read-only-writes`. Every other write there is refused.
    pub(crate) fn gate_read_only_type(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        args: &[Value],
        cx: &al_data::AccessContext,
    ) -> Result<(), Signal> {
        let run = self.report.report_running.last();
        let page = run.is_some_and(|r| r.request_page != crate::state::RequestPagePhase::Closed);
        match run.and_then(|r| r.typed_world) {
            // A report that entered the world of its TransactionType = Update writes there (record/TxTypeUpdateReport.al TxU13 to
            // TxU15 of corpus pull request 1488).
            Some((UPDATE, _)) => return Ok(()),
            // One of TransactionType = Snapshot does not: an Insert as a condition (corpus:"W3 Tx Probe"/TransactionTypeSnapshot_ReportThatWrites;
            // its app subscribes to the global triggers, which are off for the table), and as statements an Insert, a Modify and a
            // Delete (corpus PR 2466, IsolatedSubscriberMoreCommits.al Q1, Q5 and Q6). Any other write, and one in a Codeunit.Run the report
            // does, keeps the answer from before: no cell is measured. While its request page is open the type does not count yet: a
            // write in OnOpenPage stays, also when the report's own code is refused later (corpus PR 2472,
            // ReportSnapshotWritePlaces.al: Snapshot_RequestPageOpen_*, Snapshot_OpenPageThenDataItem_*).
            Some((SNAPSHOT, world))
                if world == self.tx.tx_world
                    && !page
                    && match method {
                        RecordOp::Insert => true,
                        RecordOp::Modify | RecordOp::Delete => !self.ret_used,
                        _ => false,
                    }
                    && self.plain_write(method, t, rec, args)?
                    && !self.global_enabled(t, global_op(method))?
                    && self.write_changes_a_row(method, t, rec, cx)? =>
            {
                if !self.ret_used {
                    al_builtins::assumptions::assume(Assumption::TransactionTypeReadOnlyWrites);
                }
                return Err(type_is_read_only());
            }
            _ => {}
        }
        if !matches!(self.tx.transaction_type, SNAPSHOT | BROWSE | REPORT) {
            return Ok(());
        }
        // The test runner's own steps around a test method write its results whatever type the test left: the test after
        // one that ended at Browse, Snapshot or Report runs and reports as usual (corpus pull request 1488,
        // session-system/TxTypeNextTestMethod.al:22-38, :43-56, :61-74, TxN01 to TxN06). Only a write under a test method
        // is measured.
        if !self.under_test_method() {
            return Ok(());
        }
        let ty = self.transaction_type_seen()?;
        if !matches!(ty, SNAPSHOT | BROWSE | REPORT) {
            return Ok(());
        }
        if !self.read_only_write_measured(method, t, rec, args, cx)? {
            return unsupported(format!(
                "{} while Database.CurrentTransactionType is {} (measured for Insert of a new key, Modify that changes a row, \
                 Delete of a row, DeleteAll and ModifyAll of a matching row, without RunTrigger, of an application table \
                 with no AutoIncrement field, no subscriber of its database events and no global database trigger, in the \
                 code of a test; with a subscriber of the global triggers in the session, only after an earlier write of \
                 the table asked it and it left every trigger of the table off)",
                method.name(),
                type_members().get(ty as usize).cloned().unwrap_or_default()
            ));
        }
        if !self.read_only_write_pinned(method, ty, t, rec, cx)? {
            al_builtins::assumptions::assume(Assumption::TransactionTypeReadOnlyWrites);
        }
        Err(type_is_read_only())
    }

    /// Whether a test method is on the call stack: not in the test runner's own steps around it.
    fn under_test_method(&self) -> bool {
        let mut frames = self.frames.iter().zip(&self.call_stack);
        frames.any(|(&o, f)| self.is_test_method(o, f.routine))
    }

    /// Whether a write of [`Self::read_only_write_measured`] is a cell of the pinned corpus: its app has a subscriber of the
    /// global triggers, and it deletes no row only at Snapshot (corpus:"TxS Set After Call"/TxS34_Snapshot_DeleteAllNoRows_Raises).
    fn read_only_write_pinned(
        &mut self,
        method: RecordOp,
        ty: i32,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        cx: &al_data::AccessContext,
    ) -> Result<bool, Signal> {
        Ok(self.engine.events.has_global_triggers
            && (method != RecordOp::DeleteAll || ty == SNAPSHOT || self.rows_filtered(t, rec, cx)?.0 > 0))
    }

    /// Whether no AL code runs for the write before it reaches the database: no RunTrigger and no subscriber of the table's
    /// database events. The global database triggers are the caller's to check.
    fn no_code_before_write(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        args: &[Value],
    ) -> Result<bool, Signal> {
        let events: &[&str] = match method {
            RecordOp::Insert => &["onbeforeinsertevent", "onafterinsertevent"],
            RecordOp::Modify | RecordOp::ModifyAll => &["onbeforemodifyevent", "onaftermodifyevent"],
            RecordOp::Delete | RecordOp::DeleteAll => &["onbeforedeleteevent", "onafterdeleteevent"],
            _ => return Ok(false),
        };
        let run_at = if method == RecordOp::ModifyAll { 2 } else { 0 };
        let run = match args.get(run_at) {
            Some(v) => crate::ops::truthy(v)?,
            None => false,
        };
        if run {
            return Ok(false);
        }
        for e in events {
            if self.listened(t, e, None)? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// Whether a write at a type that does not write has the shape the cells measure (corpus:"TxS Set After Call", TxS16 to TxS34): a
    /// record variable of an application table with no AutoIncrement field, in the code of a test (not in a report, a
    /// Codeunit.Run, a TryFunction or a page, not under TransactionModel None), the statement form, no RunTrigger, no
    /// subscriber of the table's database events and no global database trigger ([`Self::no_global_trigger_measured`]), so no
    /// AL code runs for the call before the write. Insert of a key that is not stored, Modify that changes a field of a fully loaded row that is stored,
    /// Delete of a stored row, DeleteAll (also of no row) and ModifyAll of at least one row, with no FlowField filter.
    fn read_only_write_measured(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        args: &[Value],
        cx: &al_data::AccessContext,
    ) -> Result<bool, Signal> {
        Ok(self.report.report_running.is_empty()
            && self.tx.tx_world == 0
            && !self.no_transaction()
            && !self.ret_used
            && self.plain_write(method, t, rec, args)?
            && self.write_changes_a_row(method, t, rec, cx)?
            && self.no_global_trigger_measured(t, rec)?)
    }

    /// Whether no global database trigger can run for a write of `t`, in the state the cells measure. Their app holds
    /// subscribers of `Global Triggers` that answer nothing for the cells' table (corpus:"ALT Global Trigger Sub"/EnableGlobalTableTriggers,
    /// corpus:"ALT Global Trigger Sub"/EnableDatabaseTableTriggers), and the cell's first DeleteAll has asked them before the type is
    /// set (corpus:"TxS Set After Call"/Reset). So with a subscriber: an earlier write asked, every event is off, and the
    /// write is in the code of a test ([`Self::in_test_code`]; corpus:"TxS Set After Call"/WriteAtType,
    /// corpus:"TxS Set After Call"/SetAfterTrappedWrite). A table not asked yet is not measured: whether BC asks before it raises.
    /// Nor is a record in another company (ChangeCompany): the answer is kept per table, and whether BC asks again there is open
    /// (corpus pull request 2660, TxS94 to TxS98). Without a subscriber no trigger can run.
    fn no_global_trigger_measured(&mut self, t: &al_data::TableDef, rec: &crate::records::Rec) -> Result<bool, Signal> {
        Ok(!self.engine.events.has_global_triggers
            || (self.in_test_code() && rec.borrow().company.is_none() && self.global_answered_off(t)?))
    }

    /// Whether the write is one on a record variable of an application table with no AutoIncrement field, outside a TryFunction, with
    /// no AL code before it ([`Session::no_code_before_write`]).
    fn plain_write(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        args: &[Value],
    ) -> Result<bool, Signal> {
        Ok(self.tx.try_depth == 0
            && self.variable_of_application_table(t, rec)
            && self.no_code_before_write(method, t, args)?)
    }

    /// Whether the write would change the table: an Insert of a key that is not stored, a Modify that changes a field of a fully
    /// loaded row that is stored, a Delete of a stored row, a DeleteAll (also of no row) and a ModifyAll of at least one row, with no
    /// FlowField filter.
    fn write_changes_a_row(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        cx: &al_data::AccessContext,
    ) -> Result<bool, Signal> {
        let mut stored = || -> Result<Option<Vec<Value>>, Signal> {
            let pk: Vec<Value> = {
                let r = rec.borrow();
                t.keys[0].iter().map(|&i| r.fields[i].clone()).collect()
            };
            Ok(al_data::Store::get(&*self.store_for(rec)?, cx, t, &pk)
                .map_err(|e| Signal::unsupported(format!("store error {e}")))?
                .map(|row| row.to_vec()))
        };
        Ok(match method {
            RecordOp::Insert => stored()?.is_none(),
            RecordOp::Delete => stored()?.is_some(),
            RecordOp::Modify => {
                let Some(row) = stored()? else { return Ok(false) };
                let r = rec.borrow();
                if r.load.partial {
                    return Ok(false);
                }
                let mut changed = false;
                // Stored fields only: a FlowField CalcFields filled is no change of the row.
                for (i, _) in t
                    .fields
                    .iter()
                    .enumerate()
                    .filter(|(_, f)| f.stored && f.id < 2_000_000_000)
                {
                    let (Some(old), Some(new)) = (row.get(i), r.fields.get(i)) else {
                        return Ok(false);
                    };
                    // A value the comparison cannot order (a Blob, a Media) is not measured.
                    match crate::ops::compare(old, new) {
                        Ok(o) => changed |= !o.is_eq(),
                        Err(_) => return Ok(false),
                    }
                }
                changed
            }
            _ => {
                let (rows, no_flow_filter) = self.rows_filtered(t, rec, cx)?;
                no_flow_filter && (method == RecordOp::DeleteAll || rows > 0)
            }
        })
    }

    /// How many stored rows the record's filters on stored fields leave, and whether it has no FlowField filter.
    fn rows_filtered(
        &mut self,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        cx: &al_data::AccessContext,
    ) -> Result<(usize, bool), Signal> {
        let (filters, flow) = self.split_filters(rec)?;
        let rows = al_data::Store::count(&*self.store_for(rec)?, cx, t, &filters)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        Ok((rows, flow.is_empty()))
    }

    /// `TxState::transaction_type` as AL code sees it, through the assumptions it rests on (`TxState::type_origin`): a type a
    /// Commit kept ([`Self::keep_type_at_commit`]) and a type the test method before left ([`Self::test_method_ended`]), in a
    /// state no corpus case has.
    pub(crate) fn transaction_type_seen(&self) -> Result<i32, Signal> {
        al_builtins::assumptions::add_hit_bits(self.tx.type_origin.marks);
        Ok(self.tx.transaction_type)
    }

    /// A Commit keeps the type. At Update that is pinned (corpus:"Probe System Enum Members"/CurrentTransactionType_SetAfterReadOnlyAndAfterCommit, and Update the
    /// test before left, corpus:"Probe ClearAll TxType"/CurrentTransactionType_AfterAWrite_IsUpdate_AndASetIsIgnored), so a carried Update reads clean after it, but
    /// not one that only a test under TransactionModel None starts with (`TxState::one_type`). Any other type keeps what it rests on,
    /// and a Commit that is not `pinned` ([`Self::commit_keeps_type_pinned`]) adds `commit-keeps-transaction-type`.
    pub(crate) fn keep_type_at_commit(&mut self, pinned: bool) {
        let origin = &mut self.tx.type_origin;
        if self.tx.transaction_type == UPDATE {
            if self.tx.one_type == UPDATE {
                origin.marks = Default::default();
            }
        } else if !pinned {
            origin.marks = origin.marks.with(Assumption::CommitKeepsTransactionType);
        }
    }

    /// What a Commit that runs now makes of [`TypeOrigin::way`]. Asked before the Commit.
    pub(crate) fn way_after_commit(&self) -> TypeWay {
        if !self.outside_asserterror() {
            return TypeWay::Other;
        }
        match (self.tx.type_origin.way, self.tx_steps()) {
            (TypeWay::Started, TxSteps::Nothing) => TypeWay::Committed,
            (TypeWay::Set, FIND_AS_CONDITION) if self.tx.transaction_type == SNAPSHOT => TypeWay::SnapshotKept,
            _ => TypeWay::Other,
        }
    }

    /// Whether a Commit that runs now is one of the cells that read a type other than Update after it: in the code of a test, with
    /// no lock, and after the exact calls of the cell. At UpdateNoLocks after an Insert and a Get
    /// corpus:"TxU Update Report Tx"/TxU01_LibrarySteps_GetPath, after an Insert
    /// corpus:"TxU Update Report Tx"/TxU21_TypeAfterCommit_DefaultWrite and after no call
    /// corpus:"TxU Update Report Tx"/TxU34_TypeAfterCommit_UpdateNoLocksNoCall, each after the codeunit's first test method; at
    /// Snapshot, Browse and Report after a FindFirst as a condition corpus:"TxU Update Report Tx"/TxU23_TypeAfterCommit_SnapshotRead,
    /// corpus:"TxU Update Report Tx"/TxU24_TypeAfterCommit_BrowseRead, corpus:"TxU Update Report Tx"/TxU25_TypeAfterCommit_ReportRead
    /// and after no call corpus:"TxU Update Report Tx"/TxU35_TypeAfterCommit_SnapshotNoCall,
    /// corpus:"TxU Update Report Tx"/TxU36_TypeAfterCommit_BrowseNoCall, corpus:"TxU Update Report Tx"/TxU37_TypeAfterCommit_ReportNoCall;
    /// a second Commit corpus:"TxU Update Report Tx"/TxU38_TypeAfterTwoCommits_SnapshotRead. Asked before the
    /// Commit.
    pub(crate) fn commit_keeps_type_pinned(&self) -> bool {
        let state = match (self.tx.transaction_type, self.tx_steps()) {
            (TRANSACTION_TYPE_UPDATE_NO_LOCKS, TxSteps::Nothing | TxSteps::Insert | TxSteps::InsertGet) => {
                !self.tx.open.runner_tx
            }
            (SNAPSHOT | BROWSE | REPORT, steps) => steps == TxSteps::Nothing || steps == FIND_AS_CONDITION,
            _ => false,
        };
        state && !self.tx.open.locks.any() && self.tx_model == TxModel::AutoCommit && self.outside_asserterror()
    }

    /// The open transaction at a test method's start: the type ([`Self::start_test_transaction_type`]), nothing of it has
    /// run, no lock, and the moment an Update report is measured at is the test's start (`OpenTx::moment`).
    pub(crate) fn start_test_transaction(&mut self) {
        self.start_test_transaction_type();
        self.tx.phase = TxPhase::Fresh;
        self.set_tx_steps(TxSteps::Nothing);
        self.tx.type_origin.way = TypeWay::Started;
        self.tx.open.locks = Default::default();
        self.tx.open.calls = TxCalls::started();
        self.tx.open.quiet_since = Some(al_data::memory::store_ops());
        self.moment_at_test_start();
    }

    /// The type a test method starts with. The first test method of a codeunit starts at UpdateNoLocks, whatever install
    /// code left (the file header of corpus:"Probe ClearAll TxType", read at corpus:"Probe ClearAll TxType"/CurrentTransactionType_StartsAsUpdateNoLocks_WithTheDocumentedMembers). A later one starts with
    /// the type the one before left ([`Self::test_method_ended`]).
    fn start_test_transaction_type(&mut self) {
        let origin = &mut self.tx.type_origin;
        if !self.tx.test_ended {
            self.tx.transaction_type = TRANSACTION_TYPE_UPDATE_NO_LOCKS;
            *origin = TypeOrigin::default();
            self.tx.none_type = Default::default();
            self.tx.one_type = TRANSACTION_TYPE_UPDATE_NO_LOCKS;
            self.tx.report_ran = false;
            self.tx.runner_tx_rolled_back = false;
        }
        // Before the first test method the runner's own transaction has started (`OpenTx::runner_tx`).
        self.tx.open.runner_tx = !self.tx.test_ended;
    }

    /// A test method under `model` ends, before the test runner's step after it (which writes its log and commits). The cells read the type after a test
    /// whose first two steps are a Commit and a set ([`TypeWay`]), with nothing after them: a Browse, a Snapshot, a Report and an Update
    /// (corpus:"TxU Type Next Test"/TxN02_StartsWithThePreviousTestsType, corpus:"TxU Type Next Test"/TxN04_StartsWithSnapshot,
    /// corpus:"TxU Type Next Test"/TxN06_StartsWithReport,
    /// corpus:"TxU Type Next Test"/TxN12_StartsWithUpdateAndAnUpdateReportJoinsTheTransaction), after a Browse with a read after
    /// it (corpus:"TxU Type Next Test"/TxN08_StartsWithBrowseAfterARead) and after a Snapshot a Commit kept after a read
    /// (corpus:"TxU Type Next Test"/TxN10_StartsWithTheSnapshotACommitKept).
    pub fn note_type_left(&mut self, model: TxModel, like_the_cells: bool) {
        let (ty, origin) = (self.tx.transaction_type, self.tx.type_origin);
        let steps = self.tx_steps();
        let as_cell = match origin.way {
            TypeWay::Set => steps == TxSteps::Nothing || (ty == BROWSE && steps == FIND_AS_CONDITION),
            TypeWay::SnapshotKept => steps == TxSteps::Nothing,
            TypeWay::Other | TypeWay::Started | TypeWay::Committed => false,
        };
        // The locks end with the Commit at the end of the test, which `last_commit_wrote` tells of.
        let like = like_the_cells && as_cell && !self.tx.last_commit_wrote;
        self.tx.left = TypeLeft {
            model,
            pinned: (model == TxModel::AutoCommit && like).then_some((ty, origin)),
        };
    }

    /// A test method of this codeunit has ended (the test runner, after its step after the method): the next one starts with
    /// the type it left. A type it left as the cells do ([`Self::note_type_left`]) stays pinned. Any other type rests on
    /// `transaction-type-carries-to-next-test`: it carries, but the test after one under TransactionModel None starts with
    /// UpdateNoLocks, and the type of the None test waits for the next of its kind ([`Self::carried_type_under`]).
    pub fn test_method_ended(&mut self) {
        let TypeLeft { model, pinned } = std::mem::take(&mut self.tx.left);
        self.tx.test_ended = true;
        match pinned {
            // What the runner's step did to the type (a Commit of its own) is part of the cells.
            Some((ty, origin)) if ty == self.tx.transaction_type && ty != TRANSACTION_TYPE_UPDATE_NO_LOCKS => {
                self.tx.type_origin = origin;
            }
            _ => self.mark_carried_type(),
        }
        if model == TxModel::None {
            let left = (self.tx.transaction_type, self.tx.type_origin);
            self.tx.none_type = left;
            self.tx.transaction_type = TRANSACTION_TYPE_UPDATE_NO_LOCKS;
            self.mark_carried_type();
        }
    }

    /// The next test method is under `model` (`None`: the test runner skips it): every pinned cell of a carried type reads it in the
    /// very next test, under AutoCommit. A test
    /// under None starts with the type the last None test left, UpdateNoLocks when there was none, whatever a test between them set
    /// (session-system/transaction-type/TxTypeOtherStates.al of corpus pull request 2891, `TxO_<type>_ModelNone_c` and `_f`).
    pub(crate) fn carried_type_under(&mut self, model: Option<TxModel>) {
        if model == Some(TxModel::AutoCommit) || !self.tx.test_ended {
            return;
        }
        if model == Some(TxModel::None) {
            (self.tx.transaction_type, self.tx.type_origin) = self.tx.none_type;
        }
        self.mark_carried_type();
    }

    /// The type a test method left rests on `transaction-type-carries-to-next-test`. Not the UpdateNoLocks that one type for all
    /// test methods gives too (`TxState::one_type`): the corpus reads it at a test's start after every kind of test before it.
    fn mark_carried_type(&mut self) {
        let origin = &mut self.tx.type_origin;
        if (self.tx.transaction_type, self.tx.one_type)
            == (TRANSACTION_TYPE_UPDATE_NO_LOCKS, TRANSACTION_TYPE_UPDATE_NO_LOCKS)
        {
            *origin = TypeOrigin::default();
        } else {
            origin.marks = origin.marks.with(Assumption::TransactionTypeCarriesToNextTest);
        }
    }
}

/// The error of a write at a type that does not write (corpus:"W3 Tx Probe"/TransactionTypeSnapshot_ReportThatWrites).
fn type_is_read_only() -> Signal {
    al_error_code(
        "Write operations in the database (INSERT, DELETE, and MODIFY) are not allowed for the selected transaction type.",
        "DB:TransActionIsReadOnly",
    )
}

/// The database trigger of a row write.
fn global_op(method: RecordOp) -> GlobalOp {
    match method {
        RecordOp::Modify => GlobalOp::Modify,
        RecordOp::Delete => GlobalOp::Delete,
        _ => GlobalOp::Insert,
    }
}

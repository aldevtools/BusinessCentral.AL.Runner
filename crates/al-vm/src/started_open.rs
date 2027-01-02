//! The company open of a session `StartSession` starts: before its codeunit runs, the session raises Company Triggers
//! OnCompanyOpen (OnAfterInitialization before it), the login's OnAfterLogin and OnCompanyOpenCompleted to the subscribers of the plan the runner made
//! (al-testrun `started_open.rs`), as the test session does (corpus-pr2655:"LT COS Tests", assumption
//! `started-session-company-open`). An error of an OnAfterInitialization or OnCompanyOpen subscriber makes `StartSession` return false; one of an
//! OnAfterLogin or OnCompanyOpenCompleted subscriber ends that subscriber only (corpus-pr2924:"LT SIE Tests"). A subscriber the
//! runner refuses, and every shape no cell measured, leaves the session the test starts as if no subscriber had run. In a session
//! further inside a chain it refuses the start (`bgsession.rs`), which gives the open of the session the test starts back too.
//!
//! Entry points: [`Session::set_started_open`], [`Session::set_started_open_unknown`], `Session::run_started_open` (called by `bgsession.rs`),
//! `Session::caught_not_opened` (called by `caught_errors.rs`), [`Session::uncaught_not_opened`] (the test result), `lone_start` (from `exec/mod.rs` `LoneBody::of`).

use crate::Session;
use crate::caught_errors::TrappedBy;
use crate::exec::LoneBody;
use crate::recmeta::ISOLATION_UPDLOCK;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, assume, take_hit_bits};
use al_builtins::native::{AlError, ChainEnd, Signal, UNTRACKED_CALL_STACK};
use al_builtins::record_op::RecordOp;
use al_data::SnapshotStore;
use al_data::memory::KeptState;

/// An `asserterror` body that is one `StartSession(SessionId, CodeunitId)` in its statement form and nothing else, as
/// corpus-pr2924:"LT SCH Tests"/StartSession_OwnStatementAssertError_EmptyError writes it.
pub(crate) fn lone_start(body: &[crate::ir::Stmt]) -> bool {
    use crate::ir::{Expr, Stmt};
    matches!(
        crate::fieldref_value_into::sole_statement(body),
        Some(Stmt::Expr(Expr::Builtin { id, ret_used: false, .. }))
            if *id == al_builtins::builtin_id::ids::SESSION_STARTSESSION_1
    )
}

/// One step of the open, in the order BC runs them.
#[derive(Debug, Clone)]
pub enum OpenStep {
    /// The event OnAfterInitialization, which Microsoft's OnCompanyOpen subscriber raises without isolation: its publisher
    /// routine and the subscribers it reaches, in the transaction of the OnCompanyOpen subscribers.
    Initialization {
        publisher: (usize, usize),
        subscribers: Vec<(usize, usize)>,
    },
    /// A subscriber (object, routine) of OnCompanyOpen: they share one transaction.
    Open(usize, usize),
    /// A subscriber of OnCompanyOpenCompleted, isolated.
    Completed(usize, usize),
    /// The isolated event OnAfterLogin: its publisher routine and the subscribers it reaches.
    Login {
        publisher: (usize, usize),
        subscribers: Vec<(usize, usize)>,
    },
    /// A subscriber cannot run, for this reason: the open is not served.
    Refused(String),
}

/// Who calls StartSession, and whether the caller uses what it returns: which error of the open the call answers.
#[derive(Debug, Clone, Copy)]
pub(crate) enum StartForm {
    /// The return value is used: every error answers false.
    Function,
    /// A statement of the test session in a test method: every error is raised.
    OfTest,
    /// A statement of a company-open subscriber of a started session, or of the test session outside a test method (the OnRun
    /// of the test codeunit): the end of a chain is raised, any other error keeps main's answer.
    ChainEndOnly,
    /// A statement of the codeunit of a started session: nothing is measured.
    OfCodeunit,
}

impl StartForm {
    fn answers(self, e: &AlError) -> bool {
        match self {
            Self::Function | Self::OfTest => true,
            Self::ChainEndOnly => e.raised_by.chain_end.is_some(),
            Self::OfCodeunit => false,
        }
    }
}

/// The error of a StartSession statement whose session did not open.
#[derive(Debug)]
pub(crate) struct OpenError {
    text: String,
    /// The end of a chain of sessions raised it, not a subscriber's own error.
    pub(crate) of_chain: bool,
}

/// The text inside the error of a StartSession statement when a subscriber raised `Error('')` (standalone app, the 28 series).
const EMPTY_ERROR: &str =
    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.";

/// `e` with the text and the code of a StartSession statement whose session did not open.
fn wrapped(e: AlError, text: String) -> AlError {
    AlError {
        message: text,
        code: "DB:Ok".into(),
        ..e
    }
}

/// What earlier code left that nobody knows, so that a test that reads it is not run (al-testrun `carry_after.rs` `watch_left`).
/// A company-open subscriber that reads it keeps main's answer: the session opens as if it had no subscriber.
#[derive(Debug, Clone, Default)]
pub struct UnknownState {
    pub tables: std::collections::BTreeSet<u32>,
    pub storage: crate::StorageSet,
}

/// What the sessions the running test codeunit starts open their company with.
#[derive(Debug, Default)]
pub struct StartedOpen {
    plan: std::rc::Rc<[OpenStep]>,
    unknown: std::rc::Rc<UnknownState>,
    /// Where the running session is in the chain of sessions that started each other.
    pub(crate) chain: crate::bgsession::Chain,
    /// The running session works in another company than the test's (`started_elsewhere.rs`).
    pub(crate) elsewhere: bool,
    /// The running test started a session in another company. Together with `wrong_read` the test is not run.
    pub(crate) started_elsewhere: bool,
    /// The test session, or a session it started, got a value of which BC is known to answer another one
    /// (`Session::known_wrong_read`). Kept to the end of the test session and handed on by `Baseline::wrong_read`.
    pub(crate) wrong_read: std::cell::Cell<Option<&'static str>>,
    /// The subscribers of a login event run (OnAfterLogin or OnCompanyOpenCompleted), not those of an event before it.
    pub(crate) at_login_event: bool,
    /// The last session started did not open its company: an OnAfterInitialization or OnCompanyOpen subscriber raised an error,
    /// or the chain of sessions was too deep for it.
    pub(crate) failed: bool,
    /// The tables the transaction of the starting session holds, while a session its open subscriber started runs.
    held: std::collections::BTreeSet<u32>,
    /// Whether the starting session holds locks only, so that a locking FindSet of a held table can wait for it.
    locks_only: bool,
    /// The running session waits for a lock the starting session holds.
    pub(crate) waits: bool,
    /// The sessions (id, codeunit) that wait for a lock of the open transaction, and the time the first one started.
    waiting: Vec<(i32, i32)>,
    waiting_since: i64,
    /// The id of a session that ran until its wait and starts again now.
    pub(crate) again: Option<i32>,
    /// The id the last session started got although it did not open its company (`Ctx::unopened_session_id`).
    pub(crate) unopened: Option<i32>,
    /// The text of the error the last StartSession statement raised because its session did not open. `None`: no such statement,
    /// or one whose text no cell measured. No AL code runs between the raise and the catch, so it belongs to the error on its way.
    pub(crate) open_error: Option<OpenError>,
    /// What every answer the running session keeps of its asks rests on ([`Session::asked_of_open`]): the open itself, while it
    /// runs, and what it left that nothing carries its marks for.
    pub(crate) asks: HitBits,
    /// The tables (object index) whose trigger setup the open of the running session asked for: the answers end with the session
    /// ([`Session::drop_open_asks`]).
    pub(crate) asked: Vec<usize>,
    /// The open went on although the read list of `Session::note_company_open_read` has an error for a set in it: only the
    /// server's data cache says that the read before it started nothing. The test that sees the session start rests on that.
    pub(crate) kept_by_cache: bool,
    /// The FindSet of each table whose rows the running code still reads (`server_reads.rs`).
    pub(crate) sets: crate::server_reads::OpenSets,
    /// The running step is a subscriber of an isolated event: OnAfterLogin or OnCompanyOpenCompleted.
    pub(crate) isolated_step: bool,
    /// Counts up at each change no cell of the open measured: a task cancelled or made ready, and isolated storage changed
    /// by a failing subscriber of an isolated event other than the company-open ones. An open during which it moved is not
    /// served.
    pub(crate) unmeasured_changes: u64,
}

/// How the open of a started session ended.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Opened {
    /// The session's company open has no subscriber to run.
    NoSubscriber,
    /// The runner does not serve the open: what its subscribers did was undone.
    NotServed,
    Ran,
    /// An OnAfterInitialization or OnCompanyOpen subscriber raised an error: the session does not start.
    Failed,
}

/// The data of the session before the open, for the undo past a Commit ([`Session::undo_started_open`]).
struct Before {
    saved: crate::isolated_commit::Saved,
    committed_row_version: i64,
    isolated_storage: std::collections::HashMap<(String, String), (String, bool, bool)>,
    isolated_committed: std::collections::HashMap<(String, String), (String, bool, bool)>,
    sequences: std::collections::HashMap<(String, String), crate::sessionops::Sequence>,
    autoinc: crate::autoinc::Counters,
    media: std::collections::HashSet<[u8; 16]>,
    media_sets: std::collections::HashMap<[u8; 16], Vec<[u8; 16]>>,
    waited_ms: i64,
    slept_in_test: i64,
    work_date: Option<i32>,
    language: i32,
    trigger_setups: crate::globaltriggers::Asked,
    /// What the test read so far: what an undone open read does not count.
    watch: al_data::memory::WatchSaved,
    storage_calls: crate::StorageCalls,
    /// Whole, not the save's ids: an undone cancellation leaves no restored task (`task-cancel-rolled-back`).
    tasks: crate::tasks::Tasks,
}

/// What the open transaction of a company-open subscriber holds, set aside while the session it starts runs
/// ([`Session::hold_open_tx`]).
pub(crate) struct HeldTx {
    store: al_data::memory::MemStore,
    /// Of the committed store the new session starts with: what it writes shows as a difference.
    mutations: u64,
    isolated_storage: std::collections::HashMap<(String, String), (String, bool, bool)>,
    sequences: std::collections::HashMap<(String, String), crate::sessionops::Sequence>,
    /// The starting session's own [`StartedOpen::held`] and [`StartedOpen::locks_only`].
    outer: (std::collections::BTreeSet<u32>, bool),
}

/// The longest wait for a held lock that is served: a Sleep from 0 to 3000 ms while the lock is held answers the same
/// (Session_IsoLock_LockSet: Sleep(3000)). With 10000 ms BC differs: the waiting session writes no result, probably a lock
/// timeout. The border between the two is not measured.
const LONGEST_LOCK_WAIT_MS: i64 = 3000;

impl Session {
    /// A plain Count or FindSet of a session an open subscriber started, on a table the starting session's transaction holds, reads
    /// the committed rows and does not wait (corpus-pr2655:"LT CTX Tests"/Session_Insert_ReadSet, Session_IsoLock_ReadSet): the watch of
    /// the held tables is set aside for it. A FindSet under UpdLock waits until that transaction ends (Session_IsoLock_LockSet).
    pub(crate) fn held_read_begins(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
    ) -> Result<Option<al_data::memory::WatchSaved>, Signal> {
        if !self.started_open.held.contains(&t.object) || rec.borrow().temporary {
            return Ok(None);
        }
        // The view without its isolation, which `plain_view` counts as one more setting.
        let level = std::mem::take(&mut rec.borrow_mut().read_isolation);
        let view = crate::records::plain_view(&rec.borrow()) && rec.borrow().filters.is_empty();
        rec.borrow_mut().read_isolation = level;
        let isolation = level.assigned();
        if !view || self.tx.transaction_type != crate::transaction_type::TRANSACTION_TYPE_UPDATE_NO_LOCKS {
            return Ok(None);
        }
        if method == RecordOp::FindSet && isolation == ISOLATION_UPDLOCK && self.started_open.locks_only {
            self.started_open.waits = true;
            return Err(Signal::Unsupported(
                "a session that waits for a lock of the session that started it".into(),
            ));
        }
        let measured = matches!(method, RecordOp::Count | RecordOp::FindSet)
            && isolation == 0
            && !self.tx.open.locked_tables.iter().any(|l| l.table == t.object);
        Ok(measured.then(|| self.store.watch_save()))
    }

    /// The session `id` stopped at its wait ([`StartedOpen::waits`]): it runs again when the open transaction ends.
    pub(crate) fn wait_for_open_tx(&mut self, id: i32, codeunit: i32) {
        if self.started_open.waiting.is_empty() {
            self.started_open.waiting_since = self.waited_ms;
        }
        self.started_open.waiting.push((id, codeunit));
        self.forget_refusal();
    }

    /// The transaction of the OnCompanyOpen subscribers ends: the sessions that wait for its locks go on. They did nothing before
    /// their wait, so each runs from its start. A transaction that wrote, and a longer wait than the measured one, are refused.
    fn end_open_tx(&mut self) -> Result<(), Signal> {
        let waiting = std::mem::take(&mut self.started_open.waiting);
        let too_long = self.waited_ms - self.started_open.waiting_since > LONGEST_LOCK_WAIT_MS;
        if !waiting.is_empty() && (too_long || self.store.has_uncommitted()) {
            return Err(Signal::Unsupported(
                "a session that waits for a lock (not pinned)".into(),
            ));
        }
        self.commit_before_completed_step();
        for (id, codeunit) in waiting {
            self.started_open.again = Some(id);
            let used = std::mem::replace(&mut self.ret_used, true);
            let ran = self.start_background_session(codeunit, None, None);
            self.ret_used = used;
            ran?;
        }
        Ok(())
    }

    /// Whether a guarded static `XmlPort.Import` inside a TryFunction runs where a cell measured it: directly in one whose result
    /// is used, in a company-open subscriber of a started session (corpus-pr2655:"LT COS Tests", the XMLPORT cells; assumption
    /// `started-session-company-open`).
    pub(crate) fn import_in_try_measured(&self) -> bool {
        self.background_session && self.opening_company && self.used_try_in_this_world()
    }

    /// Whether `event` of `object` is OnAfterLogin, the isolated company-open event a raise reaches
    /// (OnCompanyOpenCompleted is run by [`Session::call_completed_subscriber`], the two others are not isolated).
    pub(crate) fn raises_open_login(&self, object: usize, event: &str) -> bool {
        self.started_open.plan.iter().any(|step| {
            matches!(step, OpenStep::Login { publisher: (o, r), .. }
                if *o == object && self.engine.program.objects[*o].routines[*r].name.eq_ignore_ascii_case(event))
        })
    }

    /// The tables the open transaction inserted rows into or locked. `None`: nothing is held, or a write other than an Insert.
    fn held_tables(&self) -> Option<std::collections::BTreeSet<u32>> {
        let open = &self.tx.open;
        let mut tables: std::collections::BTreeSet<u32> = open.tables_inserted.iter().map(|t| t.0).collect();
        let inserts_only = (open.writes.iter()).all(|w| w.kind == crate::state::TxWriteKind::Insert)
            && self.store.tables_rolled_back_since(0) == tables
            && !self.store.virtual_write_pending()
            && open.deferred_insert.is_none();
        tables.extend(open.locked_tables.iter().map(|l| l.table));
        tables.extend(open.locks.isolation_lock_tables.iter().map(|t| t.0));
        (inserts_only && !tables.is_empty()).then_some(tables)
    }

    /// A subscriber of OnCompanyOpen starts a session while its transaction holds inserted rows or locks: the new session starts
    /// with the committed rows (corpus-pr2655:"LT COS Tests", the cells INSERT, LOCK, RILOCK, RRLOCK, REPEAT and RRILOCK with
    /// SESSION; assumption `company-open-pending-transaction`). `None`: a shape no cell measured.
    pub(crate) fn hold_open_tx(&mut self) -> Option<HeldTx> {
        let rows_and_locks_only = self.events.isolated_subscribers.is_empty()
            && self.isolated_storage == self.isolated_committed
            && !self.sequence_step_open();
        let tables = rows_and_locks_only.then(|| self.held_tables()).flatten()?;
        let store = self.store.clone();
        al_data::Store::rollback(&mut self.store);
        self.store.watch_window(tables.clone());
        let locks_only = !store.has_uncommitted();
        let outer = (
            std::mem::replace(&mut self.started_open.held, tables),
            std::mem::replace(&mut self.started_open.locks_only, locks_only),
        );
        Some(HeldTx {
            outer,
            store,
            mutations: self.store.mutations(),
            isolated_storage: self.isolated_storage.clone(),
            sequences: self.sequences.clone(),
        })
    }

    /// The session started under [`Session::hold_open_tx`] ended: the open transaction goes on with what it held, on top of the rows
    /// the session committed (corpus-pr2655:"LT CTX Tests", the Session_IsoLock and Session_Insert cells). Whether the session is a
    /// measured one: it wrote rows of other tables only and made no other read of a table the transaction holds than
    /// [`Session::held_read_begins`] lets through. One that waits did nothing.
    pub(crate) fn put_back_open_tx(&mut self, held: HeldTx) -> bool {
        let reached = self.store.watch_window_end().is_some();
        let wrote = self.store.mutations() != held.mutations;
        let kept = self.isolated_storage == held.isolated_storage && self.sequences == held.sequences;
        (self.started_open.held, self.started_open.locks_only) = held.outer;
        let watch = held.store.watch_save();
        let on_top = wrote && self.store.put_open_change(&held.store);
        match on_top {
            true => self.store.watch_put_back(watch),
            false => self.store.put_back(held.store),
        }
        assume(Assumption::CompanyOpenPendingTransaction);
        match self.started_open.waits {
            true => !wrote && kept,
            false => !reached && kept && (on_top || !wrote),
        }
    }

    /// The steps the sessions `StartSession` starts from now on open their company with (al-testrun `started_open::plan`).
    pub fn set_started_open(&mut self, plan: Vec<OpenStep>) {
        self.store.follow_first_reads(!plan.is_empty());
        self.started_open.plan = plan.into();
    }

    /// What the sessions `StartSession` starts from now on must not read when they open their company.
    pub fn set_started_open_unknown(&mut self, unknown: UnknownState) {
        self.started_open.unknown = unknown.into();
    }

    /// Opens the company in the session just started. A failed open answers false to the function form and raises from a
    /// statement: of the test itself for every error (corpus-pr2924:"LT SIE Tests"/OnCompanyOpen_Error_AssertError), of a
    /// subscriber for the end of a chain (corpus-pr2924:"LT SCH Tests"/StartSession_StatementOnOpen_Thirteen). Any other
    /// statement keeps main's answer ([`StartForm::answers`]). `timeout`: the call has a Timeout.
    pub(crate) fn run_started_open(&mut self, form: StartForm, timeout: bool) -> Opened {
        let plan = self.started_open.plan.clone();
        if plan.is_empty() {
            return Opened::NoSubscriber;
        }
        let storage_calls = self.take_storage_calls();
        let before = Before {
            saved: self.isolated_subscriber_save(),
            committed_row_version: self.tx.committed_row_version,
            isolated_storage: self.isolated_storage.clone(),
            isolated_committed: self.isolated_committed.clone(),
            sequences: self.sequences.clone(),
            autoinc: self.autoinc.clone(),
            media: self.media.objects.borrow().keys().copied().collect(),
            media_sets: self.media.sets.borrow().clone(),
            waited_ms: self.waited_ms,
            slept_in_test: self.slept_in_test,
            work_date: self.work_date,
            language: self.global_language(),
            trigger_setups: self.trigger_setups_asked(),
            watch: self.store.watch_save(),
            storage_calls,
            tasks: self.tasks.clone(),
        };
        let unknown = self.started_open.unknown.clone();
        self.store.watch_window(unknown.tables.clone());
        let counter = self.store.change_counter();
        let hits = take_hit_bits();
        let read_before = self.company_open_assumed.get();
        let left = self.left_stamp();
        self.opening_company = true;
        let waiting = std::mem::take(&mut self.started_open.waiting);
        let starter_kept = std::mem::take(&mut self.started_open.kept_by_cache);
        let asks = self.started_open.asks;
        self.started_open.asks = asks.with(Assumption::StartedSessionCompanyOpen);
        let mut opened = Opened::Ran;
        let tasks = self.tasks.count();
        let unmeasured = self.started_open.unmeasured_changes;
        // The tasks there were when the OnCompanyOpen transaction ended; inside `None`: it is not served.
        let mut ended = None;
        for step in plan.iter() {
            if matches!(step, OpenStep::Login { .. } | OpenStep::Completed(..)) && ended.is_none() {
                ended = Some(self.end_open_task_tx(tasks));
            }
            opened = match (self.started_open_step(step), step) {
                (Ok(()), _) => continue,
                (Err(Signal::Error(e)), OpenStep::Open(..) | OpenStep::Initialization { .. }) if form.answers(&e) => {
                    self.started_open.open_error = self.open_error_of(&e, step);
                    // A subscriber's own error whose text no cell gives: a statement keeps main's answer.
                    match (form, e.raised_by.chain_end, &self.started_open.open_error) {
                        (StartForm::OfTest, None, None) => Opened::NotServed,
                        _ => Opened::Failed,
                    }
                }
                _ => Opened::NotServed,
            };
            break;
        }
        // A task of an isolated subscriber that ends without an error is not measured.
        if opened == Opened::Ran && ended.unwrap_or_else(|| self.end_open_task_tx(tasks)) != Some(self.tasks.count()) {
            opened = Opened::NotServed;
        }
        let storage_calls = self.take_storage_calls();
        let read_unknown = self.store.watch_window_end().is_some() || storage_calls.read(&unknown.storage);
        // A subscriber that sleeps: the session opens after it (corpus-pr2655:"LT CTX Tests", the Session_ cells). Whether the time counts
        // for a Timeout of the call is not measured.
        let slept = timeout && self.slept_in_test != before.slept_in_test;
        if read_unknown || slept || self.started_open.unmeasured_changes != unmeasured {
            opened = Opened::NotServed;
        }
        if opened == Opened::Ran && self.end_open_tx().is_err() {
            opened = Opened::NotServed;
        }
        // A session that waits for the locks of a transaction that ends with an error is not measured.
        if !std::mem::replace(&mut self.started_open.waiting, waiting).is_empty() {
            opened = Opened::NotServed;
        }
        self.opening_company = false;
        // Without the cache's answer the set would raise: the function form answers false and a statement of the test raises. A
        // statement of the test session outside a test method would undo the open and go on.
        let kept_by_cache = std::mem::replace(&mut self.started_open.kept_by_cache, starter_kept)
            && (matches!(form, StartForm::Function | StartForm::OfTest) || self.started_open.chain.depth > 1);
        self.started_open.asks = asks;
        // Media of a session that ends with an error, and media an undo would have to take back, are not measured.
        let media_made = self.media.objects.borrow().len() != before.media.len();
        if opened == Opened::NotServed || (opened == Opened::Failed && media_made) {
            self.undo_started_open(before);
            self.company_open_assumed.set(read_before);
            take_hit_bits();
            add_hit_bits(hits);
            return Opened::NotServed;
        }
        // The open of the session that started this one goes on only because this one did: its test rests on the same answer.
        self.started_open.kept_by_cache |= kept_by_cache;
        let known = &before.trigger_setups.0;
        self.started_open.asked = (self.events.global_setups.keys().copied())
            .filter(|t| !known.contains_key(t))
            .collect();
        self.add_storage_calls(&before.storage_calls);
        self.add_storage_calls(&storage_calls);
        // Before the marks: a write the error takes back is no reader's.
        if opened == Opened::Failed && self.writes_pending() {
            self.rollback_failed_run();
        }
        // A test sees of the open what it left: the rows, the globals of the SingleInstance codeunits and the filters in filter
        // group 1 carry its marks to their readers, everything else marks the test.
        let read = self.company_open_assumed.replace(read_before);
        let marks = (take_hit_bits() | read).with(Assumption::StartedSessionCompanyOpen);
        add_hit_bits(hits);
        if self.left_in_session(&left, marks)
            || opened == Opened::Failed
            || kept_by_cache
            || media_made
            || self.autoinc != before.autoinc
        {
            add_hit_bits(marks);
            self.started_open.asks = asks | marks;
        }
        self.mark_tables_changed_since(counter, marks);
        if self.isolated_storage != before.isolated_storage {
            self.store.write_kept(KeptState::IsolatedStorage, marks);
        }
        if self.sequences != before.sequences {
            self.store.write_kept(KeptState::NumberSequences, marks);
        }
        if opened == Opened::Ran {
            self.fresh_started_tx();
        }
        opened
    }

    /// Whether the open left something besides rows that nothing carries `marks` for. The SingleInstance codeunits and the filters
    /// in filter group 1 do: they are the started session's own, none is there when it opens, and they end with it. Isolated
    /// storage and the number sequences carry them to who uses them ([`KeptState`]).
    fn left_in_session(&mut self, before: &crate::LeftStamp, marks: HitBits) -> bool {
        let mut change = before.changed(&self.left_stamp());
        (change.isolated_storage, change.number_sequences) = (false, false);
        let singles = std::mem::take(&mut change.singles).into_keys().collect();
        let unmarked = self.mark_singles_held(&[(marks, Some(&singles))]);
        self.global_group1.filters.mark(marks);
        !change.is_empty() || unmarked != HitBits::EMPTY || *self.last_error != Default::default()
    }

    /// The started session ended: BC keeps a trigger setup per session (`globaltriggers.rs`), and the test session never asked for
    /// those of the open, so its next write of such a table asks, as if no subscriber had run. `starter`: the starter's own.
    pub(crate) fn drop_open_asks(&mut self, starter: Vec<usize>) {
        for t in std::mem::replace(&mut self.started_open.asked, starter) {
            self.events.global_setups.remove(&t);
        }
    }

    /// The marks of a company open in a started session that an answer the session keeps carries to who takes it later. `made`:
    /// the marks its ask made.
    pub(crate) fn asked_of_open(&self, made: HitBits) -> HitBits {
        match made.has(Assumption::StartedSessionCompanyOpen) {
            true => made | self.started_open.asks,
            false => self.started_open.asks,
        }
    }

    /// Commits a task the OnCompanyOpen transaction created: its row is written without opening the write phase, so
    /// nothing else commits it (BC 28.5, al-runner pull request 12131, assumption `started-session-company-open`: one task
    /// is scheduled). The tasks there are now, or `None` for a task beside another write, which has no reading.
    fn end_open_task_tx(&mut self, before: usize) -> Option<usize> {
        let now = self.tasks.count();
        if now > before && self.writes_pending() {
            if self.tx.phase == crate::transactions::TxPhase::Write {
                return None;
            }
            self.commit_transaction();
        }
        Some(now)
    }

    fn started_open_step(&mut self, step: &OpenStep) -> Result<(), Signal> {
        let isolated = matches!(step, OpenStep::Completed(..) | OpenStep::Login { .. });
        if isolated {
            self.end_open_tx()?;
        }
        self.store.server_subscriber_starts();
        let at_login_event = match step {
            OpenStep::Completed(..) => true,
            OpenStep::Login { publisher: (o, r), .. } => {
                (self.engine.program.objects[*o].routines[*r].name).eq_ignore_ascii_case("OnAfterLogin")
            }
            _ => false,
        };
        let before = std::mem::replace(&mut self.started_open.at_login_event, at_login_event);
        let starter = std::mem::replace(&mut self.started_open.isolated_step, isolated);
        let ran = self.run_started_open_step(step);
        self.started_open.isolated_step = starter;
        self.started_open.at_login_event = before;
        ran
    }

    fn run_started_open_step(&mut self, step: &OpenStep) -> Result<(), Signal> {
        match step {
            &OpenStep::Open(o, r) => self.call_parameterless_subscriber(o, r),
            &OpenStep::Completed(o, r) => self.call_completed_subscriber(o, r),
            // One raise per subscriber: the read of one is an earlier read of another for the next (`server_reads.rs`).
            OpenStep::Initialization { publisher, subscribers } => subscribers.iter().try_for_each(|s| {
                self.store.server_subscriber_starts();
                self.raise_to(publisher.0, publisher.1, std::slice::from_ref(s))
            }),
            OpenStep::Login { publisher, subscribers } => self.raise_to(publisher.0, publisher.1, subscribers),
            OpenStep::Refused(why) => Err(Signal::unsupported(why.clone())),
        }
    }

    /// The text of the error a StartSession statement raises because `e` left the subscriber `step` of the session it started
    /// (corpus-pr2924:"LT SIE Tests"/OnCompanyOpen_Error_StatementInTry,
    /// corpus-pr2924:"LT SIE Tests"/OnAfterInitialization_Error_StatementInTry). The end of a chain is wrapped once per session whose company did not open
    /// (corpus-pr2924:"LT SCH Tests"/StartSession_OwnStatementInTryFunction_WrappedError). That cell pins the start of each level
    /// and of the innermost text; the stack trace after each level and the one backslash per line break of the innermost text
    /// are measured on a standalone app only. `None`: an error, an event or a company no cell measured.
    fn open_error_of(&mut self, e: &AlError, step: &OpenStep) -> Option<OpenError> {
        let inside = self.started_open.open_error.take();
        let of_chain = e.raised_by.chain_end.is_some();
        let inner = match e.raised_by.chain_end {
            Some(ChainEnd::NotOpened) => inside?.text,
            None if e.message.is_empty() => EMPTY_ERROR.to_string(),
            Some(ChainEnd::TooDeep) | None => e.message.replace("\r\n", "\\"),
        };
        if self.works_elsewhere() || e.call_stack.contains(UNTRACKED_CALL_STACK) {
            return None;
        }
        let company = &self.cx.company;
        let mut frames = e.call_stack.replace('\n', "\\");
        match step {
            OpenStep::Open(..) => {}
            // Microsoft's subscriber of OnCompanyOpen raises the event. Line 18 is measured on the 28 series; the source of
            // `Init` is the same in every version al-testrun `started_open.rs` names.
            OpenStep::Initialization { .. } if !of_chain => {
                let app = e.call_stack.lines().last()?.split_once(" - ")?.1;
                frames += &format!("\\\"System Initialization Impl.\"(CodeUnit 151).Init line 18 - {app}");
            }
            _ => return None,
        }
        let text = format!(
            "While opening company '{company}', the following error occurred: '{inner}'\\\\AL stack trace:\\{frames}\\\"Company Triggers\"(CodeUnit 2000000003).OnCompanyOpen(Event) line 2\\"
        );
        Some(OpenError { text, of_chain })
    }

    /// AL code of the test caught `e` (`by`): the error that becomes the last error, `None` when the last error stays. An
    /// `asserterror` that holds only the StartSession statement whose session did not open keeps it, a TryFunction that holds the
    /// statement itself gets code and text (corpus-pr2924:"LT SCH Tests"/StartSession_OwnStatementAssertError_EmptyError,
    /// corpus-pr2924:"LT SCH Tests"/StartSession_OwnStatementInTryFunction_WrappedError). That an error from before stays is
    /// measured on a standalone app only: the cell clears it first. Caught any other way, the text stays unpinned.
    pub(crate) fn caught_not_opened(&mut self, e: AlError, by: TrappedBy) -> Option<AlError> {
        if e.raised_by.chain_end != Some(ChainEnd::NotOpened) || self.background_session {
            return Some(e);
        }
        let Some(OpenError { text, of_chain }) = self.started_open.open_error.take() else {
            return Some(e);
        };
        // The catcher added the frames of the routines still running (`add_top_frame`).
        let routines_left = e.frames().len().checked_sub(self.call_stack.len());
        // A subscriber's own error has more measured catches than the end of a chain: an asserterror with other statements,
        // one around a procedure that holds the statement, and a Codeunit.Run whose OnRun does (a standalone app, the 28 series).
        // How many procedures are between the statement and the catcher is not a shape of its own.
        let gets_text = match (by, routines_left) {
            (TrappedBy::AssertError { lone }, Some(0)) if !of_chain || matches!(lone, LoneBody::StartSession) => false,
            (TrappedBy::TryFunction, Some(1)) => true,
            (TrappedBy::TryFunction | TrappedBy::AssertError { .. } | TrappedBy::GuardedRun, Some(1..))
                if !of_chain =>
            {
                true
            }
            // Caught any other way, a subscriber's own error is not measured: the last error stays, as on main.
            _ if !of_chain => false,
            _ => return Some(e),
        };
        assume(match of_chain {
            true => Assumption::StartedSessionChain,
            false => Assumption::StartedSessionCompanyOpen,
        });
        gets_text.then(|| AlError {
            // What the other readers answer for a subscriber's own error is not measured: main raises none, so they read the
            // error from before the call.
            earlier: (!of_chain).then(|| Box::new((*self.last_error).clone().for_unmeasured_reader())),
            ..wrapped(e, text)
        })
    }

    /// The result of a test: no AL code caught the error of its StartSession statement whose session did not open because of a
    /// subscriber's own error, so the test fails with the text (a standalone app, the 28 series). Any other result stays.
    pub fn uncaught_not_opened<T>(&mut self, result: Result<T, Signal>) -> Result<T, Signal> {
        match result {
            Err(Signal::Error(e)) if e.raised_by.chain_end == Some(ChainEnd::NotOpened) => {
                let Some(OpenError { text, .. }) = self.started_open.open_error.take_if(|o| !o.of_chain) else {
                    return Err(Signal::Error(e));
                };
                assume(Assumption::StartedSessionCompanyOpen);
                Err(Signal::Error(Box::new(wrapped(*e, text))))
            }
            result => result,
        }
    }

    /// The session as it was before the open: its data, also what a subscriber committed, and the state a new session starts with
    /// ([`Session::park_session`]).
    fn undo_started_open(&mut self, before: Before) {
        let (store, demo_written, ..) = before.saved;
        self.store.restore(store);
        self.store.watch_put_back(before.watch);
        self.add_storage_calls(&before.storage_calls);
        self.demo_written.put_back(demo_written);
        self.tasks = before.tasks;
        self.media
            .objects
            .borrow_mut()
            .retain(|id, _| before.media.contains(id));
        *self.media.sets.borrow_mut() = before.media_sets;
        self.isolated_storage = before.isolated_storage;
        self.isolated_committed = before.isolated_committed;
        self.sequences = before.sequences;
        self.autoinc = before.autoinc;
        self.waited_ms = before.waited_ms;
        self.slept_in_test = before.slept_in_test;
        self.tx.committed_row_version = before.committed_row_version;
        self.work_date = before.work_date;
        self.put_back_trigger_setups(before.trigger_setups);
        if self.global_language() != before.language {
            self.events.caption_context_revision += 1;
            self.set_language(before.language);
        }
        self.park_session(self.session_id_override);
        self.forget_refusal();
    }

    /// The codeunit of the started session starts with a new transaction.
    fn fresh_started_tx(&mut self) {
        self.tx = self.tx.of_next_session();
    }
}

impl crate::TxState {
    /// The transaction state a session started from `self` begins with: nothing open, the database's row version, and a
    /// transaction count of its own. `ended` never starts at 0 again, so that a record variable that was given an isolation
    /// level before (`ReadIsolation::assigned_in`) does not count as assigned in the new transaction.
    pub(crate) fn of_next_session(&self) -> crate::TxState {
        crate::TxState {
            committed_row_version: self.committed_row_version,
            ended: self.ended + 1,
            ..crate::TxState::fresh()
        }
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn a_session_started_from_a_transaction_counts_on_from_it() {
        let mut tx = crate::TxState::fresh();
        tx.ended = 3;
        tx.committed_row_version = 7;
        let next = tx.of_next_session();
        assert_eq!((next.ended, next.committed_row_version), (4, 7));
        assert_eq!(next.of_next_session().ended, 5);
    }
}

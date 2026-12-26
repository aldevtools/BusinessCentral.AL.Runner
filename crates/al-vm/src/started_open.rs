//! The company open of a session `StartSession` starts: before its codeunit runs, the session raises Company Triggers
//! OnCompanyOpen, the login's OnAfterLogin and OnCompanyOpenCompleted to the subscribers of the plan the runner made
//! (al-testrun `started_open.rs`), as the test session does (corpus-pr2655:"LT COS Tests", assumption
//! `started-session-company-open`). An error of an OnCompanyOpen subscriber makes `StartSession` return false. A subscriber the
//! runner refuses, and every shape no cell measured, leaves the session as if no subscriber had run.
//!
//! Entry points: [`Session::set_started_open`], [`Session::set_started_open_unknown`], `Session::run_started_open` (called by `bgsession.rs`).

use crate::Session;
use crate::recmeta::{ISOLATION_REPEATABLE_READ, ISOLATION_UPDLOCK};
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, assume, take_hit_bits};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_data::SnapshotStore;
use al_data::memory::KeptState;

/// One step of the open, in the order BC runs them.
#[derive(Debug, Clone)]
pub enum OpenStep {
    /// A subscriber (object, routine) of OnCompanyOpen: they share one transaction.
    Open(usize, usize),
    /// A subscriber of OnCompanyOpenCompleted, isolated.
    Completed(usize, usize),
    /// The isolated event OnAfterLogin: its publisher routine and the subscribers it reaches.
    Login {
        publisher: (usize, usize),
        subscribers: Vec<(usize, usize)>,
    },
}

/// What earlier code left that nobody knows, so that a test that reads it is not run (al-testrun `carry_after.rs` `watch_left`).
/// A company-open subscriber that reads it keeps main's answer: the session opens as if it had no subscriber.
#[derive(Debug, Clone, Default)]
pub struct UnknownState {
    pub tables: std::collections::BTreeSet<u32>,
    pub storage: crate::StorageSet,
}

/// The tables (object index) the test codeunits of a run used, in run order: the data cache belongs to the server, not to the
/// codeunit, so a table an earlier codeunit used may be in it. Shared by the sessions of a codeunit.
#[derive(Debug, Clone, Default)]
pub struct UsedTables {
    earlier: std::rc::Rc<std::collections::BTreeSet<u32>>,
    all: std::rc::Rc<std::cell::RefCell<std::collections::BTreeSet<u32>>>,
}

impl UsedTables {
    /// The next codeunit of the run starts: what was used until now is an earlier codeunit's.
    pub fn next_codeunit(&mut self) {
        self.earlier = std::rc::Rc::new(self.all.borrow().clone());
    }
}

/// What the sessions the running test codeunit starts open their company with.
#[derive(Debug, Default)]
pub struct StartedOpen {
    plan: std::rc::Rc<[OpenStep]>,
    unknown: std::rc::Rc<UnknownState>,
    /// The last session started did not open its company: an OnCompanyOpen subscriber raised an error.
    pub(crate) failed: bool,
    /// How many of the sessions running now a company-open subscriber of a started session started.
    pub(crate) from_open: usize,
    /// A subscriber started sessions without an end ([`MAX_FROM_OPEN`]): the session the test started, and every one below it,
    /// opens as if it had no subscriber.
    pub(crate) endless: bool,
    /// Per table (object index), the last of the reads of [`cache_rank`] the codeunit's sessions made: what the server's data
    /// cache answers from then on.
    cached: std::collections::HashMap<u32, u8>,
    used: UsedTables,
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
    /// What every answer the running session keeps of its asks rests on ([`Session::asked_of_open`]): the open itself, while it
    /// runs, and what it left that nothing carries its marks for.
    pub(crate) asks: HitBits,
    /// The tables (object index) whose trigger setup the open of the running session asked for: the answers end with the session
    /// ([`Session::drop_open_asks`]).
    pub(crate) asked: Vec<usize>,
}

/// The guard against a subscriber that starts a session each time, which never ends: with this many sessions open inside one
/// another the next start gives main's answer for all of them. Not a value of BC.
pub(crate) const MAX_FROM_OPEN: usize = 16;

/// How the open of a started session ended.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Opened {
    /// No subscriber ran, or what they did was undone.
    NotRun,
    Ran,
    /// An OnCompanyOpen subscriber raised an error: the session does not start.
    Failed,
}

/// The data of the session before the open, for the undo past a Commit ([`Session::undo_started_open`]).
struct Before {
    saved: crate::isolated_commit::Saved,
    committed_row_version: i64,
    isolated_storage: std::collections::HashMap<(String, String), (String, bool, bool)>,
    isolated_committed: std::collections::HashMap<(String, String), (String, bool, bool)>,
    sequences: std::collections::HashMap<(String, String), crate::sessionops::Sequence>,
    autoinc: std::collections::HashMap<(String, u32), i64>,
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

/// The longest wait for a lock a cell measured (Session_IsoLock_LockSet: Sleep(3000) while the lock is held).
const LONGEST_LOCK_WAIT_MS: i64 = 3000;

/// The rank of a read that shows a table without a row: no later read of the table is a first one until an Insert.
const CACHED_EMPTY: u8 = 4;
/// The rank of a read no cell measured, and of the source table of a CalcFields: no later read of the table is a first one.
const CACHED_ALL: u8 = 5;

/// The rank of a plain read of a table in the order the cells of corpus:"LT CTX Tests" made them (Read_COUNT_U, Read_FINDFIRST_U,
/// Read_FINDLAST_U, Read_FEFINDSET_U). `None`: a read after which each of them still started the transaction (a Get, a FindSet that
/// returned a row, an IsEmpty of a table with rows).
fn cache_rank(method: RecordOp, read: &Value) -> Option<u8> {
    match (method, read) {
        (RecordOp::Count, Value::Integer(n)) if *n > 0 => Some(1),
        (RecordOp::FindFirst, Value::Boolean(true)) => Some(2),
        (RecordOp::FindLast, Value::Boolean(true)) => Some(3),
        (RecordOp::Get | RecordOp::FindSet, Value::Boolean(true)) | (RecordOp::IsEmpty, Value::Boolean(false)) => None,
        (RecordOp::Count, Value::Integer(0))
        | (RecordOp::FindFirst | RecordOp::FindLast | RecordOp::FindSet, Value::Boolean(false))
        | (RecordOp::IsEmpty, Value::Boolean(true)) => Some(CACHED_EMPTY),
        _ => Some(CACHED_ALL),
    }
}

impl Session {
    /// Whether a plain read, made at UpdateNoLocks by a company-open subscriber of a started session, is one the server's data cache
    /// cannot answer: it goes to the database and starts the transaction. The first Count, FindFirst, FindLast, FindSet of no row and
    /// CalcFields of a count of the table did, the same read of a later session did not (corpus:"LT CTX Tests", the Read_ cells in
    /// their order; assumption `company-open-pending-transaction`). Notes the read for the later ones.
    pub(crate) fn read_past_cache(
        &mut self,
        method: RecordOp,
        t: &al_data::TableDef,
        rec: &crate::records::Rec,
        args: &[Value],
        read: &Value,
    ) -> bool {
        if self.started_open.plan.is_empty() && !self.opening_company {
            return false;
        }
        self.started_open.used.all.borrow_mut().insert(t.object);
        // The cells' table was empty at the first IsEmpty, then took its row, and the first Count after that started.
        if method == RecordOp::Insert && self.started_open.cached.get(&t.object) == Some(&CACHED_EMPTY) {
            self.started_open.cached.remove(&t.object);
        }
        if !Self::is_read_call(method) {
            return false;
        }
        let r = rec.borrow();
        // A read under a locking ReadIsolation before the first plain one did not fill the cache (the Lock_ cells before Read_).
        if matches!(
            r.read_isolation.assigned(),
            ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK
        ) {
            return false;
        }
        let plain = crate::records::plain_view(&r)
            && r.filters.is_empty()
            && r.read_isolation.assigned() == 0
            && self.tx.transaction_type == crate::transaction_type::TRANSACTION_TYPE_UPDATE_NO_LOCKS;
        drop(r);
        let (table, rank) = match method {
            RecordOp::CalcFields => match self.counted_table(t, args) {
                Some(source) => (source, CACHED_ALL),
                None => return false,
            },
            _ => match cache_rank(method, read) {
                Some(rank) => (t.object, rank),
                None => return false,
            },
        };
        self.started_open.used.all.borrow_mut().insert(table);
        let cached = self.started_open.cached.entry(table).or_default();
        let before = std::mem::replace(cached, rank.max(*cached));
        let first = match (method, rank) {
            (RecordOp::FindSet | RecordOp::CalcFields, _) => before == 0,
            (_, CACHED_EMPTY | CACHED_ALL) => false,
            _ => before < rank,
        };
        // What an earlier codeunit read may still be in the cache, so nobody knows whether this read goes past it: main's answer.
        let earlier = self.started_open.used.earlier.contains(&table);
        plain && first && !earlier && self.background_session && self.opening_company
    }

    /// A plain Count or FindSet of a session an open subscriber started, on a table the starting session's transaction holds, reads
    /// the committed rows and does not wait (corpus:"LT CTX Tests"/Session_Insert_ReadSet, Session_IsoLock_ReadSet): the watch of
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
            let ran = self.start_background_session(codeunit, None, None, None);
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
    /// the session committed (corpus:"LT CTX Tests", the Session_IsoLock and Session_Insert cells). Whether the session is a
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
            false => self.store.restore(held.store),
        }
        assume(Assumption::CompanyOpenPendingTransaction);
        match self.started_open.waits {
            true => !wrote && kept,
            false => !reached && kept && (on_top || !wrote),
        }
    }

    /// The steps the sessions `StartSession` starts from now on open their company with (al-testrun `started_open::plan`).
    pub fn set_started_open(&mut self, plan: Vec<OpenStep>, used: UsedTables) {
        self.started_open.plan = plan.into();
        self.started_open.used = used;
    }

    /// What the sessions `StartSession` starts from now on must not read when they open their company.
    pub fn set_started_open_unknown(&mut self, unknown: UnknownState) {
        self.started_open.unknown = unknown.into();
    }

    /// Opens the company in the session just started. `value_used`: the caller uses what `StartSession` returns (a failed open
    /// of a call that does not is not measured). `timeout`: the call has a Timeout.
    pub(crate) fn run_started_open(&mut self, value_used: bool, timeout: bool) -> Opened {
        let plan = self.started_open.plan.clone();
        if plan.is_empty() {
            return Opened::NotRun;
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
        };
        let unknown = self.started_open.unknown.clone();
        self.store.watch_window(unknown.tables.clone());
        let counter = self.store.change_counter();
        let hits = take_hit_bits();
        let read_before = self.company_open_assumed.get();
        let left = self.left_stamp();
        self.opening_company = true;
        let waiting = std::mem::take(&mut self.started_open.waiting);
        let asks = self.started_open.asks;
        self.started_open.asks = asks.with(Assumption::StartedSessionCompanyOpen);
        let mut opened = Opened::Ran;
        for step in plan.iter() {
            opened = match (self.started_open_step(step), step) {
                (Ok(()), _) => continue,
                (Err(Signal::Error(_)), OpenStep::Open(..)) if value_used => Opened::Failed,
                _ => Opened::NotRun,
            };
            break;
        }
        let storage_calls = self.take_storage_calls();
        let read_unknown = self.store.watch_window_end().is_some() || storage_calls.read(&unknown.storage);
        // A subscriber that sleeps: the session opens after it (corpus:"LT CTX Tests", the Session_ cells). Whether the time counts
        // for a Timeout of the call is not measured.
        let slept = timeout && self.slept_in_test != before.slept_in_test;
        if read_unknown || self.started_open.endless || slept {
            opened = Opened::NotRun;
        }
        if opened == Opened::Ran && self.end_open_tx().is_err() {
            opened = Opened::NotRun;
        }
        // A session that waits for the locks of a transaction that ends with an error is not measured.
        if !std::mem::replace(&mut self.started_open.waiting, waiting).is_empty() {
            opened = Opened::NotRun;
        }
        self.opening_company = false;
        self.started_open.asks = asks;
        // Media of a session that ends with an error, and media an undo would have to take back, are not measured.
        let media_made = self.media.objects.borrow().len() != before.media.len();
        if opened == Opened::NotRun || (opened == Opened::Failed && media_made) {
            self.undo_started_open(before);
            self.company_open_assumed.set(read_before);
            take_hit_bits();
            add_hit_bits(hits);
            return Opened::NotRun;
        }
        let known = &before.trigger_setups.0;
        self.started_open.asked = (self.events.global_setups.keys().copied())
            .filter(|t| !known.contains_key(t))
            .collect();
        self.add_storage_calls(&before.storage_calls);
        self.add_storage_calls(&storage_calls);
        // Before the marks: a row the error takes back is no reader's.
        if opened == Opened::Failed && self.store.has_uncommitted() {
            self.rollback_failed_run();
        }
        // A test sees of the open what it left: the rows, the globals of the SingleInstance codeunits and the filters in filter
        // group 1 carry its marks to their readers, everything else marks the test.
        let read = self.company_open_assumed.replace(read_before);
        let marks = (take_hit_bits() | read).with(Assumption::StartedSessionCompanyOpen);
        add_hit_bits(hits);
        if self.left_in_session(&left, marks)
            || opened == Opened::Failed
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
    /// in filter group 1 do: they are the started session's own, none is there when it opens, and they end with it.
    fn left_in_session(&mut self, before: &crate::LeftStamp, marks: HitBits) -> bool {
        let mut change = before.changed(&self.left_stamp());
        let singles = std::mem::take(&mut change.singles).into_keys().collect();
        let unmarked = self.mark_singles_held(&[(marks, Some(&singles))]);
        self.global_group1.filters.mark(marks);
        !change.is_empty() || unmarked != HitBits::EMPTY || self.last_error != Default::default()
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

    fn started_open_step(&mut self, step: &OpenStep) -> Result<(), Signal> {
        match step {
            &OpenStep::Open(o, r) => self.call_parameterless_subscriber(o, r),
            &OpenStep::Completed(o, r) => {
                self.end_open_tx()?;
                self.call_completed_subscriber(o, r)
            }
            OpenStep::Login { publisher, subscribers } => {
                self.end_open_tx()?;
                self.raise_to(publisher.0, publisher.1, subscribers)
            }
        }
    }

    /// The session as it was before the open: its data, also what a subscriber committed, and the state a new session starts with
    /// ([`Session::park_session`]).
    fn undo_started_open(&mut self, before: Before) {
        let (store, demo_written, tasks) = before.saved;
        self.store.restore(store);
        self.store.watch_put_back(before.watch);
        self.add_storage_calls(&before.storage_calls);
        self.demo_written.put_back(demo_written);
        self.tasks.put_back(tasks);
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
        self.tx = crate::TxState {
            committed_row_version: self.tx.committed_row_version,
            ..crate::TxState::fresh()
        };
    }
}

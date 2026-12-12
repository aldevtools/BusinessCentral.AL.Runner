//! The model behind `SessionInformation.SqlStatementsExecuted()` and `SqlRowsRead()` (issue 5580).
//!
//! The corpus pins the sign of a counter's change between two reads, and its size only for the shapes [`sized`] lists
//! (corpus:"LT BL Sql Counters"). So a read gives a tainted value (`Value::SqlCount`,
//! `al_builtins::sqlcount`), and between two reads of a counter the VM classifies what ran (a segment):
//!
//! - nothing that touched the store: no change (corpus:"LT BL Sql Counters"/Counters_NothingBetween);
//! - on a temporary record, exactly one of Get, FindSet with Next to the end, Count, Insert, Modify, Delete: no change
//!   (corpus:"LT BL Sql Counters"/Counters_TemporaryOperations);
//! - on a database table, one step of the sequence corpus:"LT BL Sql Counters"/Counters_TableOperations measured after a Commit, with the steps before it
//!   exactly as measured since that Commit: Get, FindSet with Next to the end, Count, Insert, Modify and Delete of the inserted row.
//!
//! A classified segment adds one to the counter for each pinned increase; any other segment (an operation or an order no test
//! pins, AL code run by a trigger or subscriber, store access outside a record method, a Commit or a rollback) starts a new
//! epoch: reads of different epochs do not compare, so a test that would observe the unknown change is refused.
//!
//! The size of the change is pinned for nine shapes, each measured right after a Commit (no store access between the Commit
//! and the first read) on a table of one Integer key field and one Text field that held exactly the rows the shape needs,
//! for N = 1, 2, 5, 10, 20 (corpus:"LT BL Sql Counters"/RoReset, corpus:"LT BL Sql Counters"/RoMeasure, corpus:"LT BL Sql Counters"/RoRepeat, corpus:"LT BL Sql Counters"/RoSeries, corpus:"LT BL Sql Counters"/RO_Counters_StatementBudget_Repro, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Reads, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Writes, [`sized`]). Such a segment adds its size and keeps the read's chain, so
//! the difference of two reads of one chain is a plain number; a segment classified only by its sign starts a new chain.
//! Logging starts with the session's first read: what ran before it is not known, so a context that reaches back past it is
//! not classified.
//!
//! Database Inserts are buffered, and each record method is also given its cost under the buffer rule that
//! session-system/session/SkSqlBudget.al measured ([`SqlCounters::cost`]); a segment of methods that all have a cost is
//! sized by their sum, whatever came before it, as long as the buffer was known throughout. With nothing buffered, the reads
//! (and a Modify after its Get) have the cost writer TX measured for each method alone ([`SqlCounters::read_cost`]); Inserts
//! made before the session's first read are followed too ([`SqlCounters::pre_insert`]), so a measurement that starts after
//! them knows what they left buffered.
//!
//! The model behind `SqlStatementsExecuted` / `SqlRowsRead`: record methods logged after the first
//! read, segments between two reads sized (`sized`: nine measured shapes right after a Commit, N = 1,
//! 2, 5, 10, 20) or classified by sign against the pinned sequences (session-
//! corpus:"LT BL Sql Counters"), or summed from each method's cost under the insert-buffer rule
//! (`SqlCounters::cost`, SkSqlBudget.al: every fifth buffered Insert sends one statement, a Count
//! sends what is left, the first write to a table by its Global Triggers setup; the AL code of Global
//! Triggers events is muted, `mute_begin`), a new epoch for anything else; `guard` refuses a builtin
//! given a counter value. Entry points: `SqlCounters::read`, `enter`, `leave`, `guard`.

use al_builtins::assumptions::Assumption;
use al_builtins::record_op::RecordOp;
use al_builtins::sqlcount::SqlAssumed;
use al_builtins::value::{SqlCount, SqlCounter, SqlForm, Value};

/// A record method that ran while the counters were active.
#[derive(Debug, Clone)]
struct Event {
    kind: Kind,
    temp: bool,
    table: u32,
    /// Get and FindSet found a row, Next moved, Insert / Modify / Delete wrote without error.
    ok: bool,
    /// Insert, Modify, Delete with RunTrigger.
    trigger: bool,
    /// AL code ran inside (a trigger, a subscriber), or the method ran inside another record method.
    nested: bool,
    /// The primary key, for Get, Insert, Modify and Delete.
    key: Option<Vec<Value>>,
    /// The rows of the table before the method, when the record and its table are of the shape [`sized`] knows: a table
    /// of one Integer key field and one Text field, a record with no filter, key, order, load or isolation set.
    rows_before: Option<usize>,
    /// The record and its table are of the shape corpus:table:"LT SK Rule Line" measured ([`CopyShape`]).
    copy: CopyShape,
    /// What the method cost under the buffer rule ([`SqlCounters::cost`]).
    cost: Cost,
    /// The cost rests on these assumptions, not on pins: a pass through it is flagged.
    assume: Vec<Assumption>,
    /// Every trigger setup ask that used [`SqlCounters::free_in_setup_ask`] in this method ran in a test codeunit with
    /// `TestPermissions = Disabled`, the state of corpus:"LT SZ Sql Budget" ([`ask_pinned`]).
    ask_pinned: bool,
}

/// The cost of one record method under the buffer rule (SkSqlBudget.al).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
enum Cost {
    /// (statements, rows read).
    Exact(i64, i64),
    /// The statements; the rows read are not pinned.
    Statements(i64),
    /// At least this many statements; the rows read are not pinned.
    StatementsAtLeast(i64),
    #[default]
    Unknown,
}

/// What the VM knows about a record method beyond the method itself (`Session::record_op_counted`).
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct OpInfo {
    /// The record and its table are of a shape whose buffered Inserts the corpus measured
    /// (`Session::sql_buffer_shape`).
    pub(crate) buffer_shape: bool,
    /// The method asked the table's Global Triggers setup (the session's first write to the table), with whether the setup
    /// enabled OnDatabaseInsert and whether it enabled anything else; `None` when it did not ask.
    pub(crate) first_write: Option<(bool, bool)>,
    /// The AL code that called the method is in a dependency app (Microsoft's), not the app under test.
    pub(crate) dependency_code: bool,
    /// The record and its table, as far as the cost of a read depends on them (`Session::sql_read_shape`).
    pub(crate) read: ReadShape,
}

/// What the cost of one record method on a database table depends on (`Session::sql_read_shape`).
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct ReadShape {
    /// A database record with no state set but filters in filter group 0 and load fields.
    pub(crate) readable: bool,
    /// The table and filters of SkSqlBudget.al:969-985 (writer TX): the costs of [`SqlCounters::read_cost`] are measured on it.
    pub(crate) measured: bool,
    /// The table has an AutoIncrement field.
    pub(crate) auto_increment: bool,
    /// The fields filtered, one bit each (field index < 64): what tells two queries of one table apart, as far as the history
    /// effect of [`SqlCounters::found_nothing`] goes.
    pub(crate) filters: u64,
}

/// Whether a record of a database table is of the shape whose copy sizes SkSqlBudget.al measured: a table of the fields
/// Code[20], Integer, Text[50], Integer with the first two as its primary key, and a record with no state set but, for
/// `Grouped`, one filter on the first field (the reporter's `SetRange("Group Code", ...)`, corpus:"LT SK Rule Builder"/CopyLines).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub(crate) enum CopyShape {
    #[default]
    No,
    Plain,
    Grouped,
}

/// Whether inserts into a database table may still be buffered: BC sends Inserts in batches, a Count of the table sends
/// what is left (the file header of corpus:"LT SK Sql Budget"), and the next measurement counts what an earlier one left buffered (corpus:"LT SK Sql Budget"/SK_Sizes_CopyOnly).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
enum Buffer {
    /// None: a Commit, a transaction with no database Insert, or a Count of the only table inserted into since.
    Empty,
    /// Inserts into this table only, since the buffer was last known empty, with how many of them are not sent yet.
    Pending(u32, u32),
    #[default]
    Unknown,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Kind {
    Get,
    FindSet,
    FindFirst,
    FindLast,
    IsEmpty,
    Next,
    Count,
    Insert,
    Modify,
    Delete,
    Init,
    DeleteAll,
    SetRange,
    Other,
}

fn kind(m: RecordOp) -> Kind {
    match m {
        RecordOp::Get => Kind::Get,
        RecordOp::FindSet => Kind::FindSet,
        RecordOp::FindFirst => Kind::FindFirst,
        RecordOp::FindLast => Kind::FindLast,
        RecordOp::IsEmpty => Kind::IsEmpty,
        RecordOp::Next => Kind::Next,
        RecordOp::Count => Kind::Count,
        RecordOp::Insert => Kind::Insert,
        RecordOp::Modify => Kind::Modify,
        RecordOp::Delete => Kind::Delete,
        RecordOp::Init => Kind::Init,
        RecordOp::DeleteAll => Kind::DeleteAll,
        // Methods that neither read nor write the table: SetFilter and SetLoadFields cost nothing (SkSqlBudget.al:709-729 Get
        // with and without SetLoadFields, :742-762 SetRange and SetFilter before a FindSet).
        RecordOp::SetRange | RecordOp::SetFilter | RecordOp::SetLoadFields => Kind::SetRange,
        _ => Kind::Other,
    }
}

/// Where a counter was last read.
#[derive(Debug, Clone, Default, PartialEq)]
struct Cursor {
    read: bool,
    n: i64,
    epoch: u32,
    /// The absolute index of the first event after the read.
    at: usize,
    commits: u64,
    resets: u64,
    outside: u64,
    /// The read came right after a Commit: no store access since.
    clean: bool,
    /// Reads of one chain differ by pinned sizes only.
    chain: u32,
    /// No database Insert was buffered at the read ([`Buffer::Empty`]).
    flushed: bool,
    /// The chain this one started from across a change whose lower bound alone is pinned (0: none).
    floor: u32,
    /// The assumptions of the segments served since the first read that the value carries, not the read
    /// (`al_builtins::sqlcount::ON_VALUE`).
    assumed: SqlAssumed,
}

/// The session's counter state.
#[derive(Debug, Default)]
pub(crate) struct SqlCounters {
    /// A counter was read: record methods are logged from here on.
    pub(crate) active: bool,
    log: Vec<Event>,
    /// The absolute index of `log[0]`.
    base: usize,
    /// The absolute index of the first event after the last Commit seen while active.
    commit_mark: Option<usize>,
    resets: u64,
    /// Store operations done inside logged record methods.
    inside: u64,
    /// Record methods running.
    open: u32,
    stmt: Cursor,
    rows: Cursor,
    /// The store operations of this thread right after the last Commit (`al_data::memory::store_ops`), kept while inactive
    /// too: a measurement may start with the session's first read.
    ops_at_commit: Option<u64>,
    /// The last chain handed out.
    chains: u32,
    /// What database Inserts may be buffered, as far as the logged record methods tell.
    buffer: Buffer,
    /// The store operations outside logged record methods when `buffer` was last brought up to date: more since then may
    /// have inserted rows.
    buffer_outside: u64,
    /// Global Triggers events running ([`SqlCounters::mute_begin`]): their AL code is not logged.
    mute: u32,
    /// AL calls made inside Global Triggers events, all told.
    muted_calls: u64,
    /// Global Triggers events whose AL code wrote, read in the app under test, or touched the store outside a record
    /// method, all told.
    muted_dirty: u64,
    /// Store operations of the outermost record methods run by the AL code of Global Triggers events, all told.
    muted_rec_ops: u64,
    /// Record methods of Global Triggers events that make the event dirty, all told.
    muted_bad: u64,
    /// Record methods running when the outermost muted event started.
    mute_open: u32,
    /// The outermost muted event is the trigger setup ask, `GetDatabaseTableTriggerSetup` ([`SqlCounters::mute_begin`]).
    mute_setup_ask: bool,
    /// The outermost muted event used [`SqlCounters::free_in_setup_ask`].
    mute_free_used: bool,
    /// Outermost muted events that stayed clean through [`SqlCounters::free_in_setup_ask`], all told: a logged record
    /// method they ran inside carries its assumption ([`SqlCounters::leave`]).
    muted_free: u64,
    /// The part of `muted_free` that ran in a test codeunit without `TestPermissions = Disabled`, all told.
    muted_free_other: u64,
    /// The outermost muted event runs in a test codeunit with `TestPermissions = Disabled`.
    mute_perms_disabled: bool,
    /// Database tables an Insert into was logged for: a later Insert into one is not the session's first write to it.
    inserted: std::collections::HashSet<u32>,
    /// Database tables written by a logged record method since the last logged read of them.
    written_since_read: std::collections::HashSet<u32>,
    /// The logged reads of each database table since the last logged write to it: the key of a Get, `None` for any other read.
    /// BC reads a row again from its cache (corpus:"LT BL Sql Counters"/RoMeasure "N Gets of one row: 1/1") and counts again from it after
    /// reads (corpus:"LT BL Sql Counters"/Counters_TableOperations), so [`SqlCounters::read_cost`] costs only a read with none of these before it.
    reads_since_write: std::collections::HashMap<u32, Vec<Option<Vec<Value>>>>,
    /// The queries (table, method, [`ReadShape::filters`]) that found no row, seen in this session: on BC 29 SaaS a FindSet
    /// that finds rows right after the same query found none costs one statement more the first time (SkSqlBudget.al:657-662,
    /// not asserted), so such a read is not costed. Noted while the counters are inactive too ([`SqlCounters::note_found_nothing`]).
    found_nothing: std::collections::HashSet<(u32, u8, u64)>,
    /// The last logged method on a database table other than SetRange and Init: (method, table, found or wrote, key).
    prev_db: Option<(Kind, u32, bool, Option<Vec<Value>>)>,
    /// The store operations right after the last database Insert seen while the counters were inactive
    /// ([`SqlCounters::pre_insert`]).
    pre_ops: u64,
}

/// What [`SqlCounters::left_inactive`] hands to a new session.
#[derive(Clone, Debug)]
pub(crate) struct SqlLeft {
    found_nothing: std::collections::HashSet<(u32, u8, u64)>,
    resets: u64,
}

impl SqlLeft {
    /// The queries that found no row, sorted, and the resets: a line that compares across sessions (`state_facts.rs`).
    pub(crate) fn line(&self) -> String {
        let found: std::collections::BTreeSet<_> = self.found_nothing.iter().collect();
        format!(
            "found nothing {} resets {}",
            crate::state_render::content(&found),
            self.resets
        )
    }
}

/// What ran between two reads of a counter.
enum Change {
    /// A pinned size.
    Exact(i64),
    /// At least this size; nothing else is pinned.
    AtLeast(i64),
    /// Only the sign is pinned: increased or not.
    Sign(bool),
}

/// What a record method noted on entry (`SqlCounters::enter`).
pub(crate) struct Entry {
    ops: u64,
    calls: u64,
    outer: bool,
    muted_calls: u64,
    muted_dirty: u64,
    muted_free: u64,
    muted_free_other: u64,
}

/// What [`SqlCounters::mute_begin`] noted.
pub(crate) struct Muted {
    ops: u64,
    calls: u64,
    rec_ops: u64,
    bad: u64,
}

/// Database Inserts a segment may hold and still be sized by the buffer rule: the most one measurement of SkSqlBudget.al
/// made (:284, :497).
const BUFFER_RULE_MAX_INSERTS: usize = 20;
/// A buffered Insert sends the buffer when it holds this many rows: one statement for the five (corpus:"LT SK Sql Budget"/SK_Sizes_CopyAndCount_Commit, corpus:"LT SK Sql Budget"/SK_Sizes_CopyOnly,
/// corpus:"LT SZ Sql Budget"/SZ_CopyLoop_WhileInsertsBuffered; corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts).
const BATCH: u32 = 5;
/// A Count sends the rows still buffered one statement each, for up to this many (corpus:"LT SZ Sql Budget"/Buffered three rows,
/// corpus:"LT SZ Sql Budget"/SZ_CopyLoop_WhileInsertsBuffered two, corpus:"LT SZ Sql Budget"/SZ_CopyLoop_WhileInsertsBuffered one), then counts with one statement that reads one row.
const COUNT_SENDS_MAX: u32 = 3;

/// The reads of one table [`SqlCounters::reads_since_write`] tells apart; past it they count as one read of any row.
const READS_KEPT: usize = 64;

/// The most events the log holds. Past it the log is dropped (`SqlCounters::reset`): a test that reads a counter once and
/// then runs many record methods does not keep them all.
const LOG_CAP: usize = 4096;

/// One step of the sequence corpus:"LT BL Sql Counters"/Counters_TableOperations measured, with the signs of (statements, rows read) it gave.
const TABLE_STEPS: [(Kind, bool, bool); 6] = [
    (Kind::Get, true, true),      // corpus:"LT BL Sql Counters"/Counters_TableOperations
    (Kind::FindSet, true, true),  // corpus:"LT BL Sql Counters"/Counters_TableOperations
    (Kind::Count, false, false),  // corpus:"LT BL Sql Counters"/Counters_TableOperations
    (Kind::Insert, false, false), // corpus:"LT BL Sql Counters"/Counters_TableOperations
    (Kind::Modify, true, true),   // corpus:"LT BL Sql Counters"/Counters_TableOperations
    (Kind::Delete, true, false),  // :151-152, :157
];

impl SqlCounters {
    /// The counters of a new session: no transaction, so nothing is buffered.
    pub(crate) fn new_session() -> SqlCounters {
        SqlCounters {
            buffer: Buffer::Empty,
            ..Default::default()
        }
    }

    /// A record method starts.
    pub(crate) fn enter(&mut self, calls: u64) -> Entry {
        let outer = self.open == 0;
        self.open += 1;
        Entry {
            ops: al_data::memory::store_ops(),
            calls,
            outer,
            muted_calls: self.muted_calls,
            muted_dirty: self.muted_dirty,
            muted_free: self.muted_free,
            muted_free_other: self.muted_free_other,
        }
    }

    /// A Global Triggers event starts (its setup or a database event, raised inside a record method). Its AL code is not
    /// logged: what it does is part of the record method's cost. The buffer rule pins that cost for the code
    /// corpus:"LT SZ Sql Budget"/SZ_FirstInsert_TriggerSetupRunsAl, corpus:"LT SZ Sql Budget"/Buffered ran: Base Application's GlobalTriggerManagement, which reads setup tables, and the test's
    /// subscribers, which read only the RecordRef. So the event stays clean only while its code reads records in
    /// dependency apps alone and touches the store no other way, or, in the trigger setup ask (`setup_ask`), calls
    /// `ReadPermission` ([`SqlCounters::free_in_setup_ask`]).
    pub(crate) fn mute_begin(&mut self, calls: u64, setup_ask: bool, perms_disabled: bool) -> Option<Muted> {
        if !self.active {
            return None;
        }
        if self.mute == 0 {
            self.mute_open = self.open;
            self.mute_setup_ask = setup_ask;
            self.mute_perms_disabled = perms_disabled;
        }
        self.mute += 1;
        Some(Muted {
            ops: al_data::memory::store_ops(),
            calls,
            rec_ops: self.muted_rec_ops,
            bad: self.muted_bad,
        })
    }

    /// The event of [`SqlCounters::mute_begin`] ended.
    pub(crate) fn mute_end(&mut self, m: Option<Muted>, calls: u64) {
        let Some(m) = m else { return };
        self.mute -= 1;
        if self.mute == 0 {
            self.mute_setup_ask = false;
            self.muted_calls += calls - m.calls;
            let ops = al_data::memory::store_ops() - m.ops;
            if ops != self.muted_rec_ops - m.rec_ops || self.muted_bad != m.bad {
                self.muted_dirty += 1;
            } else if self.mute_free_used {
                self.muted_free += 1;
                self.muted_free_other += u64::from(!self.mute_perms_disabled);
            }
            self.mute_free_used = false;
            self.mute_perms_disabled = false;
        }
    }

    /// Whether record method `m`, run by the AL code of the muted event, keeps it clean although an app under test runs it:
    /// `ReadPermission` in the trigger setup ask (assumption `sql-setup-ask-read-permission`, corpus PR 1571 pins the shapes of [`ask_pinned`]:
    /// SkSqlBudget.al:439 "plain first" is 1 with XApp A's setup ask subscribers, which call `ReadPermission` on a database
    /// record of their own app, tests/al-language-xapp-a/LmXaLoginCaches.al:312, :399; corpus PR 1942 measures it in every
    /// permission state, also when ReadPermission answers No, SkSqlPermAsk.al:106, :180, :254, :324).
    fn free_in_setup_ask(&self, m: RecordOp) -> bool {
        self.mute_setup_ask && m == RecordOp::ReadPermission
    }

    /// A record method ended.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn leave(
        &mut self,
        e: Entry,
        calls: u64,
        m: RecordOp,
        temp: bool,
        table: u32,
        args: &[Value],
        key: Option<Vec<Value>>,
        rows_before: Option<usize>,
        copy: CopyShape,
        result: &Result<Value, al_builtins::native::Signal>,
        info: OpInfo,
    ) {
        self.open -= 1;
        if e.outer {
            self.inside += al_data::memory::store_ops() - e.ops;
        }
        if self.mute > 0 {
            // AL code of a Global Triggers event ([`SqlCounters::mute_begin`]).
            let writes = m.writes()
                || matches!(
                    m,
                    RecordOp::LockTable
                        | RecordOp::AddLink
                        | RecordOp::DeleteLink
                        | RecordOp::DeleteLinks
                        | RecordOp::CopyLinks
                );
            if !temp && (writes || !info.dependency_code) {
                match self.free_in_setup_ask(m) {
                    true => self.mute_free_used = true,
                    false => self.muted_bad += 1,
                }
            }
            if self.open == self.mute_open {
                self.muted_rec_ops += al_data::memory::store_ops() - e.ops;
            }
            return;
        }
        let kind = kind(m);
        let ok = ok_of(kind, result);
        let trigger = matches!(kind, Kind::Insert | Kind::Modify | Kind::Delete | Kind::DeleteAll)
            && !matches!(args.first(), None | Some(Value::Boolean(false)));
        let nested = !e.outer || calls != e.calls;
        // AL code ran inside only in Global Triggers events, and it touched no store.
        let global_only =
            e.outer && self.muted_dirty == e.muted_dirty && calls - e.calls == self.muted_calls - e.muted_calls;
        let (cost, pinned_on) = self.cost(
            kind,
            temp,
            table,
            ok,
            trigger,
            nested && !global_only,
            key.as_ref(),
            result,
            info,
        );
        let mut assume: Vec<Assumption> = pinned_on.into_iter().collect();
        if self.muted_free != e.muted_free {
            assume.push(Assumption::SqlSetupAskReadPermission);
        }
        let ask_pinned = self.muted_free_other == e.muted_free_other;
        self.log.push(Event {
            kind,
            temp,
            table,
            ok,
            trigger,
            nested,
            key,
            rows_before,
            copy,
            cost,
            assume,
            ask_pinned,
        });
        if self.log.len() > LOG_CAP {
            self.reset();
        }
    }

    /// The cost of a record method under the buffer rule, and what it does to the buffer.
    ///
    /// - On a temporary record, Get, FindSet, Next, Count, Insert, Modify, Delete, Init and SetRange cost nothing
    ///   (SqlCounters.al:161-201; the FindSet loops of SkSqlBudget.al:36-55, :467-471).
    /// - SetRange and Init cost nothing (corpus:"LT SK Rule Builder"/CopyLines, corpus:"LT SZ Sql Budget"/Buffered; corpus:"LT BL Sql Counters"/RoMeasure).
    /// - An Insert is buffered; the one that fills the buffer to [`BATCH`] rows sends it with one statement
    ///   (SkSqlBudget.al:264-276, :494-497). The session's first write to a table, an Insert that asks the table's Global
    ///   Triggers setup, costs one statement more when the setup enables nothing (corpus:"LT SZ Sql Budget"/Buffered "plain first") and at
    ///   least two more when it enables OnDatabaseInsert alone (corpus:"LT SZ Sql Budget"/Buffered); later Inserts cost the same with OnDatabaseInsert
    ///   enabled (corpus:"LT SZ Sql Budget"/Buffered "gt second 0/0").
    /// - A Count of the table with rows, after a write to it, sends the rows still buffered one statement each, then counts
    ///   with one statement that reads one row (corpus:"LT SZ Sql Budget"/Buffered, corpus:"LT SZ Sql Budget"/SZ_CopyLoop_WhileInsertsBuffered; corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Writes).
    ///
    /// Everything else (another table or record shape, a RunTrigger write, AL code that touched the store, a second table
    /// with rows buffered, more buffered rows than measured) has no cost here, and leaves the buffer unknown when it may
    /// have changed it.
    #[allow(clippy::too_many_arguments)]
    fn cost(
        &mut self,
        kind: Kind,
        temp: bool,
        table: u32,
        ok: bool,
        trigger: bool,
        nested: bool,
        key: Option<&Vec<Value>>,
        result: &Result<Value, al_builtins::native::Signal>,
        info: OpInfo,
    ) -> (Cost, Option<Assumption>) {
        if temp {
            let free = matches!(
                kind,
                Kind::Get
                    | Kind::FindSet
                    | Kind::Next
                    | Kind::Count
                    | Kind::Insert
                    | Kind::Modify
                    | Kind::Delete
                    | Kind::Init
                    | Kind::SetRange
            );
            return if free && !nested && !trigger && (ok || kind == Kind::Next) {
                (Cost::Exact(0, 0), None)
            } else {
                (Cost::Unknown, None)
            };
        }
        let quiet = matches!(self.buffer, Buffer::Empty | Buffer::Pending(_, 0));
        let read = (!nested && quiet && info.read.readable)
            .then(|| self.read_cost(kind, table, ok, trigger, key, result, info))
            .flatten();
        self.note_db(kind, table, ok, key, info);
        if read.is_some() && kind == Kind::Insert {
            self.inserted.insert(table);
        }
        let written = self.written_since_read.contains(&table);
        match kind {
            Kind::Insert | Kind::Modify | Kind::Delete | Kind::DeleteAll if ok => {
                self.written_since_read.insert(table);
            }
            Kind::SetRange | Kind::Init => {}
            _ => {
                self.written_since_read.remove(&table);
            }
        }
        let before = self.buffer;
        self.buffer = match (before, kind) {
            // A method costed by `read_cost` with nothing buffered sends nothing buffered (SkSqlBudget.al:709-860).
            _ if read.is_some() => before,
            _ if nested || trigger || !ok => Buffer::Unknown,
            (Buffer::Empty, Kind::Insert) => Buffer::Pending(table, 1),
            (Buffer::Pending(t, n), Kind::Insert) if t == table => Buffer::Pending(t, (n + 1) % BATCH),
            // A Count sends the table's buffered inserts (the file header of corpus:"LT SK Sql Budget").
            (Buffer::Pending(t, _), Kind::Count) if t == table => Buffer::Empty,
            // Methods that neither read nor write the table.
            (b, Kind::SetRange | Kind::Init) => b,
            (Buffer::Empty, Kind::Get | Kind::FindSet | Kind::Next | Kind::Count) => Buffer::Empty,
            _ => Buffer::Unknown,
        };
        if let Some(read) = read {
            return read;
        }
        if nested || trigger || !ok {
            return (Cost::Unknown, None);
        }
        let pending = match before {
            Buffer::Empty => Some(0),
            Buffer::Pending(t, n) if t == table => Some(n),
            _ => None,
        };
        let cost = match kind {
            Kind::SetRange | Kind::Init => Cost::Exact(0, 0),
            Kind::Insert => {
                let first = !self.inserted.contains(&table);
                self.inserted.insert(table);
                let (Some(n), true) = (pending, info.buffer_shape) else {
                    return (Cost::Unknown, None);
                };
                let sent = i64::from(n + 1 == BATCH);
                match (first, info.first_write) {
                    (false, None) => Cost::Exact(sent, 0),
                    (true, Some((false, false))) => Cost::Statements(sent + 1),
                    (true, Some((true, false))) => Cost::StatementsAtLeast(sent + 2),
                    // A write before it asked the setup, a setup this Insert did not ask (no subscribers), or a setup that
                    // enables other database triggers: not measured.
                    _ => Cost::Unknown,
                }
            }
            // Only a Count after a write to the table: a Count after a Get and a FindSet of it, with no write between,
            // changed neither counter (corpus:"LT BL Sql Counters"/Counters_TableOperations).
            Kind::Count => {
                let rows = matches!(result, Ok(Value::Integer(n)) if *n > 0);
                match pending {
                    Some(n) if n <= COUNT_SENDS_MAX && rows && written && info.buffer_shape => {
                        Cost::Exact(i64::from(n) + 1, 1)
                    }
                    _ => Cost::Unknown,
                }
            }
            _ => Cost::Unknown,
        };
        (cost, None)
    }

    /// The cost of a record method on a database table with nothing buffered, as writer TX measured each method alone
    /// (SkSqlBudget.al:623-860, a table of [`ReadShape::measured`] committed before each measurement) and writer TW the
    /// reporter's shapes of al-runner issue 6116 (:501-621, ten rows inserted and no Commit before):
    ///
    /// - Get that finds the row, with or without SetLoadFields: 1/1 (:709-729, TW :521);
    /// - FindSet with Next to the end: 1/0 when it finds nothing (:731), 1/(N+1) for N rows (:742, :753, TW :547 N = 10;
    ///   SqlCounters.al:204-276 N = 1, 2, 5, 10, 20), sized whole by [`SqlCounters::buffer_rule`]: FindSet 1/1, each Next 0/1;
    /// - Modify right after the Get of its row: 1/1 (Get and Modify 2/2 per row, :764-784, TW :573 five rows 10/10);
    /// - FindFirst that finds nothing: 1/0 (:786); FindLast that finds a row: 1/1 (:841-860);
    /// - IsEmpty: 1/0 when empty, 1/1 when not (:797-817); Count: 1/1 (:819-839).
    ///
    /// Each only when no logged read of the table came since the last logged write to it (a read after a read may come from
    /// BC's cache: [`SqlCounters::reads_since_write`]), but a Get after Gets of other rows, and a find not after the same
    /// query found nothing ([`SqlCounters::found_nothing`]). On another table or filter the same costs are assumed
    /// (`sql-read-cost-unmeasured-shape`), and so are those of an Insert(true) into a table with an AutoIncrement field
    /// (`sql-autoincrement-insert-cost`, TW :600 pins only the sum of the reporter's loop).
    #[allow(clippy::too_many_arguments)]
    fn read_cost(
        &self,
        kind: Kind,
        table: u32,
        ok: bool,
        trigger: bool,
        key: Option<&Vec<Value>>,
        result: &Result<Value, al_builtins::native::Signal>,
        info: OpInfo,
    ) -> Option<(Cost, Option<Assumption>)> {
        let reads = self.reads_since_write.get(&table).map_or(&[][..], |v| &v[..]);
        let no_reads = reads.is_empty();
        let unmeasured = (!info.read.measured).then_some(Assumption::SqlReadCostUnmeasuredShape);
        let seen_nothing = self.found_nothing.contains(&(table, kind as u8, info.read.filters));
        let cost = match kind {
            Kind::Get if ok && !trigger => {
                let key = key?;
                let mut other_gets = true;
                for r in reads {
                    other_gets &= r.is_some() && !same_key(r.as_deref()?, key)?;
                }
                other_gets.then_some(Cost::Exact(1, 1))?
            }
            Kind::FindSet if no_reads && !trigger => {
                if ok && seen_nothing {
                    return None;
                }
                Cost::Exact(1, i64::from(ok))
            }
            // Sized with its FindSet by `buffer_rule`.
            Kind::Next if !trigger => Cost::Exact(0, 1),
            Kind::FindFirst if no_reads && !ok && !trigger => Cost::Exact(1, 0),
            Kind::FindLast if no_reads && ok && !seen_nothing && !trigger => Cost::Exact(1, 1),
            Kind::IsEmpty if no_reads && !trigger => match result {
                Ok(Value::Boolean(empty)) => Cost::Exact(1, i64::from(!*empty)),
                _ => return None,
            },
            Kind::Count if no_reads && !trigger && matches!(result, Ok(Value::Integer(_))) => {
                // A Count with rows after a write to a table of the buffer shape is pinned on its own (`cost`, corpus:"LT SZ Sql Budget"/Buffered,
                // corpus:"LT SZ Sql Budget"/SZ_CopyLoop_WhileInsertsBuffered).
                let rows = matches!(result, Ok(Value::Integer(n)) if *n > 0);
                if rows && info.buffer_shape && self.written_since_read.contains(&table) {
                    return Some((Cost::Exact(1, 1), None));
                }
                Cost::Exact(1, 1)
            }
            Kind::Modify if ok && !trigger => {
                let key = key?;
                match &self.prev_db {
                    Some((Kind::Get, t, true, Some(k))) if *t == table && same_key(k, key)? => Cost::Exact(1, 1),
                    _ => return None,
                }
            }
            Kind::Insert if ok && trigger && info.read.auto_increment => {
                let first = !self.inserted.contains(&table);
                let extra = match (first, info.first_write) {
                    (false, None) => 0,
                    (true, Some((false, false))) => 1,
                    _ => return None,
                };
                return Some((Cost::Exact(1 + extra, 1), Some(Assumption::SqlAutoincrementInsertCost)));
            }
            _ => return None,
        };
        Some((cost, unmeasured))
    }

    /// Notes a logged method on a database table for [`SqlCounters::read_cost`]: its reads since the last write, the
    /// queries that found nothing, the last method.
    fn note_db(&mut self, kind: Kind, table: u32, ok: bool, key: Option<&Vec<Value>>, info: OpInfo) {
        match kind {
            Kind::SetRange | Kind::Init => return,
            Kind::Insert | Kind::Modify | Kind::Delete | Kind::DeleteAll if ok => {
                self.reads_since_write.remove(&table);
            }
            Kind::Next | Kind::Insert | Kind::Modify | Kind::Delete | Kind::DeleteAll => {}
            _ => {
                let reads = self.reads_since_write.entry(table).or_default();
                if reads.len() >= READS_KEPT {
                    // Past the cap the reads are not told apart: no read of the table is costed until the next write.
                    reads.clear();
                    reads.push(None);
                } else {
                    reads.push(if kind == Kind::Get && ok { key.cloned() } else { None });
                }
            }
        }
        if !ok && matches!(kind, Kind::FindSet | Kind::FindFirst | Kind::FindLast) {
            self.found_nothing.insert((table, kind as u8, info.read.filters));
        }
        self.prev_db = Some((kind, table, ok, key.cloned()));
    }

    /// The size of the segment `from..to` under the buffer rule, where every method in it has a cost, and the methods of the
    /// assumptions the value carries (`al_builtins::sqlcount::ON_VALUE`); the other assumptions are marked here.
    fn buffer_rule(&self, counter: SqlCounter, from: usize, to: usize) -> Option<(Change, SqlAssumed)> {
        let seg = self.events(from, to);
        if seg.iter().filter(|e| !e.temp && e.kind == Kind::Insert).count() > BUFFER_RULE_MAX_INSERTS {
            return None;
        }
        let assumed = loops(seg)?;
        let (mut sum, mut bound) = (0, false);
        for e in seg {
            // Corpus PR 1942 (SkSqlPermAsk.al:106, :180, :254, :324) measures SqlStatementsExecuted across a setup ask that
            // calls ReadPermission; SqlRowsRead across it keeps the dirty segment's answer (assumption
            // `sql-setup-ask-read-permission`).
            if counter == SqlCounter::RowsRead
                && e.assume.contains(&Assumption::SqlSetupAskReadPermission)
                && !ask_pinned(seg, e, counter)
            {
                return None;
            }
            sum += match (e.cost, counter) {
                (Cost::Exact(s, _), SqlCounter::Statements) | (Cost::Statements(s), SqlCounter::Statements) => s,
                (Cost::Exact(_, r), SqlCounter::RowsRead) => r,
                (Cost::StatementsAtLeast(s), SqlCounter::Statements) => {
                    bound = true;
                    s
                }
                _ => return None,
            };
        }
        let mut on_value = SqlAssumed::default();
        let marks = seg.iter().flat_map(|e| {
            let pinned = ask_pinned(seg, e, counter);
            e.assume
                .iter()
                .copied()
                .filter(move |&a| !(pinned && a == Assumption::SqlSetupAskReadPermission))
        });
        for a in marks.chain(assumed) {
            if !on_value.note(a) {
                al_builtins::assumptions::assume(a);
            }
        }
        let change = if bound {
            Change::AtLeast(sum)
        } else {
            Change::Exact(sum)
        };
        Some((change, on_value))
    }

    /// Forgets the log: reads before this no longer compare with reads after it.
    fn reset(&mut self) {
        self.resets += 1;
        self.base += self.log.len();
        self.log.clear();
        self.commit_mark = None;
    }

    /// A find on a database table found no row while the counters were inactive ([`SqlCounters::found_nothing`]).
    pub(crate) fn note_found_nothing(&mut self, m: RecordOp, table: u32, filters: u64) {
        let kind = kind(m);
        if matches!(kind, Kind::FindSet | Kind::FindFirst | Kind::FindLast) {
            self.found_nothing.insert((table, kind as u8, filters));
        }
    }

    /// A database Insert while the counters are inactive (`ops`: the store operations right before it reached the store;
    /// `None` while they are active): it brings [`SqlCounters::buffer`] up to date as a logged Insert would, so that a measurement whose first read
    /// comes after Inserts knows what they left buffered (the reporter's tests of al-runner issue 6116, SkSqlBudget.al:521:
    /// ten Inserts, then the first read). Any other store access while a row is buffered, an Insert with RunTrigger or into a
    /// table with an AutoIncrement field, or an Insert into a second table leaves it unknown.
    pub(crate) fn pre_insert(&mut self, table: u32, plain: bool, ops: Option<u64>) {
        let Some(ops) = ops else {
            return;
        };
        let touched = ops != self.pre_ops;
        self.buffer = match self.buffer {
            _ if !plain => Buffer::Unknown,
            Buffer::Pending(_, n) if n > 0 && touched => Buffer::Unknown,
            Buffer::Empty => Buffer::Pending(table, 1),
            Buffer::Pending(t, n) if t == table => Buffer::Pending(t, (n + 1) % BATCH),
            _ => Buffer::Unknown,
        };
        // The store operations right after the Insert.
        self.pre_ops = al_data::memory::store_ops();
    }

    /// Whether `m` needs its primary key noted.
    pub(crate) fn wants_key(m: RecordOp) -> bool {
        matches!(kind(m), Kind::Get | Kind::Insert | Kind::Modify | Kind::Delete)
    }

    /// What install code that never read a counter left (`install_left.rs`): `Some` when the counters stayed inactive and
    /// the session's last Commit was the last store operation of this thread, so that a new session that takes
    /// [`SqlLeft`] and then commits ([`SqlCounters::restore_left`]) holds what this one holds. While inactive only
    /// `found_nothing`, `resets`, the buffer, `pre_ops`, `ops_at_commit` and `buffer_outside` move (`note_found_nothing`,
    /// `rolled_back`, `pre_insert`, `committed`).
    pub(crate) fn left_inactive(&self) -> Option<SqlLeft> {
        let SqlCounters {
            active,
            log,
            base,
            commit_mark,
            resets,
            inside,
            open,
            stmt,
            rows,
            ops_at_commit,
            chains,
            buffer,
            buffer_outside,
            mute,
            muted_calls,
            muted_dirty,
            muted_rec_ops,
            muted_bad,
            mute_open,
            mute_setup_ask,
            mute_free_used,
            muted_free,
            muted_free_other,
            mute_perms_disabled,
            inserted,
            written_since_read,
            reads_since_write,
            found_nothing,
            prev_db,
            // Read only while a row is buffered (`pre_insert`, `read`), and after a Commit none is.
            pre_ops: _,
        } = self;
        let ops = al_data::memory::store_ops();
        let left = !active
            && log.is_empty()
            && *base == 0
            && commit_mark.is_none()
            && *inside == 0
            && *open == 0
            && *stmt == Cursor::default()
            && *rows == Cursor::default()
            && *ops_at_commit == Some(ops)
            && *chains == 0
            && *buffer == Buffer::Empty
            && *buffer_outside == ops
            && *mute == 0
            && *muted_calls == 0
            && *muted_dirty == 0
            && *muted_rec_ops == 0
            && *muted_bad == 0
            && *mute_open == 0
            && !*mute_setup_ask
            && !*mute_free_used
            && *muted_free == 0
            && *muted_free_other == 0
            && !*mute_perms_disabled
            && inserted.is_empty()
            && written_since_read.is_empty()
            && reads_since_write.is_empty()
            && prev_db.is_none();
        left.then(|| SqlLeft {
            found_nothing: found_nothing.clone(),
            resets: *resets,
        })
    }

    /// A new session takes what [`SqlCounters::left_inactive`] returned, as if it had made that session's last Commit now.
    pub(crate) fn restore_left(&mut self, left: &SqlLeft) {
        self.found_nothing = left.found_nothing.clone();
        self.resets = left.resets;
        self.committed();
    }

    /// A Commit made the data durable.
    pub(crate) fn committed(&mut self) {
        self.ops_at_commit = Some(al_data::memory::store_ops());
        // A Commit sends every buffered insert (corpus:"LT SK Sql Budget"/SK_Sizes_CopyOnly: a copy right after a Commit is measured alone).
        self.buffer = Buffer::Empty;
        self.buffer_outside = al_data::memory::store_ops() - self.inside;
        if self.active {
            self.commit_mark = Some(self.base + self.log.len());
            self.trim();
        }
    }

    /// A rollback: what the table held since the Commit is gone, and with it the context.
    pub(crate) fn rolled_back(&mut self) {
        self.ops_at_commit = None;
        self.resets += 1;
        self.commit_mark = None;
        // Inserts buffered in the transaction are gone with it: none is sent later.
        self.buffer = Buffer::Empty;
        self.buffer_outside = al_data::memory::store_ops() - self.inside;
    }

    /// Drops the events no cursor and no context needs any more.
    fn trim(&mut self) {
        let at = |c: &Cursor| if c.read { c.at } else { usize::MAX };
        let keep = [at(&self.stmt), at(&self.rows), self.commit_mark.unwrap_or(usize::MAX)]
            .into_iter()
            .min()
            .unwrap_or(0);
        if keep > self.base {
            let n = (keep - self.base).min(self.log.len());
            self.log.drain(..n);
            self.base += n;
        }
    }

    /// A read of `counter`.
    ///
    /// `nothing_inserted`: the transaction has inserted no row into a database table (so nothing is buffered). `pre_known`:
    /// every write of the transaction was a record method the store noted, so every Insert went through
    /// [`SqlCounters::pre_insert`].
    pub(crate) fn read(&mut self, counter: SqlCounter, commits: u64, nothing_inserted: bool, pre_known: bool) -> Value {
        let outside = al_data::memory::store_ops() - self.inside;
        if !self.active {
            self.active = true;
            self.base = 0;
            self.log.clear();
            self.commit_mark = None;
            // What `pre_insert` followed, when nothing touched the store since a row was left buffered.
            let quiet = matches!(self.buffer, Buffer::Empty | Buffer::Pending(_, 0));
            self.buffer = if nothing_inserted {
                Buffer::Empty
            } else if pre_known && (quiet || al_data::memory::store_ops() == self.pre_ops) {
                self.buffer
            } else {
                Buffer::Unknown
            };
            self.buffer_outside = outside;
        }
        if self.buffer_outside != outside {
            // Store access no logged record method made (it may have inserted rows).
            self.buffer = if nothing_inserted && self.buffer == Buffer::Empty {
                Buffer::Empty
            } else {
                Buffer::Unknown
            };
            self.buffer_outside = outside;
        }
        let now = self.base + self.log.len();
        let cur = match counter {
            SqlCounter::Statements => &self.stmt,
            SqlCounter::RowsRead => &self.rows,
        };
        let mut served = SqlAssumed::default();
        let change = if !(cur.read && cur.commits == commits && cur.resets == self.resets && cur.outside == outside) {
            None
        } else if cur.at == now {
            // Nothing between the reads (corpus:"LT BL Sql Counters"/Counters_NothingBetween).
            Some(Change::Exact(0))
        } else if let Some((change, on_value)) = self.buffer_rule(counter, cur.at, now) {
            served = on_value;
            Some(change)
        } else if let Some(size) = cur.clean.then(|| sized(self.events(cur.at, now))).flatten() {
            Some(Change::Exact(pick(counter, size)))
        } else if let Some(size) = cur.flushed.then(|| sized_copy(self.events(cur.at, now))).flatten() {
            Some(Change::Exact(pick(counter, size)))
        } else {
            self.classify(cur.at, now)
                .map(|signs| Change::Sign(pick(counter, signs)))
        };
        let resets = self.resets;
        let clean = self.ops_at_commit == Some(al_data::memory::store_ops());
        let flushed = self.buffer == Buffer::Empty;
        let fresh = {
            self.chains = self.chains.wrapping_add(1);
            self.chains
        };
        let cur = match counter {
            SqlCounter::Statements => &mut self.stmt,
            SqlCounter::RowsRead => &mut self.rows,
        };
        match change {
            Some(Change::Exact(size)) => cur.n += size,
            Some(Change::AtLeast(size)) => {
                cur.n += size;
                cur.floor = cur.chain;
                cur.chain = fresh;
            }
            Some(Change::Sign(up)) => {
                cur.n += i64::from(up);
                cur.chain = fresh;
                cur.floor = 0;
            }
            None => {
                cur.epoch += 1;
                cur.chain = fresh;
                cur.floor = 0;
            }
        }
        cur.assumed = cur.assumed.plus(served);
        cur.clean = clean;
        cur.flushed = flushed;
        cur.read = true;
        cur.at = now;
        cur.commits = commits;
        cur.resets = resets;
        cur.outside = outside;
        let v = Value::SqlCount(SqlCount {
            n: cur.n,
            form: SqlForm::Read {
                counter,
                epoch: cur.epoch,
                chain: cur.chain,
                floor: cur.floor,
            },
            ty: al_builtins::value::SqlType::BigInteger,
            assumed: cur.assumed,
        });
        self.trim();
        v
    }

    fn events(&self, from: usize, to: usize) -> &[Event] {
        &self.log[from - self.base..to - self.base]
    }

    /// The signs (statements, rows read) of the change between the events `from..to`, where the pins decide them.
    fn classify(&self, from: usize, to: usize) -> Option<(bool, bool)> {
        let seg = self.events(from, to);
        if seg.is_empty() {
            return Some((false, false));
        }
        if seg.iter().any(|e| e.nested || e.trigger) {
            return None;
        }
        if seg.iter().all(|e| e.temp) {
            return (seg.iter().all(|e| e.table == seg[0].table) && one_step(seg).is_some()).then_some((false, false));
        }
        // A database table: the events since the Commit, this segment last, are the measured sequence up to this step.
        let mark = self.commit_mark?;
        if mark > from {
            return None;
        }
        let all = self.events(mark, to);
        if all
            .iter()
            .any(|e| e.nested || e.trigger || e.temp || e.table != seg[0].table)
        {
            return None;
        }
        let mut at = 0;
        let mut inserted: Option<&Vec<Value>> = None;
        for (want, stmt, rows) in TABLE_STEPS {
            let len = step_len(&all[at..], want)?;
            let step = &all[at..at + len];
            match want {
                Kind::Insert => inserted = step[0].key.as_ref(),
                Kind::Modify | Kind::Delete => match (step[0].key.as_ref(), inserted) {
                    (Some(a), Some(b)) if same_key(a, b)? => {}
                    _ => return None,
                },
                _ => {}
            }
            let start = mark + at;
            at += len;
            if at == all.len() {
                // This segment must be exactly the last step.
                return (start == from).then_some((stmt, rows));
            }
        }
        None
    }
}

/// The length of the pinned step `want` at the start of `evs`: one Get that found a row, one FindSet that found a row with
/// Next to the end (at least one Next, the last one not moving), one Count, or one Insert, Modify or Delete without
/// RunTrigger that wrote.
fn step_len(evs: &[Event], want: Kind) -> Option<usize> {
    let first = evs.first()?;
    if first.kind != want || !first.ok {
        return None;
    }
    if want != Kind::FindSet {
        return Some(1);
    }
    let mut i = 1;
    while evs.get(i).is_some_and(|e| e.kind == Kind::Next && e.ok) {
        i += 1;
    }
    match evs.get(i) {
        Some(e) if e.kind == Kind::Next && !e.ok => Some(i + 1),
        _ => None,
    }
}

/// The row counts a FindSet loop over a database table was measured for: corpus:"LT BL Sql Counters"/RoReset, corpus:"LT BL Sql Counters"/RoMeasure (N = 1, 2, 5, 10, 20),
/// SkSqlBudget.al:742-762 (TX: 1 and 3) and :547-571 (TW: 10).
const LOOP_ROWS: [usize; 6] = [1, 2, 3, 5, 10, 20];

/// Whether the cost of `e` of segment `seg` for `counter` is pinned although XApp A's setup ask subscribers ran
/// `ReadPermission` in the ask it raised (the part of assumption `sql-setup-ask-read-permission` that corpus PR 1571 pinned,
/// merged into the pin). Both shapes ran in a test codeunit with `TestPermissions = Disabled` (SkSqlBudget.al:366) of
/// tests/al-language, which depends on tests/al-language-xapp-a (app.json):
/// - the statements of the first Insert into a table after a Commit: 1 ("plain first"), and at least 2 with OnDatabaseInsert
///   enabled ("gt first >= 2"), corpus:"LT SZ Sql Budget"/SZ_FirstInsert_TriggerSetupRunsAl, SkSqlBudget.al:439;
/// - both counters of the first Insert(true) into an AutoIncrement table, in the loop whose sum is measured ([`tw_loop`]).
///
/// The rows read of any other method, other segments and other permission states keep the assumption.
fn ask_pinned(seg: &[Event], e: &Event, counter: SqlCounter) -> bool {
    e.ask_pinned
        && e.kind == Kind::Insert
        && match e.cost {
            Cost::Statements(1) | Cost::StatementsAtLeast(2) => counter == SqlCounter::Statements,
            Cost::Exact(2, 1) => tw_loop(seg),
            _ => false,
        }
}

/// The segment of corpus:"LT SZ Sql Budget"/TW_FindFirstOrInsert_Counts, SkSqlBudget.al:600-625 (BuildPath :939-947): five times
/// a FindFirst that finds nothing and an Insert(true) into the AutoIncrement table, 11 statements and 5 rows read together
/// with the setup ask of the first Insert. Only the sum is measured; the split stays assumption `sql-autoincrement-insert-cost`.
fn tw_loop(seg: &[Event]) -> bool {
    let costed: Vec<&Event> = seg.iter().filter(|e| e.cost != Cost::Exact(0, 0)).collect();
    costed.len() == 10
        && costed.iter().enumerate().all(|(i, e)| match (i % 2, e.kind, e.cost) {
            (0, Kind::FindFirst, Cost::Exact(1, 0)) => !e.ok,
            (1, Kind::Insert, Cost::Exact(s, 1)) => s == if i == 1 { 2 } else { 1 },
            _ => false,
        })
}

/// Checks the FindSet loops over database tables in a segment sized by the buffer rule, whose methods `read_cost` costs one by
/// one (FindSet 1/1, each Next 0/1): each Next belongs to a FindSet that found a row, right after it or another Next of its
/// loop on the same table, and each such loop runs to the Next that does not move, inside the segment. Gives the assumption
/// a loop over a row count the corpus did not measure rests on; `None` when a loop is not whole.
fn loops(seg: &[Event]) -> Option<Option<Assumption>> {
    let mut assumed = None;
    let mut i = 0;
    while i < seg.len() {
        let e = &seg[i];
        if e.temp || e.cost == Cost::Unknown {
            i += 1;
            continue;
        }
        match e.kind {
            Kind::Next => return None,
            Kind::FindSet if e.ok => {
                let len = step_len(&seg[i..], Kind::FindSet)?;
                if seg[i + 1..i + len].iter().any(|n| n.temp || n.table != e.table) {
                    return None;
                }
                // FindSet and N - 1 Nexts that moved read the N rows.
                if !LOOP_ROWS.contains(&(len - 1)) {
                    assumed = Some(Assumption::SqlReadCostUnmeasuredShape);
                }
                i += len;
            }
            _ => i += 1,
        }
    }
    Some(assumed)
}

/// The part of a (statements, rows read) pair that is `counter`'s.
fn pick<T>(counter: SqlCounter, (statements, rows): (T, T)) -> T {
    match counter {
        SqlCounter::Statements => statements,
        SqlCounter::RowsRead => rows,
    }
}

/// Whether two primary keys are the same ([`al_builtins::ops::compare_keys`]); `None` when they do not compare, which leaves
/// the cost or the segment unknown instead of guessing "different keys" (al-runner issue 7644).
fn same_key(a: &[Value], b: &[Value]) -> Option<bool> {
    al_builtins::ops::compare_keys(a, b).ok()
}

/// The N the sizes were measured for (corpus:"LT BL Sql Counters"/RoMeasure).
const SIZED_N: [usize; 5] = [1, 2, 5, 10, 20];
/// Statements of N inserts, and of N inserts and a Count, into an empty table (corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts): inserts are buffered.
const INSERT_STATEMENTS: [i64; 5] = [0, 0, 1, 2, 4];
const INSERT_COUNT_STATEMENTS: [i64; 5] = [2, 3, 2, 3, 5];

/// The pinned size (statements, rows read) of a segment that started right after a Commit, where the corpus measured it
/// (corpus:"LT BL Sql Counters"/RoReset, corpus:"LT BL Sql Counters"/RoMeasure, corpus:"LT BL Sql Counters"/RoRepeat, corpus:"LT BL Sql Counters"/RoSeries, corpus:"LT BL Sql Counters"/RO_Counters_StatementBudget_Repro, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Reads, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Writes, `RoMeasure`), with N the rows the table held then (the inserts: the rows inserted):
///
/// - N times Init and Insert into an empty table: 0/0, 0/0, 1/0, 2/0, 4/0; with a Count after them: 2/1, 3/1, 2/1, 3/1, 5/1;
/// - N Gets of distinct rows: N/N; N Gets of one row: 1/1; a FindSet with Next to the end: 1/(N+1);
/// - N times Get and Modify of distinct rows: 2N/2N; Get and Delete: 2N/N; a DeleteAll: 1/0; a Count: 1/1.
///
/// Every event is a method that succeeded, without RunTrigger and without AL code inside, on one table of the measured
/// shape ([`Event::rows_before`]). Anything else (another N, order, mix, table or record state) is not sized.
fn sized(seg: &[Event]) -> Option<(i64, i64)> {
    let first = seg.first()?;
    let rows = first.rows_before?;
    if seg.len() > 2 * SIZED_N[4] + 1
        || seg
            .iter()
            .any(|e| e.rows_before.is_none() || e.table != first.table || e.temp || e.nested || e.trigger)
    {
        return None;
    }
    let index = |n: usize| SIZED_N.iter().position(|&m| m == n);
    // Keys that do not compare leave the segment not sized (al-runner issue 7644).
    if seg.iter().any(|a| {
        seg.iter()
            .any(|b| matches!((&a.key, &b.key), (Some(x), Some(y)) if same_key(x, y).is_none()))
    }) {
        return None;
    }
    let same_key = |a: &Event, b: &Event| match (&a.key, &b.key) {
        (Some(x), Some(y)) => same_key(x, y) == Some(true),
        _ => false,
    };
    let distinct = |evs: &[&Event]| {
        evs.iter().all(|e| e.key.is_some())
            && evs
                .iter()
                .enumerate()
                .all(|(i, a)| evs[i + 1..].iter().all(|b| !same_key(a, b)))
    };
    // Only the last Next of a FindSet loop does not move (`step_len` checks it).
    if seg.iter().any(|e| !e.ok && e.kind != Kind::Next) {
        return None;
    }
    if first.kind == Kind::Init {
        let counted = seg.len() % 2 == 1;
        let pairs = if counted { &seg[..seg.len() - 1] } else { seg };
        if rows != 0
            || (counted && seg[seg.len() - 1].kind != Kind::Count)
            || !pairs
                .chunks(2)
                .all(|p| p[0].kind == Kind::Init && p[1].kind == Kind::Insert)
        {
            return None;
        }
        let i = index(pairs.len() / 2)?;
        return Some(if counted {
            (INSERT_COUNT_STATEMENTS[i], 1)
        } else {
            (INSERT_STATEMENTS[i], 0)
        });
    }
    index(rows)?;
    let n = rows as i64;
    match first.kind {
        Kind::Get if seg.len() == rows && seg.iter().all(|e| e.kind == Kind::Get) => {
            let gets: Vec<&Event> = seg.iter().collect();
            if distinct(&gets) {
                Some((n, n))
            } else if seg.iter().all(|e| same_key(e, first)) {
                Some((1, 1))
            } else {
                None
            }
        }
        Kind::Get if seg.len() == 2 * rows => {
            let write = seg[1].kind;
            let pairs_ok = seg
                .chunks(2)
                .all(|p| p[0].kind == Kind::Get && p[1].kind == write && same_key(&p[0], &p[1]));
            let gets: Vec<&Event> = seg.iter().step_by(2).collect();
            if !pairs_ok || !distinct(&gets) {
                return None;
            }
            match write {
                Kind::Modify => Some((2 * n, 2 * n)),
                Kind::Delete => Some((2 * n, n)),
                _ => None,
            }
        }
        Kind::FindSet if seg.len() == rows + 1 && step_len(seg, Kind::FindSet) == Some(seg.len()) => Some((1, n + 1)),
        Kind::DeleteAll if seg.len() == 1 => Some((1, 0)),
        Kind::Count if seg.len() == 1 => Some((1, 1)),
        _ => None,
    }
}

/// Whether a record method succeeded: Get and FindSet found a row, Next moved, the others returned without error.
fn ok_of(kind: Kind, result: &Result<Value, al_builtins::native::Signal>) -> bool {
    match (kind, result) {
        (Kind::Next, Ok(Value::Integer(n))) => *n != 0,
        (Kind::Next, _) => false,
        (Kind::Count, Ok(_)) => true,
        (_, Ok(Value::Boolean(b))) => *b,
        (_, Ok(_)) => true,
        (_, Err(_)) => false,
    }
}

/// The pinned size (statements, rows read) of a copy of a temporary record into a database table, started with no insert
/// buffered (corpus:"LT SK Sql Budget"/Measure, corpus:"LT SK Sql Budget"): a FindSet loop over one temporary record, N times an Insert of a new row
/// into one table of [`CopyShape`] between its steps, with or without a SetRange on the first field and a Count after it:
/// N = 1, 2, 5, 10, 20 gives 0/0, 0/0, 1/0, 2/0, 4/0 without the Count, 2/1, 3/1, 2/1, 3/1, 5/1 with it (the sizes of
/// corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts). Anything else is not sized.
fn sized_copy(seg: &[Event]) -> Option<(i64, i64)> {
    let first = seg.first()?;
    if first.kind != Kind::FindSet || !first.temp || seg.iter().any(|e| e.nested || e.trigger) {
        return None;
    }
    // FindSet, then Insert and Next N times.
    let mut n = 0;
    let mut i = 1;
    let mut inserted: Vec<&Event> = Vec::new();
    loop {
        let (ins, next) = (seg.get(i)?, seg.get(i + 1)?);
        let insert_ok = ins.kind == Kind::Insert
            && !ins.temp
            && ins.ok
            && ins.copy == CopyShape::Plain
            && ins.key.is_some()
            && inserted.first().is_none_or(|f| f.table == ins.table)
            && inserted
                .iter()
                .map(|p| same_key(p.key.as_ref()?, ins.key.as_ref()?))
                .collect::<Option<Vec<bool>>>()?
                .iter()
                .all(|same| !same);
        if !insert_ok || next.kind != Kind::Next || !next.temp || next.table != first.table {
            return None;
        }
        inserted.push(ins);
        n += 1;
        i += 2;
        if !next.ok {
            break;
        }
    }
    let table = inserted[0].table;
    let at = SIZED_N.iter().position(|&m| m == n)?;
    match &seg[i..] {
        [] => Some((INSERT_STATEMENTS[at], 0)),
        [set, count]
            if set.kind == Kind::SetRange
                && count.kind == Kind::Count
                && [set, count].iter().all(|e| !e.temp && e.table == table && e.ok)
                && set.copy == CopyShape::Plain
                && count.copy == CopyShape::Grouped =>
        {
            Some((INSERT_COUNT_STATEMENTS[at], 1))
        }
        _ => None,
    }
}

/// The segment is exactly one pinned step (on a temporary record any of them, in any order).
fn one_step(seg: &[Event]) -> Option<()> {
    let k = seg[0].kind;
    if !matches!(
        k,
        Kind::Get | Kind::FindSet | Kind::Count | Kind::Insert | Kind::Modify | Kind::Delete
    ) {
        return None;
    }
    (step_len(seg, k)? == seg.len()).then_some(())
}

/// A builtin given a counter value (as receiver or argument) would read its number: refused, except the Variant type tests
/// (`IsBigInteger`: corpus:"LT BL Sql Counters"/Counters_Type), `Variant.Into#1`, which hands a counter on unread to the conversion after it
/// (`al_builtins::conv::variant_into`), `Round(x, 1)` (`al_builtins::sqlcount::round_whole`), `Format(x)` (a marked text,
/// `al_builtins::format`), the values of `StrSubstNo` (a marked text the same way), and a Dictionary or List that
/// stores it as a value, not as a key: the value is not compared or read (corpus:"LT BL Sql Counters"
/// P6924_Counters_DictionaryOfGuidInteger_AddGetAndLaterDifference, `Stored.Add(Key1, ...)`, `Stored.Get(Key1)`). Checked
/// only while the counters are active.
#[cold]
#[inline(never)]
pub(crate) fn guard(
    id: al_ir::BuiltinId,
    recv: Option<&Value>,
    args: &[Value],
) -> Result<(), al_builtins::native::Signal> {
    // A text `Format` made of a counter value (`al_builtins::sqlcount::formatted`) is refused the same way: a text function
    // refuses it anyway (`Txt::has_marker`), and Error and Message would show its digits. It may go to telemetry
    // (corpus:"LT BL Sql Counters" P6924_Counters_FormattedInTelemetryDimension_NoError), where nothing reads it.
    let tainted = |v: &Value| matches!(v, Value::SqlCount(_)) || al_builtins::sqlcount::formatted(v);
    // `StrSubstNo` fills each `%n` and `#n` with `Format` of value n (corpus:"LT P86 StrSubstNo" Sub_Percent,
    // Sub_FieldWidth), and `Format` of a counter value raises no error (corpus:"LT BL Sql Counters" P6924_Counters_Format_DigitsOnly): a
    // counter value or its formatted text as a value (never the template) gives a marked text, which may be passed on and
    // logged and whose digits no text function reads, as `Format` gives (al-runner issue 7129). `Error` and `Message` stay
    // refused: their text reaches the user and GetLastErrorText.
    let embeds = id.name() == "Text.StrSubstNo#1";
    // The argument positions that hold a collection's value (never its key or index).
    let values: &[usize] = match id.name() {
        "Variant.Into#1" | "Session.LogMessage#1" | "Session.LogMessage#2" => return Ok(()),
        "System.Round#1" | "System.Format#1" => &[0],
        "List.Add#1" => &[0],
        // `List.Set(Index, Value)` and `List.Insert(Index, Value)` store it as a value the same way `List.Add` does, and
        // `List.Set(Index, NewValue, var OldValue)` also hands the old value back unread.
        "List.Set#1" | "List.Insert#1" => &[1],
        "List.Set#2" => &[1, 2],
        "List.Get#2" | "Dictionary.Get#2" | "Dictionary.Add#1" | "Dictionary.Set#1" => &[1],
        "Dictionary.Set#2" => &[1, 2],
        _ => &[],
    };
    if args
        .iter()
        .enumerate()
        .any(|(i, v)| tainted(v) && !values.contains(&i) && !(embeds && i >= 1))
        || (recv.is_some_and(tainted) && !id.name().starts_with("Variant.Is"))
    {
        return Err(al_builtins::sqlcount::refusal(&format!(
            "{} given the value",
            id.name()
        )));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A test that reads a counter once and then runs many record methods keeps a bounded log: past the cap the log is
    /// dropped and the reads before it no longer compare.
    #[test]
    fn the_log_stays_bounded() {
        let mut c = SqlCounters::default();
        let first = c.read(SqlCounter::Statements, 0, true, true);
        for _ in 0..(3 * LOG_CAP) {
            let e = c.enter(0);
            c.leave(
                e,
                0,
                RecordOp::Get,
                true,
                1,
                &[],
                None,
                None,
                CopyShape::No,
                &Ok(Value::Boolean(true)),
                OpInfo::default(),
            );
        }
        assert!(c.log.len() <= LOG_CAP);
        let Value::SqlCount(a) = first else { panic!() };
        let Value::SqlCount(b) = c.read(SqlCounter::Statements, 0, true, true) else {
            panic!()
        };
        assert_ne!(a.form, b.form, "a new epoch after the log was dropped");
    }
}

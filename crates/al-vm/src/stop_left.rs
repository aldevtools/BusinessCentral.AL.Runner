//! What a partner dependency app's Company Triggers subscribers left in the session when they stopped, besides what the
//! runner sets back (al-testrun `baseline_roots.rs` `BeforeOpen`: rows, counters, storage, sequences, language, WorkDate
//! and SingleInstance state). Main never ran those subscribers, so code that runs after them in the same runner session
//! must not read what they changed (PR 9620, review rounds 2 to 4; issue 9659). Only what the runner's own code changed
//! counts, never what a call merely reached (a call that only reads, such as a .NET member that answers a Boolean,
//! leaves nothing):
//! - the table of what a later read sees (`install_left/reads.rs`, the one `install_left` holds install code to) and the
//!   `refuse` class of the session field table with its `own` fields with a requirement (`session_fields.rs`
//!   `refused_reads`: a task, a started session, a file, the .NET host, a CRM store, ...): each row by its value, or by
//!   what code can still reach of it, or held to a new session's value when it has no comparable form, or left to the
//!   owner it names.
//!   What such a field holds has readers no one site sees, so the caller refuses the stop as a whole;
//! - the Event Subscription table's count of bound instances (`events.event_stats.active`, a cache): when the live
//!   bound instances are the same after the stop as before, the cache is put back to main's;
//! - the `Random` sequence ([`Session::mark_random_left`]): a later `Random` call refuses, until a `Randomize(seed)`
//!   starts a sequence of its own (hostvalues.rs, corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_InOneTest, corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_RandomInTheNextTest).
//!
//! The mark lives until the runner session ends: a test session is a new session from the baseline's data (`baseline.rs`).
//!
//! What a run of code left besides rows, in one place ([`BeforeCode`], [`CodeLeft`]): the wider stamp (`LeftStamp`), its
//! group 1 filters and the session field table above. Read after a set-back of stopped Company Triggers
//! ([`Session::left_by_stopped_code`], al-testrun `baseline_roots.rs` `BeforeOpen`), or read-only, setting nothing back
//! ([`Session::code_left`], al-testrun `suite_rows.rs`: the Test Runner's setup ask that read a kept login cache).

use crate::transactions::TxPhase;
use al_builtins::native::{Signal, unsupported};
use std::collections::{BTreeSet, HashMap, HashSet};

/// What [`Session::set_aside_tx_start`] set aside.
pub struct TxStartAside {
    phase: TxPhase,
    ended: u64,
    locks: crate::state::TxLocks,
}

/// Adds to `locks` the ones taken after them. Every field is named: a new one does not compile here until it is decided.
fn append_locks(locks: &mut crate::state::TxLocks, since: crate::state::TxLocks) {
    let crate::state::TxLocks {
        lock_tx,
        lock_unpinned,
        recref_lock_tx,
        isolation_lock,
        isolation_lock_tables,
        locking_reads,
        db_reads,
        failed_insert_hook_get,
        locking_read_tx_unpinned,
        recordref_locks,
    } = since;
    locks.lock_tx |= lock_tx;
    locks.lock_unpinned = locks.lock_unpinned.or(lock_unpinned);
    locks.recref_lock_tx |= recref_lock_tx;
    locks.isolation_lock |= isolation_lock;
    for (table, company) in isolation_lock_tables {
        locks.note_isolation_lock(table, company);
    }
    locks.locking_reads.extend(locking_reads);
    locks.db_reads += db_reads;
    locks.failed_insert_hook_get = failed_insert_hook_get.or(locks.failed_insert_hook_get.take());
    locks.locking_read_tx_unpinned |= locking_read_tx_unpinned;
    locks.recordref_locks.extend(recordref_locks);
}

/// The mark (`CoverageState::stop_left`).
#[derive(Default)]
pub(crate) struct StopLeft {
    /// Why the `Random` sequence is not main's: the stop that moved it.
    random: Option<Box<str>>,
}

impl StopLeft {
    /// No mark: a new session's value.
    pub(crate) fn is_off(&self) -> bool {
        self.random.is_none()
    }
}

/// The session before stopped Company Triggers ran, for [`Session::left_by_stop`]: each row of the table of what a later
/// read sees (`install_left/reads.rs`) and of the `refuse` class with the `own` fields with a requirement
/// (`Session::refused_reads`), by its stop form, and the isolated storage keys the session noted
/// as set (`isolated_set_in_test`, `isolated_written_in_codeunit`), which the storage set-back
/// (`Session::restore_storage_checkpoint`) leaves as they are.
pub struct BeforeStop {
    reads: Vec<Seen>,
    isolated_set: [HashSet<(String, String)>; 2],
    /// The Event Subscription table's count of bound instances (`events.event_stats.active`, a cache synced at bind,
    /// unbind and page hold) and the live instances it counts: a stop whose bindings all died leaves main's cache.
    active: (HashMap<usize, i64>, HashMap<usize, i64>),
}

/// The session before a run of code, for [`Session::code_left`] and [`Session::left_by_stopped_code`]: the wider stamp and
/// the session fields.
pub struct BeforeCode {
    left: crate::LeftStamp,
    fields: BeforeStop,
}

/// What a run of code left besides rows: the stamp's change by kind, the tables whose group 1 filters differ, and the
/// first row of the session field table that differs ([`Session::left_by_stop`]'s text).
pub struct CodeLeft {
    pub change: crate::LeftChange,
    pub group1: BTreeSet<u32>,
    pub fields: Option<String>,
}

impl CodeLeft {
    /// Nothing: every kind of the stamp ([`crate::LeftChange::declared_form`] included), every group 1 filter and every
    /// row of the session field table holds what it held before.
    pub fn is_nothing(&self) -> bool {
        self.change == crate::LeftChange::default() && self.group1.is_empty() && self.fields.is_none()
    }
}

/// One row of the table of what a later read sees, as [`BeforeStop`] took it.
#[derive(PartialEq)]
enum Seen {
    Value(String),
    AsNew(bool),
    Elsewhere,
}

impl crate::Session {
    /// The session now, for [`Session::left_by_stop`].
    pub fn before_stop(&self) -> BeforeStop {
        BeforeStop {
            reads: self.seen_rows().into_iter().map(|(_, seen)| seen).collect(),
            isolated_set: [
                self.isolated_set_in_test.clone(),
                self.isolated_written_in_codeunit.clone(),
            ],
            active: (
                self.events.event_stats.active.borrow().clone(),
                self.live_active_instances(),
            ),
        }
    }

    /// Each row of the table of what a later read sees and of the `refuse` class (`Session::refused_reads`), by its
    /// field, as the stop compares it.
    fn seen_rows(&self) -> Vec<(&'static str, Seen)> {
        use crate::install_left::reads::Stop;
        (self.read_rows().into_iter().chain(self.refused_reads()))
            .map(|r| {
                let seen = match r.stop {
                    Stop::Value(value) => Seen::Value(value(self)),
                    Stop::AsNew(no_live) => Seen::AsNew(no_live),
                    Stop::Elsewhere => Seen::Elsewhere,
                };
                (r.field, seen)
            })
            .collect()
    }

    /// Called after the set-back of stopped Company Triggers: puts the noted isolated storage keys back with the storage
    /// and gives what the stop left, by the first row that changed: its value differs, or it held a new session's value
    /// `before` and does not now. Else the first row with no comparable form that did not hold one before (whether the
    /// stop changed it further cannot be told).
    pub fn left_by_stop(&mut self, before: BeforeStop) -> Option<String> {
        [self.isolated_set_in_test, self.isolated_written_in_codeunit] = before.isolated_set;
        let (cache, live) = before.active;
        if self.live_active_instances() == live {
            *self.events.event_stats.active.borrow_mut() = cache;
        }
        self.rows_left(&before.reads, &|_, _| false)
    }

    /// The session now, for [`Session::code_left`] or [`Session::left_by_stopped_code`].
    pub fn before_code(&mut self) -> BeforeCode {
        BeforeCode {
            left: self.left_stamp(),
            fields: self.before_stop(),
        }
    }

    /// What code run since `before` left, setting nothing back: the rows of the session field table as
    /// [`Session::left_by_stop`] compares them, but a changed row whose field `own` names as the code's own effect, and
    /// the noted isolated storage keys and the Event Subscription table's count of bound instances with the live
    /// instances it counts, each as it was.
    pub fn code_left(&mut self, before: &BeforeCode, own: &dyn Fn(&Self, &str) -> bool) -> CodeLeft {
        let BeforeStop {
            reads,
            isolated_set,
            active,
        } = &before.fields;
        let fields = self.rows_left(reads, own).or_else(|| {
            let keys = [&self.isolated_set_in_test, &self.isolated_written_in_codeunit];
            let count = (
                self.events.event_stats.active.borrow().clone(),
                self.live_active_instances(),
            );
            (keys != [&isolated_set[0], &isolated_set[1]] || count != *active)
                .then(|| "session state (isolated storage keys or bound instances)".to_string())
        });
        self.left_since(&before.left, fields)
    }

    /// The open transaction as the debug format writes it, but for its count of database reads (`TxLocks::db_reads`):
    /// two equal lines around code tell that the code added at most database reads to it, no write, lock, locking read,
    /// read after a rollback or deferred error (al-testrun `suite_rows.rs`). Every field is named: a new one does not
    /// compile here until it is decided.
    pub fn open_tx_line_but_reads(&self) -> String {
        let crate::state::OpenTx {
            rows_touched,
            tables_inserted,
            locked_tables,
            writes,
            writers_kept,
            table_writes,
            reads,
            deferred_insert,
            insert_buffer,
            row_versions,
            inconsistent,
            locks:
                crate::state::TxLocks {
                    lock_tx,
                    lock_unpinned,
                    recref_lock_tx,
                    isolation_lock,
                    isolation_lock_tables,
                    locking_reads,
                    db_reads: _,
                    failed_insert_hook_get: _,
                    locking_read_tx_unpinned,
                    recordref_locks,
                },
            moment,
            runner_tx,
        } = &self.tx.open;
        // The reads of an open transaction that began at a rollback that main's rollback rule saw, as before the reads of every
        // open transaction were noted: a read the rule did not see changes nothing here.
        let reads_after_rollback = self.tx.rolled_back.then_some(&reads.rollback);
        let locks = (
            lock_tx,
            lock_unpinned,
            recref_lock_tx,
            isolation_lock,
            isolation_lock_tables,
            locking_reads,
            recordref_locks,
        );
        crate::state_render::content(&(
            (
                rows_touched,
                tables_inserted,
                locked_tables,
                writes,
                table_writes,
                reads_after_rollback,
            ),
            (deferred_insert, insert_buffer, row_versions, inconsistent, writers_kept),
            (locks, locking_read_tx_unpinned, moment, runner_tx),
        ))
    }

    /// What the ends of transactions and the transaction type leave that no row of the session field table compares, as
    /// the debug format writes it: the count of ended transactions (`TxState::ended`, a Commit or a rollback), of Commits,
    /// what the last one wrote and made durable, and the transaction type with what it rests on (`TxState::type_origin`,
    /// which a Commit marks, `transaction_type.rs` `keep_type_at_commit`). Two equal lines around code tell that the code
    /// ended no transaction and set no type (al-testrun `suite_rows.rs`); a Commit on a clear transaction leaves the open
    /// transaction's line ([`Session::open_tx_line_but_reads`]) as it was.
    pub fn tx_ends_line(&self) -> String {
        let tx = &self.tx;
        crate::state_render::content(&(
            (tx.ended, self.commits, tx.last_commit_wrote, tx.committed_row_version),
            (tx.transaction_type, tx.type_origin),
        ))
    }

    /// Whether a database read or a lock has started the open transaction.
    pub fn tx_started(&self) -> bool {
        self.tx.phase != TxPhase::Fresh || self.tx.open.locks.any() || self.tx.open.locks.recref_lock_tx
    }

    /// Sets aside the start of an open transaction that wrote nothing: until [`Session::take_back_tx_start`], the code that
    /// runs sees one no read and no lock started. Only [`Session::in_write_transaction`] still sees a set-aside lock: what a
    /// lock opens is pinned. `None` after a write, which stays. For a step of a company open that main runs before the
    /// steps that started the transaction (al-testrun `company_open_marks.rs`).
    pub fn set_aside_tx_start(&mut self) -> Option<TxStartAside> {
        if self.tx.phase == TxPhase::Write || self.store.has_uncommitted() {
            return None;
        }
        let aside = TxStartAside {
            phase: self.tx.phase,
            ended: self.tx.ended,
            locks: std::mem::take(&mut self.tx.open.locks),
        };
        self.tx.later_steps_write_tx = aside.locks.lock_tx || aside.locks.recref_lock_tx;
        self.tx.phase = TxPhase::Fresh;
        Some(aside)
    }

    /// Puts back what [`Session::set_aside_tx_start`] set aside, under what the code did since. Code that ended the
    /// transaction released the locks and left the phase it left.
    pub fn take_back_tx_start(&mut self, aside: TxStartAside) {
        self.tx.later_steps_write_tx = false;
        if self.tx.ended != aside.ended {
            return;
        }
        if self.tx.phase == TxPhase::Fresh {
            self.tx.phase = aside.phase;
        }
        let since = std::mem::replace(&mut self.tx.open.locks, aside.locks);
        append_locks(&mut self.tx.open.locks, since);
    }

    /// What code can leave of the transaction for the code after it, as the debug format writes it: the open transaction
    /// ([`Session::open_tx_line_but_reads`]), its ends and type ([`Session::tx_ends_line`]), whether a read or a write call
    /// started it (a later set of the type depends on it), the lock timeout, the rollbacks, whether a write is pending and the rows the test codeunit holds. Two equal lines around code
    /// tell that the code left the transaction as it was (al-testrun `open_order_apps.rs`). Every field of `TxState` is named:
    /// a new one does not compile here until it is decided.
    pub fn tx_left_line(&self) -> String {
        let crate::state::TxState {
            phase,
            lock_timeout,
            lock_timeout_duration,
            commit_counter,
            rolled_back,
            rollback_unpinned,
            runner_tx_rolled_back,
            // `tx_ends_line`.
            transaction_type: _,
            type_origin: _,
            committed_row_version: _,
            ended: _,
            last_commit_wrote: _,
            // `open_tx_line_but_reads`.
            open: _,
            // Describe writes and ends the lines above already tell apart.
            write_counts: _,
            followed: _,
            last_commit: _,
            rollback_kind: _,
            // Set by the test runner between tests, never by a step.
            test_ended: _,
            // Depths, stacks and flags of the calls running: back at rest when a step ends.
            tx_world: _,
            commit_behavior: _,
            failed_sql_rename: _,
            insert_from_al: _,
            insert_from_import: _,
            rename_from_al: _,
            get_from_al: _,
            write_of_al: _,
            deferred_by: _,
            queue_pending: _,
            queue_counted: _,
            deferred_raised: _,
            immediate_errors: _,
            try_depth: _,
            assert_frames: _,
            used_tries: _,
            set_aside_tries: _,
            guarded_runs: _,
            guarded_bodies: _,
            xp_export_try_world: _,
            // Set and cleared around a step.
            later_steps_write_tx: _,
        } = &self.tx;
        let rest = crate::state_render::content(&(
            phase,
            (lock_timeout, lock_timeout_duration),
            (commit_counter, rolled_back, rollback_unpinned, runner_tx_rolled_back),
            self.store.has_uncommitted(),
            self.row_locks.held(),
        ));
        format!("{}{}{rest}", self.open_tx_line_but_reads(), self.tx_ends_line())
    }

    /// [`Session::code_left`] after a set-back of stopped Company Triggers: the session fields by
    /// [`Session::left_by_stop`], which puts the noted isolated storage keys and the count of bound instances back.
    pub fn left_by_stopped_code(&mut self, before: BeforeCode) -> CodeLeft {
        let fields = self.left_by_stop(before.fields);
        self.left_since(&before.left, fields)
    }

    fn left_since(&mut self, before: &crate::LeftStamp, fields: Option<String>) -> CodeLeft {
        let after = self.left_stamp();
        CodeLeft {
            change: before.changed(&after),
            group1: before.group1_changed(&after),
            fields,
        }
    }

    /// The first row of the session field table that differs from `before` ([`Session::left_by_stop`]), but a row whose
    /// field `own` names as the code's own effect, changed or holding state before.
    fn rows_left(&self, before: &[Seen], own: &dyn Fn(&Self, &str) -> bool) -> Option<String> {
        let rows: Vec<_> = self.seen_rows().into_iter().zip(before).collect();
        let changed = rows.iter().find(|((f, now), then)| {
            let differs = match (*then, now) {
                (Seen::AsNew(held), Seen::AsNew(holds)) => *held && !holds,
                (then, now) => then != now,
            };
            differs && !own(self, f)
        });
        if let Some(((f, _), _)) = changed {
            return Some(format!("session state ({f})"));
        }
        let held =
            (rows.iter()).find_map(|((f, _), then)| (**then == Seen::AsNew(false) && !own(self, f)).then_some(*f))?;
        Some(format!(
            "session state ({held}, which already held state before they ran)"
        ))
    }

    /// Stopped Company Triggers moved the `Random` sequence (`why` names the stop): a later `Random` call refuses.
    pub fn mark_random_left(&mut self, why: &str) {
        self.coverage.stop_left.random = Some(why.into());
    }

    /// `Random`: refused while the sequence is one stopped Company Triggers moved.
    pub(crate) fn random_left_guard(&self) -> Result<(), Signal> {
        match &self.coverage.stop_left.random {
            None => Ok(()),
            Some(why) => unsupported(al_builtins::refuse!(
                crate::refusal::keys::SESSION_INSTALL_EVENTS_STOP_LEFT,
                "Random after Company Triggers subscribers moved the Random sequence and stopped in a partner app's install session, which main never ran and the runner does not set back: {why}",
                why = why.to_string()
            )),
        }
    }

    /// `Randomize(seed)`: the sequence is the seed's, whatever came before.
    pub(crate) fn random_left_clear(&mut self) {
        self.coverage.stop_left.random = None;
    }
}

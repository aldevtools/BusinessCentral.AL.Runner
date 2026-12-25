//! Whether an ask of the subscribers of `Global Triggers` for a table's setup (globaltriggers.rs `global_setup`) left the
//! session as it found it, so that AL code cannot tell when, or how often, the ask ran. Two readers: the Test Runner's own
//! rows (al-testrun `suite_rows.rs`) and the write triggers of a CRM table (`crm/setup_order.rs`).
//!
//! Entry points: [`BeforeAsk::of`], [`BeforeAsk::left_nothing`], [`BeforeAsk::changed_singles`].

use crate::stop_left::BeforeCode;
use crate::{LeftChange, MarkedUses, Session};
use std::collections::BTreeSet;

/// The rows of the session field table that always hold something inside a test method, and that code cannot change without another
/// row, the store or the stamp showing it: what the runner sets around a test, and what a row write (`row_locks`) or a number sequence
/// (`sequence_tx`) notes besides.
pub(crate) const HELD_IN_A_TEST: [&str; 7] = [
    "iso_min",
    "row_locks",
    "runner_host",
    "sequence_tx",
    "sleep_budget",
    "test_method_permissions",
    "tx.test_ended",
];

/// The session before a setup ask of table `table` (object index), for [`BeforeAsk::left_nothing`]: what code left
/// (`stop_left.rs` [`BeforeCode`]), the store's change counter, whether the table's setup was asked already, the
/// setups of the other tables, the open transaction but for its count of database reads, and what the ends of
/// transactions and the transaction type left (`stop_left.rs` `tx_ends_line`).
pub struct BeforeAsk {
    code: BeforeCode,
    since: u64,
    table: usize,
    cached: bool,
    setups: String,
    tx: String,
    tx_but_any_read: String,
    ui: String,
    ended: String,
    /// The event subscribers running (`EventsState::subscriber_stack`).
    subscribers: Vec<Option<(usize, usize, usize)>>,
    /// The queued write whose statement is running (`TxState::queue_pending`).
    queue_pending: Option<usize>,
}

impl BeforeAsk {
    pub fn of(session: &mut Session, table: usize) -> Self {
        BeforeAsk {
            code: session.before_code(),
            since: session.store_mut().change_counter(),
            table,
            cached: session.global_setup_cached(table),
            setups: session.global_setups_line_without(table),
            tx: session.open_tx_line_but_reads(),
            tx_but_any_read: session.open_tx_line_but_any_read(),
            ui: session.handlers_line(),
            ended: session.tx_ends_line(),
            subscribers: session.events.subscriber_stack.clone(),
            queue_pending: session.tx.queue_pending,
        }
    }

    /// Whether the row `field` of the session field table, changed by the ask or holding state before it, holds only the
    /// ask's own effect:
    /// - `events.global_setups`: the setup of the asked table was not cached before, and the setups of every other table
    ///   are as they were. The new entry is the ask's answer, which the caller reads.
    /// - `tx.open`: the open transaction is as it was but for its count of database reads (`stop_left.rs`
    ///   `open_tx_line_but_reads`): the ask added no write, lock, locking read, read after a rollback or deferred error
    ///   (and ended no transaction, [`BeforeAsk::left_nothing`]). The one reader of that count, the locking read cell of
    ///   the stale-buffer rule, gives no cell and refuses with more than one read (`records/locking_read_cells.rs`
    ///   `locking_read_cell`, `records/stale_rule.rs` `stale_verdict`).
    ///
    /// Every other row is none.
    pub fn own_effect(&self, session: &Session, field: &str) -> bool {
        match (field, self.cached) {
            ("events.global_setups", false) => session.global_setups_line_without(self.table) == self.setups,
            ("tx.open", _) => session.open_tx_line_but_reads() == self.tx,
            _ => false,
        }
    }

    /// Whether the ask, which used globals as `uses` says, wrote no global of any codeunit instance by an assignment,
    /// `Clear`/`ClearAll`, a record assigned in place, a builtin's write-back or a `var` write-back
    /// ([`MarkedUses::wrote_global`]; a field write `G.F := x` on a global record is none of these, and shows only in the
    /// stamp's SingleInstance globals) and left nothing (`stop_left.rs` `CodeLeft::is_nothing`, read against `self` without
    /// a set-back): every SingleInstance codeunit and global, the session language, WorkDate, manual bindings, number
    /// sequences, isolated storage, Random sequence and group 1 filters, and every row of the session field table (the last
    /// error, the notifications sent and the rest of the UI state, ...) but the two rows of the ask's own effect
    /// ([`BeforeAsk::own_effect`]), the noted isolated storage keys and the count of bound instances, hold what they held;
    /// besides, no row was written since the store's change counter, no platform table write is pending, no manual binding
    /// is live, whose instance's temporary rows no stamp takes, and the ask ended no transaction (no Commit, no rollback)
    /// and set no transaction type (`BeforeAsk::ended`), which no row compares: a Commit on a clear transaction leaves
    /// every row as it was.
    pub fn left_nothing(&self, session: &mut Session, uses: &MarkedUses) -> bool {
        if uses.wrote_global {
            return false;
        }
        let nothing = (session.code_left(&self.code, &|s, f| self.own_effect(s, f))).is_nothing();
        let unbound = session.bound_subscriptions().is_empty();
        let store = session.store_mut();
        let rows = (store.tables_changed_since(self.since), store.virtual_write_pending());
        let ended = session.tx_ends_line() == self.ended;
        nothing && rows == (Default::default(), false) && unbound && ended
    }

    /// The SingleInstance codeunits (object index) the code run since `self` changed, when it left nothing else, reads apart: like
    /// [`BeforeAsk::left_nothing`], inside a test method without handler functions, whose session always holds the rows of
    /// [`HELD_IN_A_TEST`] and the bindings the login left (`only_login_bindings`). `None` when it left anything else, also in a
    /// global of a codeunit that is not SingleInstance, or when it ran inside an event subscriber or a queued write (not
    /// measured).
    pub(crate) fn changed_singles(&self, session: &mut Session, uses: &MarkedUses) -> Option<BTreeSet<usize>> {
        // With no handler function bound, code that shows a dialog or runs a page raises.
        let (singles, more) = self.left_apart(session, uses, |s| s.no_handler_bound());
        (!more && self.subscribers.is_empty() && self.queue_pending.is_none()).then_some(singles)
    }

    /// The SingleInstance codeunits (object index) the code run since `self` changed, and whether it left anything else that
    /// [`BeforeAsk::changed_singles`] compares. In a test with handler functions, whose UI rows always hold state, `ui` decides
    /// whether they may count as unchanged where no handler ran for the first time ([`Session::handlers_line`]); what a handler
    /// that ran before writes shows as a global of a codeunit that is not SingleInstance.
    pub(crate) fn left_apart(
        &self,
        session: &mut Session,
        uses: &MarkedUses,
        ui: fn(&Session) -> bool,
    ) -> (BTreeSet<usize>, bool) {
        let own = |s: &Session, field: &str| match field {
            "tx.open" => s.open_tx_line_but_any_read() == self.tx_but_any_read,
            "ui_state" | "pages" => ui(s) && s.handlers_line() == self.ui,
            "events.subscriber_stack" => s.events.subscriber_stack == self.subscribers,
            "tx.queue_pending" => s.tx.queue_pending == self.queue_pending,
            _ if HELD_IN_A_TEST.contains(&field) => true,
            _ => self.own_effect(s, field),
        };
        let left = session.code_left(&self.code, &own);
        let singles = left.change.singles.keys().copied().collect();
        let others = LeftChange {
            singles: Default::default(),
            ..left.change
        };
        let nothing_else = others == LeftChange::default() && left.group1.is_empty() && left.fields.is_none();
        let login_bindings = session.only_login_bindings();
        let store = session.store_mut();
        let rows = (store.tables_changed_since(self.since), store.virtual_write_pending());
        let more = !(nothing_else
            && login_bindings
            && !uses.wrote_not_single
            && rows == (Default::default(), false)
            && session.tx_ends_line() == self.ended);
        (singles, more)
    }
}

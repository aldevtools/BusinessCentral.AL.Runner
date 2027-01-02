//! The test session starts a session while its open transaction holds a change of a row (assumption
//! `startsession-open-change`): the session runs to its end, and its Get of that row, or its `SessionSettings.Init`, answers
//! the row as it was before the change. The open transaction then goes on: a Commit keeps its change, a rollback takes it
//! back, and what the session committed stays either way.
//!
//! Served only for the steps the cells measure: [`Session::open_change_rows`] says which open transactions,
//! [`Session::reads_held_row`] which reads of the session. A session that reaches a changed table in any other way is
//! refused when it ends, as every such start was before.
//!
//! Entry points: `Session::hold_open_change` and `Session::put_back_open_change` (called by `bgsession.rs`),
//! `Session::held_get_begin` and `Session::held_get_end` (around a Get of AL code, `records/insert_buffer.rs`),
//! `Session::reads_held_row` (`usertable.rs`, for `SessionSettings.Init`), `Session::note_flowfield_read` (`flowfields.rs`).

use crate::Session;
use crate::records::Rec;
use crate::started_open::Opened;
use crate::state::{ByTableCompany, TxWriteKind};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{RecordState, RtType, Value};
use al_data::SnapshotStore;
use al_data::memory::MemStore;

/// How the open transaction read one table (`OpenReads::by_table`), of fixed size per table.
#[derive(Debug, Default)]
pub(crate) enum TableReads {
    #[default]
    Nothing,
    /// One read: a Record.Get with this key, before any write of the table.
    OneGet(Vec<Value>),
    /// Anything else.
    Other,
}

impl TableReads {
    /// Notes a read: `key` for a Record.Get while the transaction had not written the table.
    pub(crate) fn note(&mut self, key: Option<&[Value]>) {
        *self = match (&*self, key) {
            (Self::Nothing, Some(key)) => Self::OneGet(key.to_vec()),
            _ => Self::Other,
        };
    }
}

pub(crate) type ReadsByTable = ByTableCompany<TableReads>;

/// Whether a Get on this record is one the cells run: on a record nothing was set on.
pub(crate) fn plain_get(r: &RecordState) -> bool {
    crate::records::plain_view(r) && r.filters.is_empty()
}

/// A changed row: its table (object id) and primary key.
type HeldRow = (u32, Vec<Value>);

/// The rows the starting session changed and did not commit, while the session it started runs.
#[derive(Debug)]
pub(crate) struct OpenChange {
    rows: Vec<HeldRow>,
    /// The transactions ended and the SelectLatestVersion calls made when the codeunit of the session began. `None`: it has not.
    began: Option<(u64, (u64, u64))>,
    /// The session reached a changed table in a way no cell measured.
    reached: bool,
    /// Profile and company of the session user's User Personalization row are the committed ones.
    profile_committed: bool,
}

impl OpenChange {
    fn tables(&self) -> std::collections::BTreeSet<u32> {
        self.rows.iter().map(|(t, _)| *t).collect()
    }
}

impl Session {
    /// Runs `read`, which calculates FlowFields. `measured`: the caller says it is a route of the FlowField cells of the
    /// assumption, which are `Record.CalcFields`, the fields of `SetAutoCalcFields` at a `Record.Get`, a `Record.FindFirst`
    /// sorted by a FlowField and `FieldRef.CalcField`; a record call counts only as AL code's own ([`Session::is_al_record_call`]),
    /// not one of an XmlPort, a report, a page or a RecordRef. A FlowField those formulas read on the way is part of the
    /// same route.
    pub(crate) fn on_flow_route<T>(&mut self, measured: bool, read: impl FnOnce(&mut Self) -> T) -> T {
        let was = self.started_open.measured_flow_route;
        self.started_open.measured_flow_route = was || measured;
        let result = read(self);
        self.started_open.measured_flow_route = was;
        result
    }

    /// A FlowField of `holder` reads the rows of `source`: every such read of AL code passes here. The measured one changes no
    /// answer of the started session, before the Get, between it and the write, and after the write (the FlowField cells of
    /// the assumption); any other is a read no cell measured.
    pub(crate) fn note_flowfield_read(&mut self, holder: &Rec, source: u32) {
        let r = holder.borrow();
        let measured = self.started_open.measured_flow_route
            && r.company.is_none()
            && r.filters.is_empty()
            && r.read_isolation.assigned() == 0
            && r.security_filtering == 0;
        if !measured {
            self.tx.open.reads.by_table.entry(source, &r.company).note(None);
        }
    }

    /// The rows the open transaction changed, when it is one the cells measure: it changed one row of each table, by any
    /// number of Inserts, Modifies and Deletes of a Record, after one Record.Get of that row, the only read of the table but
    /// for those of [`Session::note_flowfield_read`]; it holds no lock and nothing else that is not committed.
    fn open_change_rows(&self) -> Option<Vec<HeldRow>> {
        let open = &self.tx.open;
        let mut rows: Vec<HeldRow> = Vec::new();
        for w in &open.writes {
            let single = matches!(w.kind, TxWriteKind::Insert | TxWriteKind::Modify | TxWriteKind::Delete);
            let read_first = matches!(open.reads.by_table.get(w.table, &w.company),
                Some(TableReads::OneGet(key)) if crate::records::same_key(key, &w.pk));
            // No cell reads the table through ChangeCompany, which reaches the same rows when it has one set for all companies.
            let read_elsewhere = open.reads.by_table.iter().any(|(t, c, _)| t == w.table && c.is_some());
            if !single
                || !read_first
                || read_elsewhere
                || w.bulk.is_some()
                || w.through_recordref
                || w.company.is_some()
            {
                return None;
            }
            if !rows.iter().any(|(t, _)| *t == w.table) {
                rows.push((w.table, w.pk.clone()));
            }
        }
        // No cell has a table with code of its own or of others on it, or a Blob or Media field.
        let plain_tables = rows.iter().all(|(t, _)| {
            self.engine.tables[*t as usize].as_ref().is_some_and(|t| {
                let library = |ty: &RtType| matches!(ty, RtType::Library(_));
                let object = t.object as usize;
                let triggers = &self.engine.program.objects[object].routines;
                !self.has_blob_field(t)
                    && !t.fields.iter().any(|f| library(&f.ty))
                    && !self.table_extended(t)
                    && self.engine.events.subscribers_of(object).is_empty()
                    && !triggers.iter().any(|r| r.is_trigger && r.field.is_none())
            })
        });
        // In every cell the code that starts the session is the test codeunit's own: no Codeunit.Run, no page trigger.
        let own_code = (self.frames.iter()).all(|o| Some(o) == self.frames.first());
        let tables: std::collections::BTreeSet<u32> = rows.iter().map(|(t, _)| *t).collect();
        let locks = &open.locks;
        let no_lock = open.locked_tables.is_empty()
            && !locks.lock_tx
            && locks.lock_unpinned.is_none()
            && locks.isolation_lock_tables.is_empty()
            && locks.recordref_locks.is_empty()
            && locks.find_for_updates.is_empty();
        let nothing_else = self.tx.transaction_type == 0
            && self.store.tables_rolled_back_since(0) == tables
            && !self.store.virtual_write_pending()
            && open.deferred_insert.is_none()
            && open.inconsistent.is_empty()
            && !open.reads.outside_record_methods.get()
            && !open.reads.latest_selected
            && self.events.isolated_subscribers.is_empty()
            && self.isolated_storage == self.isolated_committed
            && !self.sequence_step_open();
        (!rows.is_empty() && plain_tables && own_code && no_lock && nothing_else).then_some(rows)
    }

    /// The test session starts a session in its own company and hands over no record: sets its open change aside, so that
    /// the session starts with the committed rows. `None`: a shape no cell measured.
    pub(crate) fn hold_open_change(&mut self) -> Option<MemStore> {
        if self.background_session || self.works_elsewhere() || self.started_open.change.is_some() {
            return None;
        }
        let rows = self.open_change_rows()?;
        let held = self.store.clone();
        // Without a row profile and company read as blank or refuse, so a new row with blank ones changes no answer.
        let profile = |s: &Session| s.personalization_of_session_user().unwrap_or_default();
        let open_profile = profile(self);
        al_data::Store::rollback(&mut self.store);
        let change = OpenChange {
            rows,
            began: None,
            reached: false,
            profile_committed: profile(self) == open_profile,
        };
        // The outer window keeps the watch alive while `held_get_begin` closes the inner one: a savepoint the session goes
        // back to then still holds the watch its windows are in.
        self.store.watch_window(Default::default());
        self.store.watch_window(change.tables());
        self.started_open.change = Some(change);
        Some(held)
    }

    /// The session's company is open and its codeunit starts.
    pub(crate) fn open_change_codeunit_begins(&mut self) {
        let now = (self.tx.ended, self.latest_selects);
        if let Some(change) = &mut self.started_open.change {
            change.began = Some(now);
        }
    }

    /// The running session starts one itself, which no cell does while the test session holds a change.
    pub(crate) fn open_change_chained(&mut self) {
        if let Some(change) = &mut self.started_open.change {
            change.reached = true;
        }
    }

    /// The session started under [`Session::hold_open_change`] ended: lays the open change over what it committed. Whether
    /// the session is a measured one: its company `opened` or a subscriber's error stopped it, and its codeunit `ended`, or
    /// failed with an error AL code can catch.
    pub(crate) fn put_back_open_change(&mut self, held: MemStore, opened: Opened, ended: bool) -> bool {
        let hit = self.store.watch_window_end().is_some();
        self.store.watch_window_end();
        let Some(change) = self.started_open.change.take() else {
            return false;
        };
        let store = self.store.clone().with_open_tables(&held, &change.tables());
        self.store.restore(store);
        assume(Assumption::StartsessionOpenChange);
        let open_measured = matches!(opened, Opened::Ran | Opened::NoSubscriber | Opened::Failed);
        open_measured && ended && !hit && !change.reached
    }

    /// Whether the running code is the codeunit of a session started over an open change and reads the changed row `key` of
    /// `table` where a cell does: before a Commit, a rollback and a SelectLatestVersion of its own, and with no lock.
    pub(crate) fn reads_held_row(&self, table: u32, key: &[Value]) -> bool {
        self.started_open.change.as_ref().is_some_and(|c| {
            !self.opening_company
                && c.began == Some((self.tx.ended, self.latest_selects))
                && self.tx.transaction_type == 0
                && self.tx.open.locked_tables.is_empty()
                && !self.tx.open.locks.lock_tx
                && self.tx.open.locks.lock_unpinned.is_none()
                && (c.rows.iter()).any(|(t, k)| *t == table && crate::records::same_key(k, key))
        })
    }

    /// Whether the open change left profile and company of the session user as they are committed.
    pub(crate) fn held_profile_is_committed(&self) -> bool {
        self.started_open.change.as_ref().is_some_and(|c| c.profile_committed)
    }

    /// Before a Get of AL code on the Record `rec`: a measured read of a changed row does not count as reaching its table.
    /// Whether it is one; then [`Session::held_get_end`] follows it.
    pub(crate) fn held_get_begin(&mut self, rec: &Rec, key: &[Value]) -> bool {
        if self.started_open.change.is_none() {
            return false;
        }
        let measured = {
            let r = rec.borrow();
            plain_get(&r) && self.reads_held_row(r.table, key)
        };
        if measured {
            let hit = self.store.watch_window_end().is_some();
            if let Some(change) = &mut self.started_open.change {
                change.reached |= hit;
            }
        }
        measured
    }

    /// The Get of [`Session::held_get_begin`] returned: other reads of the tables count again.
    pub(crate) fn held_get_end(&mut self) {
        if let Some(tables) = self.started_open.change.as_ref().map(OpenChange::tables) {
            self.store.watch_window(tables);
        }
    }
}

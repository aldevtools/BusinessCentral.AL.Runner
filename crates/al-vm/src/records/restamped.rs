//! Rows whose SystemRowVersion is the row version of their Insert, not the one BC gives them (`crate::state::RestampedRows`):
//! where they are noted, and the reads that would show it, which are refused.
//!
//! BC gives the rows an Insert wrote their row version when it sends them (a read or a write of their table, a Commit), after
//! every row version handed out before: corpus PR 1509 (merged, not pinned), session-system/row-version-writes/
//! RowVersionWrites.al:392 InsertTwoTables, `row/other` greater for Row.Insert; Other.Insert; Other.Get; Row.Get. This runtime
//! stamps them at the Insert, so a row whose Insert row version is at or below one sent before it holds a lower value than BC's.
//! `Database.LastUsedRowVersion` still moves as BC's (`Session::note_read_for_row_versions`); a read of the field of such a row,
//! and a find or query that filters or sorts on it, are refused. Other reads of those rows run, in install code too.
//! One shape is served: a read of the SystemRowVersion of the Insert's own Record variable sends the table's waiting rows
//! (`send_on_version_read`, assumption `insert-buffer-version-read`, corpus PR 2152, RowVersionJournalBatch.al), so such a
//! row is never sent after a higher row version. A row sent by anything else after a higher one gets its version at the
//! send on BC, above the other table's rows (corpus PR 1613 :889-:915, :958, :971; 1509 :420): those reads keep the refusal.
//!
//! inserted rows sent after a higher row version (`send_pending_insert`, `Session::restamped_rows`,
//! carried in the Baseline) and the refusals of what shows their SystemRowVersion (`restamped_read`,
//! `restamped_find`, `restamped_query`).

use super::*;
use crate::state::RestampedRows;
use al_builtins::assumptions::{Assumption, assume};
use al_data::AccessContext;

/// The field id of SystemRowVersion.
const ROW_VERSION: u32 = 2_000_000_005;

impl Session {
    /// Takes entry `at` of `RowVersionTx::pending_inserts` out as sent now and returns the last row version its Inserts handed
    /// out. Its rows at or below a row version sent before them (the last Commit's or the open transaction's) are noted in
    /// `restamped_rows`.
    pub(crate) fn send_pending_insert(&mut self, at: usize) -> i64 {
        let rv = &mut self.tx.open.row_versions;
        let (table, company, first, last, _) = rv.pending_inserts.remove(at);
        rv.insert_buffers.retain(|(o, c, _, _)| (*o, c) != (table, &company));
        let to = last.min(self.tx.committed_row_version.max(rv.sent));
        if to >= first {
            self.restamped_rows.push(RestampedRows {
                table,
                from: first - 1,
                to,
            });
        }
        last
    }

    /// Sends entry `at` of `pending_inserts` (`send_pending_insert`) and raises the row version sent: to the last of its rows, or, when
    /// a row version sent before is at or above it, by one new row version that grows `Database.LastUsedRowVersion` as BC's
    /// send does. Returns the last row version its Inserts handed out.
    pub(crate) fn send_entry(&mut self, at: usize) -> i64 {
        let current = self.tx.committed_row_version.max(self.tx.open.row_versions.sent);
        let last = self.send_pending_insert(at);
        if last > current {
            self.tx.open.row_versions.sent = last;
        } else {
            self.next_row_version += 1;
            self.writes.write();
            self.tx.open.row_versions.sent = self.next_row_version;
        }
        last
    }

    /// The insert buffer of entry `at` is full (`insert_buffer_full`) and sends its rows: the Record variables that ran their
    /// Inserts and still hold the row of that Insert show the row version of the last of them (corpus PR 2152, the journal
    /// batch file's `Batch5` cells: `lur/v` same after a read of the first row's own buffer).
    pub(crate) fn send_full_buffer(&mut self, at: usize) {
        let rv = &self.tx.open.row_versions;
        let (table, company) = (rv.pending_inserts[at].0, rv.pending_inserts[at].1.clone());
        let buffers: Vec<_> = rv
            .insert_buffers
            .iter()
            .filter(|(o, c, _, _)| (*o, c) == (table, &company))
            .filter_map(|(_, _, v, b)| b.upgrade().map(|b| (*v, b)))
            .collect();
        let last = self.send_entry(at);
        self.tx.open.row_versions.assumed_full_send = true;
        let Some(pos) = self.engine.tables[table as usize]
            .as_deref()
            .and_then(|t| t.fields.iter().position(|f| f.id == ROW_VERSION))
        else {
            return;
        };
        for (v, b) in buffers {
            let mut b = b.borrow_mut();
            if matches!(b.fields.get(pos), Some(&Value::BigInteger(now)) if now == v) {
                b.fields[pos] = Value::BigInteger(last);
            }
        }
    }

    /// How many waiting Inserts fill the insert buffer of `table`, which then sends them itself: 5 rows of a table with up to
    /// 44 fields and 4 rows of one with 45 to 60 (corpus PR 2152, RowVersionJournalBatch.al `Batch5`, `Batch6` and
    /// RowVersionInsertBuffer.al, assumption `insert-buffer-version-read`). A table with a Blob or an AutoIncrement field, with
    /// a table extension, or with more fields is not measured: `None`, its rows keep main's answer.
    fn insert_buffer_size(&self, table: u32) -> Option<usize> {
        let t = self.engine.tables.get(table as usize).and_then(|t| t.as_deref())?;
        let size = match t.fields.iter().filter(|f| f.stored && f.id < 2_000_000_000).count() {
            0..=44 => 5,
            45..=60 => 4,
            _ => return None,
        };
        let plain = !self.engine.table_facts[table as usize].insert_unqueued
            && crate::table_facts::extensions_of(&self.engine.program, table as usize).is_empty();
        plain.then_some(size)
    }

    /// Whether `rows` waiting Inserts fill the insert buffer of `table` (`insert_buffer_size`).
    pub(crate) fn insert_buffer_full(&self, table: u32, rows: usize) -> bool {
        self.insert_buffer_size(table) == Some(rows)
    }

    /// A Commit sends every inserted row nothing sent yet (`send_pending_insert`).
    pub(crate) fn send_pending_inserts(&mut self) {
        while !self.tx.open.row_versions.pending_inserts.is_empty() {
            self.send_pending_insert(0);
        }
    }

    /// Keeps the Record buffer `rec` whose Insert into `table` handed out the latest row version of its entry of
    /// `pending_inserts` (`note_write`; `RowVersionTx::insert_buffers`), until that entry is sent.
    pub(crate) fn note_row_version_buffer(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        table: u32,
        company: &Option<String>,
    ) {
        let rv = &mut self.tx.open.row_versions;
        let waiting = rv
            .pending_inserts
            .iter()
            .any(|(o, c, _, last, _)| (*o, c, *last) == (table, company, rv.last));
        if waiting {
            rv.insert_buffers
                .push((table, company.clone(), rv.last, Rc::downgrade(rec)));
        }
    }

    /// A read of SystemRowVersion through a Record field of the Record variable `rc` that ran the Insert of a row the open
    /// transaction has not sent yet (`insert_buffers`): the read sends the table's waiting rows, and the buffer shows the
    /// row version of the last of them, now and on every later read (corpus PR 2152, RowVersionJournalBatch.al `Run` with
    /// `BeforeRead` and without it, assumption `insert-buffer-version-read`). Only a batch no row version sent before reaches is
    /// served (its first row version is above `committed.max(sent)`): a batch at or below one sent before it gets a higher
    /// version on BC, which this runtime does not give (`restamped_read` refuses that read).
    pub(crate) fn send_on_version_read(&mut self, rc: &Rc<RefCell<RecordState>>, pos: usize) {
        let rv = &self.tx.open.row_versions;
        if rv.pending_inserts.is_empty() && !rv.assumed_full_send {
            return;
        }
        let (object, company, v) = {
            let r = rc.borrow();
            let Some(t) = self.engine.tables.get(r.table as usize).and_then(|t| t.as_deref()) else {
                return;
            };
            match (r.temporary, t.fields.get(pos).map(|f| f.id), r.fields.get(pos)) {
                (false, Some(ROW_VERSION), Some(&Value::BigInteger(v))) => (t.object, r.company.clone(), v),
                _ => return,
            }
        };
        // A read of the version of a row that waits in the insert queue sends that queue (`note_version_read_of_queue`).
        self.note_version_read_of_queue(object, &company, v);
        let rv = &self.tx.open.row_versions;
        if rv.assumed_full_send {
            assume(Assumption::InsertBufferVersionRead);
        }
        let current = self.tx.committed_row_version.max(rv.sent);
        let own = rv
            .insert_buffers
            .iter()
            .any(|(o, c, at, b)| (*o, c, *at, b.as_ptr()) == (object, &company, v, Rc::as_ptr(rc)));
        let Some(at) = rv
            .pending_inserts
            .iter()
            .position(|(o, c, first, _, _)| (*o, c) == (object, &company) && *first > current)
        else {
            return;
        };
        // A row of another table that waits with a lower row version would then be sent after a higher one (BC's answer for
        // that is not measured, `restamped_read` refuses it later): main's answer stays (corpus PR 2152 `Notrig` cells).
        let last_waiting = rv.pending_inserts[at].3;
        let alone = rv
            .pending_inserts
            .iter()
            .enumerate()
            .all(|(i, e)| i == at || e.2 > last_waiting);
        if !own || !alone || self.insert_buffer_size(object).is_none() {
            return;
        }
        assume(Assumption::InsertBufferVersionRead);
        let last = self.send_entry(at);
        rc.borrow_mut().fields[pos] = Value::BigInteger(last);
    }

    /// Whether field `pos` of table `t` holds the row version: SystemRowVersion, or an SQLTimestamp field, which takes the
    /// row version of every write (`sql_timestamp_after`).
    fn shows_row_version(&self, t: &TableDef, pos: usize) -> bool {
        t.fields.get(pos).is_some_and(|f| f.id == ROW_VERSION)
            || self.engine.table_facts[t.object as usize].sql_timestamp.contains(&pos)
    }

    /// Whether row version `v` of a row of `table` is noted in `restamped_rows`, or, with `unsent`, would be when the inserted
    /// rows nothing sent yet were sent now (`send_pending_insert`): a query reads them without sending them.
    fn restamped(&self, table: u32, v: i64, unsent: bool) -> bool {
        let current = self.tx.committed_row_version.max(self.tx.open.row_versions.sent);
        self.restamped_rows
            .iter()
            .any(|x| x.table == table && x.from < v && v <= x.to)
            || unsent
                && self
                    .tx
                    .open
                    .row_versions
                    .pending_inserts
                    .iter()
                    .any(|(o, _, first, last, _)| *o == table && *first <= v && v <= (*last).min(current))
    }

    /// Whether a row of table `t` that `cx` reads holds a row version `restamped` notes (`unsent` as there). Reads the table
    /// only while one is noted.
    fn holds_restamped(&self, cx: &AccessContext, t: &TableDef, unsent: bool) -> Result<bool, Signal> {
        let current = self.tx.committed_row_version.max(self.tx.open.row_versions.sent);
        let noted = self.restamped_rows.iter().any(|x| x.table == t.object)
            || unsent
                && self
                    .tx
                    .open
                    .row_versions
                    .pending_inserts
                    .iter()
                    .any(|(o, _, first, _, _)| *o == t.object && *first <= current);
        let Some(version) = t.fields.iter().position(|f| f.id == ROW_VERSION) else {
            return Ok(false);
        };
        if !noted {
            return Ok(false);
        }
        Ok(self
            .all_rows(cx, t)?
            .iter()
            .any(|row| matches!(row.get(version), Some(Value::BigInteger(v)) if self.restamped(t.object, *v, unsent))))
    }

    /// Why a read of field `pos` of the buffer `r` is refused: the field holds the row version of a row `restamped` notes. Read
    /// by a Record field (`interp.rs`) and by `FieldRef.Value` (`refs.rs`).
    pub(crate) fn restamped_read(&self, r: &RecordState, pos: usize) -> Option<String> {
        if r.temporary || self.restamped_rows.is_empty() {
            return None;
        }
        let t = self.engine.tables.get(r.table as usize)?.as_deref()?;
        let version = t.fields.iter().position(|f| f.id == ROW_VERSION)?;
        let Some(&Value::BigInteger(v)) = r.fields.get(version) else {
            return None;
        };
        (self.restamped(t.object, v, false) && self.shows_row_version(t, pos)).then(|| {
            format!(
                "{} of a row of {} that the open transaction inserted before a row version sent ahead of it: BC gives the row its row version when it sends it, this runtime the Insert's",
                t.fields[pos].name, t.name
            )
        })
    }

    /// A find of the buffer `r` of table `t` (`t` with the record's ad hoc key), read through `cx`, that filters or sorts on its
    /// row version while the table holds a row `restamped` notes: refused, the rows it finds and their order are not BC's. Get,
    /// GetBySystemId and CalcFields do not read the record's filters or key.
    pub(crate) fn restamped_find(
        &self,
        cx: &AccessContext,
        t: &TableDef,
        r: &RecordState,
        method: RecordOp,
    ) -> Result<(), Signal> {
        if r.temporary || matches!(method, RecordOp::Get | RecordOp::GetBySystemId | RecordOp::CalcFields) {
            return Ok(());
        }
        let filtered = r.filters.iter().any(|f| self.shows_row_version(t, f.field));
        let sorted = t
            .keys
            .get(r.key)
            .is_some_and(|k| k.iter().any(|&p| self.shows_row_version(t, p)));
        if (filtered || sorted) && self.holds_restamped(cx, t, false)? {
            return unsupported(format!(
                "a find filtered or sorted on SystemRowVersion of a table ({}) with rows the open transaction inserted before a row version sent ahead of them: BC gives them their row version when it sends them, this runtime the Insert's",
                t.name
            ));
        }
        Ok(())
    }

    /// A query whose column, table filter or link reads the row version of a table that holds a row `restamped` notes: refused,
    /// as `restamped_find`.
    pub(crate) fn restamped_query(&self, def: &al_ir::Query) -> Result<(), Signal> {
        if self.restamped_rows.is_empty() && self.tx.open.row_versions.pending_inserts.is_empty() {
            return Ok(());
        }
        let reads = |item: usize, pos: usize| {
            self.engine
                .tables
                .get(def.items[item].table)
                .and_then(|t| t.as_deref())
                .is_some_and(|t| self.shows_row_version(t, pos))
        };
        let mut items = std::collections::BTreeSet::new();
        for c in &def.columns {
            if c.field.is_some_and(|p| reads(c.item, p)) {
                items.insert(c.item);
            }
        }
        for (i, item) in def.items.iter().enumerate() {
            if item.table_filter.iter().any(|c| reads(i, c.field)) {
                items.insert(i);
            }
            for (k, &(own, linked)) in item.link.iter().enumerate() {
                if reads(i, own) {
                    items.insert(i);
                }
                if let Some(o) = item.link_items.get(k).copied().or(item.parent)
                    && reads(o, linked)
                {
                    items.insert(o);
                }
            }
        }
        for i in items {
            let Some(t) = self.engine.tables.get(def.items[i].table).and_then(|t| t.as_deref()) else {
                continue;
            };
            if self.holds_restamped(&self.cx, t, true)? {
                return unsupported(format!(
                    "a query on SystemRowVersion of a table ({}) with rows the open transaction inserted before a row version sent ahead of them: BC gives them their row version when it sends them, this runtime the Insert's",
                    t.name
                ));
            }
        }
        Ok(())
    }
}

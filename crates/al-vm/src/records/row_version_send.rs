//! The row versions of inserted rows, given when BC sends them (`crate::state::PendingInsert`).
//!
//! BC keeps the rows an Insert wrote in a buffer per table and gives them their row versions when it sends them, after every
//! row version handed out before; assumption `restamped-row-version-at-send` (corpus PR 1740, RowVersionCommitSend.al, open).
//! An Insert takes a provisional value (`provisional_row_version`): the counter plus the rows nothing sent yet, the value main
//! handed out, so every read before the send sees it. A send (`send_pending`) gives the rows of its entries the next row
//! versions, entry by entry (table first inserted first) and in insert order inside an entry, writes them to the stored rows
//! and their SQLTimestamp fields, and gives each live Insert buffer the entry's last value. The sends: a Commit (all), the
//! first read of the table (its entry), a Modify or Rename of the table before it takes its own row version
//! (`take_row_version`), and a read of an Insert buffer's provisional value (`read_provisional`).

use super::*;
use crate::state::{PendingInsert, PendingRow, SentRow};
use al_builtins::assumptions::{Assumption, assume};
use al_data::AccessContext;

/// The field id of SystemRowVersion.
const ROW_VERSION: u32 = 2_000_000_005;

impl Session {
    /// An Insert of a row of `t` through `rec` in `cx`: a temporary record or a CRM table's row takes its row version now
    /// (`bump_row_version`), as do the Inserts of a transaction `main_numbered`; any other row takes the provisional value
    /// `next_row_version` plus the rows nothing sent yet plus one, without moving the counter, and `note_row_versions` adds
    /// it to the pending entry of its table. Returns the previous value, so a refused Insert can give it back.
    pub(super) fn provisional_row_version(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &AccessContext,
    ) -> Option<(usize, Value)> {
        let crm = self.crm_connection_of(rec).is_some();
        if (rec.borrow().temporary, crm, self.tx.open.row_versions.main_numbered) != (false, false, false) {
            return self.bump_row_version(t, rec);
        }
        let i = t.fields.iter().position(|f| f.id == ROW_VERSION)?;
        let rv = &mut self.tx.open.row_versions;
        let pending: i64 = rv.pending_inserts.iter().map(|p| p.rows.len() as i64).sum();
        let v = self.next_row_version + pending + 1;
        rv.handed_out += 1;
        rv.provisional = Some((v, Rc::downgrade(rec), cx.clone()));
        let old = std::mem::replace(&mut rec.borrow_mut().fields[i], Value::BigInteger(v));
        Some((i, old))
    }

    /// A Modify or Rename of `rec` that takes a new row version: the rows of its table and company nothing sent yet are sent
    /// first (corpus PR 1740, RowVersionCommitSend.al:1458 Modify through the Insert buffer, :1488 Modify of a committed row: the
    /// inserted rows get c+1..c+3, the modified row c+4).
    pub(super) fn take_row_version(&mut self, t: &TableDef, rec: &Rec) -> Option<(usize, Value)> {
        if !rec.borrow().temporary {
            let company = rec.borrow().company.clone();
            self.send_own(t.object, &company);
        }
        self.bump_row_version(t, rec)
    }

    /// The row version `bump_row_version` just handed out to a row of `table` that is not temporary, while rows nothing sent
    /// yet stand before it: main's counter counted them, so main handed out `main_row_version()`, this runtime the counter.
    /// Noted as a `SentRow` with main's value as `provisional`, so `main_value_of` turns it back into main's number and a
    /// read of it is a read of the send's numbering (`note_sent_read`).
    pub(super) fn note_moved_bump(&mut self, table: u32) {
        let (fin, main) = (self.next_row_version, self.main_row_version());
        if fin != main {
            self.sent_rows.push(SentRow {
                table,
                provisional: main,
                fin,
                last: fin,
                kept: false,
            });
        }
    }

    /// The SystemRowVersion of `fields`, a row of `t`, in main's numbering (`main_value_of`): what every reader that compares
    /// a stored row version with a write mark (`Session::write_mark`, counted by `main_row_version`) reads.
    pub(crate) fn main_row_version_of(&self, t: &TableDef, fields: &[Value]) -> Option<i64> {
        crate::stale_rename::row_version(t, fields).map(|v| self.main_value_of(t.object, v))
    }

    /// Row version `v` of a row of `table` as main numbered it: a row a send or a Modify gave another value than main's
    /// (`sent_rows`, not `kept`) held main's value; any other row holds it already. A row nothing sent yet holds its
    /// provisional value, main's, so a value one of them holds stays as it is.
    pub(crate) fn main_value_of(&self, table: u32, v: i64) -> i64 {
        let unsent = self
            .tx
            .open
            .row_versions
            .pending_inserts
            .iter()
            .filter(|p| p.table == table)
            .flat_map(|p| &p.rows)
            .any(|row| row.provisional == v);
        if unsent {
            return v;
        }
        self.sent_rows
            .iter()
            .find(|x| (x.table, x.fin, x.kept) == (table, v, false))
            .map_or(v, |x| x.provisional)
    }

    /// Sends the pending entry of `table` in `company`, if any; returns the last row version it gave.
    pub(crate) fn send_own(&mut self, table: u32, company: &Option<String>) -> Option<i64> {
        let at = self
            .tx
            .open
            .row_versions
            .pending_inserts
            .iter()
            .position(|p| (p.table, &p.company) == (table, company))?;
        Some(self.send_pending(at))
    }

    /// A Commit sends every pending entry, in the order of their first Insert (RowVersionCommitSend.al:762, :912, :1316-:1382).
    pub(crate) fn send_pending_inserts(&mut self) {
        while !self.tx.open.row_versions.pending_inserts.is_empty() {
            self.send_pending(0);
        }
    }

    /// Takes entry `at` out of `pending_inserts` and sends it: each row gets the next row version, in insert order; the stored
    /// row (when it is still there) and its SQLTimestamp fields take it; each live Insert buffer that still holds the row's
    /// provisional value takes the entry's last value (RowVersionCommitSend.al ThreeRows :340-:345). A row deleted or renamed
    /// since still uses its row version. An entry without rows (a CRM row, a `main_numbered` transaction) gives `last`, as
    /// main did, and its rows at or below a row version sent before them are noted as main noted them (`note_kept`). Returns the last
    /// row version of the entry; `sent` grows to it.
    fn send_pending(&mut self, at: usize) -> i64 {
        let entry = self.tx.open.row_versions.pending_inserts.remove(at);
        if entry.rows.is_empty() {
            self.note_kept(&entry);
            let rv = &mut self.tx.open.row_versions;
            rv.sent = rv.sent.max(entry.last);
            return entry.last;
        }
        let first = self.next_row_version + 1;
        let last = first + entry.rows.len() as i64 - 1;
        self.next_row_version = last;
        let t = self.engine.tables.get(entry.table as usize).cloned().flatten();
        for (n, row) in entry.rows.iter().enumerate() {
            let fin = first + n as i64;
            if let Some(t) = t.as_deref() {
                self.restamp_stored(&entry, t, row, fin);
                self.restamp_buffer(t, row, last);
            }
            // A row whose value and buffer value stay its provisional one needs no note (`seen_row_version`, `note_sent_read`).
            if (fin, last) != (row.provisional, row.provisional) {
                self.sent_rows.push(SentRow {
                    table: entry.table,
                    provisional: row.provisional,
                    last,
                    fin,
                    kept: false,
                });
            }
        }
        let rv = &mut self.tx.open.row_versions;
        rv.sent = rv.sent.max(last);
        rv.last = rv.last.max(last);
        last
    }

    /// Writes row version `fin` to the stored row of `row` (SystemRowVersion and the SQLTimestamp fields), while it still holds
    /// the provisional value. No write of AL code: no trigger, event or write note, and the store's change counter stays
    /// (`MemStore::restamp`).
    fn restamp_stored(&mut self, entry: &PendingInsert, t: &TableDef, row: &PendingRow, fin: i64) {
        let Some(cols) = self.row_version_cols(t) else {
            return;
        };
        let Ok(Some(stored)) = self.store.get(&entry.cx, t, &row.pk) else {
            return;
        };
        if !matches!(stored.get(cols[0]), Some(Value::BigInteger(v)) if *v == row.provisional) {
            return;
        }
        self.store
            .restamp(&entry.cx, t, &row.pk, &cols, &Value::BigInteger(fin));
    }

    /// The positions of `t`'s fields that show its row version: SystemRowVersion first, then the SQLTimestamp fields. `None`
    /// when `t` has no SystemRowVersion.
    fn row_version_cols(&self, t: &TableDef) -> Option<Vec<usize>> {
        let version = t.fields.iter().position(|f| f.id == ROW_VERSION)?;
        Some(
            std::iter::once(version)
                .chain(self.engine.table_facts[t.object as usize].sql_timestamp.iter().copied())
                .collect(),
        )
    }

    /// Gives the live Insert buffer of `row`, while it still holds the row's key and provisional value, the value `last`.
    fn restamp_buffer(&self, t: &TableDef, row: &PendingRow, last: i64) {
        let (Some(buffer), Some(cols)) = (row.buffer.upgrade(), self.row_version_cols(t)) else {
            return;
        };
        let mut b = buffer.borrow_mut();
        let same_key = t
            .primary_key(&b.fields)
            .iter()
            .zip(&row.pk)
            .all(|(a, k)| crate::ops::compare(a, k).ok() == Some(std::cmp::Ordering::Equal));
        let holds = matches!(b.fields.get(cols[0]), Some(Value::BigInteger(v)) if *v == row.provisional) && same_key;
        if holds {
            for &i in &cols {
                b.fields[i] = Value::BigInteger(last);
            }
            move_held_version(&mut b, row.provisional, last);
        }
    }

    /// A read of field `pos` of the Record buffer `r` of `rc` (`interp.rs`, `refs.rs`) that shows the provisional row version of a
    /// pending row. When it is the one row nothing sent yet and `rc` is its Insert buffer, the read sends it first, as BC does
    /// (corpus PR 1613, RowVersionReReadShapes.al `Run`: `Before := Row.SystemRowVersion` right after `Row.Insert`, then
    /// `read/before` same; assumption `restamped-row-version-insert-value`). Any other such read is not measured: the
    /// transaction keeps main's numbering (`main_numbered`): the pending rows keep their provisional values, the counter takes
    /// them, and later Inserts take their row version at once. Main's numbering is not main's values when a pending row is at
    /// or below a row version sent before it (`kept_ahead`): that read is refused with main's reason. Returns why a read of
    /// field `pos` is refused (`kept_read` too).
    pub(crate) fn read_provisional(&mut self, rc: &Rc<RefCell<RecordState>>, pos: usize) -> Option<String> {
        if let Some(why) = self.kept_read(&rc.borrow(), pos) {
            return Some(why);
        }
        let (table, company, v) = self.shown_row_version(&rc.borrow(), pos)?;
        let rv = &self.tx.open.row_versions;
        let holder = rv
            .pending_inserts
            .iter()
            .filter(|p| (p.table, &p.company) == (table, &company))
            .flat_map(|p| &p.rows)
            .find(|row| row.provisional == v);
        let Some(row) = holder else {
            self.note_sent_read(table, v);
            return None;
        };
        let own = row.buffer.as_ptr() == Rc::as_ptr(rc);
        let rows: usize = rv.pending_inserts.iter().map(|p| p.rows.len()).sum();
        if (own, rows) == (true, 1) {
            assume(Assumption::RestampedRowVersionInsertValue);
            self.send_pending(0);
            let (_, _, sent) = self.shown_row_version(&rc.borrow(), pos)?;
            self.note_sent_read(table, sent);
        } else if let Some(why) = self.kept_ahead(&rc.borrow(), pos) {
            return Some(why);
        } else {
            self.keep_main_numbering();
        }
        None
    }

    /// The table, company and value of field `pos` of the buffer `r` when it shows a row version (SystemRowVersion or an
    /// SQLTimestamp field) of a row that is not temporary.
    fn shown_row_version(&self, r: &RecordState, pos: usize) -> Option<(u32, Option<String>, i64)> {
        if r.temporary {
            return None;
        }
        let t = self.engine.tables.get(r.table as usize).and_then(|t| t.as_deref())?;
        let shows = t.fields.get(pos).is_some_and(|f| f.id == ROW_VERSION)
            || self.engine.table_facts[t.object as usize].sql_timestamp.contains(&pos);
        match r.fields.get(pos).filter(|_| shows) {
            Some(&Value::BigInteger(v)) => Some((t.object, r.company.clone(), v)),
            _ => None,
        }
    }

    /// A read of row version `v` of a row of `table`: when a send gave it (or its Insert buffer) a value other than its
    /// provisional one, the read shows the send's numbering (assumption `restamped-row-version-at-send`). A send nothing reads
    /// is not observable and flags nothing.
    pub(crate) fn note_sent_read(&self, table: u32, v: i64) {
        if self.moved_rows(table).any(|x| v == x.fin || v == x.last) {
            assume(Assumption::RestampedRowVersionAtSend);
        }
    }

    /// The rows of `table` a send gave a row version other than their provisional one.
    pub(crate) fn moved_rows(&self, table: u32) -> impl Iterator<Item = &SentRow> {
        self.sent_rows
            .iter()
            .filter(move |x| (x.table, x.kept) == (table, false) && x.fin != x.provisional)
    }

    /// The open transaction keeps main's numbering from here on (`read_provisional`): the pending rows keep their provisional
    /// values, the counter takes them, and the entries keep only their range.
    fn keep_main_numbering(&mut self) {
        let rv = &mut self.tx.open.row_versions;
        let rows: i64 = rv.pending_inserts.iter().map(|p| p.rows.len() as i64).sum();
        for p in &mut rv.pending_inserts {
            p.rows.clear();
        }
        rv.main_numbered = true;
        self.next_row_version += rows;
        rv.last = rv.last.max(self.next_row_version);
    }

    /// The row versions handed out so far, the provisional ones of the rows nothing sent yet included: the counter main kept.
    /// Every reader that asks whether code wrote, or that compares with a row version handed out, reads this one (write marks,
    /// `Database.LastUsedRowVersion`'s check of the open transaction, MinimumActiveRowVersion, install end).
    pub fn main_row_version(&self) -> i64 {
        let rows: i64 = self
            .tx
            .open
            .row_versions
            .pending_inserts
            .iter()
            .map(|p| p.rows.len() as i64)
            .sum();
        self.next_row_version + rows
    }

    /// The open transaction ends with rows nothing sent (a rollback): the counter keeps their row versions, as main's did.
    /// What BC's counter does with them is not measured (`docs/probes-needed.md`, probe queue of issue 8993).
    pub(crate) fn drop_unsent_rows(&mut self) {
        self.next_row_version = self.main_row_version();
    }

    /// The stored row version `theirs` of a row of `table` as a buffer holding `mine` sees it: `theirs` when `mine` is the
    /// provisional value or the entry's last value of the row a send gave `theirs` (`send_pending`): then `mine`, so the
    /// stale-buffer rules (`stale_verdict`, `refuse_stale_rename`) judge the Insert buffer fresh (RowVersionCommitSend.al:1458: a Modify through
    /// the Insert buffer after the send runs).
    pub(crate) fn seen_row_version(&self, table: u32, mine: i64, theirs: i64) -> i64 {
        let sent = self
            .sent_rows
            .iter()
            .any(|x| (x.table, x.fin, x.kept) == (table, theirs, false) && (mine == x.provisional || mine == x.last));
        if sent && mine != theirs {
            assume(Assumption::RestampedRowVersionAtSend);
            return mine;
        }
        theirs
    }

    /// Adds the row with key `pk` that the Insert of `provisional_row_version` wrote to the pending entry of `table` in
    /// `company` (`note_row_versions`). An Insert that took its row version at once adds no row.
    pub(super) fn note_pending_row(&mut self, table: u32, company: &Option<String>, pk: &[Value]) {
        let rv = &mut self.tx.open.row_versions;
        let provisional = rv.provisional.take();
        let at = match rv
            .pending_inserts
            .iter()
            .position(|p| (p.table, &p.company) == (table, company))
        {
            Some(at) => at,
            None => {
                rv.pending_inserts.push(PendingInsert {
                    table,
                    company: company.clone(),
                    first: rv.last,
                    last: rv.last,
                    cx: provisional
                        .as_ref()
                        .map(|p| p.2.clone())
                        .unwrap_or_else(|| self.cx.clone()),
                    rows: Vec::new(),
                });
                rv.pending_inserts.len() - 1
            }
        };
        let p = &mut rv.pending_inserts[at];
        match provisional {
            Some((v, buffer, _)) => {
                if p.rows.is_empty() {
                    p.first = v;
                }
                p.last = v;
                p.rows.push(PendingRow {
                    pk: pk.to_vec(),
                    provisional: v,
                    buffer,
                });
            }
            None => p.last = rv.last,
        }
    }
}

/// The marks of buffer `b` that hold its row version `from` (where it came from, its version entry, its own read) hold `to`:
/// the buffer keeps its Insert's origin through the send (corpus PR 1740, RowVersionCommitSend.al:1458: a Modify through
/// the Insert buffer after the send runs; record/crud/Y76StaleBuffers.al for the own-Insert origin).
fn move_held_version(b: &mut RecordState, from: i64, to: i64) {
    if let Some(o) = b.row_origin.as_mut().filter(|o| o.version == from) {
        o.version = to;
    }
    if let Some(e) = b.version_entry.0.as_mut().filter(|e| e.source.version == from) {
        let s = &*e.source;
        e.source = Rc::new(al_builtins::value::VersionSource {
            version: to,
            key: s.key.clone(),
            how: s.how,
            table_written: s.table_written,
            company: s.company.clone(),
            tests: s.tests,
            commits: s.commits,
            rollbacks: s.rollbacks,
            writes: s.writes,
            log: s.log,
        });
    }
    if let Some(r) = b.own_read.0.as_mut().filter(|r| r.version == Some(from)) {
        r.version = Some(to);
    }
}

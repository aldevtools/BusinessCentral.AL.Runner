//! The row versions of inserted rows, given when BC sends them (`crate::state::PendingInsert`), and the row versions AL code
//! sees (`observed_row_version`).
//!
//! BC keeps the rows an Insert wrote in a buffer per table and gives them their row versions when it sends them, after every
//! row version handed out before; assumption `restamped-row-version-at-send` (corpus PR 1740, RowVersionCommitSend.al,
//! merged, not pinned). Stored rows and every buffer keep main's numbering: an Insert takes the value main handed out (`provisional_row_version`),
//! a Modify or Rename main's value too (`bump_row_version`). A send (`send_pending`) notes the value each row of its entries
//! gets (the next row versions, entry by entry, table first inserted first, insert order inside an entry) and that its live
//! Insert buffer shows the entry's last value (`SentRow`); it writes nothing. AL code sees those values only where it reads a
//! row version: a field read (`observed_field`) and a filter on it (`observed_filters`). Every internal reader (stale-buffer
//! rules, page refresh, write marks) compares main's values. The sends: a Commit (all), the first read of the table (its
//! entry; a read whose send no cell measures first gives the transaction main's numbering, `read_send`), a Modify
//! or Rename of the table before it takes its own row version (`take_row_version`), and a read of an Insert buffer's
//! provisional value (`read_provisional`).

use super::*;
use crate::state::{PendingInsert, PendingRow, SentRow};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};

use crate::hostvalues::SYSTEM_ROW_VERSION as ROW_VERSION;

impl Session {
    /// An Insert of a row of `t` through `rec`: a temporary record or a CRM table's row takes its row version now
    /// (`bump_row_version`), as do the Inserts of a transaction `main_numbered`; any other row takes the provisional value
    /// `next_row_version` plus the rows nothing sent yet plus one, without moving the counter, and `note_row_versions` adds
    /// it to the pending entry of its table. Returns the previous value, so a refused Insert can give it back.
    pub(super) fn provisional_row_version(&mut self, t: &TableDef, rec: &Rec) -> Option<(usize, Value)> {
        let crm = self.crm_connection_of(rec).is_some();
        if (rec.borrow().temporary, crm, self.tx.open.row_versions.main_numbered) != (false, false, false) {
            return self.bump_row_version(t, rec);
        }
        let i = crate::hostvalues::position_of(t, ROW_VERSION)?;
        let v = self.main_row_version() + 1;
        let rv = &mut self.tx.open.row_versions;
        rv.handed_out += 1;
        rv.provisional = Some((v, Rc::downgrade(rec)));
        let old = std::mem::replace(&mut rec.borrow_mut().fields[i], Value::BigInteger(v));
        Some((i, old))
    }

    /// A Modify or Rename of `rec` that takes a new row version: the rows of its table and company nothing sent yet are sent
    /// first (corpus PR 1740, RowVersionCommitSend.al:1458 Modify through the Insert buffer, :1488 Modify of a committed row: the
    /// inserted rows get c+1..c+3, the modified row c+4).
    pub(super) fn take_row_version(&mut self, t: &TableDef, rec: &Rec) -> Result<Option<(usize, Value)>, Signal> {
        if !rec.borrow().temporary {
            let company = rec.borrow().company.clone();
            self.send_own(t.object, &company)?;
        }
        Ok(self.bump_row_version(t, rec))
    }

    /// The row version `bump_row_version` (or the Modify of a related row a Rename makes, `propagate_rename`) just handed out
    /// to a row of `table` that is not temporary: the row holds main's value, the counter plus the rows nothing sent yet
    /// (`main_row_version`); BC gives it the counter (corpus PR 1740, RowVersionCommitSend.al:1488 Modify of a committed row
    /// after the send; ThreeRows `first/counter` greater: the counter Modify before the send is below the rows). When the two
    /// differ the pair is noted, so a read shows the counter (`observed_row_version`). Returns main's value.
    pub(crate) fn note_moved_bump(&mut self, table: u32) -> i64 {
        let (fin, main) = (self.next_row_version, self.main_row_version());
        // A table a FlowField or CalcSums aggregates keeps main's stored value unnoted: a read shows what they read. The rows
        // other tables hold unsent stay unsent (PlTRowVersionValue.al UK_InsertThenModifyOtherTable).
        if fin != main && !self.row_version_aggregated(table) {
            self.sent_rows.push(SentRow {
                table,
                provisional: main,
                fin,
                last: fin,
                kept: false,
                commits: self.commits,
            });
        }
        main
    }

    /// Sends the pending entry of `table` in `company`, if any; returns the last row version it gave.
    pub(crate) fn send_own(&mut self, table: u32, company: &Option<String>) -> Result<Option<i64>, Signal> {
        let entry = self
            .tx
            .open
            .row_versions
            .pending_inserts
            .iter()
            .position(|p| (p.table, &p.company) == (table, company));
        entry.map(|at| self.send_pending(at, false)).transpose()
    }

    /// A Commit sends every pending entry, in the order of their first Insert (RowVersionCommitSend.al:762, :912, :1316-:1382).
    pub(crate) fn send_pending_inserts(&mut self) -> Result<(), Signal> {
        if self.keep_aggregated_main_numbered(None) {
            return Err(self.refused_send(None));
        }
        while !self.tx.open.row_versions.pending_inserts.is_empty() {
            self.send_pending(0, true)?;
        }
        Ok(())
    }

    /// The refusal of a send `keep_aggregated_main_numbered` found refused (entry `at`, or every entry: none): the rows it
    /// would send are not served without a noted value, as the field read, the FlowField and the CalcSums would show them
    /// below a value AL code already saw.
    fn refused_send(&self, at: Option<usize>) -> Signal {
        let entries = &self.tx.open.row_versions.pending_inserts;
        let names: Vec<&str> = entries
            .iter()
            .enumerate()
            .filter(|&(i, p)| at.is_none_or(|a| a == i) && self.row_version_aggregated(p.table))
            .filter_map(|(_, p)| {
                self.engine
                    .tables
                    .get(p.table as usize)?
                    .as_deref()
                    .map(|t| t.name.as_str())
            })
            .collect();
        Signal::unsupported(format!(
            "a send of rows of {} that a FlowField or CalcSums aggregates the row version of, after a read showed a row version a send gave that main refused to show: main's numbering would show that row another value",
            names.join(", ")
        ))
    }

    /// A send of entry `at`, or of every entry (none), that gives a row of a table a FlowField or a CalcSums can aggregate
    /// (`row_version_aggregated`) a row version other than its provisional one gives the open transaction main's numbering
    /// first (`take_main_numbering`): those readers show the stored value, so AL code must see it too. Taken before the first
    /// send, so no entry is sent ahead of the others (main's Commit raised no row version sent between its entries).
    /// After AL code saw another noted value the send notes its values (`unmeasured_read_numbering`): those readers then
    /// show the stored value, main's. Returns true when main's numbering is refused (AL code saw a value main refused to
    /// show): the send is then refused (`send_pending`, `send_pending_inserts`), for every caller, never served with no
    /// noted value.
    fn keep_aggregated_main_numbered(&mut self, at: Option<usize>) -> bool {
        self.aggregated_moved(at) && !self.unmeasured_read_numbering()
    }

    /// Whether a send of entry `at`, or of every entry (none), gives a row of a table a FlowField or a CalcSums can aggregate
    /// (`row_version_aggregated`) a row version other than its provisional one.
    fn aggregated_moved(&self, at: Option<usize>) -> bool {
        let entries = &self.tx.open.row_versions.pending_inserts;
        let mut next = self.next_row_version;
        let mut moved = false;
        for p in entries
            .iter()
            .enumerate()
            .filter(|(i, _)| at.is_none_or(|a| a == *i))
            .map(|(_, p)| p)
        {
            let first = next;
            next += p.rows.len() as i64;
            moved |= p.rows.iter().zip(first + 1..).any(|(row, v)| row.provisional != v)
                && self.row_version_aggregated(p.table);
        }
        moved
    }

    /// Takes entry `at` out of `pending_inserts` and sends it: each row gets the next row version, in insert order, and its
    /// live Insert buffer shows the entry's last value (RowVersionCommitSend.al ThreeRows :340-:345); both are noted
    /// (`SentRow`), the stored row and the buffer keep main's value. A row deleted or renamed since still uses its row version.
    /// An entry without rows (a CRM row, a `main_numbered` transaction) gives `last`, as main did, and its rows at or below a
    /// row version sent before them are noted as main noted them (`note_kept`). A send `keep_aggregated_main_numbered` found
    /// refused is served for no caller (a Commit, a Modify, a Rename, a read): it changes nothing and is refused (`refused_send`).
    /// Returns the last row version of the entry;
    /// `sent` grows to it (`commit`: not for an entry without rows).
    fn send_pending(&mut self, at: usize, commit: bool) -> Result<i64, Signal> {
        if self.keep_aggregated_main_numbered(Some(at)) {
            return Err(self.refused_send(Some(at)));
        }
        // The row version sent before this send, after the numbering it may have taken (`take_main_numbering` raises `sent`): a
        // read send of an entry without rows raises it as main's did.
        let current = self.current_sent();
        let entry = self.tx.open.row_versions.pending_inserts.remove(at);
        if entry.rows.is_empty() {
            self.note_kept(&entry);
            // A Commit raised no row version sent between its entries, a read did (main's `send_pending_insert`).
            match (commit, entry.last <= current) {
                (true, _) => {}
                // A read send of main's, whatever numbering the transaction has: the entry's last provisional row version when
                // it is above the one sent, else a new one (PlTRowVersionValue.al UK_InsertThenModifyOtherTable `findfirst`
                // greater).
                (false, true) => {
                    self.next_row_version += 1;
                    self.tx.open.row_versions.sent = self.next_row_version;
                }
                (false, false) => {
                    let rv = &mut self.tx.open.row_versions;
                    rv.sent = rv.sent.max(entry.last);
                }
            }
            return Ok(entry.last);
        }
        let first = self.next_row_version + 1;
        let last = first + entry.rows.len() as i64 - 1;
        self.next_row_version = last;
        for (n, row) in entry.rows.into_iter().enumerate() {
            let fin = first + n as i64;
            // A row main noted as sent after a higher row version is noted too, so `main_restamped` finds it.
            let restamped = self.sent_ahead(row.provisional, self.sent_rows.len());
            if (fin, last) != (row.provisional, row.provisional) || restamped {
                self.sent_rows.push(SentRow {
                    table: entry.table,
                    provisional: row.provisional,
                    fin,
                    last,
                    kept: false,
                    commits: self.commits,
                });
                self.sent_buffers.push((entry.table, row.provisional, row.buffer));
            }
        }
        let rv = &mut self.tx.open.row_versions;
        rv.sent = rv.sent.max(last);
        rv.last = rv.last.max(last);
        Ok(last)
    }

    /// A read of field `pos` of the Record buffer `r` of `rc` (`observed_field`) that shows the provisional row version of a
    /// pending row. When it is the one row nothing sent yet and `rc` is its Insert buffer, the read sends it first, as BC does
    /// (corpus PR 1613, RowVersionReReadShapes.al `Run`: `Before := Row.SystemRowVersion` right after `Row.Insert`, then
    /// `read/before` same; assumption `restamped-row-version-insert-value`). Any other such read is not measured: the
    /// transaction keeps main's numbering (`keep_main_numbering`). Refuses a read of field `pos` that `kept_read` or `keep_main_numbering` refuses, and a send `send_pending` refuses.
    fn read_provisional(&mut self, rc: &Rc<RefCell<RecordState>>, pos: usize) -> Result<(), Signal> {
        if let Some(why) = self.kept_read(&rc.borrow(), pos) {
            return Err(Signal::unsupported(why));
        }
        let Some((table, company, v)) = self.shown_row_version(&rc.borrow(), pos) else {
            return Ok(());
        };
        let rv = &self.tx.open.row_versions;
        let Some(holder) = rv
            .pending_inserts
            .iter()
            .filter(|p| (p.table, &p.company) == (table, &company))
            .flat_map(|p| &p.rows)
            .find(|row| row.provisional == v)
        else {
            return Ok(());
        };
        let own = holder.buffer.as_ptr() == Rc::as_ptr(rc);
        if (own, self.unsent_rows()) == (true, 1) {
            assume(Assumption::RestampedRowVersionInsertValue);
            return self.send_pending(0, false).map(|_| ());
        }
        self.keep_main_numbering(&rc.borrow(), pos)
            .map_or(Ok(()), |why| Err(Signal::unsupported(why)))
    }

    /// The table, company and value of field `pos` of the buffer `r` when it shows a row version (SystemRowVersion or an
    /// SQLTimestamp field) of a row that is not temporary.
    fn shown_row_version(&self, r: &RecordState, pos: usize) -> Option<(u32, Option<String>, i64)> {
        if r.temporary {
            return None;
        }
        let t = self.engine.tables.get(r.table as usize).and_then(|t| t.as_deref())?;
        match r.fields.get(pos).filter(|_| self.shows_row_version(t, pos)) {
            Some(&Value::BigInteger(v)) => Some((t.object, r.company.clone(), v)),
            _ => None,
        }
    }

    /// Field `pos` of the Record buffer `rc` as AL code reads it, `v` the value it holds (`interp.rs` Record field, `refs.rs`
    /// `FieldRef.Value`). A field that shows a row version first runs `read_provisional`; then it shows
    /// `observed_row_version`. Returns why the read is refused.
    pub(crate) fn observed_field(&mut self, rc: &Rc<RefCell<RecordState>>, pos: usize) -> Result<Option<i64>, Signal> {
        // A sum a CalcSums wrote holds the values AL code sees already (`calc_sums`); it is no row's row version.
        let summed = {
            let r = rc.borrow();
            matches!(r.fields.get(pos), Some(&Value::BigInteger(v)) if r.summed_row_versions.contains(&(pos, v)))
        };
        if summed {
            return Ok(None);
        }
        self.read_provisional(rc, pos)?;
        let Some((table, _, v)) = self.shown_row_version(&rc.borrow(), pos) else {
            return Ok(None);
        };
        Ok(Some(self.observed_row_version(table, v, Some(rc))))
    }

    /// The one owner of what AL code sees of a stored row version: row version `v` (main's numbering) of a row of `table`, held
    /// by the buffer `holder` (none: a stored row a filter reads). A row a send or a moved Modify noted (`SentRow`) shows the
    /// value it got (`fin`); its Insert buffer, while it still holds the row its Insert wrote (its origin is that Insert,
    /// `RowOrigin::own_write` and not `read_in_write_tx`, at `v`), shows the entry's last value (RowVersionCommitSend.al
    /// ThreeRows :340-:345 `buffer1/third` same). Any other row version shows as it is stored. A value other than `v` runs
    /// through assumption `restamped-row-version-at-send` and marks the row read (`keep_main_numbering`).
    pub(crate) fn observed_row_version(&self, table: u32, v: i64, holder: Option<&Rc<RefCell<RecordState>>>) -> i64 {
        let Some(x) = self.noted_rows(table).find(|x| x.provisional == v) else {
            return v;
        };
        let insert_buffer = holder.is_some_and(|rc| {
            let origin = rc
                .borrow()
                .row_origin
                .map(|o| (o.own_write, o.read_in_write_tx, o.version));
            let own = self
                .sent_buffers
                .iter()
                .any(|(t, p, b)| (*t, *p, b.as_ptr()) == (table, v, Rc::as_ptr(rc)));
            (own, origin) == (true, Some((true, false, v)))
        });
        let shown = if insert_buffer { x.last } else { x.fin };
        if shown != v {
            assume(Assumption::RestampedRowVersionAtSend);
            // AL code saw a value main did not show: main's numbering after it would show the row another value. Whether main
            // refused this read (`main_restamped`; its Insert buffer's read ran, RowVersionReReadShapes.al `Run`) decides
            // between a refusal and the measured send (`keep_main_numbering`, `read_send`).
            let refused = (x.commits, insert_buffer, self.main_restamped(table, v)) == (self.commits, false, true);
            let before = self.shown_sent.get() == Some((self.commits, true));
            self.shown_sent.set(Some((self.commits, refused || before)));
        }
        shown
    }

    /// The record filters `filters` of a row of `t` that is not temporary, read by a find, a count or a write of the store
    /// (`split_filters_read`): a filter on a field that shows the row version compares the value AL code sees
    /// (RowVersionCommitSend.al Filters :376-:431: a range from the values Gets read and `>Mark` find the sent rows). Stored
    /// values that show another value (`observed_row_version`, no holder) are taken out of the filter and kept by an equality
    /// when their shown value passes it; every other stored value shows as it is, so the filter applies to it unchanged.
    pub(crate) fn observed_filters(&self, t: &TableDef, filters: &mut [FieldFilter]) -> Result<(), Signal> {
        let moved: Vec<i64> = self.noted_rows(t.object).map(|x| x.provisional).collect();
        if moved.is_empty() {
            return Ok(());
        }
        for f in filters.iter_mut().filter(|f| self.shows_row_version(t, f.field)) {
            let mut kept = Vec::new();
            let mut others = vec![f.expr.clone()];
            for &m in &moved {
                let shown = self.observed_row_version(t.object, m, None);
                if shown == m {
                    continue;
                }
                others.push(FilterExpr::Ne(Value::BigInteger(m)));
                if f.expr.matches(&Value::BigInteger(shown))? {
                    kept.push(FilterExpr::Eq(Value::BigInteger(m)));
                }
            }
            kept.push(FilterExpr::And(others));
            f.expr = FilterExpr::Or(kept);
        }
        Ok(())
    }

    /// The fields of the dataitems of `def` that show a row version and that the query reads, as (dataitem, field): a column (a
    /// filter element and the OrderBy included), a DataItemTableFilter, and either side of a DataItemLink. A field no one of
    /// them names never reaches AL code.
    pub(crate) fn query_row_version_reads(&self, def: &al_ir::Query) -> std::collections::BTreeSet<(usize, usize)> {
        let shows = |item: usize, pos: usize| {
            self.engine
                .tables
                .get(def.items[item].table)
                .and_then(|t| t.as_deref())
                .is_some_and(|t| self.shows_row_version(t, pos))
        };
        let mut reads = std::collections::BTreeSet::new();
        for c in &def.columns {
            reads.extend(c.field.map(|p| (c.item, p)));
        }
        for (i, item) in def.items.iter().enumerate() {
            reads.extend(item.table_filter.iter().map(|c| (i, c.field)));
            for (k, &(own, linked)) in item.link.iter().enumerate() {
                reads.insert((i, own));
                if let Some(o) = item.link_items.get(k).copied().or(item.parent) {
                    reads.insert((o, linked));
                }
            }
        }
        reads.retain(|&(i, p)| shows(i, p));
        reads
    }

    /// The stored rows of dataitem `item` of `def` (table `t`) as a query reads them (`queries.rs` `expand_to`,
    /// `expand_unlinked`, which filter the table through `observed_filters`): each field that shows a row version and that the
    /// query reads (`query_row_version_reads`) holds the value AL code sees (`observed_row_version`, no holder), so the
    /// columns, the links, the filters on the joined rows and the order read it. A field the query does not read keeps main's
    /// value and runs through no assumption.
    pub(crate) fn observed_query_rows(&self, def: &al_ir::Query, item: usize, t: &TableDef, rows: &mut [Vec<Value>]) {
        if self.noted_rows(t.object).next().is_none() {
            return;
        }
        let reads = self.query_row_version_reads(def);
        for pos in reads.into_iter().filter(|&(i, _)| i == item).map(|(_, p)| p) {
            for row in rows.iter_mut() {
                if let Some(Value::BigInteger(v)) = row.get_mut(pos) {
                    *v = self.observed_row_version(t.object, *v, None);
                }
            }
        }
    }

    /// The rows of `table` a send or a moved Modify noted (`SentRow`), the kept ones left out.
    fn noted_rows(&self, table: u32) -> impl Iterator<Item = &SentRow> {
        self.sent_rows
            .iter()
            .filter(move |x| (x.table, x.kept) == (table, false))
    }

    /// The rows of `table` a send gave a row version other than their provisional one.
    pub(crate) fn moved_rows(&self, table: u32) -> impl Iterator<Item = &SentRow> {
        self.noted_rows(table).filter(|x| x.fin != x.provisional)
    }

    /// The open transaction keeps main's numbering from here on (`read_provisional`, a read of field `pos` of `r`), as
    /// `unmeasured_read_numbering` gives it. Returns why the read is refused.
    fn keep_main_numbering(&mut self, r: &RecordState, pos: usize) -> Option<String> {
        if self.unmeasured_read_numbering() {
            return None;
        }
        let t = self.engine.tables.get(r.table as usize)?.as_deref()?;
        Some(format!(
            "{} of a row of {} that the open transaction inserted, read in a shape no probe measured after a read showed a row version a send gave: main's numbering would show that row another value",
            t.fields[pos].name, t.name
        ))
    }

    /// A read `method` of `t` in `company` (`record_op_inner`); it sends the pending entry of `t` when it is a read send
    /// (`stale::is_row_version_send_read`) or `more` (the Find forms, Next, GetBySystemId and CalcFields `record_op_inner`
    /// names; `note_read_for_row_versions`, called here). The values a read send gives are measured for a Get, FindFirst,
    /// FindSet, IsEmpty and Count (corpus PR 1740 RowVersionCommitSend.al :840 GetSend_ThreeRows_InOrder, :1550 CountFirst, :1581 IsEmptyFirst, :1612 FindSetFirst, :1643
    /// FindSetRowVersionFirst, :1074 and :1095 the filtered IsEmpty of a Record and a RecordRef; corpus PR 1613
    /// RowVersionReReadShapes.al Get, FindFirst and RecordRef FindFirst after another table's Insert and Modify). Before any
    /// other read sends rows of `t`, the open transaction takes main's numbering (`take_main_numbering`), so the values are
    /// main's. When AL code already saw a value a send gave in the open transaction (`shown_sent`) that main showed otherwise,
    /// main's numbering would show that row a second value: the read sends as the measured reads do. Returns why the read is
    /// refused.
    pub(crate) fn read_send(
        &mut self,
        t: &TableDef,
        company: &Option<String>,
        method: RecordOp,
        more: bool,
    ) -> Result<(), Signal> {
        let sends = more || super::stale::is_row_version_send_read(method);
        let measured = matches!(
            method,
            RecordOp::Get | RecordOp::FindFirst | RecordOp::FindSet | RecordOp::IsEmpty | RecordOp::Count
        );
        let unsent = self.holds_unsent(t.object, company);
        if (sends, measured, unsent) == (true, false, true) && !self.unmeasured_read_numbering() {
            return Err(Signal::unsupported(format!(
                "a {} of {} that sends rows the open transaction inserted, in a shape no probe measured, after a read showed a row version a send gave: main's numbering would show that row another value",
                method.name(),
                t.name
            )));
        }
        self.note_read_for_row_versions(t.object, company, sends)?;
        Ok(())
    }

    /// Whether the open transaction holds an inserted row of `table` in `company` that nothing sent yet.
    pub(crate) fn holds_unsent(&self, table: u32, company: &Option<String>) -> bool {
        let entries = &self.tx.open.row_versions.pending_inserts;
        entries
            .iter()
            .any(|p| (p.table, &p.company, p.rows.is_empty()) == (table, company, false))
    }

    /// A read no probe measured of rows the open transaction inserted or sent (`read_send`, `calc_sums_reads_moved`,
    /// `keep_main_numbering`, and a send of a table that keeps main's numbering, `keep_aggregated_main_numbered`: every
    /// caller of `take_main_numbering`): it takes main's numbering first, so the values it reads are main's. When AL code already saw a
    /// value a send gave in the open transaction (`shown_sent`) that main showed otherwise, main's numbering would show that
    /// row a second value: the numbering stays, and the read goes on with the noted values. Returns false when main's
    /// numbering is refused (`take_main_numbering`), so the caller refuses.
    pub(crate) fn unmeasured_read_numbering(&mut self) -> bool {
        self.shown_sent.get() == Some((self.commits, false)) || self.take_main_numbering()
    }

    /// The open transaction keeps main's numbering from here on: the pending rows keep their provisional values, the counter
    /// takes them, the entries keep only their range, and the rows the open transaction noted (`SentRow`) show main's values
    /// again, so every value of the transaction is main's (review r2 KeptAheadTwoRows, KeptAheadCopy). When AL code already
    /// saw the noted value of a row main refused to show (`main_restamped`), main's numbering would show that row a second
    /// value: returns false and changes nothing, so the caller refuses, as main refused the first read. Asked only through
    /// `unmeasured_read_numbering`, which does not ask after any other shown value.
    fn take_main_numbering(&mut self) -> bool {
        let commits = self.commits;
        if self.main_numbering_refused() {
            return false;
        }
        // The row version sent last, in main's numbering: the highest main value of the rows dropped here (`note_kept` notes the
        // rows below it, as main did).
        let sent = self
            .sent_rows
            .iter()
            .filter(|x| (x.commits, x.kept) == (commits, false))
            .map(|x| x.provisional)
            .max();
        // A dropped row main noted as sent after a higher row version (`main_restamped`) keeps main's refusal: it is noted as
        // kept at its stored value (`kept_read`, `kept_find`, `kept_query`).
        let restamped: Vec<SentRow> = (0..self.sent_rows.len())
            .filter(|&i| (self.sent_rows[i].commits, self.sent_rows[i].kept) == (commits, false))
            .filter(|&i| self.sent_ahead(self.sent_rows[i].provisional, i))
            .map(|i| {
                let x = &self.sent_rows[i];
                SentRow {
                    table: x.table,
                    provisional: x.provisional,
                    fin: x.provisional,
                    last: x.provisional,
                    kept: true,
                    commits,
                }
            })
            .collect();
        self.sent_rows.retain(|x| (x.commits, x.kept) != (commits, false));
        self.sent_rows.extend(restamped);
        let rows = self.unsent_rows();
        let rv = &mut self.tx.open.row_versions;
        rv.sent = rv.sent.max(sent.unwrap_or(0));
        for p in &mut rv.pending_inserts {
            p.rows.clear();
        }
        rv.main_numbered = true;
        self.next_row_version += rows;
        rv.last = rv.last.max(self.next_row_version);
        true
    }

    /// AL code already saw the noted value of a row main refused to show (`main_restamped`) in the open transaction: main's
    /// numbering would show that row a second value, `take_main_numbering` refuses.
    fn main_numbering_refused(&self) -> bool {
        self.shown_sent.get() == Some((self.commits, true))
    }

    /// The row versions handed out so far, the provisional ones of the rows nothing sent yet included: the counter main kept.
    /// Every reader that asks whether code wrote, or that compares with a row version handed out, reads this one (write marks,
    /// `Database.LastUsedRowVersion`'s check of the open transaction, MinimumActiveRowVersion, install end).
    pub fn main_row_version(&self) -> i64 {
        self.next_row_version + self.unsent_rows()
    }

    /// The inserted rows nothing sent yet, in every entry.
    fn unsent_rows(&self) -> i64 {
        let rv = &self.tx.open.row_versions;
        rv.pending_inserts.iter().map(|p| p.rows.len() as i64).sum()
    }

    /// The open transaction ends with rows nothing sent (a rollback): the counter keeps their row versions, as main's did.
    /// What BC's counter does with them is not measured (`docs/probes-needed.md`, probe queue of issue 8993).
    pub(crate) fn drop_unsent_rows(&mut self) {
        self.next_row_version = self.main_row_version();
    }

    /// Adds the row that the Insert of `provisional_row_version` wrote to the pending entry of `table` in
    /// `company` (`note_row_versions`). An Insert that took its row version at once adds no row.
    pub(super) fn note_pending_row(&mut self, table: u32, company: &Option<String>) {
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
                    rows: Vec::new(),
                });
                rv.pending_inserts.len() - 1
            }
        };
        let p = &mut rv.pending_inserts[at];
        match provisional {
            Some((v, buffer)) => {
                if p.rows.is_empty() {
                    p.first = v;
                }
                p.last = v;
                p.rows.push(PendingRow { provisional: v, buffer });
            }
            None => p.last = rv.last,
        }
    }
}

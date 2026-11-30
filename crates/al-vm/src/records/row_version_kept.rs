//! Inserted rows that keep main's row version (the Insert's) although a row version sent before them reached it, and the reads
//! that would show it, which are refused as main refused them.
//!
//! Main stamped a row at its Insert, so a row sent after a higher row version held a lower value than BC's (corpus PR 1509,
//! merged, not pinned: session-system/row-version-writes/RowVersionWrites.al:392 InsertTwoTables, `row/other` greater). The rows
//! `row_version_send.rs` sends get BC's value; these rows do not: an entry without rows (a CRM row, or a transaction that keeps
//! main's numbering, `keep_main_numbering`) and a pending row a read shows before main's numbering starts (`kept_ahead`).
//! They are noted at their send (`note_kept`, a `SentRow` with `kept`), and a read of their field (`kept_read`), a find that
//! filters or sorts on it (`kept_find`) and a query that reads it (`kept_query`) are refused, as main refused them.

use super::*;
use crate::state::{PendingInsert, SentRow};
use al_builtins::assumptions::{Assumption, assume};
use al_data::AccessContext;

/// The field id of SystemRowVersion.
const ROW_VERSION: u32 = 2_000_000_005;

impl Session {
    /// The row version sent last: the last Commit's or the open transaction's.
    fn current_sent(&self) -> i64 {
        self.tx.committed_row_version.max(self.tx.open.row_versions.sent)
    }

    /// The send of `entry`, an entry without rows: its row versions at or below the one sent last are noted as kept.
    pub(super) fn note_kept(&mut self, entry: &PendingInsert) {
        let to = entry.last.min(self.current_sent());
        if to >= entry.first {
            self.sent_rows.push(SentRow {
                table: entry.table,
                provisional: entry.first,
                fin: to,
                last: to,
                kept: true,
            });
        }
    }

    /// Whether field `pos` of table `t` holds the row version: SystemRowVersion, or an SQLTimestamp field, which takes the
    /// row version of every write (`sql_timestamp_after`).
    fn shows_row_version(&self, t: &TableDef, pos: usize) -> bool {
        t.fields.get(pos).is_some_and(|f| f.id == ROW_VERSION)
            || self.engine.table_facts[t.object as usize].sql_timestamp.contains(&pos)
    }

    /// Whether row version `v` of a row of `table` is noted as kept, or, with `unsent`, would be when the entries nothing sent
    /// yet were sent now: a query reads them without sending them.
    fn kept(&self, table: u32, v: i64, unsent: bool) -> bool {
        let current = self.current_sent();
        self.sent_rows
            .iter()
            .any(|x| (x.table, x.kept) == (table, true) && x.provisional <= v && v <= x.fin)
            || unsent
                && self
                    .tx
                    .open
                    .row_versions
                    .pending_inserts
                    .iter()
                    .any(|p| p.table == table && p.first <= v && v <= p.last.min(current))
    }

    /// Whether a row of table `t` that `cx` reads holds a row version `kept` notes (`unsent` as there). Reads the table only
    /// while one is noted.
    fn holds_kept(&self, cx: &AccessContext, t: &TableDef, unsent: bool) -> Result<bool, Signal> {
        let current = self.current_sent();
        let noted = self.sent_rows.iter().any(|x| (x.table, x.kept) == (t.object, true))
            || unsent
                && self
                    .tx
                    .open
                    .row_versions
                    .pending_inserts
                    .iter()
                    .any(|p| p.table == t.object && p.first <= current);
        let Some(version) = t.fields.iter().position(|f| f.id == ROW_VERSION) else {
            return Ok(false);
        };
        if !noted {
            return Ok(false);
        }
        Ok(self
            .all_rows(cx, t)?
            .iter()
            .any(|row| matches!(row.get(version), Some(Value::BigInteger(v)) if self.kept(t.object, *v, unsent))))
    }

    /// Main's reason for a read of field `pos` of table `t`.
    fn kept_reason(t: &TableDef, pos: usize) -> String {
        format!(
            "{} of a row of {} that the open transaction inserted before a row version sent ahead of it: BC gives the row its row version when it sends it, this runtime the Insert's",
            t.fields[pos].name, t.name
        )
    }

    /// Why a read of field `pos` of the buffer `r` is refused: the field shows the row version of a row noted as kept. Read by a
    /// Record field (`interp.rs`) and by `FieldRef.Value` (`refs.rs`), through `read_provisional`.
    pub(super) fn kept_read(&self, r: &RecordState, pos: usize) -> Option<String> {
        if r.temporary || !self.sent_rows.iter().any(|x| x.kept) {
            return None;
        }
        let t = self.engine.tables.get(r.table as usize)?.as_deref()?;
        let version = t.fields.iter().position(|f| f.id == ROW_VERSION)?;
        let Some(&Value::BigInteger(v)) = r.fields.get(version) else {
            return None;
        };
        (self.kept(t.object, v, false) && self.shows_row_version(t, pos)).then(|| Self::kept_reason(t, pos))
    }

    /// Why a read of field `pos` of the buffer `r` that would start main's numbering (`read_provisional`) is refused: a pending
    /// row's provisional value is at or below a row version sent before it, so main's numbering would not give main's values
    /// (main gave the rows sent ahead of it higher ones) and BC's value of the read is not measured.
    pub(super) fn kept_ahead(&self, r: &RecordState, pos: usize) -> Option<String> {
        let current = self.current_sent();
        let ahead = self
            .tx
            .open
            .row_versions
            .pending_inserts
            .iter()
            .any(|p| !p.rows.is_empty() && p.first <= current);
        let t = self.engine.tables.get(r.table as usize)?.as_deref()?;
        ahead.then(|| Self::kept_reason(t, pos))
    }

    /// A find of the buffer `r` of table `t` (`t` with the record's ad hoc key), read through `cx`, that filters or sorts on its
    /// row version while the table holds a row noted as kept: refused, the rows it finds and their order are not BC's. Get,
    /// GetBySystemId and CalcFields do not read the record's filters or key.
    pub(crate) fn kept_find(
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
        if (filtered || sorted) && self.holds_kept(cx, t, false)? {
            return unsupported(format!(
                "a find filtered or sorted on SystemRowVersion of a table ({}) with rows the open transaction inserted before a row version sent ahead of them: BC gives them their row version when it sends them, this runtime the Insert's",
                t.name
            ));
        }
        if (filtered || sorted) && self.moved_rows(t.object).next().is_some() {
            assume(Assumption::RestampedRowVersionAtSend);
        }
        Ok(())
    }

    /// A query whose column, table filter or link reads the row version of a table that holds a row noted as kept, or a pending
    /// row at or below the row version sent last: refused, as `kept_find`.
    pub(crate) fn kept_query(&self, def: &al_ir::Query) -> Result<(), Signal> {
        if !self.sent_rows.iter().any(|x| x.kept) && self.tx.open.row_versions.pending_inserts.is_empty() {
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
            if self.moved_rows(t.object).next().is_some() {
                assume(Assumption::RestampedRowVersionAtSend);
            }
            if self.holds_kept(&self.cx, t, true)? {
                return unsupported(format!(
                    "a query on SystemRowVersion of a table ({}) with rows the open transaction inserted before a row version sent ahead of them: BC gives them their row version when it sends them, this runtime the Insert's",
                    t.name
                ));
            }
        }
        Ok(())
    }
}

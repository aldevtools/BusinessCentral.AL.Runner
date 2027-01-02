//! The columns a store notes on write so that a read can refuse a row it cannot answer for, at no cost until such a row
//! was stored: a value a platform row left unknown or a placeholder's size (`unknown_cols`), and a text outside ASCII (`accent_cols`), whose
//! `@` match may rest on letters no measurement covers.
//!
//! The columns a write notes so a read can refuse rows it cannot answer for: unknown values of a
//! platform row (`unknown_read`) and texts outside ASCII (`collation_read`: a filter
//! resting on accents under `@` that no measurement covers, decided once per read and
//! kept per table version and filters, `Verdict`, across Modifies that write no column the read
//! looks at, `ModifyRun`). Entry points: `note_held` (called by `MemStore::kept`, which every row
//! write passes), `collation_read`.

use super::*;

/// Why a filter or an order may not compare the stored value `v`: a column a platform row left unknown, or a placeholder's size
/// (ADR-040 amendment 2026-11-12b, point 4: the size answers only a comparison with 0, which no filter or key order is).
fn unread(v: &Value) -> Option<String> {
    match v {
        Value::Unknown(why) => Some(why.to_string()),
        Value::PlaceholderSize(n) => Some(al_builtins::placeholder_output::size_refusal_text(
            &n.mark,
            "a record filter or sort on a field holding the value",
        )),
        _ => None,
    }
}

/// How many backings [`BACKED_COLS`] keeps the columns of: a long-lived process may see many, a session reads one.
pub(super) const BACKINGS_KEPT: usize = 4;

/// Per table (the company whose rows they are, the table's object index), the columns its backed rows hold unknown and those
/// with a text outside ASCII.
type HeldCols = std::collections::HashMap<(std::sync::Arc<str>, u32), [Vec<usize>; 2]>;

thread_local! {
    /// The held columns of the rows of the backings used last ([`Backing::identity`]), the latest first.
    pub(super) static BACKED_COLS: std::cell::RefCell<Vec<((u64, u64), HeldCols)>> = const { std::cell::RefCell::new(Vec::new()) };
}

impl MemStore {
    /// A read that filters on, or orders by, a column a stored row holds unknown (a copy of a platform row) or holding a
    /// placeholder's size ([`unread`]) is refused: whether that row passes, or where it sorts, is not known. So is a filter whose
    /// value is a placeholder's size. Costs nothing until such a row was stored or such a size was made.
    pub(super) fn unknown_read(
        &self,
        cx: &AccessContext,
        t: &TableDef,
        filters: &[FieldFilter],
        order: &[usize],
    ) -> Result<(), StoreError> {
        if al_builtins::placeholder_output::sizes_made() {
            if let Some(m) = filters.iter().find_map(|f| f.expr.placeholder_size()) {
                return Err(StoreError::Refused(al_builtins::placeholder_output::size_refusal_text(
                    m,
                    "a record filter on the value",
                )));
            }
        }
        if self.unknown_cols.is_empty() {
            return Ok(());
        }
        let Some(held) = self.unknown_cols.get(&t.object) else {
            return Ok(());
        };
        let cols: Vec<usize> = filters
            .iter()
            .map(|f| f.field)
            .chain(order.iter().copied())
            .filter(|c| held.contains(c))
            .collect();
        if cols.is_empty() {
            return Ok(());
        }
        let Some(table) = self.table(cx, t) else {
            return Ok(());
        };
        for row in table.values() {
            if let Some(why) = cols.iter().find_map(|&c| row.get(c).and_then(unread)) {
                return Err(StoreError::Refused(why));
            }
        }
        Ok(())
    }

    /// A read whose answer rests on a match of letters no measurement covers is refused (al-runner issue 8196, review of al-runner
    /// PR 8220): a row whose passing rests on such a filter answer ([`al_builtins::filter::row_passes_collation`]), unless a
    /// filter with a measured answer keeps it out. The rows are looked at only when a filter that can refuse
    /// ([`al_builtins::filter::FilterExpr::collation_open`]) holds a letter outside ASCII itself, or is an `@` filter on a column
    /// where a written row held one. Rows a backing serves are noted once a write copies them
    /// into the store (`table_mut`), as a baseline exports them; until then, and for a virtual table, they are not. A
    /// store that is not the database (a temporary record's, a CRM connection's) holds no normal records.
    ///
    /// The answer is decided once per read: it is kept per table and filters ([`Verdict`]) and holds while the table is
    /// the same, or only Modifies changed it that wrote no column the read looks at ([`ModifyRun`]).
    pub(super) fn collation_read(
        &self,
        cx: &AccessContext,
        t: &TableDef,
        filters: &[FieldFilter],
    ) -> Result<(), StoreError> {
        let accents = self.accent_cols.get(&t.object).map_or(&[][..], Vec::as_slice);
        let looked_at = |f: &FieldFilter| {
            (f.expr.holds_non_ascii() || (accents.contains(&f.field) && f.expr.holds_at())) && f.expr.collation_open()
        };
        if !filters.iter().any(looked_at) {
            return Ok(());
        }
        let slot = slot(cx, t);
        let cols: Vec<usize> = filters.iter().map(|f| f.field).collect();
        let refusal = match self.kept_verdict(&slot, filters, &cols) {
            Some(refusal) => refusal,
            None => {
                let Some(table) = self.table(cx, t) else {
                    return Ok(());
                };
                let refusal = self.collation_verdict(&table, filters);
                self.keep_verdict(slot, filters, refusal.clone());
                refusal
            }
        };
        refusal.map_or(Ok(()), |why| Err(StoreError::Refused(why)))
    }

    /// The refusal of [`MemStore::collation_read`] for the rows of `table` as they are.
    fn collation_verdict(&self, table: &Table, filters: &[FieldFilter]) -> Option<String> {
        let normal_record = self.holds_normal_records();
        table.values().find_map(|row| {
            #[cfg(test)]
            COLLATION_ROWS.with(|n| n.set(n.get() + 1));
            al_builtins::filter::row_passes_collation(row, filters, normal_record).err()
        })
    }

    /// The version of `slot` now and the Modify run that ended there, to keep an answer computed now ([`KeptAt`]).
    fn kept_at(&self, slot: &Slot) -> KeptAt {
        let version = self.stamp_of(slot, &self.versions);
        let run = self.modify_runs.get(slot).filter(|r| r.to == version).map(|r| r.id);
        KeptAt { version, run }
    }

    /// Whether an answer kept at `at` still holds for the rows of `slot` as far as the columns `cols` go: the table is at the same
    /// version, or only Modifies ran since (in the same run, or a run that started there) and none changed one of `cols`.
    fn still_holds(&self, slot: &Slot, at: &KeptAt, cols: &[usize]) -> bool {
        let now = self.stamp_of(slot, &self.versions);
        at.version == now
            || self.modify_runs.get(slot).filter(|r| r.to == now).is_some_and(|r| {
                (at.version == r.from || at.run == Some(r.id))
                    && r.changed.iter().all(|(c, v)| *v <= at.version || !cols.contains(c))
            })
    }

    /// The verdict kept for a read of `slot` through `filters` that still holds: kept at the table's
    /// version now, or at a version since which only Modifies ran that changed none of `cols`.
    fn kept_verdict(&self, slot: &Slot, filters: &[FieldFilter], cols: &[usize]) -> Option<Option<String>> {
        let mut cache = self.collation_verdicts.borrow_mut();
        let kept = cache.get_mut(slot)?;
        let i = kept
            .iter()
            .position(|v| same_filters(&v.filters, filters) && self.still_holds(slot, &v.at, cols))?;
        kept[..=i].rotate_right(1);
        Some(kept[0].refusal.clone())
    }

    fn keep_verdict(&self, slot: Slot, filters: &[FieldFilter], refusal: Option<String>) {
        let at = self.kept_at(&slot);
        let mut cache = self.collation_verdicts.borrow_mut();
        let kept = cache.entry(slot).or_default();
        kept.retain(|v| !same_filters(&v.filters, filters));
        kept.insert(
            0,
            Verdict {
                at,
                filters: filters.to_vec(),
                refusal,
            },
        );
        kept.truncate(VERDICTS_PER_TABLE);
    }

    /// Writes down a Modify of a table with noted columns (see [`ModifyRun`]): `before` is the table's version before it,
    /// `changed` the columns whose value it changed.
    pub(super) fn note_modify(&mut self, slot: &Slot, before: u64, changed: Vec<usize>) {
        let to = self.stamp_of(slot, &self.versions);
        let run = self.modify_runs.entry(slot.clone()).or_default();
        if run.to != before {
            *run = ModifyRun {
                id: run.id + 1,
                from: before,
                to,
                changed: Vec::new(),
            };
        }
        run.to = to;
        for c in changed {
            match run.changed.iter_mut().find(|(i, _)| *i == c) {
                Some(e) => e.1 = to,
                None => run.changed.push((c, to)),
            }
        }
    }

    /// Whether this store holds the rows of normal records (the database), the only records the measurements of the letters
    /// `Æ` and `É` cover (al-runner issues 8195 and 8196).
    pub fn holds_normal_records(&self) -> bool {
        self.database
    }

    /// Writes down the columns of `row` that hold a value no read may compare (see `unknown_cols`, [`unread`]) or a text outside ASCII (see
    /// `accent_cols`).
    pub(super) fn note_held(&mut self, t: &TableDef, row: &Row) {
        self.note_held_in(t.object, row);
    }

    /// This store with the held columns of every row it holds written down, as the writes that stored them wrote them
    /// (`note_held`): a store made from exported rows ([`MemStore::from_exported`], a baseline read back from its bytes)
    /// refuses the reads the store they were exported from refuses.
    pub(super) fn with_held_noted(mut self) -> MemStore {
        let tables = std::mem::take(&mut self.tables);
        for ((_, object), table) in tables.iter() {
            self.note_held_rows(*object, table);
        }
        self.tables = tables;
        self
    }

    /// [`MemStore::note_held`] for every row of `table`, the rows of table object `object`: the rows a store takes in without a
    /// write of each (read back from exported rows, or copied from the backing by the first write to a backed table).
    pub(super) fn note_held_rows(&mut self, object: u32, table: &Table) {
        for (_, row) in table.iter() {
            #[cfg(test)]
            HELD_ROWS.set(HELD_ROWS.get() + 1);
            self.note_held_in(object, row);
        }
    }

    /// [`MemStore::note_held_rows`] for `table`, the backing's rows of table `object` in `company`. Every session's first write
    /// to a backed table comes here with the same rows, so what one pass over them found is kept ([`BACKED_COLS`]).
    pub(super) fn note_backed_rows(&mut self, company: &str, object: u32, table: &Table) {
        // A dropped company offers no rows under the key of the rows it had.
        if table.is_empty() {
            return;
        }
        let Some(identity) = self.backing.as_ref().and_then(|b| b.identity()) else {
            return self.note_held_rows(object, table);
        };
        let source = self.copy_source(company);
        let [unknown, accent] = BACKED_COLS.with_borrow_mut(|kept| {
            match kept.iter().position(|(id, _)| *id == identity) {
                Some(i) => kept[..=i].rotate_right(1),
                None => {
                    kept.insert(0, (identity, Default::default()));
                    kept.truncate(BACKINGS_KEPT);
                }
            }
            let cols = kept[0].1.entry((source, object)).or_insert_with(|| {
                let mut alone = MemStore::default();
                alone.note_held_rows(object, table);
                [&mut alone.unknown_cols, &mut alone.accent_cols].map(|m| m.remove(&object).unwrap_or_default())
            });
            cols.clone()
        });
        for (map, cols) in [(&mut self.unknown_cols, unknown), (&mut self.accent_cols, accent)] {
            if cols.is_empty() {
                continue;
            }
            let held = map.entry(object).or_default();
            for i in cols {
                if !held.contains(&i) {
                    held.push(i);
                }
            }
        }
    }

    /// [`MemStore::note_held`] for a row of the table with object index `object`.
    fn note_held_in(&mut self, object: u32, row: &Row) {
        let note = |map: &mut std::collections::HashMap<u32, Vec<usize>>, i: usize| {
            let held = map.entry(object).or_default();
            if !held.contains(&i) {
                held.push(i);
            }
        };
        for (i, v) in row.iter().enumerate() {
            match v {
                _ if unread(v).is_some() => note(&mut self.unknown_cols, i),
                Value::Text(s) | Value::Code(s) if !s.is_ascii() => {
                    note(&mut self.accent_cols, i);
                }
                _ => {}
            }
        }
    }
}

/// How many verdicts of [`MemStore::collation_read`] one table keeps, the one used last first.
const VERDICTS_PER_TABLE: usize = 8;

/// When an answer of [`MemStore::collation_read`] was kept: the table's version, and the Modify run that ended there.
#[derive(Clone)]
pub(super) struct KeptAt {
    version: u64,
    run: Option<u64>,
}

/// One answer of [`MemStore::collation_read`]: for a table as of `at`, read through `filters` (compared by [`FieldFilter::identical`]).
#[derive(Clone)]
pub(super) struct Verdict {
    at: KeptAt,
    filters: Vec<FieldFilter>,
    refusal: Option<String>,
}

/// The Modifies of one table since its last other write: the table's version before the first (`from`) and after the last
/// (`to`), and per column the version after the last Modify that changed it. A rollback or any other write starts a new run
/// (`id`): a version inside an earlier run may name rows a rollback undid.
#[derive(Clone, Default)]
pub(super) struct ModifyRun {
    id: u64,
    from: u64,
    to: u64,
    changed: Vec<(usize, u64)>,
}

#[cfg(test)]
thread_local! {
    /// How many rows [`MemStore::note_held_rows`] looked at on this thread.
    pub(super) static HELD_ROWS: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
    /// How many rows [`MemStore::collation_read`] looked at on this thread.
    pub(super) static COLLATION_ROWS: std::cell::Cell<u64> = const { std::cell::Cell::new(0) };
}

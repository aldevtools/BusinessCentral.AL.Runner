//! The reads of a part after a host field's validate wrote the part's table (runner issues 11038, 11049): the one owner of
//! what a part reads again for the list of writes of one SetValue, for a host with one part and for each part of a host with
//! two (`part_reload_on_write.rs` and `part_reload_two_parts.rs` decide which parts reload, this file what they read).
//! Measured by the probe branch probe-part-reload-r1 (commit 6c663c4a6, 203 cells; local BC, identical values and logs on
//! every supported major), served under assumption `host-validate-writes-part-rows` until its pull request (corpus PR 2430) is pinned.
//!
//! Owner of: the statements of a SetValue (`part_statements`), the read each statement kind gives (`plan_part_read`,
//! `PartRead`) and the reads themselves (`run_part_read`, `reread_part_in_place`). The cells cited below are
//! probe-part-reload-r1 `S<n>` files: ModifyAll and a filtered DeleteAll read the loaded rows (the first 40) once, then the
//! standing row twice and OnAfterGetCurrRecord (S1Counts); Modify reads the written row (`r c`, the standing row;
//! `r r c`, another row, the standing row stays); Insert reads the new row `r r c` (the standing row stays); Delete of the
//! standing row reads the previous row (else the next) `r r c`; Delete of another row reads nothing (S7RenameDelete).
//! Not served, main's path stays: Rename, Truncate, more than one statement on the table, a descending or filtered view, a
//! part standing on a row after the first of more than 40 rows, a ModifyAll or DeleteAll on a view of 20 rows or more, a validate that asks `CurrPage.Update` (one pass, the host's refresh).
use super::parts::LINK_GROUP;
use super::*;
use crate::state::{TxWrite, TxWriteKind};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::key_cmp;
use al_builtins::value::WriteLogMark;

const ENTRY: Assumption = Assumption::HostValidateWritesPartRows;

/// The rows a part reads in one load (S1Counts N60: `rB01..rB40` then `rB01;rB01;cB01`).
const PART_LOAD: usize = 40;

/// Which pinned read-again `reread_part_in_place` is: after a host `CurrPage.SaveRecord` (views of 2 to 4 rows, QiHostSaveParts)
/// or after a validate wrote the part's table (views of 2 to 40 rows).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Reread {
    AfterSaveRecord,
    AfterValidateWrite,
}

impl Reread {
    fn rows(self) -> std::ops::RangeInclusive<usize> {
        match self {
            Reread::AfterSaveRecord => 2..=4,
            Reread::AfterValidateWrite => 2..=PART_LOAD,
        }
    }
    fn walk_cap(self) -> usize {
        *self.rows().end()
    }
}

/// One statement that changed rows of a table in a SetValue (the rows a ModifyAll or DeleteAll wrote are not listed).
pub(super) struct PartStmt {
    pub(super) table: u32,
    pub(super) company: Option<String>,
    pub(super) kind: TxWriteKind,
    pub(super) pk: Vec<Value>,
}

/// What the SetValue asked besides its writes.
#[derive(Clone, Copy)]
pub(super) struct SetValueAsks {
    /// The validate asked for a `CurrPage.Update`.
    pub(super) update: bool,
    /// A typed row of a part was saved before the validate ran.
    pub(super) saved_first: bool,
}

/// What a part reads for the statements on its table.
pub(super) enum PartRead {
    /// ModifyAll or a filtered DeleteAll: the loaded rows, then the standing row (`stand`) twice. From the first row this is
    /// the part's own load (`sync_part`).
    Pass { stand: Vec<Value> },
    /// A row read `r c` (the standing row, `stands`) or `r r c` (another row; the standing row is as it was).
    Row { row: Vec<Value>, stands: bool },
    /// The standing row went: the row that now stands is read `r r c`.
    Replaced { row: Vec<Value> },
    /// A row other than the standing one went: nothing is read.
    Gone,
}

impl Session {
    /// The statements since `mark` that change rows of a table, in order: every Record write, with the writes a ModifyAll or a
    /// DeleteAll made to its rows (and the triggers they ran) left out. `None` when a Commit ended the transaction since
    /// `mark` (the log is incomplete: main's path stays).
    pub(super) fn part_statements(&self, mark: WriteLogMark) -> Option<Vec<PartStmt>> {
        let writes: &[TxWrite] = self.tx.writes_since(mark)?;
        let mut out = Vec::new();
        let mut i = 0;
        while i < writes.len() {
            let w = &writes[i];
            i += 1 + w.bulk.map_or(0, |b| b.entries);
            if !w.through_recordref {
                out.push(PartStmt {
                    table: w.table,
                    company: w.company.clone(),
                    kind: w.kind,
                    pk: w.pk.clone(),
                });
            }
        }
        Some(out)
    }

    /// The read part `child` gives the statements on its table (`stmts`), `None` when they are not a measured shape (main's
    /// path stays). `asks`: what the SetValue asked besides its writes.
    pub(super) fn plan_part_read(
        &mut self,
        child: &St,
        stmts: &[&PartStmt],
        asks: SetValueAsks,
    ) -> Result<Option<PartRead>, Signal> {
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let company = rec.borrow().company.clone();
        let (own, other): (Vec<&&PartStmt>, Vec<&&PartStmt>) = stmts.iter().partition(|s| s.company == company);
        let stand_pk = table.primary_key(&rec.borrow().fields);
        let standing = self.stored_row(&rec)?;
        // The primary key's order, and no view other than the link (a SourceTableView or a descending sort is not served).
        let plain_view = {
            let r = rec.borrow();
            r.ascending && r.key == 0 && r.filters.iter().all(|f| f.group == LINK_GROUP)
        };
        let rows = self.view_rows(&rec, PART_LOAD + 1)?;
        if rows.is_empty() || !plain_view {
            return Ok(None);
        }
        let key = |r: &[Value]| table.primary_key(r);
        let first_is_standing = Self::same_key(&key(&rows[0]), &stand_pk);
        // The part stands on its first row, or on another of a view the load holds whole.
        let placed = standing.is_some() && (first_is_standing || rows.len() <= PART_LOAD);
        let by_key = |pk: &[Value]| rows.iter().find(|r| Self::same_key(&key(r), pk)).cloned();
        // The pass over the part's rows is the part's own load or a walk of its view: BC loads 40 rows and the runner's window is
        // 20, so views of the window's size or more keep main's answer (S1Counts N20 and N60 ModAll differ in the set log; issue 11066).
        let pass_ok = placed && rows.len() < Self::WINDOW;
        let read = match (own.as_slice(), other.as_slice()) {
            // A validate that asks `CurrPage.Update` gives one pass over the part's rows whatever it wrote (S5 `PgUpdBefore` and
            // `PgUpdAfter`: ModAll, Insert, Delete, NoWrite): the host's refresh reads it, the statements add no read.
            _ if asks.update => None,
            ([], [o]) if o.kind == TxWriteKind::ModifyAll => {
                standing.filter(|_| pass_ok).map(|stand| PartRead::Pass { stand })
            }
            ([], [o]) if o.kind == TxWriteKind::Insert => standing.map(|row| PartRead::Row { row, stands: true }),
            ([s], []) if s.kind == TxWriteKind::ModifyAll => {
                standing.filter(|_| pass_ok).map(|stand| PartRead::Pass { stand })
            }
            ([s], []) if s.kind == TxWriteKind::Modify && placed => by_key(&s.pk).map(|row| PartRead::Row {
                stands: Self::same_key(&s.pk, &stand_pk),
                row,
            }),
            // A view of one row before the insert walks onto the new row with one read (`rB99;cB99`), a longer one with two
            // (`rB02;rB02;cB02`, S1 N1 against N2 and N5 `Ins`): only the longer views are served. The client holds an inserted
            // row after the rows it had, whatever its key (corpus PR 2420 `PartRows_InsertRow`: B, D, then C), so only a new row
            // that sorts last is served: the part's rows stay in key order.
            ([s], [])
                if s.kind == TxWriteKind::Insert
                    && placed
                    && rows.len() > 2
                    && rows.last().is_some_and(|r| Self::same_key(&key(r), &s.pk)) =>
            {
                by_key(&s.pk).map(|row| PartRead::Row { row, stands: false })
            }
            ([s], []) if s.kind == TxWriteKind::Delete && standing.is_some() => {
                (!Self::same_key(&s.pk, &stand_pk)).then_some(PartRead::Gone)
            }
            ([s], []) if s.kind == TxWriteKind::Delete => {
                // The row before the one that went, else the first.
                let before = rows
                    .iter()
                    .rev()
                    .find(|r| key_cmp(&key(r), &s.pk).is_lt())
                    .or(rows.first());
                before.map(|row| PartRead::Replaced { row: row.clone() })
            }
            ([s], []) if s.kind == TxWriteKind::DeleteAll && pass_ok => standing.map(|stand| PartRead::Pass { stand }),
            ([s], []) if s.kind == TxWriteKind::DeleteAll && rows.len() < Self::WINDOW => rows
                .iter()
                .find(|r| key_cmp(&key(r), &stand_pk).is_gt())
                .map(|row| PartRead::Pass { stand: row.clone() }),
            _ => None,
        };
        // A row saved before the validate changes the reads that follow a single row's write (S2 `Row_ModOther`: the walk reads
        // `rB02;cB02` where an untyped part reads `rB02;rB02;cB02`): only the pass of a ModifyAll is measured with it.
        Ok(read.filter(|r| !asks.saved_first || matches!(r, PartRead::Pass { .. })))
    }

    /// Part `child` (control `control` of `host`) reads what `plan_part_read` planned (assumption `ENTRY`).
    pub(super) fn run_part_read(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        read: PartRead,
    ) -> Result<(), Signal> {
        assume(ENTRY);
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        match read {
            PartRead::Gone => {
                // The rows the client holds stay (S7 `Cmd_DEL_*`: the walk reads each row `r r c`, the standing row not at all).
                let shown = rec.borrow().fields.to_vec();
                self.part_window_rebuild(child, vec![(table.primary_key(&shown), shown)])?;
            }
            PartRead::Pass { stand } => {
                let first_stands = self
                    .view_rows(&rec, 1)?
                    .first()
                    .is_some_and(|f| Self::same_key(&table.primary_key(f), &table.primary_key(&stand)));
                rec.borrow_mut().fields = stand.into();
                if first_stands {
                    self.sync_part(host, control, child)?;
                } else {
                    self.reread_part_in_place(child, Reread::AfterValidateWrite)?;
                }
            }
            PartRead::Row { row, stands } => {
                let (shown, xrec) = (rec.borrow().fields.to_vec(), self.page_xrec_fields(child));
                // Each read starts from the stored row: a trigger that changes Rec shows its change once (S4 `*` after one read).
                rec.borrow_mut().fields = row.clone().into();
                self.populate_current(child)?;
                if !stands {
                    rec.borrow_mut().fields = row.into();
                    self.populate_current(child)?;
                }
                self.part_current_record_triggers(child)?;
                let read_shown = rec.borrow().fields.to_vec();
                if !stands {
                    rec.borrow_mut().fields = shown.into();
                    self.set_xrec_fields(child, xrec);
                }
                self.part_window_rebuild(child, vec![(table.primary_key(&read_shown), read_shown)])?;
            }
            PartRead::Replaced { row } => {
                rec.borrow_mut().fields = row.clone().into();
                self.populate_current(child)?;
                rec.borrow_mut().fields = row.into();
                self.populate_current(child)?;
                self.part_current_record_triggers(child)?;
                let shown = rec.borrow().fields.to_vec();
                self.part_window_rebuild(child, vec![(table.primary_key(&shown), shown)])?;
            }
        }
        child.borrow_mut().host_write_served = true;
        Ok(())
    }

    /// OnAfterGetCurrRecord of the part and its event.
    fn part_current_record_triggers(&mut self, child: &St) -> Result<(), Signal> {
        self.page_trigger(child, "onaftergetcurrrecord", vec![])?;
        self.page_event(child, "onaftergetcurrrecordevent", None, None)?;
        Ok(())
    }

    /// The part's window after a read of single rows: the rows of its view as stored now, the rows in `shown` (key, row after
    /// OnAfterGetRecord) as the read left them. A view longer than the load keeps no window.
    fn part_window_rebuild(&mut self, child: &St, shown: Vec<(Vec<Value>, Vec<Value>)>) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        let table = self.table(&rec)?;
        let rows = self.view_rows(&rec, PART_LOAD + 1)?;
        if rows.len() > PART_LOAD {
            self.part_window_forget_all(child);
            return Ok(());
        }
        let window: Vec<WindowRow> = rows
            .into_iter()
            .map(|stored| {
                let key = table.primary_key(&stored);
                let shown = shown
                    .iter()
                    .find(|(k, _)| Self::same_key(k, &key))
                    .map_or_else(|| stored.clone(), |(_, s)| s.clone());
                WindowRow { key, stored, shown }
            })
            .collect();
        let mut c = child.borrow_mut();
        c.window = window.into();
        c.window_from_start = true;
        c.window_eof = true;
        Ok(())
    }

    /// The part's rows read so far are stale: the next move reads them again from the store.
    fn part_window_forget_all(&mut self, child: &St) {
        let mut c = child.borrow_mut();
        c.window = Default::default();
        c.window_from_start = false;
        c.window_eof = false;
    }

    /// A part reads its rows again where it stands: the current row, the rows after it to the end of the view, the rows before
    /// it back to the start, the current row twice more, then OnAfterGetCurrRecord (testpage/parts/QiHostSaveParts.al:362 on row
    /// 10000 of 2 `L.AGR(10000);L.AGR(20000);L.AGR(10000);L.AGR(10000);L.AGCR(10000)`, :412 on row 20000 of 2 `20000;10000;
    /// 20000;20000`, :580 on row 30000 of 3 `30000;20000;10000;30000;30000`; the unlinked part of 3 and 4 rows on its first).
    /// A part that shows a row a sibling saved first reads the row it stands on (:580 `U.AGR(D1/10000 x=D1/30000)` before the
    /// read from there). Views of 2 to 4 rows are pinned; others are refused.
    pub(super) fn reread_part_in_place(&mut self, child: &St, how: Reread) -> Result<(), Signal> {
        let rec = self.page_rec(child);
        let stale = child.borrow_mut().shows_sibling_save.take();
        if let Some(at) = &stale {
            rec.borrow_mut().fields = at.clone().into();
            child.borrow_mut().unpinned_state = None;
        }
        let table = self.table(&rec)?;
        let key = table.primary_key(&rec.borrow().fields);
        let Some(current) = self.stored_row(&rec)? else {
            return unsupported("a part re-read after a host SaveRecord whose current row is gone (not pinned)");
        };
        rec.borrow_mut().fields = current.clone().into();
        let mut after = Vec::new();
        while self.nav_next(child, 1)? {
            after.push(rec.borrow().fields.to_vec());
            if after.len() > how.walk_cap() {
                break;
            }
        }
        rec.borrow_mut().fields = current.clone().into();
        let mut before = Vec::new();
        while self.nav_next(child, -1)? {
            before.push(rec.borrow().fields.to_vec());
            if before.len() > how.walk_cap() {
                break;
            }
        }
        let rows = 1 + after.len() + before.len();
        if !how.rows().contains(&rows) {
            return unsupported(format!(
                "a part re-read after a host SaveRecord with {rows} rows in its view (only 2 to 4 are pinned)"
            ));
        }
        if stale.is_some() {
            rec.borrow_mut().fields = current.clone().into();
            self.populate_current(child)?;
            child.borrow_mut().agcr_xrec = Some(current.clone());
        }
        let mut order = vec![current.clone()];
        order.extend(after.iter().cloned());
        // The walk back starts with a read of the row the walk forward left (probe-part-reload-r1 S7: row 2 of 4).
        if how == Reread::AfterValidateWrite && !after.is_empty() && !before.is_empty() {
            order.push(current.clone());
        }
        order.extend(before.iter().cloned());
        order.push(current.clone());
        order.push(current.clone());
        let mut shown_current = current.clone();
        for (i, row) in order.iter().enumerate() {
            rec.borrow_mut().fields = row.clone().into();
            self.populate_current(child)?;
            if i + 1 == order.len() {
                shown_current = rec.borrow().fields.to_vec();
            }
        }
        let mut view: Vec<Vec<Value>> = before.into_iter().rev().collect();
        view.push(current.clone());
        view.extend(after);
        let window = view
            .into_iter()
            .map(|stored| crate::pages::WindowRow {
                key: table.primary_key(&stored),
                shown: if Self::same_key(&table.primary_key(&stored), &key) {
                    shown_current.clone()
                } else {
                    stored.clone()
                },
                stored,
            })
            .collect::<Vec<_>>();
        rec.borrow_mut().fields = shown_current.into();
        self.set_xrec_fields(child, current);
        {
            let mut c = child.borrow_mut();
            c.window = window.into();
            c.window_from_start = true;
            c.window_eof = true;
            c.dirty = false;
        }
        self.part_current_record_triggers(child)?;
        Ok(())
    }
}

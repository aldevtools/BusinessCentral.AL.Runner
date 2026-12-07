//! Code that is not a pinned page's around `CurrPage.SaveRecord()` and `CurrPage.Update` on the new line its table field
//! inserted, on a List page without page triggers and parts (al-runner issues 8712 and 8713). The cells of
//! `code_inserted_new_line.rs` run only the measured code, line for line (`code_inserted_pinned.rs`); on this page the gate is
//! what the code did to the store, the row and Rec instead, as ListNewLineExtraCode.al (corpus pull request 1521, open, 14 of 14
//! green on BC 29.1 in 3 runs) measures it, under the assumption `list-new-line-extra-code`:
//! - the page's table declares no OnInsert, OnModify, OnDelete or OnRename trigger (:19-43, :102-126, :171-199), so a save runs
//!   no table code;
//! - before the save nothing but the table field's insert wrote the store; the save then writes Rec with every field it holds,
//!   set by the control (:401, :414) or by the table field (:454, :512), also through `CurrPage.Update(true)` (:465);
//! - between the save and `CurrPage.Update(false)` the code modified the row through another record (:342, :355; :372 under
//!   TestPage.OpenEdit with a filter on the group, `Opened::OpenEditOneGroup`), or set a
//!   field of Rec (:487, :524), or wrote another table (:498, :536), and `Update(false)` reads the row as stored: the page
//!   shows the other record's write and drops Rec's (`extra_code_kept`). Every other row of the page's table is as the save
//!   left it, and so is Rec's view (`view_kept`);
//! - the Update is the validation's last statement: Rec, the table's rows and the store's write mark stay as they were at the
//!   Update until the validation ends (`extra_code_unchanged`).
//!
//! - `CurrPage.Update(true)` after the save writes Rec again, over what another record wrote since (:476), then refreshes as
//!   `Update(false)` does (`extra_code_update_true`).
//!
//! - a modify of the row through another record before the save, its only write since the control's OnValidate began, when only
//!   the table field's insert wrote the store before, is written over by the save (:443 `A//`, `Inserted::Rewritten`, measured
//!   under Page.RunModal on an empty group).
//!
//! - writes of other tables before the save, after the table field's insert, by the table field or the control (inserts and
//!   modifies, no delete), leave the save and the Update as they are, also before the rewritten row (ListNewLineWritesOtherTable.al,
//!   corpus pull requests 1527, merged, and 1536, open, 19 of 19 green on BC 29.1 in 3 runs, under the assumption
//!   `list-new-line-writes-other-table`, `only_other_tables_written`).
//!
//! - on a List page with OnAfterGetRecord, OnAfterGetCurrRecord and one CardPart FactBox (`Triggers::FactboxExtra`), the same
//!   gate for SaveRecord under Page.RunModal on one group, with nothing but the insert written before the save, and the save
//!   alone as the validation's last statement (ListNewLineExtraCodeFactbox.al, corpus pull request 1532, open, 18 of 18 green
//!   on BC 29.1 in 3 runs, under the assumption `list-new-line-extra-code-factbox`); the refresh of the Update and its triggers
//!   are `code_inserted_refresh`'s.
//!
//! Every other open, view and page keeps main's refusal (`UNMEASURED_CODE`).
//!
//! Code that is not a pinned page's around `CurrPage.SaveRecord()` and `CurrPage.Update` on the page
//! without triggers of `code_inserted_new_line.rs` (al-runner issues 8712 and 8713; assumption `list-
//! new-line-extra-code`, corpus pull request 1521): the gate is what the code did, not its lines.
//! Before the save only the table field's insert wrote the store (`extra_code_cell`, by
//! `code_inserted_cell` when `code_inserted_code` finds no pin); the save writes Rec as it is;
//! between the save and `Update(false)` the row may change through another record or Rec may change,
//! not both (`extra_code_kept`, read by `view_kept` through `SavedView::extra`), and every other row
//! of the page's table stays as the save left it (`extra_code_rows`); nothing changes after the
//! Update (`extra_code_unchanged`). `Update(true)` after the save writes Rec over the row again
//! (`extra_code_update_true`); TestPage.OpenEdit with a filter of the test is the open
//! `Opened::OpenEditOneGroup`; a row the control's OnValidate wrote exactly once before the save is
//! `Inserted::Rewritten`, which a control's OnValidate tells by the row version it began with
//! (`ControlOnValidate::row_version`, `new_line_row_version`). Writes of other tables before the save
//! (al-runner issue 8735; assumption `list-new-line-writes-other-table`, corpus pull request 1527)
//! pass when the line's insert was the store's first write and the page's table's only one, with no
//! delete (`only_other_tables_written`). Next to one rewrite, the cells measure exactly one Insert of
//! another table and one Modify of the page's table (:630, :654); more writes of the page's table or a
//! Modify of another table refuse.

use super::code_inserted_new_line::{Leave, Opened, UNMEASURED_CODE, View};
use super::state::{CodeInsertedSave, SavedView};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// A step of the effect gate runs under its assumption.
pub(super) fn extra_code_assume() {
    assume(Assumption::ListNewLineExtraCode);
}

/// A row of a table: the table's index and the row's primary key.
type RowOf = (u32, Vec<Value>);

impl Session {
    /// The SaveRecord or Update(true) cell `leave` on page `st` without triggers, opened as `opened` with the line in `view`, runs
    /// code that is not a pinned page's. It runs under the effect gate when the open and the view are measured (Page.RunModal on
    /// one group, empty or with one row before the line, each effect measured both ways, :342, :355, :401, :414, :454, :512,
    /// :487, :524, :498, :536; Update(true) on an empty group, :465), its table declares no
    /// record trigger (`no_record_trigger`), and nothing but the table field's insert wrote the store since the line began (or,
    /// `rewritten`, that row once more inside the control's OnValidate, :443), or only other tables besides
    /// (`only_other_tables_written`); otherwise refused. On the page with triggers and a FactBox (`factbox`) only SaveRecord under
    /// Page.RunModal on one group, empty or with one row before, with nothing but the insert written before, is measured
    /// (ListNewLineExtraCodeFactbox.al, `list-new-line-extra-code-factbox`).
    pub(super) fn extra_code_cell(
        &mut self,
        st: &St,
        opened: Opened,
        view: Option<View>,
        leave: Leave,
        rewritten: bool,
        factbox: bool,
    ) -> Result<(), Signal> {
        let line = st.borrow().new_line_writes;
        let only_the_insert = line.is_some_and(|(mark, deletes)| self.write_mark() == (mark + 1, deletes));
        if factbox {
            let measured = matches!(
                (leave, opened, view),
                (
                    Leave::SaveRecord,
                    Opened::RunModalOneGroup,
                    Some(View::Alone | View::AfterRow)
                )
            );
            if !(measured && only_the_insert && !rewritten && self.no_record_trigger(st)) {
                return Err(Signal::unsupported(UNMEASURED_CODE));
            }
            assume(Assumption::ListNewLineExtraCodeFactbox);
            extra_code_assume();
            st.borrow_mut().code_inserted_extra = true;
            return Ok(());
        }
        let measured = matches!(
            (leave, opened, view),
            (
                Leave::SaveRecord,
                Opened::RunModalOneGroup,
                Some(View::Alone | View::AfterRow)
            ) | (Leave::SaveRecord, Opened::OpenEditOneGroup, Some(View::Alone))
                | (Leave::UpdateTrue, Opened::RunModalOneGroup, Some(View::Alone))
        );
        // The row the control's OnValidate wrote exactly once through another record before the save (`Inserted::Rewritten`):
        // measured under Page.RunModal on an empty group, where nothing but the table field's insert wrote the store before the
        // control's OnValidate began (:443).
        let insert_before_control = {
            let s = st.borrow();
            matches!((line, s.control_onvalidate.as_ref()), (Some((mark, deletes)), Some(c)) if c.writes == (mark + 1, deletes))
        };
        let rewritten_measured =
            rewritten && insert_before_control && opened == Opened::RunModalOneGroup && view == Some(View::Alone);
        // The control's OnValidate wrote the rewritten row and nothing else (:443, :463).
        let control_only_rewrote = st
            .borrow()
            .control_onvalidate
            .as_ref()
            .is_some_and(|c| self.write_mark() == (c.writes.0 + 1, c.writes.1));
        // Writes of other tables before the save, or before the control's OnValidate began for the rewritten row (on an empty
        // group only): measured under Page.RunModal (ListNewLineWritesOtherTable.al, `only_other_tables_written`). The rewritten
        // row is the control's only write of the page's table (`Inserted::Rewritten`), with no other-table write or one Insert
        // of another table, before or after it (:463, :630, :654, follow-up of the review of #8806); a Modify of another table
        // in that slice is not measured.
        let other_tables = !only_the_insert
            && !rewritten_measured
            && opened == Opened::RunModalOneGroup
            && (!rewritten || (view == Some(View::Alone) && control_only_rewrote))
            && self.only_other_tables_written(st, rewritten)?;
        if !(measured && (only_the_insert || rewritten_measured || other_tables) && self.no_record_trigger(st)) {
            return Err(Signal::unsupported(UNMEASURED_CODE));
        }
        if other_tables || (rewritten_measured && !control_only_rewrote) {
            assume(Assumption::ListNewLineWritesOtherTable);
        }
        if rewritten {
            // The save writes Rec over what the other record wrote (:443 `A//`); the table has no OnModify, so the write is the
            // page's whole save, and the save after it finds Rec as stored.
            let rec = self.page_rec(st)?;
            if self
                .stored_row(&rec)?
                .is_some_and(|stored| !Self::same_values(&rec.borrow().fields, &stored))
            {
                self.record_op(al_builtins::record_op::RecordOp::Modify, &rec, &mut [])?;
            }
        }
        extra_code_assume();
        st.borrow_mut().code_inserted_extra = true;
        Ok(())
    }

    /// The refresh of `CurrPage.Update(false)` on the page with triggers and a FactBox (`Triggers::FactboxExtra`): the Update
    /// reads the row as stored before the page's OnAfterGetRecord runs on it, so the first read shows a write made through
    /// another record after the save (ListNewLineExtraCodeFactbox.al:344 `AGR(A/Resolved/Stamped)`); then the view from the row,
    /// the row twice more, OnAfterGetCurrRecord and the part's OnAfterGetRecord (:344; :355 with a row before). The cells'
    /// triggers only read: one that wrote the store, or left the page's or the part's record other than stored, or Rec's view
    /// other than it was, is not measured, and refused. After it the cells only read controls, set one control without code and
    /// call OK (`FactboxStep::ExtraLanded`); the FactBox host's Previous, Next and Close are not measured here.
    pub(super) fn extra_code_factbox_refresh(
        &mut self,
        st: &St,
        without_curr: bool,
        without_parts: bool,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st)?;
        let view = rec.borrow().clone();
        let mut pk = self.table(&rec)?.primary_key(&rec.borrow().fields);
        self.ret_used = true;
        self.record_op(al_builtins::record_op::RecordOp::Get, &rec, &mut pk)?;
        let writes = self.write_mark();
        self.reread_view_from_row(st, without_curr, without_parts, true)?;
        let part = st.borrow().parts.first().map(|(_, p)| p.clone());
        let parts_kept = match part {
            Some(p) => self.holds_stored_row(&p)?,
            None => false,
        };
        let view_kept = Self::same_view(&self.page_rec(st)?.borrow(), &view);
        if self.write_mark() != writes || !self.holds_stored_row(st)? || !parts_kept || !view_kept {
            st.borrow_mut().forget_code_inserted_line();
            return unsupported(
                "a trigger of a List page with a FactBox, or of its part, wrote the store or changed its record or Rec's view in \
                 the refresh after CurrPage.Update moved the page from its new line onto the row the table field inserted (not \
                 measured)",
            );
        }
        // OK reads nothing more on this page, also with a row before (ListNewLineExtraCodeFactbox.al:355, :726): unlike the
        // FactBox host, it does not read the row again before it leaves it.
        if let Some(row) = st.borrow_mut().code_inserted_row.as_mut() {
            row.read_before_leave = false;
            row.factbox = super::state::FactboxStep::ExtraLanded;
        }
        Ok(())
    }

    /// Whether the record of page `st` holds its row as stored.
    fn holds_stored_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st)?;
        Ok(self
            .stored_row(&rec)?
            .is_some_and(|stored| Self::same_values(&rec.borrow().fields, &stored)))
    }

    /// The SaveRecord cell `leave` on a page of the shape of the page with code but not its code (`CodedObjects::Extra`, the
    /// steps of `code_inserted_coded.rs`), opened as `opened` with the line in `view`: measured under Page.RunModal on one
    /// empty group, when only the table field's insert wrote the store, or other tables besides
    /// (`only_other_tables_written`), before the save (ListNewLineExtraCodeCodedPage.al); otherwise refused.
    pub(super) fn extra_code_coded_cell(
        &mut self,
        st: &St,
        opened: Opened,
        view: Option<View>,
        leave: Leave,
    ) -> Result<(), Signal> {
        let measured = (leave, opened, view) == (Leave::SaveRecord, Opened::RunModalOneGroup, Some(View::Alone));
        let line = st.borrow().new_line_writes;
        let only_the_insert = line.is_some_and(|(mark, deletes)| self.write_mark() == (mark + 1, deletes));
        // The cells' control writes nothing before the save (ListNewLineExtraCodeCodedPage.al:762-809); only the table field
        // wrote other tables.
        let control_wrote = st
            .borrow()
            .control_onvalidate
            .as_ref()
            .is_none_or(|c| c.writes != self.write_mark());
        let written = only_the_insert || self.only_other_tables_written(st, false)?;
        if !(measured && written && !control_wrote && self.no_save_trigger(st)) {
            st.borrow_mut().forget_code_inserted_line();
            return Err(Signal::unsupported(UNMEASURED_CODE));
        }
        if !only_the_insert {
            assume(Assumption::ListNewLineWritesOtherTable);
        }
        extra_code_assume();
        st.borrow_mut().code_inserted_extra = true;
        Ok(())
    }

    /// Whether the table of page `st` declares none of OnInsert, OnModify, OnDelete and OnRename: no table code runs at the save
    /// or the saves after it (the cells' tables, :19-43, :102-126, :171-199).
    pub(super) fn no_record_trigger(&self, st: &St) -> bool {
        !self.declares_record_trigger(st, &["oninsert", "onmodify", "ondelete", "onrename"])
    }

    /// Whether the table of page `st` declares neither OnModify nor OnRename: the page's saves of the row the table field
    /// inserted run no table code. On the page of the page-with-code shape OnInsert has run with the table field's insert, before
    /// the gate looks at the store, and OnDelete runs at no step (ListNewLineExtraCodeCodedTableTriggers.al, `CodedObjects::Extra`).
    pub(super) fn no_save_trigger(&self, st: &St) -> bool {
        !self.declares_record_trigger(st, &["onmodify", "onrename"])
    }

    /// Whether the table of page `st` declares one of the record triggers `names` (lower case).
    fn declares_record_trigger(&self, st: &St, names: &[&str]) -> bool {
        let Some(table) = self.source_table(st) else {
            return false;
        };
        let engine = self.engine();
        engine.program.objects[table]
            .routines
            .iter()
            .any(|r| r.is_trigger && r.field.is_none() && names.iter().any(|n| r.name.eq_ignore_ascii_case(n)))
    }

    /// Whether, since the line began, the table field's insert was the store's first write and the page's table's only one, and
    /// every other write went to other tables, as inserts or modifies (no delete anywhere): the line's write mark is the
    /// first one the write clock gave after the line's mark (`new_line_writes`), every other row of the page's table is
    /// older than the mark, and the delete count is the mark's. For the `rewritten` row (`Inserted::Rewritten`) the line's version is the one
    /// the control's OnValidate began with (`ControlOnValidate::row_version`). ListNewLineWritesOtherTable.al (corpus pull
    /// request 1527, merged, and 1536, open) measures it under Page.RunModal: the table field inserts rows of another table (:328,
    /// :342), the control does (:361, :373), both do (:642), the table field does before Update(true) (:386), and so does the
    /// control (:605), the table field or the control modifies them (:398, :411, :425), the table field before Update(true)
    /// (:617), the table field does before the rewritten row (:463), and a FlowField of the page's table counts them (:666). A
    /// write before the insert (:438) and a delete (:450) are measured too, and refused: the store does not tell which table a
    /// delete or an earlier write went to.
    fn only_other_tables_written(&mut self, st: &St, rewritten: bool) -> Result<bool, Signal> {
        let (Some((mark, deletes)), began) = ({
            let s = st.borrow();
            (
                s.new_line_writes,
                s.control_onvalidate.as_ref().and_then(|c| c.row_version),
            )
        }) else {
            return Ok(false);
        };
        if self.write_mark().1 != deletes {
            return Ok(false);
        }
        let Some(rows) = self.coded_rows(st)? else {
            return Ok(false);
        };
        let rec = self.page_rec(st)?;
        let table = self.table(&rec)?;
        let line = table.primary_key(&rec.borrow().fields);
        for row in &rows {
            let written = self.row_written_at(&rec, &table, row)?;
            let kept = match Self::same_key(&table.primary_key(row), &line) {
                true if rewritten => began == Some(mark + 1),
                true => written == Some(mark + 1),
                false => written.is_some_and(|v| v <= mark),
            };
            if !kept {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// `CurrPage.SaveRecord()` in the OnValidate of the later SetValue on a page of the page-with-code shape with other code
    /// (`FactboxStep::CodedTyped`, `CodedObjects::Extra`), on the row its new line became: measured when Rec is that row, its
    /// view as the SetValue found it (`coded_typed_begins`; a filter set before the save, review of al-runner PR 8847, 01:00Z),
    /// and nothing wrote a row of the page's table since the SetValue began, the table field's OnValidate and the control's,
    /// and every row of another table written since it began was inserted after the later-step stamp
    /// (ListNewLineExtraCodeCodedSecondSetValue.al:771; ListNewLineExtraCodeCodedFieldOnValidate.al:799 the field's log; a row
    /// of the page's table inserted :823 or the row written through another record :834 by the field, refused); the Update after
    /// it and the step end then run under the effect gate
    /// (`SavedView::extra`: :746, :760, :782 run; a filter set, :793, and a write after the Update, :837, are refused).
    pub(super) fn extra_code_typed_save(&mut self, st: &St) -> Result<(), Signal> {
        let later_at = st.borrow_mut().coded_typed_begin_at.take();
        let rec = self.page_rec(st)?;
        let key = self.row_key(&rec)?;
        let landed = st
            .borrow()
            .code_inserted_row
            .as_ref()
            .is_some_and(|row| Self::same_key(&row.key, &key));
        let found = st.borrow_mut().coded_typed_view.take();
        let view_found = found.is_some_and(|v| Self::same_view(&rec.borrow(), &v));
        let kept = match later_at {
            Some((counter, writes, stamp)) if landed && view_found => {
                self.page_table_kept_since(st, writes)?
                    && self.typed_other_writes_inserted_since(st, counter, writes, stamp, &[])?
            }
            _ => false,
        };
        if !kept {
            st.borrow_mut().forget_code_inserted_line();
            return Err(Signal::unsupported(UNMEASURED_CODE));
        }
        st.borrow_mut().coded_typed_save_at = Some((self.store.change_counter(), self.last_stamp));
        extra_code_assume();
        st.borrow_mut().code_inserted_extra = true;
        Ok(())
    }

    /// Whether every row of a table other than the page's that the later SetValue's code wrote after its save is a row it
    /// inserted there, or a row stored before the open that a Modify `extra_coded_other_row_modified` takes wrote
    /// (`typed_other_rows_modified`): the cells insert there (ListNewLineExtraCodeCodedSecondSetValue.al:746); other modifies or
    /// deletes of another table's row between the save and the Update are not measured (review of al-runner PR 8847, 02:55Z).
    pub(super) fn extra_typed_other_writes_inserted(&mut self, st: &St, view: &SavedView) -> Result<bool, Signal> {
        let Some((counter, stamp)) = st.borrow().coded_typed_save_at else {
            return Ok(false);
        };
        // A sequence no cell measures, and a log that ended since the save (a Commit or a rollback), fall back to main's
        // check, with no modified row (review of al-runner PR 9724, 2026-12-01 04:45Z): a Modify in another company runs as
        // before (the neighbor NewLine_LaterSetValueModifiesATallyRowOfAnotherCompanyBetweenSaveAndUpdate).
        let modified = self.typed_other_rows_modified(st, view)?.unwrap_or_default();
        if !self.typed_other_writes_inserted_since(st, counter, view.writes, stamp, &modified)? {
            return Ok(false);
        }
        if !modified.is_empty() {
            assume(Assumption::ListNewLineExtraCodeCodedLaterOtherWrites);
        }
        Ok(true)
    }

    /// The rows of tables other than the page's that the writes in the write log since the later SetValue's save at `view`
    /// modified, when those writes, all but inserts, are one of the sequences ListNewLineExtraCodeCodedLaterOtherWrites.al
    /// (corpus pull request 1714, merged at 21f6bd6f, not pinned yet) makes, by equality (`later_writes_measured`), each a
    /// Modify `other_row_modify_measured` takes. `None` when the log ended since the save (a Commit or a rollback), or the writes
    /// are any other sequence (three tables, one record that modifies twice, two rows of one table, another order, a
    /// ModifyAll after a Modify of that row: SequenceNeighbors.al) or another Modify (with RunTrigger true, Neighbors.al).
    fn typed_other_rows_modified(&mut self, st: &St, view: &SavedView) -> Result<Option<Vec<RowOf>>, Signal> {
        let page_table = self.page_rec(st)?.borrow().table;
        let Some(writes) = self.tx.writes_since(view.noted_log).map(<[_]>::to_vec) else {
            return Ok(None);
        };
        let Value::DateTime(opened) = crate::hostvalues::datetime_of_unix_millis(st.borrow().open_stamp) else {
            return Ok(None);
        };
        let others: Vec<_> = writes
            .into_iter()
            .filter(|w| w.kind != crate::state::TxWriteKind::Insert && w.table != page_table)
            .collect();
        if !others.is_empty() && !Self::later_writes_measured(&others) {
            return Ok(None);
        }
        let mut modified = Vec::new();
        for write in &others {
            if !self.other_row_modify_measured(write, page_table, opened)? {
                return Ok(None);
            }
            modified.push((write.table, write.pk.clone()));
        }
        Ok(Some(modified))
    }

    /// Whether every row of a table other than the page's that the later SetValue wrote since `counter`, at write mark
    /// `writes` and last stamp `stamp`, is a row it inserted there: its SystemCreatedAt is later than that stamp and equal to
    /// its SystemModifiedAt (stamps only grow, `stamp_millis`), or a row of `modified_rows` (table, primary key), and no row was
    /// deleted. The insert before the save is ListNewLineExtraCodeCodedSecondSetValue.al:771; the insert after it is :746. A
    /// modify or delete before the save is refused by this check at `extra_code_typed_save` (review of al-runner PR 8847,
    /// 18:55Z); after the save only the modifies of `typed_other_rows_modified` are taken, at `extra_typed_other_writes_inserted`.
    fn typed_other_writes_inserted_since(
        &mut self,
        st: &St,
        counter: u64,
        writes: (i64, u64),
        stamp: i64,
        modified_rows: &[RowOf],
    ) -> Result<bool, Signal> {
        if self.write_mark().1 != writes.1 {
            return Ok(false);
        }
        let page_table = self.page_rec(st)?.borrow().table;
        let Value::DateTime(after) = crate::hostvalues::datetime_of_unix_millis(stamp) else {
            return Ok(false);
        };
        let cx = self.cx.clone();
        for table in self.store.tables_changed_since(counter) {
            if table == page_table {
                continue;
            }
            let Some(def) = self.engine().tables.get(table as usize).cloned().flatten() else {
                return Ok(false);
            };
            let (Some(created), Some(modified)) = (
                crate::hostvalues::position_of(&def, crate::hostvalues::SYSTEM_CREATED_AT),
                crate::hostvalues::position_of(&def, crate::hostvalues::SYSTEM_MODIFIED_AT),
            ) else {
                return Ok(false);
            };
            for row in self.all_rows(&cx, &def)? {
                let written = self.db_row_written_at(&cx, &def, &row).is_some_and(|v| v > writes.0);
                let inserted = matches!(
                    (&row[created], &row[modified]),
                    (Value::DateTime(c), Value::DateTime(m)) if c == m && *c > after
                );
                let measured_modify = || {
                    modified_rows
                        .iter()
                        .any(|(t, pk)| *t == table && Self::same_key(&def.primary_key(&row), pk))
                };
                if written && !inserted && !measured_modify() {
                    return Ok(false);
                }
            }
        }
        Ok(true)
    }

    /// Whether no row of the page's table was written or deleted since the store's write mark was `(mark, deletes)`: every
    /// stored row's write mark is at most the mark, and the delete count is the mark's (`only_other_tables_written`).
    fn page_table_kept_since(&mut self, st: &St, (mark, deletes): (i64, u64)) -> Result<bool, Signal> {
        if self.write_mark().1 != deletes {
            return Ok(false);
        }
        let Some(rows) = self.coded_rows(st)? else {
            return Ok(false);
        };
        let rec = self.page_rec(st)?;
        let table = self.table(&rec)?;
        for row in &rows {
            if !self.row_written_at(&rec, &table, row)?.is_some_and(|v| v <= mark) {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// `CurrPage.Update(true)` after the save, when the code since kept what `Update(false)` needs kept (`view_kept`): the page
    /// saves Rec again, over the row another record wrote (:476 `A//V`), and asks the refresh; the save after it notes a new
    /// view (`code_inserted_saved`). Otherwise not measured, and refused.
    pub(super) fn extra_code_update_true(&mut self, st: &St, view: &SavedView) -> Result<(), Signal> {
        if !self.view_kept(st, view)? {
            st.borrow_mut().forget_code_inserted_line();
            return unsupported(
                "the page's record, its view or the table changed between CurrPage.SaveRecord, which moved the page from its new \
                 line onto the row the table field inserted, and the CurrPage.Update(true) after it (not measured)",
            );
        }
        extra_code_assume();
        // The page writes Rec over the row as stored (:476); the table has no OnModify (`no_record_trigger`), so the write is
        // the page's whole save. Rec and xRec are then the same, and the save that follows writes nothing more.
        let rec = self.page_rec(st)?;
        if self
            .stored_row(&rec)?
            .is_some_and(|stored| !Self::same_values(&rec.borrow().fields, &stored))
        {
            self.record_op(al_builtins::record_op::RecordOp::Modify, &rec, &mut [])?;
        }
        {
            let mut s = st.borrow_mut();
            s.code_inserted_save = CodeInsertedSave::Pending { asked: true };
            s.code_inserted_extra = true;
        }
        self.ask_code_inserted_refresh(st)
    }

    /// On the page's new line, the write mark of the stored row Rec is, if any: what a control's OnValidate begins with
    /// (`ControlOnValidate::row_version`, read by `inserted_by_table_field`). `None` off the new line and where the row cannot
    /// be read.
    pub(super) fn new_line_row_version(&mut self, st: &St) -> Option<i64> {
        let on_line = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine && s.draft
        };
        if !on_line || !self.has_source(st) {
            return None;
        }
        let Some(rec) = self.rec_of(st) else { return None };
        let table = self.table(&rec).ok()?;
        let stored = self.stored_row(&rec).ok()??;
        self.row_written_at(&rec, &table, &stored).ok()?
    }

    /// Every stored row of the page's table after the save, which the code before `CurrPage.Update(false)` must leave as it is
    /// but the row itself (`view_kept`); past 1000 rows not measured, and refused.
    pub(super) fn extra_code_rows(&mut self, st: &St) -> Result<Vec<Vec<Value>>, Signal> {
        match self.coded_rows(st)? {
            Some(rows) => Ok(rows),
            None => unsupported(
                "a List page with extra code around CurrPage.SaveRecord over a table of more than 1000 rows (not measured)",
            ),
        }
    }

    /// What the page, the table and the store hold at `CurrPage.Update(false)` after the save: Rec, every stored row of the page's
    /// table and the write mark, which the validation must leave as they are (`extra_code_unchanged`). In every cell the Update
    /// is the last statement (review of #8720, point 1).
    pub(super) fn extra_code_at_update(&mut self, st: &St) -> Result<SavedView, Signal> {
        Ok(SavedView {
            rec: self.page_rec(st)?.borrow().clone(),
            writes: self.write_mark(),
            rows: Some(self.extra_code_rows(st)?),
            extra: true,
            rec_free: false,
            noted_log: self.tx.write_log_mark(),
        })
    }

    /// Whether the validation ended with Rec, every stored row of the page's table, the store's write mark and Rec's view as
    /// `at` noted them at the `CurrPage.Update` (`extra_code_at_update`, or the save of `Update(true)`, `code_inserted_saved`):
    /// code after the Update is not measured (a modify through another record, a field set; review of #8720, point 1).
    pub(super) fn extra_code_unchanged(&mut self, st: &St, at: &SavedView) -> Result<bool, Signal> {
        let rec = self.page_rec(st)?;
        let same_rows = self.rows_as_noted(st, at)?;
        let unchanged =
            self.write_mark() == at.writes && same_rows && Self::same_values(&rec.borrow().fields, &at.rec.fields);
        Ok(unchanged && self.view_kept(st, at)?)
    }

    /// Whether the validation that ended with `CurrPage.SaveRecord()` and no Update after it, on the page with triggers and a
    /// FactBox, did after the save no more than the cells measure: nothing (ListNewLineExtraCodeFactbox.al:701, :713), a field
    /// of Rec outside its primary key set (:766, :778: Rec keeps it, the part shows the row as saved, and OK writes it), or a
    /// row of another table inserted (:791, :803) or modified (:816, :826). Rec stands on the saved row (its primary key as
    /// saved), every row of the page's table and Rec's view stay as the save left them, nothing is deleted, and Rec and the
    /// store do not both change.
    pub(super) fn extra_code_save_kept(&mut self, st: &St, at: &SavedView) -> Result<bool, Signal> {
        let rec = self.page_rec(st)?;
        let same_key = self.on_saved_row(&rec, &at.rec)?;
        let same_rows = self.rows_as_noted(st, at)?;
        let (mark, rec_kept) = (
            self.write_mark(),
            Self::same_values(&rec.borrow().fields, &at.rec.fields),
        );
        let one_effect = mark == at.writes || (rec_kept && mark.1 == at.writes.1);
        Ok(same_key && same_rows && one_effect && Self::same_view(&rec.borrow(), &at.rec))
    }

    /// Whether, between the save and `CurrPage.Update(false)` on a page of the shape of the page with code
    /// (`CodedObjects::Extra`), the validation did only what the cells do there: nothing (ListNewLineExtraCodeCodedPage.al:785)
    /// or one modify of the row through another record (:773, :797), or the Modify calls of rows of other tables stored before
    /// the open and ModifyAll calls of the page's table that match no row of `extra_coded_other_row_modified`. Rec stays as the
    /// save left it, and the store took no write, or those writes, and no delete. A field of Rec set, or another table written
    /// otherwise, there is not measured (review of al-runner PR 8834, 21:06Z).
    pub(super) fn extra_coded_between_kept(&mut self, st: &St, at: &SavedView) -> Result<bool, Signal> {
        let rec = self.page_rec(st)?;
        if !Self::same_values(&rec.borrow().fields, &at.rec.fields) {
            return Ok(false);
        }
        let mark = self.write_mark();
        if mark == at.writes {
            return Ok(true);
        }
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let table = self.table(&rec)?;
        if mark.1 != at.writes.1 {
            return Ok(false);
        }
        if mark.0 == at.writes.0 + 1 && self.row_written_at(&rec, &table, &stored)? == Some(mark.0) {
            return Ok(true);
        }
        // The Modify of a row an uncommitted Insert left in the insert queue hands out a second row version (:630): the write
        // log, not the mark, tells that one write was made.
        self.extra_coded_other_row_modified(st, at)
    }

    /// Whether the writes since the save at `at` are the ones the cells make: in the transaction's write log after the save's
    /// position (`SavedView::noted_log`, no Commit or rollback since), one to five entries, each either a single-row `Modify` of a
    /// Record variable with RunTrigger false, not through a RecordRef, in the current company, of a table other than the page's
    /// that no automatic or bound subscriber listens to, and of a row stored before the page opened (its SystemCreatedAt is not
    /// later than the last stamp at the open, `PageState::open_stamp`), or a `ModifyAll` of the page's table, not through a
    /// RecordRef, in the current company, that matched no row (`landing_bulk_wrote_nothing`), in one of the measured sequences
    /// (`other_writes_measured`). ListNewLineExtraCodeCodedOtherRowModify.al
    /// (corpus pull request 1678, merged, not pinned yet) measures one Modify: of a row the test committed :602 (then Rec read
    /// again; the gate compares Rec's values only) and the page's own :617, a row the test inserted without a Commit :630, and a
    /// column of the page that reads the row after the update :652. ListNewLineExtraCodeCodedLandingOtherWrites.al (corpus pull
    /// request 1712, open) measures more: two Modify calls of one row through two records, two ModifyAll calls of the page's
    /// table matching no row, and a Modify of a row of a third table :1105; the two Modify calls alone :1120; one Modify of each
    /// of two tables :1150 (the ModifyAll calls alone write nothing, :1135 and :1165, and take the path of no write). A Rename, a
    /// ModifyAll of another table or one that matches a row, a RecordRef's Modify, a Modify and a Commit, a bound subscriber, an
    /// insert, a delete and a row stored after the open are the neighbors (review of al-runner PR 9608, 06:42Z). The path runs
    /// under `list-new-line-extra-code-coded-other-row`, and with more than one write also under
    /// `list-new-line-extra-code-coded-other-writes`.
    fn extra_coded_other_row_modified(&mut self, st: &St, at: &SavedView) -> Result<bool, Signal> {
        let page_table = self.page_rec(st)?.borrow().table;
        let writes = match self.tx.writes_since(at.noted_log) {
            Some(w) if (1..=5).contains(&w.len()) => w.to_vec(),
            _ => return Ok(false),
        };
        let Value::DateTime(opened) = crate::hostvalues::datetime_of_unix_millis(st.borrow().open_stamp) else {
            return Ok(false);
        };
        for write in &writes {
            let measured = if write.kind == crate::state::TxWriteKind::ModifyAll {
                Self::landing_bulk_wrote_nothing(write, page_table)
            } else {
                self.other_row_modify_measured(write, page_table, opened)?
            };
            if !measured {
                return Ok(false);
            }
        }
        if !Self::other_writes_measured(&writes) {
            return Ok(false);
        }
        assume(Assumption::ListNewLineExtraCodeCodedOtherRow);
        if writes.len() > 1 {
            assume(Assumption::ListNewLineExtraCodeCodedOtherWrites);
        }
        Ok(true)
    }

    /// Whether `writes`, each measured alone, are one of the sequences the cells make, by equality (review of al-runner PR 9721,
    /// 2026-11-30 09:31Z): one Modify (ListNewLineExtraCodeCodedOtherRowModify.al); two Modify calls of one row through two
    /// records (ListNewLineExtraCodeCodedLandingOtherWrites.al:1120); one Modify of each of two tables (:1150); those two Modify
    /// calls, two ModifyAll calls of the page's table that match no row, and a Modify of a third table (:1105). Three tables,
    /// a Modify next to a ModifyAll and one record that modifies twice are the neighbors (SequenceNeighbors.al).
    fn other_writes_measured(writes: &[crate::state::TxWrite]) -> bool {
        use crate::state::TxWriteKind::{Modify, ModifyAll};
        let kinds: Vec<_> = writes.iter().map(|w| w.kind).collect();
        let two_records = Self::two_records;
        match writes {
            [_] => kinds == [Modify],
            [a, b] if kinds == [Modify, Modify] => two_records(a, b) || a.table != b.table,
            [a, b, _, _, e] if kinds == [Modify, Modify, ModifyAll, ModifyAll, Modify] => {
                two_records(a, b) && e.table != a.table
            }
            _ => false,
        }
    }

    /// Whether `a` and `b` modify one row through two records: the two entries keep different record variables
    /// (`TxWrite::writer_ref`).
    fn two_records(a: &crate::state::TxWrite, b: &crate::state::TxWrite) -> bool {
        a.table == b.table
            && Self::same_key(&a.pk, &b.pk)
            && match (&a.writer_ref, &b.writer_ref) {
                (Some(x), Some(y)) => !std::rc::Weak::ptr_eq(x, y),
                _ => false,
            }
    }

    /// Whether `writes` of tables other than the page's after the later SetValue's save are one of the sequences
    /// ListNewLineExtraCodeCodedLaterOtherWrites.al makes, by equality (review of al-runner PR 9724, 2026-12-01
    /// 04:45Z), all Modify calls: the Tally row through two records and then a Ledger row :1267, the Tally pair alone
    /// :1282, one Tally and one Ledger row :1312, one Tally row :1342. The page table's writes take their own check
    /// (:1297, :1327).
    fn later_writes_measured(writes: &[crate::state::TxWrite]) -> bool {
        if writes.iter().any(|w| w.kind != crate::state::TxWriteKind::Modify) {
            return false;
        }
        match writes {
            [_] => true,
            [a, b] => Self::two_records(a, b) || a.table != b.table,
            [a, b, c] => Self::two_records(a, b) && c.table != a.table,
            _ => false,
        }
    }

    /// Whether `write` is a `ModifyAll` of the page's table `page_table` with RunTrigger false, in the current company and not
    /// through a RecordRef, that ended without writing a row (ListNewLineExtraCodeCodedLandingOtherWrites.al:1105; with true,
    /// :1165 ran it only alone, which writes nothing and takes the path of no write).
    fn landing_bulk_wrote_nothing(write: &crate::state::TxWrite, page_table: u32) -> bool {
        write.table == page_table
            && write.company.is_none()
            && !write.through_recordref
            && write.by.is_some_and(|by| !by.run_trigger)
            && write.bulk.is_some_and(|end| end.entries == 0)
    }

    /// Whether `write` is a single-row `Modify` of a Record variable with RunTrigger false of a row of a table other than
    /// `page_table` stored before the page opened at `opened`, as `extra_coded_other_row_modified` takes it.
    fn other_row_modify_measured(
        &mut self,
        write: &crate::state::TxWrite,
        page_table: u32,
        opened: i64,
    ) -> Result<bool, Signal> {
        let measured = write.kind == crate::state::TxWriteKind::Modify
            && write.bulk.is_none()
            && !write.through_recordref
            && write.by.is_some_and(|by| !by.run_trigger)
            && write.company.is_none()
            && write.table != page_table
            && self.no_active_subscriber(write.table as usize);
        if !measured {
            return Ok(false);
        }
        let Some(def) = self.engine().tables.get(write.table as usize).cloned().flatten() else {
            return Ok(false);
        };
        let Some(created) = crate::hostvalues::position_of(&def, crate::hostvalues::SYSTEM_CREATED_AT) else {
            return Ok(false);
        };
        let cx = self.cx.clone();
        Ok(self
            .all_rows(&cx, &def)?
            .iter()
            .find(|row| Self::same_key(&def.primary_key(row), &write.pk))
            .is_some_and(|row| matches!(&row[created], Value::DateTime(c) if *c <= opened)))
    }

    /// Whether the stored rows of the page's table are the rows `at` noted, row for row (`coded_rows`).
    fn rows_as_noted(&mut self, st: &St, at: &SavedView) -> Result<bool, Signal> {
        Ok(match (self.coded_rows(st)?, &at.rows) {
            (Some(now), Some(then)) => {
                now.len() == then.len() && now.iter().zip(then).all(|(a, b)| Self::same_values(a, b))
            }
            _ => false,
        })
    }

    /// Whether Rec's fields `rec` and the stored row `stored` changed since the save left both as `saved` as measured: the row
    /// through another record only (:342), or Rec only (:487); `CurrPage.Update(false)` then reads the stored row.
    pub(super) fn extra_code_kept(rec: &[Value], stored: &[Value], saved: &[Value]) -> bool {
        Self::same_values(rec, saved) || Self::same_values(stored, saved)
    }
}

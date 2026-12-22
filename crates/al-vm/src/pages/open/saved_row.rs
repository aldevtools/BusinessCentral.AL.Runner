//! The values a report request page with SaveValues keeps, and the Object Options row that stands for them (al-runner issues
//! 8250 and 8815): the one place that decides which save writes the row and which run reads it. Pinned by
//! corpus:"OBO Object Options Tests" (static `Report.RunModal`),
//! corpus:"OBV Var Run Tests" (report variables and the other forms) and
//! corpus-pr2464:"SRR Saved Row Tests" (which save writes the row).
//!
//! Write: every confirmed save of the request page of a run (`Run`, `RunModal`, `Report.Run*`): OK (`values.rs`
//! `store_page_values`) and the handler's `SaveAsXml`, `SaveAsPdf` and `SaveAsExcel` (`request.rs`, before the report runs).
//! `write_saved_row` upserts the row and commits, so it stands while the report runs and after it fails. A row under the key
//! keeps its other columns. The Option Data is marked `stream::SAVED_OPTION_DATA` (every look refuses) and the stamps are
//! unknown. Cancel, the Preview action, a handler that leaves the page open, `RunRequestPage` and a run without a request
//! page write nothing. A save in a write transaction, under `TransactionModel::AutoRollback` or of a report SubstituteReport
//! put in writes no row either, and keeps the values outside the rows (`SavedRow::outside_rows`).
//!
//! Read: the request page of a run (`saved_through_row`): no change by AL to the rows since keeps the stored values; the row
//! as written gives them too; no row gives blank; the rest refuses. The reads main did not do (a report variable's
//! `RunRequestPage` and `Execute('')`, and a run without a request page) take only values whose row stands as written
//! (`values_of_standing_row`, `apply_saved_without_page` in `values.rs`). The values themselves stay in
//! `PageClients::saved_values`; state: `PageClients::saved_rows`.

use super::values::Stored;
use super::*;
use crate::platform::{blank, pos};
use std::sync::Arc;

/// The platform table "Object Options".
const OBJECT_OPTIONS: u32 = 2_000_000_196;
/// The Parameter Name of the row an OK writes (corpus:"OBO Object Options Tests"/SavedRun_WritesOneRow#'Parameter Name' `Parameter Name`).
const LAST_USED: &str = "Last used options and filters";
const F_PARAMETER_NAME: u32 = 1;
const F_OBJECT_ID: u32 = 2;
const F_OBJECT_TYPE: u32 = 3;
const F_COMPANY_NAME: u32 = 4;
const F_USER_NAME: u32 = 5;
const F_OPTION_DATA: u32 = 6;
const F_CREATED_BY: u32 = 9;
/// The system fields of the written row the probe does not read: SystemCreatedAt, SystemCreatedBy, SystemModifiedAt and
/// SystemModifiedBy.
const UNREAD_STAMPS: [u32; 4] = [2_000_000_001, 2_000_000_002, 2_000_000_003, 2_000_000_004];
/// SystemModifiedAt and SystemModifiedBy, which a save over a standing row writes again.
const MODIFIED_STAMPS: [u32; 2] = [2_000_000_003, 2_000_000_004];

/// What stands for a report's saved values in Object Options.
#[derive(Clone, Debug)]
pub(crate) struct SavedRow {
    /// The mark its Option Data carries (`stream::SAVED_OPTION_DATA`, one allocation per write, so a copy of the row keeps it
    /// and no other row has it). `None`: no row was written and the values are kept outside the rows.
    written: Option<Arc<str>>,
    /// The columns of the row as written, other than Option Data and the system fields, as (position, value).
    columns: Vec<(usize, Value)>,
    /// The store's change counter after the runtime's latest own write of a row.
    since: u64,
    /// AL changed the Object Options rows after the save, before a later own write moved `since`.
    al_changed: bool,
    /// The OK of a static `Report.RunModal(Id)` that wrote the row before report variables did (`main_wrote_row`;
    /// `values_test_end.rs` does not measure what a test end leaves of it).
    main_wrote: bool,
}

impl SavedRow {
    /// A save that writes no row: any later change AL makes to the rows refuses the read.
    fn outside_rows(since: u64) -> Self {
        SavedRow {
            written: None,
            columns: Vec::new(),
            since,
            al_changed: false,
            main_wrote: false,
        }
    }

    /// The row of another save than a static `Report.RunModal`, and AL changed no row since: the state of a request page's
    /// save that `values_test_end.rs` puts back (the end of the test takes the row back with the store).
    pub(super) fn put_back_at_test_end(&self) -> bool {
        !self.main_wrote && !self.al_changed
    }

    /// `r` is the row the runtime wrote: it carries the mark of that write and every column as written.
    fn is_written_row(&self, t: &al_data::TableDef, r: &al_data::Row) -> bool {
        let Some(mark) = &self.written else {
            return false;
        };
        let carries_mark = match &r[pos(t, F_OPTION_DATA)] {
            Value::Blob(b) => b.borrow().render_pending.as_ref().is_some_and(|m| Arc::ptr_eq(m, mark)),
            _ => false,
        };
        carries_mark
            && self
                .columns
                .iter()
                .all(|(p, v)| Session::same_values(std::slice::from_ref(&r[*p]), std::slice::from_ref(v)))
    }
}

impl Session {
    /// The innermost request page is that of `Run` or `RunModal`, not of `RunRequestPage`
    /// (corpus:"Rpt RequestPage SaveValues"/SourceReport_SaveValues_RunRequestPageReturnsTheValueWithoutSavingIt).
    pub(super) fn of_run_request_page(&self) -> bool {
        self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run)
    }

    /// The request page of `st` confirmed a save (OK, or the handler's `SaveAs*`): on a SaveValues page of a run, the
    /// Object Options row is written and committed at once, before the report runs (corpus-pr2464:"SRR Saved Row Tests": the
    /// triggers see it, and it stands after the run fails). `by_ok`: the OK action closed the page, not a `SaveAs*`.
    /// `main_wrote`: `main_wrote_row`.
    pub(in crate::pages) fn write_saved_row(&mut self, st: &St, by_ok: bool, main_wrote: bool) -> Result<(), Signal> {
        if !self.of_run_request_page() || !self.save_values(st) {
            return Ok(());
        }
        // Nothing in the program can read the rows: the stored values are all there is.
        let Some(t) = self.table_def(OBJECT_OPTIONS) else {
            return Ok(());
        };
        let object = st.borrow().object;
        // No row, the values are kept outside (al-runner issue 8815): with a write transaction open BC does not run the report
        // at all, under TransactionModel::AutoRollback the row cannot be committed, and a report SubstituteReport put in has
        // no corpus case for its row.
        if self.tx_model == crate::transactions::TxModel::AutoRollback
            || self.report.run_substituted
            || self.in_write_transaction()?
        {
            let since = self.store.change_counter();
            self.pages.saved_rows.insert(object, SavedRow::outside_rows(since));
            return Ok(());
        }
        // A row under the key keeps every other column, its SystemId too (corpus-pr2464:"SRR Saved Row Tests": a row AL wrote
        // keeps Public Visible and Created By).
        let (key, standing) = self.session_saved_row(&t, object)?;
        let cx = self.cx.clone();
        let insert = standing.is_none();
        if !(main_wrote && insert) && self.save_awaits_probe(st, by_ok, insert) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SavedRequestValuesRow);
        }
        let mut row = match standing {
            Some(r) => r,
            None => {
                let mut row = blank(&t);
                for (id, v) in &key {
                    row[pos(&t, *id)] = v.clone();
                }
                row[pos(&t, F_CREATED_BY)] = key[3].1.clone();
                if let Some(p) = t.fields.iter().position(|f| f.id == crate::hostvalues::SYSTEM_ID) {
                    row[p] = Value::Guid(self.fresh_system_id());
                }
                row
            }
        };
        // Only that Option Data holds the value as UTF-8 text is pinned (:197), not the text: every look at it refuses.
        let mark: Arc<str> = Arc::from(al_builtins::stream::SAVED_OPTION_DATA);
        let blob = al_builtins::stream::new_blob();
        blob.borrow_mut().render_pending = Some(mark.clone());
        row[pos(&t, F_OPTION_DATA)] = Value::Blob(blob);
        for id in UNREAD_STAMPS {
            if (insert || MODIFIED_STAMPS.contains(&id)) && t.fields.iter().any(|f| f.id == id) {
                row[pos(&t, id)] =
                    crate::platform::unknown(&t, id, "the Object Options row of saved request page values");
            }
        }
        let columns: Vec<(usize, Value)> = t
            .fields
            .iter()
            .enumerate()
            .filter(|(_, f)| f.id < 2_000_000_000 && f.id != F_OPTION_DATA)
            .map(|(p, _)| (p, row[p].clone()))
            .collect();
        // AL's changes to the rows before this write still count for the other saves.
        for entry in self.pages.saved_rows.values_mut() {
            entry.al_changed |= self.store.tables_changed_since(entry.since).contains(&t.object);
        }
        if insert {
            self.store.insert(&cx, &t, row)?;
        } else {
            self.store.modify(&cx, &t, row)?;
        }
        let since = self.store.change_counter();
        for entry in self.pages.saved_rows.values_mut() {
            entry.since = since;
        }
        self.pages.saved_rows.insert(
            object,
            SavedRow {
                written: Some(mark),
                columns,
                since,
                al_changed: false,
                main_wrote,
            },
        );
        self.commit_world();
        Ok(())
    }

    /// Whether no pinned case measures the row of this save. Pinned (corpus:"OBV Var Run Tests"): OK, no row standing, a
    /// report instance the caller did not touch, and stored values that are Text, Boolean or a data item's record, at least
    /// one of them Text, none of an extension that changes the run. The rest awaits corpus-pr2464:"SRR Saved Row Tests".
    fn save_awaits_probe(&self, st: &St, by_ok: bool, insert: bool) -> bool {
        let object = st.borrow().object;
        let changing = self.engine.program.objects[object as usize]
            .report
            .as_ref()
            .map_or(&[][..], |r| r.extensions.as_slice());
        let pinned_values = self.pages.saved_values.get(&object).is_some_and(|saved| {
            saved.iter().any(|(.., v)| matches!(v, Value::Text(_)))
                && saved.iter().all(|(owner, _, v)| {
                    matches!(v, Value::Text(_) | Value::Boolean(_) | Value::Record(_))
                        && owner.is_none_or(|e| !changing.contains(&e))
                })
        });
        let untouched = st.borrow().instance.as_ref().is_some_and(|i| !self.caller_touched(i));
        !(by_ok && insert && untouched && pinned_values)
    }

    /// The save wrote its row before the report variable forms did (al-runner issue 8250): the static `Report.RunModal(Id)`
    /// of a report without data item or procedure that stores one Text. Its insert is not marked, and the end of a test does not put
    /// it back (`SavedRow::put_back_at_test_end`).
    pub(super) fn main_wrote_row(&self, object: usize, saved: &[(Option<usize>, usize, Value)]) -> bool {
        let o = &self.engine.program.objects[object];
        self.report.run_modal
            && self.report.run_bare
            && o.routines.is_empty()
            && o.report.as_ref().is_some_and(|r| r.items.is_empty())
            && matches!(saved, [(None, _, Value::Text(_))])
    }

    /// The run going on is `Run` or `RunModal` on a report variable, or a static one with no SubstituteReport swap and either
    /// the report id as its only argument (`ReportState::run_bare`) or a record argument (`run_record`). Not `Execute`,
    /// `SaveAs` or `RunRequestPage`.
    fn opened_by_run(&self) -> bool {
        let r = &self.report;
        (r.run_by_variable || r.run_bare || (r.run_record && !r.run_substituted))
            && self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run)
    }

    /// The key of this session's row of report `object` (`saved_row_key`) and the row standing under it.
    #[allow(clippy::type_complexity)]
    fn session_saved_row(
        &mut self,
        t: &al_data::TableDef,
        object: u32,
    ) -> Result<([(u32, Value); 5], Option<al_data::Row>), Signal> {
        let key = self.saved_row_key(t, object as usize);
        let cx = self.cx.clone();
        let pk: Vec<Value> = key.iter().map(|(_, v)| v.clone()).collect();
        let row = self.store.get(&cx, t, &pk)?;
        Ok((key, row))
    }

    /// The primary key of the row of report `object` for this session: Parameter Name, Object ID, Object Type Report, User Name =
    /// UserId and Company Name = CompanyName (:203-207), as (field id, value).
    fn saved_row_key(&self, t: &al_data::TableDef, object: usize) -> [(u32, Value); 5] {
        let members: std::sync::Arc<[String]> = match &t.fields[pos(t, F_OBJECT_TYPE)].ty {
            RtType::Option(m) => m.clone(),
            _ => std::sync::Arc::from(Vec::new()),
        };
        let report = members.iter().position(|n| n == "Report").unwrap_or(0) as i32;
        let user = self.host.identity.user_id().to_uppercase();
        [
            (F_PARAMETER_NAME, Value::Text(LAST_USED.into())),
            (
                F_OBJECT_ID,
                Value::Integer(self.engine.program.objects[object].id.unwrap_or(0) as i32),
            ),
            (F_OBJECT_TYPE, Value::Option(report, members)),
            (F_USER_NAME, Value::Code(user.as_str().into())),
            (F_COMPANY_NAME, Value::Text(self.cx.company.to_string().into())),
        ]
    }

    /// Before a request page shows what `saved` holds (`restore_page_values`): what the Object Options row of the save leaves of
    /// it. `None`: nothing is restored.
    pub(in crate::pages) fn saved_through_row(
        &mut self,
        st: &St,
        saved: Option<Stored>,
    ) -> Result<Option<Stored>, Signal> {
        let object = st.borrow().object;
        let (Some(entry), Some(t)) = (
            self.pages.saved_rows.get(&object).cloned(),
            self.table_def(OBJECT_OPTIONS),
        ) else {
            return Ok(saved);
        };
        let name = self.engine.program.objects[object as usize].name.clone();
        let refuse = |what: &str| {
            unsupported(format!(
                "the request page of report \"{name}\" after {what} (Object Options rows of saved values, not measured)"
            ))
        };
        // AL changed no row since the save: the stored values, as before. The store tracks changes per table, so a change to
        // any Object Options row counts. A row gone without a change, as when the rollback that ends an isolated test puts the
        // store back (`Checkpoint::restore`), is this case too: main's result, not measured.
        if !entry.al_changed && !self.store.tables_changed_since(entry.since).contains(&t.object) {
            return Ok(saved);
        }
        if entry.written.is_none() {
            return refuse("a change to the rows that follows a save the runtime keeps outside them");
        }
        let (_, row) = self.session_saved_row(&t, object)?;
        match row {
            // The row the runtime wrote, with every column as written, also after it was deleted and inserted again: what
            // was stored (:218, :277).
            Some(r) if entry.is_written_row(&t, &r) => Ok(saved),
            // No row under this session's key, read by a run (`opened_by_run`) with no write transaction open: the page's own
            // values (corpus:"OBO Object Options Tests" after a delete, another User Name, Company Name or Parameter Name;
            // corpus:"OBV Var Run Tests"/VarRunModal_DeleteRows_NextVarRunShowsBlank, VarRunModal_DeleteRows_StaticRunModalShowsBlank,
            // VarRun_DeleteRows_NextRunShowsBlank, VarRunModal_RowOfAnotherUser_NextVarRunShowsBlank). A static call with a
            // record argument awaits corpus-pr2464:"SRR Saved Row Tests"/SRR_StaticRunModalWithRecord_OkWritesRow.
            None if self.opened_by_run() && matches!(self.in_write_transaction(), Ok(false)) => {
                if self.report.run_record {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SavedRequestValuesRow);
                }
                Ok(None)
            }
            None => refuse("a deleted or moved row, read by an unmeasured form of run or in a write transaction"),
            Some(_) => refuse("an edit of the row, or another row under its key"),
        }
    }

    /// What the report `object` stored, only while the row the runtime wrote for it stands as written: what a report
    /// variable's `RunRequestPage` and `Execute('')` and a run without a request page read (corpus:"OBV Var Run Tests").
    /// Without it (no row written, deleted, edited) those keep their own values.
    pub(super) fn values_of_standing_row(&mut self, object: u32) -> Result<Option<Stored>, Signal> {
        let (Some(entry), Some(t)) = (
            self.pages.saved_rows.get(&object).cloned(),
            self.table_def(OBJECT_OPTIONS),
        ) else {
            return Ok(None);
        };
        let (_, row) = self.session_saved_row(&t, object)?;
        Ok(match row {
            Some(r) if entry.is_written_row(&t, &r) => self.pages.saved_values.get(&object).cloned(),
            _ => None,
        })
    }
}

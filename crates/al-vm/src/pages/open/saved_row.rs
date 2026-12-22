//! The values a report request page with SaveValues keeps, and the Object Options row that stands for them (al-runner issues
//! 8250 and 8815): the one place that decides which save writes the row and which run reads it. Pinned by corpus:"OBO Object
//! Options Tests" (static `Report.RunModal`) and corpus:"OBV Var Run Tests" (report variables and the other forms).
//!
//! Write: an OK of the request page of `Run` or `RunModal`, on a report variable or `Report.Run*(Id)` (`measured_save`,
//! `mirror_saved_row`, called by `values.rs` `store_page_values`); `settle_saved_row` (called by `reports.rs`
//! `report_in_world`) writes the row just before the run commits, its Option Data marked `stream::SAVED_OPTION_DATA` (every
//! look refuses) and its stamps unknown. Any other save, a run that does not commit, rows AL changed since the OK, or a row
//! under the key other than the runtime's own written row (`SavedRow::is_written_row`) keep the values outside the rows.
//!
//! Read: the request page of a run (`saved_through_row`): no change by AL to the rows since keeps the stored values; the row
//! as written gives them too; no row gives blank; the rest refuses. The reads main did not do (a report variable's
//! `RunRequestPage` and `Execute('')`, and a run without a request page) take only values whose row stands as written
//! (`values_of_standing_row`, `apply_saved_without_page` in `values.rs`). The values themselves stay in
//! `PageClients::saved_values`; state: `PageClients::saved_rows` and `saved_row_pending`.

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

/// What a SaveValues page stored (`PageClients::saved_values`): (owner, global slot, value).
type Stored = Vec<(Option<usize>, usize, Value)>;

/// Whether the values a report's request page stored stand in an Object Options row.
#[derive(Clone, Debug)]
pub(crate) struct SavedRow {
    /// The runtime wrote the row: the mark its Option Data carries (`stream::SAVED_OPTION_DATA`, one allocation per write, so a
    /// copy of the row keeps it and no other row has it). `None`: the values are kept outside the rows.
    written: Option<Arc<str>>,
    /// The columns the runtime wrote other than Option Data and the system fields, as (position, value): the key, Created By,
    /// Public Visible and Temporary (:178-214). Empty when `written` is `None`.
    columns: Vec<(usize, Value)>,
    /// The store's change counter after the save, or after the runtime's latest own write of a row.
    since: u64,
    /// AL changed the Object Options rows after the save, before a later own write moved `since`.
    al_changed: bool,
    /// The save of a static `Report.RunModal(Id)` that wrote the row (`values_test_end.rs` does not measure what a test end
    /// leaves of it).
    main_wrote: bool,
}

impl SavedRow {
    /// The values are outside the rows, or in a row of another run than a static `Report.RunModal`, and AL changed no row
    /// since the save: the state of a request page's save that `values_test_end.rs` puts back (the end of the test takes
    /// the row back with the store).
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
    /// After a request page stored `saved` (`store_page_values`): the Object Options row of the save, written when the
    /// report run commits (`settle_saved_row`). `by_ok`: the OK action closed the page.
    pub(in crate::pages) fn mirror_saved_row(&mut self, st: &St, saved: &[(Option<usize>, usize, Value)], by_ok: bool) {
        // Nothing in the program can read the rows: the stored values are all there is.
        if self.table_def(OBJECT_OPTIONS).is_none() {
            return;
        }
        // The request page of RunRequestPage stores nothing (corpus:"Rpt RequestPage SaveValues"/SourceReport_SaveValues_RunRequestPageReturnsTheValueWithoutSavingIt
        // SourceReport_SaveValues_RunRequestPageReturnsTheValueWithoutSavingIt; `report_request_only` puts the values back).
        use crate::state::ReportStart::{RequestOnly, RequestOnlyShowingSaved};
        if matches!(
            self.report.report_preview_pinned.last(),
            Some(RequestOnly | RequestOnlyShowingSaved)
        ) {
            return;
        }
        let object = st.borrow().object;
        let counter = self.store.change_counter();
        if self.measured_save(st, saved, by_ok) {
            let main_wrote = self.main_wrote_row(object as usize, saved);
            self.pages
                .saved_row_pending
                .push((object, self.tx.tx_world, counter, main_wrote));
        } else {
            self.pages.saved_rows.insert(
                object,
                SavedRow {
                    written: None,
                    columns: Vec::new(),
                    since: counter,
                    al_changed: false,
                    main_wrote: false,
                },
            );
        }
    }

    /// When the run whose request page stored values returns (`reports.rs` `report_in_world`, after its world ended):
    /// `commits`, the run commits, as a run that enters its world does (corpus:"Test TxModel Report Run"/TxReportRun_Test07_TransactionTypeUpdateReportCommitsItsOwnWrites): the row
    /// is written just before that commit, so it is committed with the save. A run that does not commit, or whose rows AL
    /// changed since the OK, writes no row; its values are kept outside the rows, as before.
    pub(crate) fn settle_saved_row(&mut self, commits: bool) -> Result<(), Signal> {
        // The run that just returned is the one whose request page asked for the row.
        let world = self.tx.tx_world + 1;
        let Some(at) = self.pages.saved_row_pending.iter().rposition(|(_, w, ..)| *w == world) else {
            return Ok(());
        };
        let (object, _, saved_at, main_wrote) = self.pages.saved_row_pending.remove(at);
        let kept_outside = SavedRow {
            written: None,
            columns: Vec::new(),
            since: saved_at,
            al_changed: false,
            main_wrote: false,
        };
        let t = match self.table_def(OBJECT_OPTIONS) {
            Some(t) if commits && !self.store.tables_changed_since(saved_at).contains(&t.object) => t,
            _ => {
                self.pages.saved_rows.insert(object, kept_outside);
                return Ok(());
            }
        };
        // The written row (:178-214): its key, Created By, Public Visible and Temporary No (the blank row's), Option Data.
        let mut row = blank(&t);
        let key = self.saved_row_key(&t, object as usize);
        for (id, v) in &key {
            row[pos(&t, *id)] = v.clone();
        }
        row[pos(&t, F_CREATED_BY)] = key[3].1.clone();
        // Only that Option Data holds the value as UTF-8 text is pinned (:197), not the text: every look at it refuses.
        let mark: Arc<str> = Arc::from(al_builtins::stream::SAVED_OPTION_DATA);
        let blob = al_builtins::stream::new_blob();
        blob.borrow_mut().render_pending = Some(mark.clone());
        row[pos(&t, F_OPTION_DATA)] = Value::Blob(blob);
        let columns: Vec<(usize, Value)> = t
            .fields
            .iter()
            .enumerate()
            .filter(|(_, f)| f.id < 2_000_000_000 && f.id != F_OPTION_DATA)
            .map(|(p, _)| (p, row[p].clone()))
            .collect();
        let cx = self.cx.clone();
        let pk: Vec<Value> = key.iter().map(|(_, v)| v.clone()).collect();
        // The runtime's own written row of this report is written over; any other row under the key (AL's, or the
        // runtime's after AL edited it) stays as it is and the values are kept outside the rows: main's result.
        let before = self.pages.saved_rows.get(&object).cloned();
        let standing = match self.store.get(&cx, &t, &pk)? {
            None => false,
            Some(r) if before.as_ref().is_some_and(|e| e.is_written_row(&t, &r)) => true,
            Some(_) => {
                self.pages.saved_rows.insert(object, kept_outside);
                return Ok(());
            }
        };
        // The first write gets a SystemId, as every stored row has (platform/seed.rs `insert_seed`). The SystemId of the own
        // row written over is Unknown, so a read refuses. The stamps are not pinned for either.
        if let Some(p) = t.fields.iter().position(|f| f.id == crate::hostvalues::SYSTEM_ID) {
            row[p] = match standing {
                false => Value::Guid(self.fresh_system_id()),
                true => crate::platform::unknown(
                    &t,
                    crate::hostvalues::SYSTEM_ID,
                    "an Object Options row saved over again",
                ),
            };
        }
        for id in UNREAD_STAMPS {
            if t.fields.iter().any(|f| f.id == id) {
                row[pos(&t, id)] =
                    crate::platform::unknown(&t, id, "the Object Options row of saved request page values");
            }
        }
        // AL's changes to the rows before this write still count for the other saves.
        for entry in self.pages.saved_rows.values_mut() {
            entry.al_changed |= self.store.tables_changed_since(entry.since).contains(&t.object);
        }
        if standing {
            self.store.modify(&cx, &t, row)?;
        } else {
            self.store.insert(&cx, &t, row)?;
        }
        let counter = self.store.change_counter();
        for entry in self.pages.saved_rows.values_mut() {
            entry.since = counter;
        }
        self.pages.saved_rows.insert(
            object,
            SavedRow {
                written: Some(mark),
                columns,
                since: counter,
                al_changed: false,
                main_wrote,
            },
        );
        Ok(())
    }

    /// The save wrote its row before the report variable forms did (al-runner issue 8250): the static `Report.RunModal(Id)`
    /// of a report without data item or procedure that stores one Text. Only its reads refuse what is not measured; every
    /// other save keeps the answer it had without a row.
    fn main_wrote_row(&self, object: usize, saved: &[(Option<usize>, usize, Value)]) -> bool {
        let o = &self.engine.program.objects[object];
        self.report.run_modal
            && self.report.run_bare
            && o.routines.is_empty()
            && o.report.as_ref().is_some_and(|r| r.items.is_empty())
            && matches!(saved, [(None, _, Value::Text(_))])
    }

    /// Whether a save is in the shapes the corpus measures, each fact by equality. The request page of `Run` or `RunModal`,
    /// on a report variable or `Report.Run*(Id)` (`opened_by_run`), closed by OK (corpus:"OBV Var Run Tests"/VarRunModal_Ok_WritesOneRow,
    /// VarRun_Ok_WritesRowAndNextRunShowsValues, StaticRun_Ok_WritesRowAndShowsBlankAfterDelete; Cancel writes no row,
    /// VarRunModal_Cancel_WritesNoRowAndDoesNotRun), no write transaction open, a ProcessingOnly report without output and
    /// without a reportextension that changes the run, that stores a Text or a Boolean and nothing but Text, Boolean and data
    /// item records (the reports of "OBO Object Options Tests" and "OBV Var Run Tests"). Other value types are not measured.
    fn measured_save(&mut self, st: &St, saved: &[(Option<usize>, usize, Value)], by_ok: bool) -> bool {
        let object = st.borrow().object as usize;
        let report = self.engine.program.objects[object]
            .report
            .as_ref()
            .is_some_and(|r| r.processing_only && r.extensions.is_empty() && r.output.is_empty());
        let types = saved.iter().all(|(owner, _, v)| match v {
            Value::Text(_) => true,
            Value::Boolean(_) | Value::Record(_) => owner.is_none(),
            _ => false,
        }) && saved
            .iter()
            .any(|(_, _, v)| matches!(v, Value::Text(_) | Value::Boolean(_)));
        let inst = st.borrow().instance.clone();
        self.is_request_page(st)
            && by_ok
            && report
            && types
            && inst.is_some_and(|i| !self.caller_touched(&i))
            && self.opened_by_run()
            && matches!(self.in_write_transaction(), Ok(false))
    }

    /// The run going on is `Run` or `RunModal` on a report variable, or `Report.Run(Id)` or `Report.RunModal(Id)` with the
    /// report id as its only argument and no SubstituteReport swap (`ReportState::run_bare`). Not `Execute`, `SaveAs` or
    /// `RunRequestPage`.
    fn opened_by_run(&self) -> bool {
        (self.report.run_by_variable || self.report.run_bare)
            && self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run)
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
        let name = &self.engine.program.objects[object as usize].name;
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
        let key = self.saved_row_key(&t, object as usize);
        let cx = self.cx.clone();
        let pk: Vec<Value> = key.iter().map(|(_, v)| v.clone()).collect();
        let row = self.store.get(&cx, &t, &pk)?;
        match row {
            // The row the runtime wrote, with every column as written, also after it was deleted and inserted again: what
            // was stored (:218, :277).
            Some(r) if entry.is_written_row(&t, &r) => Ok(saved),
            // No row under this session's key, read by a run (`opened_by_run`) with no write transaction open: the page's own
            // values (corpus:"OBO Object Options Tests" after a delete, another User Name, Company Name or Parameter Name;
            // corpus:"OBV Var Run Tests"/VarRunModal_DeleteRows_NextVarRunShowsBlank, VarRunModal_DeleteRows_StaticRunModalShowsBlank,
            // VarRun_DeleteRows_NextRunShowsBlank, VarRunModal_RowOfAnotherUser_NextVarRunShowsBlank).
            None if self.opened_by_run() && matches!(self.in_write_transaction(), Ok(false)) => Ok(None),
            // Not measured: the stored values, as before the save wrote a row (`main_wrote_row`).
            _ if !entry.main_wrote => Ok(saved),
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
        let key = self.saved_row_key(&t, object as usize);
        let cx = self.cx.clone();
        let pk: Vec<Value> = key.iter().map(|(_, v)| v.clone()).collect();
        let row = self.store.get(&cx, &t, &pk)?;
        Ok(match row {
            Some(r) if entry.is_written_row(&t, &r) => self.pages.saved_values.get(&object).cloned(),
            _ => None,
        })
    }
}

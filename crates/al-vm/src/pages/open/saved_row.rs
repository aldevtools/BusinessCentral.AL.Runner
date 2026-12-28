//! The Object Options row a report request page with SaveValues keeps what an OK confirmed in (al-runner issue 8250), and
//! the values the next run of the report reads from it. Pinned by corpus tests/al-language/reports/
//! corpus:"OBO Object Options Tests" in the shapes it measures (`measured_save`); every other save keeps its values outside
//! the rows, as before, a DeleteAll over its row takes its values
//! (`saved_rows_deleted`), and a row AL writes under its key refuses its next read. The values themselves stay in
//! `PageClients::saved_values` (`values.rs`); the row decides whether and which of them a run shows.
//!
//! The Object Options row of a report request page with SaveValues (al-runner issue 8250, pinned by
//! corpus:"OBO Object Options Tests"). An OK of the request page of the static
//! Report.RunModal(Id), no write transaction open, of a ProcessingOnly report without data item or
//! extension that stores one Text global asks for the row (`measured_save`, `mirror_saved_row`,
//! called by `values.rs` `store_page_values`); `settle_saved_row` (called by `reports.rs`
//! `report_in_world`) writes it just before the run commits, its Option Data marked
//! `stream::SAVED_OPTION_DATA` (every look refuses) and its stamps unknown. Any other save, a run
//! that does not commit, rows AL changed since the OK, or a row under the key other than the
//! runtime's own written row of the report (`SavedRow::is_written_row`, also used by the read) keep
//! the values outside the rows. The next run reads the row through `saved_through_row` (called by
//! the readers in `values.rs`): no change by AL to the rows since keeps the stored values; the row as
//! written gives them too; no row gives blank on the measured read and without the page; the rest refuses. State:
//! `PageClients::saved_rows` and `saved_row_pending`.

use super::*;
use crate::pages::pinned_body::{Names, report_globals_are};
use crate::platform::blank;
use crate::platform::{cell, column, set};
use std::sync::Arc;

/// The platform table "Object Options".
pub(crate) const OBJECT_OPTIONS: u32 = 2_000_000_196;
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

/// The declared globals of the probe report, one Text (:37-38), under any name (`pinned_body.rs`).
const PROBE_GLOBALS: &[&str] = &["var «V»: Text"];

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
}

impl SavedRow {
    /// The values are kept outside the rows and AL changed no row since the save: the state of a request page's save
    /// that `values_test_end.rs` puts back.
    pub(super) fn kept_outside_rows(&self) -> bool {
        self.written.is_none() && !self.al_changed
    }

    /// `r` is the row the runtime wrote: it carries the mark of that write and every column as written.
    fn is_written_row(&self, t: &al_data::TableDef, r: &al_data::Row) -> bool {
        let Some(mark) = &self.written else {
            return false;
        };
        let carries_mark = match cell(t, r, F_OPTION_DATA) {
            Some(Value::Blob(b)) => b.borrow().render_pending.as_ref().is_some_and(|m| Arc::ptr_eq(m, mark)),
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
        if self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::RequestOnly) {
            return;
        }
        let object = st.borrow().object;
        let counter = self.store.change_counter();
        if self.measured_save(st, saved, by_ok) {
            self.pages.saved_row_pending.push((object, self.tx.tx_world, counter));
        } else {
            self.pages.saved_rows.insert(
                object,
                SavedRow {
                    written: None,
                    columns: Vec::new(),
                    since: counter,
                    al_changed: false,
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
        let Some(at) = self.pages.saved_row_pending.iter().rposition(|(_, w, _)| *w == world) else {
            return Ok(());
        };
        let (object, _, saved_at) = self.pages.saved_row_pending.remove(at);
        let kept_outside = SavedRow {
            written: None,
            columns: Vec::new(),
            since: saved_at,
            al_changed: false,
        };
        let t = match self.table_def(OBJECT_OPTIONS) {
            Some(t) if commits && !self.store.tables_changed_since(saved_at).contains(&t.object) => t,
            _ => {
                self.pages.saved_rows.insert(object, kept_outside);
                return Ok(());
            }
        };
        let mut row = self.saved_row_columns(&t, object as usize);
        // Only that Option Data holds the value as UTF-8 text is pinned (:197), not the text: every look at it refuses.
        let mark: Arc<str> = Arc::from(al_builtins::stream::SAVED_OPTION_DATA);
        let blob = al_builtins::stream::new_blob();
        blob.borrow_mut().put_mark(mark.clone());
        set!(row, &t, F_OPTION_DATA, Value::Blob(blob));
        let columns: Vec<(usize, Value)> = t
            .fields
            .iter()
            .enumerate()
            .filter(|(_, f)| f.id < 2_000_000_000 && f.id != F_OPTION_DATA)
            .map(|(p, _)| (p, row[p].clone()))
            .collect();
        let cx = self.cx.clone();
        let pk = self.saved_row_key(&t, object as usize).map(|(_, v)| v);
        // Every probe test deletes the rows first (:232 writes after a delete), so an OK over a standing row is not measured.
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
                set!(
                    row,
                    &t,
                    id,
                    crate::platform::unknown(&t, id, "the Object Options row of saved request page values")
                );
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
            },
        );
        Ok(())
    }

    /// Whether a save is in the shapes ReportObjectOptionsSaveValues.al measures. Each fact is required by equality: the
    /// request page of the static `Report.RunModal(Id)` with no other argument and no substitution (:106-112 `RunSet`), closed
    /// by OK (:394-398; Cancel writes no row, :374), no write transaction open (`RunSet` commits first), a ProcessingOnly
    /// report with no data item, no report extension and no trigger or procedure (:20-40), its globals exactly the probe
    /// report's one Text (`PROBE_GLOBALS`), and one stored control, bound to that global (:33, :39).
    fn measured_save(&mut self, st: &St, saved: &[(Option<usize>, usize, Value)], by_ok: bool) -> bool {
        let object = st.borrow().object as usize;
        let o = &self.engine.program.objects[object];
        let report = o.written_routines().next().is_none()
            && o.report.as_ref().is_some_and(|r| {
                r.processing_only && r.items.is_empty() && r.extensions.is_empty() && r.output.is_empty()
            });
        let one_text = matches!(saved, [(None, slot, Value::Text(_))]
            if o.globals.get(*slot).is_some_and(|g| g.ty == RtType::Text(None)));
        let globals = report_globals_are(&self.engine.program, object, PROBE_GLOBALS, &mut Names::default());
        self.is_request_page(st)
            && by_ok
            && report
            && one_text
            && globals
            && self.static_run_modal_read()
            && matches!(self.in_write_transaction(), Ok(false))
    }

    /// The run is the static `Report.RunModal(Id)` the probe makes (:111, :119): the report id is its only argument and no
    /// SubstituteReport subscriber swapped the report (`ReportState::run_bare`).
    fn static_run_modal_read(&self) -> bool {
        self.report.run_modal
            && self.report.run_bare
            && self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run)
    }

    /// The primary key of the row of report `object` for this session: Parameter Name, Object ID, Object Type Report, User Name =
    /// UserId and Company Name = CompanyName (:203-207), as (field id, value).
    fn saved_row_key(&self, t: &al_data::TableDef, object: usize) -> [(u32, Value); 5] {
        let members: std::sync::Arc<[String]> = match column(t, F_OBJECT_TYPE).map(|at| &t.fields[at].ty) {
            Some(RtType::Option(m)) => m.clone(),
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

    /// The written row of report `object` (:178-214) without its Option Data and system fields: its key, Created By, Public Visible
    /// and Temporary No (the blank row's).
    fn saved_row_columns(&self, t: &al_data::TableDef, object: usize) -> al_data::Row {
        let mut row = blank(t);
        let key = self.saved_row_key(t, object);
        set!(row, t, F_CREATED_BY, key[3].1.clone());
        for (id, v) in &key {
            set!(row, t, *id, v.clone());
        }
        row
    }

    /// After a `DeleteAll` of `rec` on table `t`. BC deletes the Object Options row of every report whose key and columns pass the
    /// filters, and the next run of such a report starts blank, with or without its request page, static, of a variable or an
    /// Execute, whatever run stored the values (corpus:"OBV Var Run Tests"/NoRequestPage_DeleteRows_RunsBlankAndWritesNoRow,
    /// VarExecute_DeleteRows_RunsBlank, StaticRunModal_DeleteRows_VarRunShowsBlank, VarRun_DeleteRows_NextRunShowsBlank). A row the
    /// runtime keeps outside the table is no row the statement found, so its values go here. A filter on a system field of that
    /// row, marks, and a delete while the report runs (its row is written when the run ends) keep the values: not measured.
    pub(crate) fn saved_rows_deleted(&mut self, t: &al_data::TableDef, rec: &Rec) -> Result<(), Signal> {
        let options = self.engine.program.objects[t.object as usize].id == Some(OBJECT_OPTIONS);
        if !options || rec.borrow().temporary || rec.borrow().marked_only {
            return Ok(());
        }
        let (filters, flow_filters) = self.split_filters(rec)?;
        let unknown =
            |id: u32| id == crate::hostvalues::SYSTEM_ID || id == F_OPTION_DATA || UNREAD_STAMPS.contains(&id);
        if !flow_filters.is_empty() || filters.iter().any(|f| unknown(t.fields[f.field].id)) {
            return Ok(());
        }
        let running = |object: u32| {
            (self.report.report_running.iter()).any(|r| r.inst.upgrade().is_some_and(|i| i.borrow().object == object))
        };
        let kept: Vec<u32> = (self.pages.saved_values.keys().copied())
            .filter(|o| self.engine.program.objects[*o as usize].report.is_some() && !running(*o))
            .filter(|o| self.pages.saved_rows.get(o).is_none_or(|e| e.written.is_none()))
            .collect();
        for object in kept {
            let row = self.saved_row_columns(t, object as usize);
            if al_builtins::filter::row_passes(&row, &filters)? {
                self.pages.saved_values.remove(&object);
                self.pages.saved_rows.remove(&object);
            }
        }
        Ok(())
    }

    /// Before a report takes what `saved` holds, or its request page shows it (`shown`), for every reader in `values.rs`: what the Object Options row of the save leaves of
    /// it. `None`: nothing is restored.
    pub(in crate::pages) fn saved_through_row(
        &mut self,
        object: u32,
        saved: Option<Saved>,
        shown: bool,
    ) -> Result<Option<Saved>, Signal> {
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
        let cx = self.cx.clone();
        let pk = self.saved_row_key(&t, object as usize).map(|(_, v)| v);
        match self.store.get(&cx, &t, &pk)? {
            // The values are kept outside the rows and only rows of other keys changed: a run without the page takes them (:259
            // another report's row is deleted). A DeleteAll over this report's own row took them (`saved_rows_deleted`).
            None if entry.written.is_none() && !shown => Ok(saved),
            _ if entry.written.is_none() => {
                refuse("a change to the rows that follows a save the runtime keeps outside them")
            }
            // The row the runtime wrote, with every column as written, also after it was deleted and inserted again: what
            // was stored (:218, :277).
            Some(r) if entry.is_written_row(&t, &r) => Ok(saved),
            // No row under this session's key, read by the static RunModal with no write transaction open (:114-121
            // `RunRead`): the page's own values (:232 delete, :259 another report keeps its row, :321 another User Name, :339
            // another Company Name, :357 another Parameter Name, :374 after a Cancel). A run without the page starts blank too
            // (corpus:"OBV Var Run Tests"/NoRequestPage_DeleteRows_RunsBlankAndWritesNoRow).
            None if !shown || (self.static_run_modal_read() && matches!(self.in_write_transaction(), Ok(false))) => {
                Ok(None)
            }
            None => {
                refuse("a deleted or moved row, read by a run other than the static RunModal or in a write transaction")
            }
            Some(_) => refuse("an edit of the row, or another row under its key"),
        }
    }
}

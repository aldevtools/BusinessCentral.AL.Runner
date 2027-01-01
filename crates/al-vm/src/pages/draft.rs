//! New rows, drafts, saving a row, activating a control. The one owner of the new-row rules other
//! modules share: `top_card_or_document`, `key_typed_since_draft_start` (`PageState::draft_start`).
//! Close of the OpenNew row whose key was typed leaves the parts that show no row unread
//! (`quiet_parts_at_new_host_close`).
use super::new_row_links::SaveStep;
use super::part_held_row::HeldXRec;
use super::pinned_shape::TestCall;
use super::state::ModalRun;
use super::*;
use crate::hostvalues::same_value;
use crate::state::ImmediateErrors;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use al_builtins::value::FieldSet;
use al_builtins::value_codec;

/// The page's own Modify of a stored row in `Session::save_row_outcome`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) struct PageModify {
    /// OnModifyRecord was declared and answered true (`false` when the page has none).
    pub answered_true: bool,
    /// The store's change counter just before the Modify, after OnModifyRecord and OnModifyRecordEvent.
    pub changes_before: u64,
}

pub(super) const BLANK_LINK_PART_LINE: &str = "a part line inserted while its host is a new record whose link key is still blank (BC saves the host first; the order is not pinned)";
const ROW_CHANGED_UNDER_PAGE: &str = "a page saves a row that code changed after the page read it (whether the client reads the row again first is not pinned)";

impl Session {
    /// OpenNew of a List whose page says `Editable = false` and that has a SourceTableView opens on its first row as OpenView
    /// does, with no OnNewRecord (ui-handlers/Y41SelectionAfterClose.al:295 G401_OpenNew_List_SourceTableView,
    /// `agcr id=1`, shown 1; the shape of Purchase Invoices). Without the view, or on another page type, it is not pinned and
    /// opens a new row as before.
    pub(super) fn open_new_mode(&self, st: &St, mode: PageMode) -> PageMode {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let facts = &engine.object_facts[object];
        let read_only = engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Editable") && v.trim().eq_ignore_ascii_case("false"));
        let list = facts.page_type == Some(al_ir::PageType::List);
        if mode == PageMode::New && list && read_only && facts.has_source_table_view && st.borrow().host.is_none() {
            return PageMode::View;
        }
        mode
    }

    /// New() on the request page of a report with a source table, standing on an unchanged stored row: the page shows a blank
    /// row, runs OnAfterGetCurrRecord (base, then extensions) for it and no OnNewRecord, and stores nothing; closing with OK or
    /// Cancel then runs only the close triggers (corpus:"LT Y80 RX Tests" Y80_RX_New_OK
    /// `new log` = `base agcr 0 | ext agcr 0`, Y80_RX_New_Cancel `after run log`). Any call after it is refused.
    fn request_new_blank_row(&mut self, st: &St) -> Result<bool, Signal> {
        let shape = {
            let s = st.borrow();
            s.open && !s.draft && !s.dirty && s.cursor == Cursor::Row && s.host.is_none() && s.parts.is_empty()
        } && self.has_source(st)
            && !self.page_rec(st).borrow().temporary;
        if !shape {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let fresh = self.initial_fields(table);
        rec.borrow_mut().fields = fresh;
        {
            let mut s = st.borrow_mut();
            s.request_new_blank = true;
        }
        self.current_record_trigger(st, None)?;
        Ok(true)
    }

    /// `New()` on an open page: what is unsaved above the page is stored first, then the page starts the new record.
    pub(super) fn new_action(&mut self, st: &St) -> Result<Value, Signal> {
        self.note_typed_card_under_provider_new(st);
        self.save_unsaved_host_first(st)?;
        self.insert_untouched_new_host(st)?;
        self.new_record(st)
    }

    /// `TestPage.New()` (corpus:"Test Page Insert Allowed Tests"/New_OnInsertAllowedFalsePage_IsDenied,
    /// corpus:"ONG Tests" New_OnAnOpenCard_RunsOnAfterGetCurrRecordForTheNewRecord).
    fn new_record(&mut self, st: &St) -> Result<Value, Signal> {
        self.refuse_read_only_part(st, "New()")?;
        let engine = self.engine();
        let object = st.borrow().object as usize;
        // A request page without a SourceTable denies New() as InsertAllowed = false does
        // (corpus:"LT P105 RpNav Tests"/P105_New).
        let insert_denied = flag_denied(&engine, object, "InsertAllowed")?
            || (self.is_request_page(st) && !self.has_source(st))
            || self.no_source_new_denied(st);
        // A request page is pinned only where InsertAllowed is false: the error names the report and `Id = 0`
        // (corpus:"LT Y Request Page Tests"/DeleteAllowedModifyAllowed_False_Refuse). Which row a new line gets and whether the request page writes the
        // row it leaves are not pinned (the AutoSplitKey cases of the same file go by rules the corpus does not settle).
        if self.is_request_page(st) && !insert_denied {
            let changed = {
                let s = st.borrow();
                s.dirty && !s.draft && s.cursor == Cursor::Row
            };
            if !changed && self.request_new_blank_row(st)? {
                return Ok(Value::Null);
            }
            return unsupported(if changed {
                "New() on a request page after a changed row (whether the request page writes the row it leaves is not pinned)"
            } else {
                "New() on a request page that allows inserts (the new line is not pinned)"
            });
        }
        if insert_denied {
            return Err(self.new_denied_error(st)?);
        }
        // After main's own InsertAllowed check: the denial of the API page of the cells (`api_new_denied`).
        if let Some(denied) = self.api_new_denied(st) {
            return Err(denied);
        }
        self.part_new_on_view_host(st)?;
        let (left, origin) = self.traced(st, |s| s.leave_row(st, PageMethod::New));
        if let (Err(Signal::Error(_)), Some("onmodifyrecord")) = (&left, origin.as_deref()) {
            return unsupported("an error in OnModifyRecord on New() (only Next() is pinned)");
        }
        match left? {
            Left::Stay => Ok(Value::Null),
            Left::Go => {
                let writes = self.write_mark();
                let (r, origin) = self.traced(st, |s| s.start_draft(st, true));
                match (r, origin.as_deref()) {
                    (Err(Signal::Error(e)), Some("onnewrecord")) => {
                        self.swallowed_trigger_error(st, "OnNewRecord", "New()", &e, writes)?;
                        // What GetLastErrorText reads after the swallowed error is not pinned.
                        self.replace_last_error(al_builtins::native::unpinned_error());
                        Ok(Value::Null)
                    }
                    (r, _) => {
                        r?;
                        st.borrow_mut().draft_from_new = true;
                        Ok(Value::Null)
                    }
                }
            }
        }
    }

    /// The error of a `New()` the page denies: the text names the page (`new_denied_page_name`) and its id, the code is
    /// DB:ClientInsertDenied (corpus:"LT Z Page Ext Props Tests"/ZInsertAllowed_1, corpus:"LT Z Page Ext Props Tests"/ZInsertAllowed_4).
    pub(super) fn new_denied_error(&mut self, st: &St) -> Result<Signal, Signal> {
        let id = {
            let engine = self.engine();
            let o = &engine.program.objects[st.borrow().object as usize];
            if self.is_request_page(st) { Some(0) } else { o.id }
        };
        let Some(id) = id else {
            return unsupported("New() on a page without an id denied by InsertAllowed (the text is not pinned)");
        };
        let page = self.new_denied_page_name(st)?;
        Ok(error_code(
            format!("New method failed because Insert is not allowed. Page = {page}, Id = {id}."),
            "DB:ClientInsertDenied",
        ))
    }

    /// The error of `TestPage.OpenNew` on an API page: `Sorry, the current permissions prevented the action. (Page <id> <name>
    /// Insert: <app>)`, code DB:ClientInsertDenied, and no trigger runs (corpus:"LT CF Page Leads"/TryApiTrueClose, corpus:"LT CF Page Leads"/ApiPage_OnInsertRecordInsertsAndReturnsFalse
    /// ApiPage_OnInsertRecordInsertsAndReturnsFalse and corpus:"LT CF Page Leads"/ApiPage_OnInsertRecordInsertsAndReturnsFalse, corpus:"LT CF Page Leads"/ApiPage_OnInsertRecordInsertsAndReturnsTrue _ReturnsTrue, both on an API page with DelayedInsert = true that
    /// declares OnInsertRecord and nothing else, CfPageObjects.al:122-189). Any other API page shape is refused: not pinned.
    pub(super) fn api_open_new_denied(&self, st: &St) -> Result<Signal, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let delayed =
            effective_prop(&engine, object, "DelayedInsert")?.is_some_and(|v| v.trim().eq_ignore_ascii_case("true"));
        let o = &engine.program.objects[object];
        let own_props_pinned = ["Editable", "InsertAllowed", "SourceTableView", "SourceTableTemporary"]
            .iter()
            .all(|p| effective_prop(&engine, object, p).ok().flatten().is_none());
        let triggers_pinned = page_of(&engine, st).triggers.iter().all(|(n, _)| n == "oninsertrecord");
        let extended = o.page.as_ref().is_some_and(|p| !p.extensions.is_empty());
        if !delayed || !own_props_pinned || !triggers_pinned || !self.declares(st, "oninsertrecord") || extended {
            return unsupported(
                "OpenNew of an API page other than one with DelayedInsert that declares only OnInsertRecord (not pinned)",
            );
        }
        let Some(id) = o.id else {
            return unsupported("OpenNew of an API page without an id (the error text is not pinned)");
        };
        let app = engine
            .program
            .apps
            .get(o.app as usize)
            .map(|a| a.name.clone())
            .unwrap_or_default();
        Ok(error_code(
            format!(
                "Sorry, the current permissions prevented the action. (Page {id} {} Insert: {app})",
                o.name
            ),
            "DB:ClientInsertDenied",
        ))
    }

    /// The error of `TestPage.OpenNew` on a card without a source table, after OnOpenPage: the text and code of the API page
    /// denial (corpus:"LT P146 Page Expr SetValue"/QG_NoSource_OpenNew_StepLog `Sorry, the current
    /// permissions prevented the action. (Page 86704 LT QG NoSource Card Insert: AL Language Coverage Tests)`,
    /// `DB:ClientInsertDenied`). An extended page is not pinned.
    pub(super) fn no_source_open_new_denied(&self, st: &St) -> Result<Signal, Signal> {
        let engine = self.engine();
        let o = &engine.program.objects[st.borrow().object as usize];
        if o.page.as_ref().is_some_and(|p| !p.extensions.is_empty()) {
            return unsupported("OpenNew of an extended page without a source table (not pinned)");
        }
        let Some(id) = o.id else {
            return unsupported("OpenNew of a page without an id (the error text is not pinned)");
        };
        let app = engine
            .program
            .apps
            .get(o.app as usize)
            .map(|a| a.name.clone())
            .unwrap_or_default();
        Ok(error_code(
            format!(
                "Sorry, the current permissions prevented the action. (Page {id} {} Insert: {app})",
                o.name
            ),
            "DB:ClientInsertDenied",
        ))
    }

    /// After the page inserted its new row: a row outside the page's filters. SetValue on a field outside the key of a list
    /// raises `Validation error for Field: ,  Message = 'The view is filtered, and the entry is outside the filter. Some actions
    /// may not work.'` (TestValidation) and the row stays stored (corpus:"LT AO TestPage Probes"/FilterGroup0_NewRowField
    /// FilterGroup0_NewRowField and corpus:"LT AO TestPage Probes"/FilterGroup2_NewRowField, a filter on a field outside the key; events/
    /// corpus:"LT CM Trigger Leads"/Item40_PageInsert_FilteredView, a TestPage filter on the key). Whether
    /// the field was validated before the error, what the page shows and saves afterwards (also when its variable goes out of
    /// scope) are not pinned: such a field with validation code is refused, and so is every later call on the page and the
    /// end of the variable's scope. The insert outside the filters at Close raises nothing (testpage/
    /// corpus:"LT AP TestPage Tests"/Ap02_OpenNew_NonKeyFilter_SetValue, `closed-row |typed|` outside `G7`), and so does the save
    /// of a filter change (misc FilterChangeSavesThePendingRow); this is only called for the insert of a SetValue.
    ///
    /// SetValue (`setting_value`) on a page an action opened with `RunPageMode = Create` raises the error once its value is
    /// written (`PagesState::set_value_insert_error`), and Close stores the value (corpus PR 3140, "LT RCV Tests",
    /// `Name shown = [Second,N1,,typed]`, `added = [Second,N1,,typed]`). `Activate()` on a Card or Document raises it at once
    /// and validates nothing (corpus-pr3173:"LT CDD Tests"/RunPageModeCreate_Document_ActivateLinkedField, _ActivateOtherField).
    pub(super) fn inserted_outside_view(&mut self, st: &St, idx: usize, setting_value: bool) -> Result<(), Signal> {
        if st.borrow().draft || !self.has_source(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if rec.borrow().filters.is_empty() {
            return Ok(());
        }
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        self.ret_used = true;
        if matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(());
        }
        // A Card, Document or List an action opened with RunPageMode = Create raises the same error, and its control values,
        // Editable and Close work afterwards (corpus PR 3140, "LT RCV Tests", the cells whose `Name` raised TestValidation).
        // Only while the filters are those the action and `SourceTableView` gave: no cell has one from OnOpenPage or the test.
        let own_filters = |f: &Vec<_>| crate::records::same_filters(&rec.borrow().filters, f);
        let by_create = (setting_value || !self.is_list_page(st))
            && st.borrow().create_action_filters.as_ref().is_some_and(own_filters);
        let shape = (by_create || self.is_list_page(st)) && st.borrow().host.is_none() && st.borrow().parts.is_empty();
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let own_validate = ctl.trigger("onvalidate").is_some();
        let plain_field = (!own_validate || by_create)
            && self.control_field(st, idx).is_some_and(|f| {
                f.on_validate.is_none()
                    && f.ext_before_validate.is_empty()
                    && f.ext_after_validate.is_empty()
                    && !f.relation
            });
        if !shape || !(plain_field || by_create && !setting_value) {
            return unsupported(
                "a page inserted a new row outside its filters on SetValue of a field with validation code, or on a page other than a list (not pinned)",
            );
        }
        {
            let mut s = st.borrow_mut();
            let why = if by_create && !setting_value {
                super::runobject::ACTIVATED_OUTSIDE_VIEW_OF_CREATE
            } else if by_create {
                super::runobject::OUTSIDE_VIEW_OF_CREATE
            } else {
                "a list page after it inserted a new row outside its filters (not pinned)"
            };
            s.unpinned_state = Some(why.into());
            s.unpinned_close = !by_create;
        }
        if !self.pages.scope_unpinned.iter().any(|p| Rc::ptr_eq(p, st)) {
            self.pages.scope_unpinned.push(st.clone());
        }
        if by_create {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RunObjectCreateOntoView);
            if !setting_value {
                return Err(view_filtered_error());
            }
            self.note_create_validate(st, own_validate);
            self.pages.set_value_insert_error = Some(view_filtered_error());
            return Ok(());
        }
        Err(view_filtered_error())
    }

    /// Whether control `idx` shows a field of the page's source table outside its primary key.
    pub(super) fn control_outside_key(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return false;
        };
        let table = self.page_rec(st).borrow().table as usize;
        engine.program.objects[table]
            .table
            .as_ref()
            .is_some_and(|t| !t.keys[0].contains(&pos))
    }

    /// SetValue on a field outside the key of a card whose OnNewRecord inserted the new row: the page inserts the row again
    /// (OnInsertRecord, then the table's OnInsert), the insert fails on the stored row and SetValue raises `Validation error for
    /// Field: <control>,  Message = 'This field cannot be validated since the key fields are not valid.'` (TestValidation) without
    /// validating the field; Close then saves nothing (corpus:"LT CF Page Leads"/TryCloseNewCard, corpus:"LT CF Page Leads"/Card_OnNewRecordInserts_OpenNewSetClose, corpus:"LT CF Page Leads"/List_FlowFilterColumn_PageAndExtension
    /// Card_OnNewRecordInserts_OpenNewSetClose). Any other outcome of the insert, and every later call but Close, is refused.
    pub(super) fn insert_of_trigger_inserted_row(
        &mut self,
        st: &St,
        idx: usize,
        activated: Result<(), Signal>,
    ) -> Result<Signal, Signal> {
        match activated {
            Err(Signal::Error(e)) if e.code == "DB:RecordExists" => {}
            Err(Signal::Error(_)) | Ok(()) => {
                return unsupported(
                    "SetValue on a card whose OnNewRecord inserted the new row, when the page's insert does not fail on the stored row (not pinned)",
                );
            }
            Err(other) => return Err(other),
        }
        // The text names the control; the corpus control has one name for the control, its field and its caption.
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let field = self.control_field(st, idx).map(|f| f.name.clone()).unwrap_or_default();
        let name = ctl.name.clone();
        let caption = self.control_caption(st, idx)?;
        if !name.eq_ignore_ascii_case(&field) || caption != field {
            return unsupported(
                "SetValue on a card whose OnNewRecord inserted the new row, on a control whose name, field and caption differ (which one the error names is not pinned)",
            );
        }
        {
            let mut s = st.borrow_mut();
            s.new_row_inserted_by_trigger = false;
            s.dirty = false;
            s.unpinned_state = Some(
                "a card after its insert of a row its OnNewRecord had inserted failed (only Close is pinned)".into(),
            );
            s.unpinned_close = false;
        }
        Ok(error_code(
            format!(
                "Validation error for Field: {field},  Message = 'This field cannot be validated since the key fields are not valid.'"
            ),
            "TestValidation",
        ))
    }

    /// An AL error of OnInsertRecord when SetValue on a non-key control inserts the new row of a card opened for editing: a
    /// TestValidation error that names no field (corpus testpage/CcPageLeads.al:585-595 TriggerError_OnInsertRecord
    /// `Validation error for Field: ,  Message = 'LT CC failure in OnInsertRecord'`). The page stays open; what it shows and
    /// saves afterwards is not pinned, so every later call on it is refused (as for `swallowed_trigger_error`).
    pub(super) fn insert_trigger_error(
        &mut self,
        st: &St,
        e: &al_builtins::native::AlError,
        writes: (i64, u64),
    ) -> Result<Signal, Signal> {
        self.swallowed_trigger_error(st, "OnInsertRecord", "SetValue", e, writes)?;
        Ok(unnamed_validation_error(&e.message))
    }

    /// An AL error of OnNewRecord on `New()`, or of OnModifyRecord when `Next()` saves the row, raises nothing on a card
    /// opened for editing (corpus testpage/CcPageLeads.al:572-582 TriggerError_OnNewRecord and :598-608
    /// TriggerError_OnModifyRecord, `step = ok`). Which row the page shows then, and what a later save or Close does, is not
    /// pinned (docs/probes-needed.md): every later call on the page is refused. Another error, another page shape, or a trigger
    /// that wrote to the database before it failed (whether the write survives is not pinned) is refused at once.
    pub(super) fn swallowed_trigger_error(
        &mut self,
        st: &St,
        trigger: &str,
        call: &str,
        e: &al_builtins::native::AlError,
        writes: (i64, u64),
    ) -> Result<(), Signal> {
        let pinned_shape = e.code == "Dialog"
            && self.is_card(st)
            && st.borrow().mode == PageMode::Edit
            && !st.borrow().modal
            && st.borrow().host.is_none()
            && st.borrow().parts.is_empty()
            && !self.is_request_page(st)
            && self.write_mark() == writes;
        if !pinned_shape {
            return unsupported(format!(
                "an error in {trigger} on {call} of this page (only an Error of a card opened for editing that wrote nothing is pinned)"
            ));
        }
        st.borrow_mut().unpinned_state = Some(format!(
            "a page after an error in {trigger} on {call} (the row it shows and what it saves are not pinned)"
        ));
        st.borrow_mut().unpinned_close = true;
        Ok(())
    }

    /// Saves the row the cursor is leaving. A started line whose insert fails does not raise:
    /// New(), Next() and Last() stay on it with one validation error on its key control; Previous()
    /// and First() move on and the insert fails again at Close()
    /// (corpus:"IPF Tests").
    pub(super) fn leave_row(&mut self, st: &St, how: PageMethod) -> Result<Left, Signal> {
        let r = self.save_row(st);
        match r {
            Err(Signal::Error(e)) if st.borrow().draft && st.borrow().dirty => match how {
                PageMethod::New | PageMethod::Next | PageMethod::Last => {
                    let key_ctl = self.key_control(st);
                    let mut s = st.borrow_mut();
                    al_builtins::native::refuse_unpinned_text(&e, "The error list of a page row")?;
                    if !s.refused {
                        s.errors.push((key_ctl, e.message));
                        s.refused = true;
                    }
                    Ok(Left::Stay)
                }
                PageMethod::Previous | PageMethod::First => {
                    let fields = self.page_rec(st).borrow().fields.clone();
                    let mut s = st.borrow_mut();
                    s.pending = Some(fields.into_vec());
                    s.draft = false;
                    s.dirty = false;
                    Ok(Left::Go)
                }
                _ => Err(Signal::Error(e)),
            },
            Err(e) => Err(e),
            Ok(()) => Ok(Left::Go),
        }
    }

    /// The control bound to the first field of the primary key.
    pub(super) fn key_control(&self, st: &St) -> usize {
        if !self.has_source(st) {
            return 0;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let table = self.page_rec(st).borrow().table as usize;
        let key0 = engine.program.objects[table].table.as_ref().map(|t| t.keys[0][0]);
        page.controls
            .iter()
            .position(|c| matches!(c.binding, ir::Binding::Field(p) if Some(p) == key0))
            .unwrap_or(0)
    }

    /// xRec := Rec, the row as the client read it: no field of it is assumed.
    pub(super) fn set_xrec(&mut self, st: &St) {
        if !self.has_source(st) {
            return;
        }
        let fields = self.page_rec(st).borrow().fields.clone();
        self.set_xrec_fields(st, fields.into_vec());
        self.xrec_measured(st);
    }

    /// xRec holds `fields`: the row as it was read.
    pub(super) fn set_xrec_fields(&mut self, st: &St, fields: Vec<Value>) {
        if let Some(x) = self.page_xrec_record(st) {
            x.borrow_mut().fields = fields.into();
        }
    }

    pub(super) fn page_xrec_fields(&self, st: &St) -> Vec<Value> {
        self.page_xrec_record(st)
            .map_or_else(Vec::new, |x| x.borrow().fields.to_vec())
    }

    pub(crate) fn same_values(a: &[Value], b: &[Value]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(x, y)| same_value(x, y))
    }

    /// The positions of the fields that differ between two images of one table's record ([`Self::same_values`] per field).
    pub(super) fn differing_fields(a: &[Value], b: &[Value]) -> FieldSet {
        if a.len() != b.len() {
            return FieldSet::All;
        }
        let differs = |i: &usize| !Self::same_values(&a[*i..=*i], &b[*i..=*i]);
        FieldSet::Of((0..a.len()).filter(differs).collect())
    }

    /// Whether two images read from the store hold the same row (`value_codec::same_stored` per field).
    pub(super) fn same_stored_images(a: &[Value], b: &[Value]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(x, y)| value_codec::same_stored(x, y))
    }

    /// `same_values`, where a Blob of `rec` that no stream wrote since it was read counts as unchanged.
    pub(super) fn same_but_unwritten_blobs(rec: &[Value], xrec: &[Value]) -> bool {
        rec.len() == xrec.len()
            && rec.iter().zip(xrec).all(|(x, y)| match (x, y) {
                (Value::Blob(a), Value::Blob(_)) => !a.borrow().written,
                _ => same_value(x, y),
            })
    }

    /// The stored row with `rec`'s primary key, whatever the view says.
    pub(super) fn stored_row(&mut self, rec: &Rec) -> Result<Option<Vec<Value>>, Signal> {
        let table = self.table(rec)?;
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().filters.clear();
        let mut pk = table.primary_key(&rec.borrow().fields);
        self.ret_used = true;
        self.look_up_past_early_stored(
            table.object,
            |s| {
                Ok(match s.record_op(RecordOp::Get, &probe, &mut pk)? {
                    Value::Boolean(true) => Some(probe.borrow().fields.to_vec()),
                    _ => None,
                })
            },
            |row| table.primary_key(row),
        )
    }

    /// A new record on the page: xRec stays on the row the cursor was on, Rec starts from the table's
    /// defaults, OnNewRecord runs with BelowxRec true (corpus
    /// corpus:"ARPX Tests"/OpenNew_TableWithRows, corpus:"ARPX Tests"/OpenNew_EmptyTable), then the row is populated
    /// (the file header of corpus:"ONG Tests": OnAfterGetCurrRecord runs after OnNewRecord).
    pub(super) fn start_draft(&mut self, st: &St, keep_focus: bool) -> Result<(), Signal> {
        if !self.has_source(st) {
            return unsupported("a new record on a page without a source table");
        }
        {
            let mut s = st.borrow_mut();
            s.blank_after_empty_last = false;
            s.draft_from_open = false;
            s.draft_from_new = false;
        }
        let rec = self.page_rec(st);
        let part_xrec = if keep_focus { self.part_new_xrec(st)? } else { None };
        self.set_xrec(st);
        // A new line of a list starts below the last row the client holds: OnNewRecord sees that row as xRec, while the
        // insert sees the row the cursor was on (corpus:"W2 Below Tests"/NewInTheMiddle_CursorOnFirstRow_KeyBetween,
        // NewInTheMiddle_CursorOnMiddleRow_KeyBefore, NewTwice_InTheMiddle: xRec=30 at OnNewRecord, 10 at OnInsertRecord).
        // A list longer than its window first reads on to the end of the view (the new line goes after the last row).
        let block = keep_focus && self.grows_one_block(st)?;
        st.borrow_mut().window.by_last = false;
        let block_last = if block { self.grow_block_at_new(st)? } else { None };
        let reads_on = !block
            && {
                let s = st.borrow();
                keep_focus && s.host.is_none() && s.cursor == Cursor::Row && !s.draft && s.window.one_load_from_start()
            }
            && self.is_list(st)
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord");
        if reads_on {
            self.read_block_past_the_window(st, None)?;
        }
        let last_held = block_last.or_else(|| {
            let s = st.borrow();
            (keep_focus
                && s.host.is_none()
                && self.is_list(st)
                && s.cursor == Cursor::Row
                && !s.draft
                && s.window.from_start
                && s.window.short_or_whole())
            .then(|| s.window.last().map(|w| w.stored.clone()))
            .flatten()
        });
        // New() from the untouched placeholder line the cursor moved onto keeps the row above it as the lower neighbour and
        // burns one interval on the placeholder (corpus:"LT CD TestPage Leads"/Item59_EnumSubPageLink_NewLine:
        // Next() onto the blank line below 10000, New(), the typed line is 30000), as an empty grid does (see `auto_split_key`).
        let from_placeholder = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty && s.lower_key.is_some()
        };
        if from_placeholder {
            st.borrow_mut().split_burned = true;
        } else {
            self.note_lower_key(st)?;
            st.borrow_mut().split_burned = false;
        }
        self.split_view_check_at_new(st)?;
        st.borrow_mut().placeholder_line = false;
        // A list line started below a stored row: remember the row (see `PageState::after_new`).
        let anchor = (keep_focus && st.borrow().cursor == Cursor::Row && !st.borrow().draft)
            .then(|| rec.borrow().fields.to_vec());
        {
            let mut s = st.borrow_mut();
            s.after_new_by_update = anchor.is_some() && s.saved_by_update;
            s.saved_by_update = false;
            s.after_new = anchor;
            s.new_line_writes = None;
            s.new_line_record_writes = None;
        }
        let table = rec.borrow().table as usize;
        let fresh = self.initial_fields(table);
        rec.borrow_mut().fields = fresh;
        self.stamp_links_on_blank_line(st, part_xrec.as_ref())?;
        let engine = self.engine();
        let page = page_of(&engine, st);
        let first = page.controls.iter().position(|c| c.kind == ir::ControlKind::Field);
        let takes_focus = keep_focus && self.new_row_takes_focus(st);
        Self::failed_step_starts_draft(st);
        {
            let mut s = st.borrow_mut();
            s.cursor = if page.controls.iter().any(|c| c.kind == ir::ControlKind::Repeater) {
                Cursor::NewLine
            } else {
                Cursor::Row
            };
            s.draft = true;
            s.new_by_call = true;
            s.new_line_entry = NewLineEntry::Started;
            s.dirty = false;
            s.new_record_changed_line = false;
            s.blank_line_update_true = false;
            s.update_kept_line = false;
            s.refused = false;
            if !keep_focus {
                s.focus = first;
                s.focus_in_row = true;
            } else if takes_focus {
                // On a page that shows one row, the focused control stands in the new row (`new_row_focus.rs`).
                s.new_row_focus_was = Some(s.focus);
                s.focus = s.focus.or(first);
                s.focus_in_row = true;
            } else {
                // Focus stays on the control of the row the cursor left
                // (corpus:"TPBK Tests", List_NewRow_FocusStays...).
                s.focus_in_row = false;
            }
        }
        let existed = self.stored_row(&rec)?.is_some();
        st.borrow_mut().draft_stored = existed;
        st.borrow_mut().typed_before_key = false;
        if let Some(seen) = last_held.map(HeldXRec::read).or(part_xrec) {
            self.held_into_xrec(st, &seen);
        }
        st.borrow_mut().new_row_inserted_by_trigger = false;
        let stamped = rec.borrow().fields.clone();
        self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
        self.page_event(st, "onnewrecordevent", None, Some(true))?;
        st.borrow_mut().new_record_changed_line = !Self::same_values(&rec.borrow().fields, &stamped);
        st.borrow_mut().draft_start = Some(rec.borrow().fields.to_vec());
        self.leave_create_over_empty_part(st)?;
        st.borrow_mut().new_line_writes = Some(self.write_mark());
        st.borrow_mut().new_line_record_writes = Some(self.tx.write_log_mark());
        // A card opened with OpenNew whose OnNewRecord inserts the new row itself still holds it as a new row: the next write to
        // a field outside the key inserts it again (corpus:"LT CF Page Leads"/TryCloseNewCard, corpus:"LT CF Page Leads"/Card_OnNewRecordInserts_OpenNewSetClose, corpus:"LT CF Page Leads"/List_FlowFilterColumn_PageAndExtension
        // Card_OnNewRecordInserts_OpenNewSetClose: `OnInsertRecord:DOC1,Doc.OnInsert:DOC1` at SetValue). Only that shape is
        // pinned: a list, a part, a host of parts or New() on an open card is refused.
        if !existed && self.stored_row(&rec)?.is_some() {
            let pinned = {
                let s = st.borrow();
                s.test_opened_new && s.host.is_none() && s.parts.is_empty() && !s.modal && s.mode == PageMode::New
            } && self.is_card(st)
                && !self.is_request_page(st);
            if !pinned {
                return unsupported(
                    "OnNewRecord inserted the new row itself on a page other than a card opened with OpenNew (not pinned)",
                );
            }
            st.borrow_mut().new_row_inserted_by_trigger = true;
        }
        if st.borrow().host.is_none() {
            // xRec is the new record itself when the line becomes current (corpus:"LT PnG New Record":
            // HandedRecordNoFilters `AGCR(,)`). On a card too: OnNewRecord saw the last row, the key control's OnValidate sees
            // the new record (corpus:"TP Control OnValidate Error"/ControlOnValidate_AcceptsAValueItDoesNotRefuse:
            // page 9170 "Profile Card" confirms when `xRec."Profile ID" <> ''`, and real BC passes with no ConfirmHandler).
            self.set_xrec(st);
        } else if self.is_list(st)
            && st
                .borrow()
                .host
                .as_ref()
                .and_then(|(h, _)| h.upgrade())
                .is_some_and(|h| !self.is_list(&h))
        {
            // The same for a ListPart in a Document page: OnNewRecord sees the last row as xRec, OnAfterGetCurrRecord the blank new
            // row (pages/parts/QjPartPropagation.al:763 QJ_SubformSaveRecord_NewRow
            // `S.NEW(x=1 x.ln=10000) S.AGCR(0 r=0 x=0)`).
            self.set_xrec(st);
        } else if self.blank_xrec_on_list_host(st)? {
            if !Self::same_values(&rec.borrow().fields, &self.page_xrec_fields(st)) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::NewPartRowUpdate);
            }
            self.set_xrec(st);
        }
        // A new row nobody has saved raises OnAfterGetCurrRecord but no OnAfterGetRecord (corpus
        // corpus:"ALT Page Update New Row Test"/OpenNew_TraceIsOneOnAfterGetCurrRecord).
        self.populate_expressions(st)?;
        self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        // Page code that inserts the new row itself (a template step) hands the page the stored row.
        if !existed && !st.borrow().new_row_inserted_by_trigger && self.stored_row(&rec)?.is_some() {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
            drop(s);
            self.set_xrec(st);
        }
        Ok(())
    }

    /// Writes what the client holds for the current row: inserts a typed new record, modifies an
    /// edited one when a value really differs (corpus:"SVM Tests").
    /// Closing a page whose row was changed while ModifyAllowed is false raises `Page cannot be saved.` with the
    /// code TestWrapped and leaves the stored row alone (corpus:"LT Z Page Ext Props Tests":
    /// ZModifyAllowed_1 and _4, a list page opened for edit with one changed field).
    /// `keep_save_error`: the caller's close is one the Blob rule below leaves as it was, see `close_with`.
    pub(super) fn close_denied_modify(&mut self, st: &St, keep_save_error: bool) -> Result<(), Signal> {
        let (cursor, draft, dirty) = {
            let s = st.borrow();
            (s.cursor, s.draft, s.dirty)
        };
        if cursor == Cursor::None || !dirty || draft || !self.has_source(st) {
            return Ok(());
        }
        if !flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")? {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if Self::same_values(&rec.borrow().fields, &self.page_xrec_fields(st)) {
            return Ok(());
        }
        // A Blob no stream wrote is no change here either, as in `save_row_outcome`: a SetValue on a page variable, then OK of a
        // ListPlus in lookup mode answers LookupOK (corpus-pr2906:"LT SFL Tests"/Page_SetSelectionFilter_BaseShape_Validate_ShptRow_InvRow `result`).
        if !keep_save_error
            && self.unwritten_blob_close_measured(st)
            && Self::same_but_unwritten_blobs(&rec.borrow().fields, &self.page_xrec_fields(st))
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageUnwrittenBlobNoChangeOtherPage);
            return Ok(());
        }
        Err(error_code("Page cannot be saved.", "TestWrapped"))
    }

    /// The closes of page-unwritten-blob-no-change-other-page: these page types, while no SetValue changed a value of Rec (a
    /// value set back to the stored one is a change, and the close keeps the save error).
    fn unwritten_blob_close_measured(&self, st: &St) -> bool {
        use al_ir::PageType::*;
        let page_type = match self.page_type(st) {
            Some(
                Card | Document | List | ListPlus | Worksheet | NavigatePage | StandardDialog | ConfirmationDialog,
            ) => true,
            Some(Other(t)) => matches!(t.as_str(), "listpart" | "cardpart"),
            _ => false,
        };
        page_type && !st.borrow().set_value_changed_rec
    }

    /// The runs those closes were measured with: opened by the test, or a RunModal by a page variable or by id. A page run by
    /// `Page.Run`, a page the test trapped and a relation lookup keep the save error.
    pub(super) fn blob_close_run_measured(st: &St) -> bool {
        let s = st.borrow();
        match (s.modal, s.modal_run) {
            (true, ModalRun::Static | ModalRun::Variable) => true,
            (true, ModalRun::Other) => false,
            (false, _) => s.opened_by_test,
        }
    }

    /// Whether the built-in `action`, which swallows the save error, answers the same without the Blob rule: on a page the test
    /// opened it raises nothing (the cells read no more; that the page stays open is the runner's answer without the rule), and
    /// these page types close after the handler with the platform's own action, the one the handler invoked (`action`: as
    /// `close_action` names it).
    pub(super) fn save_error_changes_no_answer(&self, st: &St, action: &str) -> bool {
        use al_ir::PageType::*;
        let closes_after_handler = matches!(
            self.page_type(st),
            Some(Card | Document | ListPlus | NavigatePage | StandardDialog)
        );
        !st.borrow().modal || closes_after_handler && action == self.close_action(st, self.unattended_action(st))
    }

    /// A SetValue ended on the row that held `before`. The mark lives as long as `dirty`, which ends with the row (a read, a
    /// save, a new line): the first SetValue on a clean row starts it again, so nothing else has to clear it.
    pub(super) fn note_set_value(&self, st: &St, dirty_before: bool, before: &[Value]) {
        let changed = !Self::same_but_unwritten_blobs(&self.page_rec(st).borrow().fields, before);
        let mut s = st.borrow_mut();
        s.set_value_changed_rec = changed || (dirty_before && s.set_value_changed_rec);
        s.save_failed_beside_action = false;
        s.test_field_holds_actions = false;
    }

    pub(super) fn save_row(&mut self, st: &St) -> Result<(), Signal> {
        self.save_row_outcome(st).map(|_| ())
    }

    /// `save_row` before an action: it also stores a row that `save_row_by` otherwise leaves unsaved.
    pub(super) fn save_row_for_action(&mut self, st: &St) -> Result<(), Signal> {
        self.save_row_by(st, SaveStep::Action).map(|_| ())
    }

    /// `save_row`, with what it did to a stored row: `Some` when the page's own Modify of the row ran, after OnModifyRecord.
    pub(super) fn save_row_outcome(&mut self, st: &St) -> Result<Option<PageModify>, Signal> {
        self.save_row_by(st, SaveStep::Other)
    }

    pub(super) fn save_row_by(&mut self, st: &St, step: SaveStep) -> Result<Option<PageModify>, Signal> {
        self.early_store_ends(st);
        let (cursor, draft, dirty) = {
            let s = st.borrow();
            (s.cursor, s.draft, s.dirty)
        };
        if cursor == Cursor::None || !dirty || !self.has_source(st) {
            return Ok(None);
        }
        if Self::stores_nothing_after_swallow(st) {
            st.borrow_mut().dirty = false;
            return Ok(None);
        }
        // BC stores nothing typed on a line of a FactBoxes part whose Provider passes no row (`part_takes_no_line`).
        if self.part_takes_no_line(st) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ProviderEmptyShowsNoRow);
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
            s.dirty = false;
            return Ok(None);
        }
        if draft {
            return self.insert_draft(st).map(|()| None);
        }
        // BC shows what a SetValue wrote on a stored row of such a FactBox; Close and a move do not store it, an action of the
        // part or of the host does, also after a move that stayed on the row, so the edit stays pending
        // (corpus-pr3214:"RPM Create Part Typed Later"/S_F_SV, U_F_SV, V_F_NX, V_F_AC, V_F_HA, X_F_PRAC, X_F_FIAC).
        if step == SaveStep::Other && self.started_factbox(st) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        // A SetValue of the value already stored: an action saves the row all the same (pages/actions/
        // Y45SaveBeforeAction.al:371 Card_SetSameName_Action `pM old/old;...;eAM`), Close does not (handlers/
        // corpus:"SVM Tests" SetValue_WithTheSameValue_DoesNotRunOnModify). Other steps keep the Close rule.
        // The first call on a part saves it only when the value was changed and set back (`part_call_stores_pending.rs`).
        let saves_stored_values = {
            let mut s = st.borrow_mut();
            let held = std::mem::take(&mut s.set_value_held);
            let changed = std::mem::take(&mut s.set_value_changed);
            let inserted = std::mem::take(&mut s.inserted_row_unsaved);
            inserted
                || step == SaveStep::KeptEdit
                || (held && s.running_action.is_some())
                || (changed && s.part_call_saving.is_some())
        };
        if Self::same_values(&rec.borrow().fields, &self.page_xrec_fields(st)) && !saves_stored_values {
            st.borrow_mut().dirty = false;
            return Ok(None);
        }
        // A page with Editable = false and ModifyAllowed left true saves nothing for a Blob no stream wrote either: Tests-ERM
        // Sales Batch Document Posting (codeunit 134891) ReleaseSelectedQuotes and its siblings invoke Release on Sales Quotes,
        // Sales Order List, ... (Editable = false, a Work Description Blob), and the release must stay. The corpus pins this only
        // with ModifyAllowed = false as well (corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_Open, corpus:"LT RM Read Only Blob Tests"/RM_Plain_OpenView_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenEdit_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_OnlyMessage, corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenView_ReadStack, corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenEdit_ReadStack, corpus:"LT RM Read Only Blob Tests"/KeepMessageHandler), so the rest is an assumption.
        let modify_denied = flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")?;
        if !modify_denied
            && flag_denied(&self.engine(), st.borrow().object as usize, "Editable")?
            && Self::same_but_unwritten_blobs(&rec.borrow().fields, &self.page_xrec_fields(st))
        {
            al_builtins::assumptions::assume(
                al_builtins::assumptions::Assumption::PageUnwrittenBlobNoChangeNotEditable,
            );
            st.borrow_mut().dirty = false;
            return Ok(None);
        }
        // Only a close with a changed row on a page that does not allow modify is pinned (see `close_denied_modify`).
        if modify_denied {
            // A Blob no stream wrote is not a change, also after a CalcFields loaded what it holds: an action that changes nothing
            // runs no modify trigger and leaves the row alone (corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenEdit_Open, corpus:"LT RM Read Only Blob Tests"/RM_Blob_OpenView_OnlyMessage,
            // corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenView_ReadStack, corpus:"LT RM Read Only Blob Tests"/RM_Blob_WithValue_OpenEdit_ReadStack on a List; a table without a Blob corpus:"LT RM Read Only Blob Tests"/RM_Plain_OpenView_Open). Another page type is assumed (page-unwritten-blob-no-change-other-page).
            if Self::same_but_unwritten_blobs(&rec.borrow().fields, &self.page_xrec_fields(st)) {
                if !self.is_list_page(st) {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::PageUnwrittenBlobNoChangeOtherPage,
                    );
                }
                st.borrow_mut().dirty = false;
                return Ok(None);
            }
            // A row the page code stored itself (Rec.Modify) leaves nothing to save: no error, the page goes on with it
            // (testpage/Y61ModifyDeniedSave.al:164 G617a_Temp_NotEditable_DrillDownModify_ThenFirst, :281
            // G617a_Db_Editable_ActionModify).
            if self.row_stored_as_shown(st, &rec)? {
                return Ok(None);
            }
            // A row whose Blob an action wrote is not pinned (rp1_read_only_blob): refused as before.
            if rec
                .borrow()
                .fields
                .iter()
                .any(|v| matches!(v, Value::Blob(b) if b.borrow().written))
            {
                return unsupported(
                    "saving a changed row with a written Blob on a page whose ModifyAllowed is false, other than at Close (not pinned)",
                );
            }
            // The save a move or an action asks for is refused with `Page cannot be saved.`, code SaveAbort; `page_op` records it as the
            // last error and the step ends without moving. The change stays shown, nothing is stored, and Close raises nothing
            // later (corpus:"LT Y80 Modify Denied Tests" Y80_MD_{List,Card,Worksheet}_Set_{previous,first,last,new,
            // updatetrue,updatefalse,Set2_Next}, Y80_MD_Doc_HeaderSet_Next, Y80_MD_Doc_PartSet_PartNext and _PartLast; needs corpus
            // bump). corpus:"LT Y61 Modify Denied Save" pins the same for SetValue then Next, SaveRecord and Update(true) on a Card.
            {
                let mut s = st.borrow_mut();
                s.dirty = false;
                s.save_aborted = true;
            }
            return Err(error_code("Page cannot be saved.", "SaveAbort"));
        }
        let respells = self.page_respells_key(&rec)?;
        // corpus:"Test Page Trigger Events" (ModifyRecordEvent_RunsAfterThePagesOwnOnModifyRecordTrigger)
        let keep = self.with_modify_record_xrec(st, |s| s.page_trigger_answer(st, "onmodifyrecord", vec![]));
        let keep = keep.inspect_err(|_| self.note_page_trigger_failure(st))?;
        let answered_true = keep == Some(true);
        if keep == Some(false) {
            return Ok(None);
        }
        // An OnModifyRecordEvent subscriber that vetoes the save: the same edit is not saved again, neither after the action that
        // called SaveRecord nor at the TestPage.Close (corpus:"Test Page Trigger Events"/ModifyRecordEvent_AllowModifyFalse_LeavesTheRowUnwritten: the subscriber ran once, the
        // row is unchanged). Another edit saved after it is not pinned and refused.
        let vetoed = st.borrow().modify_vetoed.clone();
        if let Some(fields) = vetoed {
            if Self::same_values(&rec.borrow().fields, &fields) {
                st.borrow_mut().dirty = false;
                return Ok(None);
            }
            return unsupported("a page saves an edit after an OnModifyRecordEvent subscriber vetoed one (not pinned)");
        }
        let written = st.borrow().row_written_under_page.clone();
        if let Some(key) = written {
            if Self::same_key(&key, &self.row_key(&rec)?) {
                return unsupported(ROW_CHANGED_UNDER_PAGE);
            }
        }
        if !self.page_event(st, "onmodifyrecordevent", Some(true), None)? {
            st.borrow_mut().modify_vetoed = Some(rec.borrow().fields.to_vec());
            return Ok(None);
        }
        self.ret_used = false;
        // The page saves the row on fresh table globals: what an action set in them is gone (corpus
        // record/PWTableGlobals.al:408-431: OnModify reads Counter 0 though the action set 7).
        self.reset_table_globals(&rec)?;
        let changes_before = self.store.change_counter();
        let modified = self
            .modify_page_row(st, &rec, respells)
            .and_then(|_| self.send_insert_of_save(st, &rec));
        // The page keeps the row it read; when code behind it has changed that row since, whether the client has read it again
        // first is not pinned (no corpus page test reaches DB:RecordChanged), so the page's own save refuses rather than fails.
        if let Err(Signal::Error(e)) = &modified {
            if e.code == "DB:RecordChanged" {
                return unsupported(ROW_CHANGED_UNDER_PAGE);
            }
            // A changed row that is no longer stored (an asserterror rolled its insert back, code deleted it): real BC closes a
            // list in that state without an error (corpus:"LT BE Enum SetValue Tests"/QZ_NotBlankEnum_SetValueBlank_List
            // QZ_NotBlankEnum_SetValueBlank_List), but whether it writes the row is not pinned.
            let vetoed = match st.borrow().insert_vetoed_by_ext.clone() {
                Some(k) => Self::same_key(&k, &self.row_key(&rec)?),
                None => false,
            };
            if e.code == "DB:RecordNotFound" && !vetoed && self.typed_key_dropped_on_currpage_run(st)? {
                return Ok(None);
            }
            // In the save at the first call on a part, a row still stored means a trigger raised it (a Get of
            // another row): it is the save's own error (corpus PR 2213 NewHostTypedPartCallShapes.al Fail_*_NotFound). The same
            // holds at a TestPage.Close() (assumption `close-save-error-page-types`, GE_GetMissing_*) and in the save before an action
            // (`saves_before_action`). The line `save_part_line_at_close` modifies was never stored.
            let (saving, never_stored) = {
                let s = st.borrow();
                (
                    s.part_call_saving == Some(state::SavesAtPartCall::Host)
                        || s.close.saving
                        || self.saves_before_action(st),
                    s.close.saving && s.blank_line_update_true,
                )
            };
            let from_trigger = never_stored || saving && self.stored_row(&rec)?.is_some();
            if e.code == "DB:RecordNotFound" && !vetoed && !from_trigger && self.refill_drops_renamed_row(st)? {
                st.borrow_mut().dirty = false;
                return Ok(None);
            }
            if e.code == "DB:RecordNotFound" && !vetoed && !from_trigger {
                return unsupported(
                    "a page saves a changed row that is no longer stored (whether the client writes it is not pinned)",
                );
            }
        }
        if modified.is_err() {
            st.borrow_mut().save_failure_depth = Some(self.frames.len());
        }
        modified?;
        st.borrow_mut().dirty = false;
        self.set_xrec(st);
        self.marked_row_saved(st, &rec)?;
        Ok(Some(PageModify {
            answered_true,
            changes_before,
        }))
    }

    /// Whether `st` is a top-level Card or Document page: the host type of every new-row part pin (testpage/parts/
    /// corpus:"LT HO Outside Chain", a Card; corpus:"TP HX Hidden Ext Part" and corpus:"LT DL Tests", a Document).
    pub(super) fn top_card_or_document(&self, st: &St) -> bool {
        st.borrow().host.is_none()
            && matches!(
                self.engine.object_facts[st.borrow().object as usize].page_type,
                Some(al_ir::PageType::Card | al_ir::PageType::Document)
            )
    }

    /// Whether `part` is the single part of the Worksheet `host` and is the measured FactBox (pages/lifecycle/
    /// corpus:"PAG WorksheetDraftClo Tests"/CloseStoresWorksheetRowWithoutReadingEmptyPart, fixtures TestWorksheetDraftClose1Fixture*.al): a ListPart in the FactBoxes area without
    /// extension or subscriber, linked by one `field(...)` entry.
    fn worksheet_draft_factbox(&self, host: &St, part: &St) -> bool {
        let engine = self.engine();
        let host_state = host.borrow();
        let [(control, linked)] = host_state.parts.as_slice() else {
            return false;
        };
        let control = *control;
        let linked = Rc::ptr_eq(linked, part);
        drop(host_state);
        let ctl = &page_of(&engine, host).controls[control];
        linked
            && ctl.factbox
            && self.unextended_unsubscribed(part)
            && engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart"
            && ctl.part_link.as_ref().is_some_and(|link| {
                link.provider.is_none()
                    && link.view.is_none()
                    && matches!(link.entries.as_slice(), [ir::LinkEntry::Field(_, _)])
            })
    }

    /// Whether the test's calls on the Worksheet `st` since its OpenEdit are as measured (issue 7880): one or more SetValues,
    /// each ending without an error, then the running Close. The page opened on a row would have taken the first SetValue on
    /// that row, so a draft after these calls was started on the empty page.
    fn worksheet_draft_close_calls(st: &St) -> bool {
        Self::test_calls_all_succeeded(st).is_some_and(|calls| match calls.split_last() {
            Some((TestCall::Page(PageMethod::Close), writes)) => {
                !writes.is_empty() && writes.iter().all(|c| matches!(c, TestCall::Write(_)))
            }
            _ => false,
        })
    }

    /// Whether the Worksheet `st` shows no field control bound to a primary key field, as measured (issue 7880: Batch comes from
    /// OnNewRecord, the line number from AutoSplitKey, and the page shows neither), so no key can be typed.
    fn worksheet_shows_no_key_field(&self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let engine = self.engine();
        Ok(!page_of(&engine, st)
            .controls
            .iter()
            .any(|c| matches!(c.binding, ir::Binding::Field(f) if table.keys[0].contains(&f))))
    }

    /// Whether a SetValue typed the key of the new row: its key differs from the one it started with (`PageState::draft_start`,
    /// after the filters stamped it and OnNewRecord ran). False for a row `start_draft` did not start.
    pub(super) fn key_typed_since_draft_start(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(start) = st.borrow().draft_start.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let r = rec.borrow();
        Ok(table.keys[0]
            .iter()
            .any(|&k| !Self::same_values(std::slice::from_ref(&r.fields[k]), std::slice::from_ref(&start[k]))))
    }

    /// Close inserts a new host whose key was typed, over a part that shows no row, declares OnNewRecord or OnAfterGetCurrRecord
    /// and that the test never called: the part does not read again after the insert, so neither trigger runs (pages/parts/
    /// corpus:"LT DL Tests"/QH_EmptyPart_OpenNew_KeyTyped#'close' QH_EmptyPart_OpenNew_KeyTyped, a Document host with a list part, `close` =
    /// `[H.OnInsert:Q1]`; corpus:"LT HO Outside Chain"/Chain_FbShown_OpenNewTypeKey, a Card host with a CardPart
    /// whose link finds the inserted row, `closed` `docs=3 log=[]`, hidden or shown, with or without a Provider link: corpus:"LT HO Outside Chain"/Chain_FbHidden_OpenNewTypeKey#'closed', corpus:"LT HO Outside Chain"/Plain_FbHidden_OpenNewTypeKey#'closed',
    /// corpus:"LT HO Outside Chain"/Plain_FbShown_OpenNewTypeKey). Every pin is the row TestPage.OpenNew started (`PageState::draft_from_open`) on a top-level Card or Document page,
    /// with a key a SetValue typed: those parts, shown and hidden, are returned marked `quiet_at_close`, and the caller clears
    /// the mark. Any other such part is refused (a New() on an open host, another page type, a key the row started with). A part
    /// the test called or a typed line relinks as before.
    pub(super) fn quiet_parts_at_new_host_close(&mut self, st: &St) -> Result<Vec<St>, Signal> {
        {
            let s = st.borrow();
            if !(s.draft && s.dirty && s.host.is_none()) {
                return Ok(Vec::new());
            }
        }
        let parts: Vec<St> = Self::open_parts_with_hidden(st).into_iter().map(|(_, c)| c).collect();
        if parts.is_empty() {
            return Ok(Vec::new());
        }
        let rec = self.page_rec(st);
        let key_set = {
            let initial = self.initial_fields(rec.borrow().table as usize);
            let table = self.table(&rec)?;
            let r = rec.borrow();
            table.keys[0]
                .iter()
                .any(|&p| al_builtins::ops::compare(&r.fields[p], &initial[p]).ok() != Some(std::cmp::Ordering::Equal))
        };
        if !key_set {
            return Ok(Vec::new());
        }
        let pinned =
            st.borrow().draft_from_open && self.top_card_or_document(st) && self.key_typed_since_draft_start(st)?;
        // The measured Worksheet (corpus:"PAG WorksheetDraftClo Tests"/CloseStoresWorksheetRowWithoutReadingEmptyPart, fixtures TestWorksheetDraftClose1Fixture*.al):
        // opened by the test's own OpenEdit, the test's only
        // calls on it SetValues that succeeded and then Close (`worksheet_draft_close_calls`), so its line started on the empty
        // page (no OpenNew draft, no saved starting buffer), AutoSplitKey, DelayedInsert and MultipleNewLines, OnNewRecord,
        // no extension or subscriber, no key field shown, and one FactBox part (`worksheet_draft_factbox`).
        let worksheet = {
            let page = st.borrow();
            let engine = self.engine();
            let object = page.object as usize;
            page.test_open_edit()
                && !page.draft_from_open
                && page.draft_start.is_none()
                && engine.object_facts[object].page_type == Some(ir::PageType::Worksheet)
                && ["AutoSplitKey", "DelayedInsert", "MultipleNewLines"]
                    .iter()
                    .all(|name| {
                        effective_prop(&engine, object, name)
                            .is_ok_and(|value| value.is_some_and(|value| value.trim().eq_ignore_ascii_case("true")))
                    })
        };
        let worksheet = worksheet
            && self.unextended_unsubscribed(st)
            && self.declares(st, "onnewrecord")
            && Self::worksheet_draft_close_calls(st)
            && self.worksheet_shows_no_key_field(st)?;
        let mut quiet = Vec::new();
        for c in parts {
            let worksheet = worksheet && self.worksheet_draft_factbox(st, &c);
            if c.borrow().part_accessed || (c.borrow().draft && c.borrow().dirty) {
                continue;
            }
            let object = c.borrow().object as usize;
            let observes = ["onnewrecord", "onaftergetcurrrecord"]
                .iter()
                .any(|t| self.declares(&c, t))
                || ["onnewrecordevent", "onaftergetcurrrecordevent"]
                    .iter()
                    .any(|t| self.engine().events.is_subscribed(object, t));
            if observes && c.borrow().cursor != Cursor::Row && self.has_source(&c) {
                if !pinned && !worksheet {
                    return unsupported(
                        "closing a new host row while a part that shows no row declares OnNewRecord or OnAfterGetCurrRecord (BC runs neither, the relink does; not implemented)",
                    );
                }
                c.borrow_mut().quiet_at_close = true;
                quiet.push(c);
            }
        }
        Ok(quiet)
    }

    /// For a part whose whole view the client holds (`part_view_held`): whether the line was started below the view's last row.
    /// `None` when the client does not hold the whole view or holds no row.
    pub(super) fn part_line_started_at_view_end(&self, st: &St, anchor: &[Value]) -> Result<Option<bool>, Signal> {
        if !self.part_view_held(st) {
            return Ok(None);
        }
        let table = self.table(&self.page_rec(st))?;
        let key = table.primary_key(anchor);
        Ok(st.borrow().window.last().map(|w| Self::same_key(&w.key, &key)))
    }

    /// OnInsertRecord decides whether the typed record is inserted at all (corpus
    /// corpus:"TRT Tests"/OnInsertRecord_ReturningFalse_SuppressesTheInsert).
    /// `xrec_given`: `pages/part_insert_xrec.rs` set the xRec of this insert.
    pub(super) fn insert_draft_row(&mut self, st: &St, xrec_given: bool) -> Result<(), Signal> {
        // The insert the first call on a part without a link makes: its parts read nothing again (`pages/new_host_part_access.rs`;
        // corpus PR 2048 NewHostUnlinkedPart_TracedListPlus_PartVisible `[P.OnInsertRecord:;H.OnInsert:/;]`, no part trigger).
        let keeps_parts = std::mem::take(&mut self.pages.insert_keeps_parts);
        let before_insert = self.tx.write_log_mark();
        self.refuse_delayed_blank_not_blank_key(st)?;
        let rec = self.page_rec(st);
        // The new row holds no row version, also after the page stood on a stored row: a `Modify` in its `OnInsert` finds no
        // row, also with another row's SystemId assigned (corpus PR 2555, not yet pinned, `SidTriggerActs_Page*`).
        rec.borrow_mut().row_id = None;
        // A part line whose host is a new, unsaved record with a blank link key: BC saves the host first (its OnInsert numbers it)
        // and links the line to it. Which order the triggers run in, and what the line's key holds, are not pinned: refused.
        let host_unsaved = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, _)| h.upgrade())
            .is_some_and(|h| h.borrow().draft);
        if host_unsaved {
            let table = self.table(&rec)?;
            let blank_link = rec.borrow().filters.iter().any(|f| {
                table.keys[0].contains(&f.field)
                    && match &f.expr {
                        al_builtins::filter::FilterExpr::Eq(Value::Text(t) | Value::Code(t)) => t.is_empty(),
                        al_builtins::filter::FilterExpr::Range(
                            Some(Value::Text(a) | Value::Code(a)),
                            Some(Value::Text(b) | Value::Code(b)),
                        ) => a.is_empty() && b.is_empty(),
                        _ => false,
                    }
            });
            if blank_link {
                return unsupported(BLANK_LINK_PART_LINE);
            }
        }
        // BelowxRec is Yes for a row added with New() at the end, as it is for OnNewRecord (corpus
        // corpus:"Probe TestPage Contracts"/TestPage_SetValue_OfTheValueAlreadyHeld_StillRunsOnValidate, corpus:"Probe TestPage Contracts"/TestPage_New_AtTheEnd_PassesBelowxRecTrueToOnInsertRecord).
        // A row added in the middle is not pinned; it is given the same Yes as OnNewRecord gets.
        let anchor = st.borrow().after_new.clone();
        // In a part whose whole view the client holds, a line started below a row other than the last one (pages/
        // lt-qj-part-propagation/QjPartPropagation.al:3000 QN_PartDelayedOnly_NewTyped_ThenNew `D.INSR(0 a=7 x=3 x.ln=30000)` after
        // New() from row 30000 of two; :3106, :3212, :3318, :3424). From the last row the insert keeps the blank xRec (:925
        // QJ_SubformSaveRecord_NewRow `S.INSR(20000 r=5 x=0 x.ln=0)`).
        let anchor = match anchor {
            Some(a)
                if !xrec_given
                    && self.is_list(st)
                    && (st.borrow().host.is_none() || self.part_line_started_at_view_end(st, &a)? == Some(false)) =>
            {
                Some(a)
            }
            _ => None,
        };
        if let Some(anchor) = anchor {
            // The insert sees the row the line was started below as xRec (testpage/W2BelowXRec.al:NewInTheMiddle_*).
            self.set_xrec_fields(st, anchor);
        }
        // A line of a part is inserted while a stored host row may hold an edit of its own. The line goes in first, so the header's
        // OnModify sees it (testpart/ OkInvoke_HeaderOnModifySeesThePartRowSavedFirst); the host then reads its row again, because the
        // line's table code may have changed it, puts its own edit on top and saves (pages/record-changed-by-other-user/
        // corpus:"LT Chg Plain"/P182b_Plain_SaveRecordAction: `stored-after-line` is `descr=typed info=by line insert counter=1`, the
        // card shows `by line insert` and `1`). Only a stored host row is pinned; a new host row or one without a source stays as before.
        let host = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, _)| h.upgrade())
            .filter(|h| self.has_source(h) && !h.borrow().draft && h.borrow().cursor == Cursor::Row);
        // The AutoSplitKey number is assigned before OnInsertRecord, which sees it (pages/parts/
        // PartLineBeforeHostKey.al:612 `LP.OnInsertRecord:D2/20000 | L.OnInsert:D2/20000`, :551, :945; pages/
        // corpus:"LT BG Part Line All Versions"/BG_PartLine_EnteredBeforeHostKey_ThenKeyTyped_AllVersions).
        self.auto_split_key(st)?;
        let go = self.page_trigger_answer(st, "oninsertrecord", vec![Value::Boolean(true)])?;
        // A page extension's false answer: the row is not stored, and the page goes on as if it were: the next edit runs
        // OnModifyRecord and its save fails with DB:RecordNotFound (corpus:"LT UE Trigger Tests"
        // NewRow_FirstExtensionAnswersFalse: `log` ends `base.OnModifyRecord id=5 amount=7;...`, `try|code` DB:RecordNotFound).
        // Pinned for a list; another page type is refused.
        if go == Some(false) && self.pages.ext_vetoed {
            if !self.is_list(st) || st.borrow().host.is_some() {
                return unsupported(
                    "a page extension's OnInsertRecord answered false on a page that is not a top-level list (not pinned)",
                );
            }
            let key = self.row_key(&rec)?;
            {
                let mut s = st.borrow_mut();
                s.draft = false;
                s.dirty = false;
                s.cursor = Cursor::Row;
                s.insert_vetoed_by_ext = Some(key);
            }
            self.set_xrec(st);
            return Ok(());
        }
        if go == Some(false) && std::mem::take(&mut self.pages.named_false_insert) {
            // The page's own OnInsertRecord vetoed by its named return value, the insert of a SetValue: the SetValue raises
            // the filtered-view error and nothing is stored (corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueClose
            // False_Insert_OpenNewSetValueClose `end|text`, `log` `I N1 ; `).
            // What the page holds afterwards is not measured: every later call on it, Close too, is refused.
            {
                let mut s = st.borrow_mut();
                s.unpinned_state = Some(
                    "a card after its OnInsertRecord vetoed the insert by its named return value (not pinned)".into(),
                );
                s.unpinned_close = true;
            }
            return Err(view_filtered_error());
        }
        if go == Some(false) {
            // A trigger that inserted the row itself and answered false leaves the page on a stored row: its next edit is
            // a modify (as for a template step in `start_draft`). Pinned for a database table, in a card (OpenNew) and a list
            // (corpus:"LT OnInsertRecord False" Card_OpenNew_KeyThenField_OK, _Close, _KeyOnly_Close,
            // List_New_KeyThenField). Not pinned for a temporary source, as Base Application's Item Tracking Lines has
            // (assumption page-oninsertrecord-false-after-code-insert).
            if !st.borrow().draft_stored && self.stored_row(&rec)?.is_some() {
                if rec.borrow().temporary {
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::PageOnInsertRecordFalseAfterCodeInsert,
                    );
                }
                {
                    let mut s = st.borrow_mut();
                    s.draft = false;
                    s.dirty = false;
                    s.cursor = Cursor::Row;
                }
                self.pages.trigger_inserted_row = true;
                self.set_xrec(st);
            }
            return Ok(());
        }
        if !self.page_event(st, "oninsertrecordevent", Some(true), Some(true))? {
            return Ok(());
        }
        self.ret_used = false;
        // A duplicate Insert of the triggers waits as after a stored row's save (`save_at_part_call`; D_Card_NewDup_LinesValue,
        // E_Card_NewDup_LinesValue of corpus PR 2805).
        self.tx.immediate_errors = match st.borrow().part_call_saving {
            Some(_) => ImmediateErrors::OwnInsert(self.call_stack.len()),
            None => ImmediateErrors::All,
        };
        let inserted = self.insert_typed_card_row(st, &rec);
        self.tx.immediate_errors = ImmediateErrors::No;
        inserted?;
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.dirty = false;
            s.cursor = Cursor::Row;
        }
        self.set_xrec(st);
        // The inserted row is the current row: the next OnAfterGetCurrRecord sees it as xRec (corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSaveRecord
        // `L.AGCR(D1/30000|typed x=D1/30000)` after the typed line was saved before the host SetValue).
        st.borrow_mut().agcr_xrec = Some(rec.borrow().fields.to_vec());
        if let Some(host) = &host {
            let hrec = self.page_rec(host);
            if let Some(stored) = self.stored_row(&hrec)? {
                let typed = hrec.borrow().fields.clone();
                let before = self.page_xrec_fields(host);
                let mut merged = stored;
                let mut edited = false;
                for (i, v) in typed.iter().enumerate() {
                    if i < before.len() && !Self::same_values(std::slice::from_ref(v), std::slice::from_ref(&before[i]))
                    {
                        merged[i] = v.clone();
                        edited = true;
                    }
                }
                hrec.borrow_mut().fields = merged.into();
                if edited && host.borrow().dirty {
                    self.save_row(host)?;
                } else {
                    self.set_xrec(host);
                }
            }
        }
        // The parts of a new host row link to it once it is stored, with the number its OnInsert
        // gave it (corpus:"ONPL Tests").
        // That refill is a link change: a part that then has no row runs no CaptionClass expression (corpus:"LT QD CaptionClass Areas":
        // 1068-1100 QO_Doc_OpenNew `close = empty>0=No ... rest=`).
        // The insert the first call on a part without a link makes refills nothing (`keeps_parts`).
        if !keeps_parts
            && (!st.borrow().parts.is_empty() || st.borrow().hidden_parts.iter().any(|(_, c)| c.borrow().open))
        {
            let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
            for c in &parts {
                c.borrow_mut().field_captions_link_refill = true;
                if self.chain_part_in_factbox(c) {
                    c.borrow_mut().chain_refill = ChainRefill::Skipped;
                }
            }
            let r = self.sync_parts_of_stored_row(st, before_insert);
            for c in &parts {
                c.borrow_mut().field_captions_link_refill = false;
                if c.borrow().chain_refill == ChainRefill::Skipped {
                    c.borrow_mut().chain_refill = ChainRefill::AwaitingKey;
                }
            }
            r?;
        }
        // The trapped Card opened blank-linked parts on its draft. Once the insert and relink
        // succeed under an assigned key, later edits are on the saved host and its new links.
        if st.borrow().new_host_part_rows && self.trapped_card_with_linked_parts(st) {
            self.trapped_card_blank_part_saved(st)?;
            let table = self.table(&rec)?;
            let blank = table.primary_key(&self.initial_fields(table.object as usize));
            let saved = table.primary_key(&rec.borrow().fields);
            if !Self::same_key(&blank, &saved) {
                st.borrow_mut().new_host_part_rows = false;
            }
        }
        Ok(())
    }

    /// Focus moves to control `idx`. On a new record of a page that inserts as you go, moving from
    /// a control of that row to a non-key control inserts it (corpus
    /// the file header of corpus:"TPBK Tests" and its List_NewRow_Focus... arm: after New() the
    /// focus still sits on the old row's control).
    pub(super) fn activate(&mut self, st: &St, idx: usize, setting_value: bool) -> Result<(), Signal> {
        let (prev, in_row) = {
            let s = st.borrow();
            (s.focus, s.focus_in_row)
        };
        Self::focus_left_saved_control(st, idx);
        if setting_value {
            self.insert_document_before_variable_validation(st, idx, in_row && prev.is_some() && prev != Some(idx))?;
        }
        if prev == Some(idx) {
            return Ok(());
        }
        // An expression control is outside the key as well, in the shapes measured for it (decided on the focus before this).
        let inserts = setting_value
            && self.expr_set_value_case(st, idx)? == Some(super::expr_set_value::ExprSetValue::InsertsNewRow);
        let expression_inserts = inserts.then(|| self.refused_read(st, idx)).flatten();
        {
            let mut s = st.borrow_mut();
            s.focus = Some(idx);
            s.focus_in_row = true;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let delayed = engine.program.objects[object]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("DelayedInsert") && v.trim().eq_ignore_ascii_case("true"));
        let page = page_of(&engine, st);
        let leaves_for_non_key = match page.controls[idx].binding {
            ir::Binding::Field(pos) => {
                let table = self.page_rec(st).borrow().table as usize;
                in_row
                    && prev.is_some()
                    && !delayed
                    && !engine.program.objects[table]
                        .table
                        .as_ref()
                        .is_some_and(|t| t.keys[0].contains(&pos))
            }
            _ => expression_inserts.is_some(),
        };
        if st.borrow().draft
            && leaves_for_non_key
            && self
                .saves_nothing_at_close(st, super::close_save_failed::Route::TestClose)
                .is_none()
            && !self.insert_waits_for_close(st)
        {
            self.blank_key_host_activated(st, setting_value)?;
            let writes = self.write_mark();
            match (self.insert_draft(st), expression_inserts) {
                (Err(Signal::Error(e)), Some(refusal)) => {
                    return self.keep_failed_insert(st, e, self.write_mark() != writes, refusal);
                }
                (inserted, _) => inserted?,
            }
            self.inserted_outside_view(st, idx, setting_value)?;
        }
        Ok(())
    }
}

/// The TestValidation error a failed insert of the new row raises from SetValue: it names no field.
pub(in crate::pages) fn unnamed_validation_error(message: &str) -> Signal {
    error_code(
        format!("Validation error for Field: ,  Message = '{message}'"),
        "TestValidation",
    )
}

/// The error of an insert whose row the page cannot find in its view (corpus testpage/AoTests.al:467-487,
/// corpus:"PG6 RT Trigger Return"/False_Insert_OpenNewSetValueClose), and of a tree's refresh whose filter left the row out
/// (`validate_view_refresh.rs`).
pub(super) fn view_filtered_error() -> Signal {
    error_code(
        "Validation error for Field: ,  Message = 'The view is filtered, and the entry is outside the filter. Some actions may not work.'",
        "TestValidation",
    )
}

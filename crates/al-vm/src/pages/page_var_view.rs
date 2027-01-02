//! `SetTableView` and `SetRecord` on a Page variable: what the page takes of the record it is handed, and what
//! `SetSelectionFilter` hands back after the page closed, what a failed `RunModal` leaves of the variable, and the build of a
//! cleared variable's page at a setting.

use super::pinned_shape::{TestCall, capital_word, open_page_filters_then_find, table_code};
use super::platform_close::VariableForm;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::marks::Transfer;
use al_builtins::page_op::PageMethod;

/// The code of a table mismatch error that leaves an OnAction trigger through the test page's `Invoke`. Measured for the
/// mismatch errors of the `CurrPage` methods (corpus PR 3022): a reader of the code marks it.
pub(super) fn mismatch_leaving_on_action(e: &mut al_builtins::native::AlError) {
    let filters = e.exception == al_builtins::native::ExceptionKind::CopyAllFilters;
    if filters || e.code == "TableIdMismatch" {
        let code = if filters { "CSide" } else { "TableIdMismatch" };
        e.code = format!("TestWrapped:{code}");
        e.code_read_hit = Some(Assumption::OwnProcedureBesidePageMethod);
    }
}

/// Whether the error is a table mismatch of a page method, whose code a reader marks.
pub(super) fn marked_mismatch(e: &al_builtins::native::AlError) -> bool {
    e.code_read_hit == Some(Assumption::OwnProcedureBesidePageMethod)
}

/// The same error leaving a codeunit that `RunObject` started: its code there is not measured, so reading it is refused.
pub(super) fn mismatch_leaving_run_object(mut e: Box<al_builtins::native::AlError>) -> Signal {
    e.code = al_builtins::native::UNPINNED_ERROR.into();
    Signal::Error(e)
}

impl Session {
    /// The error of `SetTableView` with a record of another table, on a Card the test opened (corpus PR 3022): in OnOpenPage of
    /// each open mode (cells OpV, OpE, OpN), and in an action on a stored row after OpenView (cells E5_View:122, I2). Every
    /// other route keeps the view it is handed. BC raises there too after OpenEdit, on a new row, under Page.Run and after a
    /// mode switch (al-runner issue 12566). On a Page variable that never ran BC raises it as well (al-runner issue 12825).
    fn view_of_another_table(&mut self, st: &St, r: &Rec) -> Result<(), Signal> {
        let measured = {
            let s = st.borrow();
            let card = self.engine.object_facts[s.object as usize].page_type == Some(al_ir::PageType::Card);
            let on_stored_row = s.test_open_view() && s.cursor == Cursor::Row && !s.draft;
            card && s.opened_by_test
                && s.host.is_none()
                && !s.mode_switched_since_open
                && (self.innermost_trigger_is(st, TriggerKind::OpenPage)
                    || (on_stored_row && self.innermost_trigger_is(st, TriggerKind::Action)))
        };
        if !self.has_source(st) {
            return Ok(());
        }
        let under = if measured {
            Assumption::OwnProcedureBesidePageMethod
        } else if self.unopened_view_raises(st, r) {
            Assumption::PageVarSetRecordAfterTableview
        } else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if rec.borrow().table == r.borrow().table {
            return Ok(());
        }
        let (page, other) = (self.table(&rec)?.name.clone(), self.table(r)?.name.clone());
        assume(under);
        if under == Assumption::PageVarSetRecordAfterTableview {
            self.keep_view_of_other_table(&rec, r);
        }
        Err(Signal::Error(Box::new(al_builtins::native::AlError {
            message: format!(
                "Copying all filters at once can only be done between records that belong to the same table.\\\\Table: {page} <-- {other}\\\\Copy the necessary filters individually."
            ),
            code: "DB:Ok".into(),
            code_read_hit: Some(under),
            exception: al_builtins::native::ExceptionKind::CopyAllFilters,
            ..Default::default()
        })))
    }

    /// `P.SetTableView(Rec)` hands the page variable the view of Rec (filters and sorting) but not its position, so the page opens
    /// on its first row (corpus:"Test Modal New Row Line": ReEditable_LookupModeTrue_HasNoNewRowLine,
    /// Plain_LookupModeFalse_HasTheNewRowLine). The marks and MarkedOnly go with the view: the page shows only the marked rows, also
    /// for a temporary record and with no mark at all (corpus:"LT Y41 Page Var MarkedOnly"/WalkGoToR4OkHandler _Shown, corpus:"LT Y41 Page Var MarkedOnly"/PVM_SetTableView_MarkedOnly_SelectionAfter
    /// _FilterGroups, corpus:"LT Y41 Page Var MarkedOnly"/PVM_SetTableView_MarkedOnly_FilterGroups _NoMarks, corpus:"LT Y41 Page Var MarkedOnly"/PVM_SetRecord_MarkedOnly _TempRec).
    pub(super) fn page_var_set_table_view(&mut self, st: &St, r: &Rec) -> Result<Value, Signal> {
        // The first call on a variable that never ran builds the page, and its OnInit runs (al-runner issue 12825). Only
        // where that shows: an OnInit to run, or a Rec the other table's error needs. A built page keeps a login from
        // being imaged (`events.pages_with_instance`).
        if self.is_unopened_card(st)
            && (self.declares_or_ext_declares(st, "oninit") || self.unopened_view_raises(st, r))
        {
            self.construct_unopened(st)
                .inspect_err(|_| assume(Assumption::PageVarSetRecordAfterTableview))?;
        }
        self.view_of_another_table(st, r)?;
        self.build_next_form(st)?;
        self.note_kept_view(st, r);
        let copy = Rc::new(RefCell::new(r.borrow().working_copy()));
        // The view is no read of the buffer, and the buffer of the copy is replaced below.
        crate::records::handed_back::end(&mut copy.borrow_mut());
        copy.borrow_mut().crm_opened.into_new_record();
        // The view is its filters and sorting only: the rows of a temporary record stay with it (Item Tracking Summary is handed
        // `SetTableView(TempGlobalEntrySummary)` and then fills its own temporary Rec; the page must keep that Rec).
        copy.borrow_mut().temporary = false;
        copy.borrow_mut().temp_id = None;
        let table = copy.borrow().table as usize;
        // A record SetRecord handed the page earlier stays the position the page opens on: SetRecord gives the
        // position and SetTableView the filters (Microsoft's VendEntry-Apply Posted Entries calls both with the
        // same record and its page reads Rec in OnOpenPage). Pinned in either order, for a list and a card, with the record inside and
        // outside the view: corpus:"LT STV Tests" P157_List_SetRecordThenSetTableView_*,
        // P157_Card_SetRecordThenSetTableView, SF_List_SetRecordThenSetTableView_Run.
        let kept = st.borrow().set_record.clone();
        match kept {
            Some(k) if k.borrow().fields.len() == copy.borrow().fields.len() => {
                copy.borrow_mut().take_buffer(&k.borrow(), Transfer::PageRun);
            }
            _ => {
                let blank = self.initial_fields(table);
                let mut c = copy.borrow_mut();
                c.fields = blank;
                c.holds_own_insert = false;
            }
        }
        let mut s = st.borrow_mut();
        s.set_record = Some(copy);
        s.set_view = true;
        s.variable_runs.taken_by_trap = false;
        drop(s);
        self.seed_unopened_rec(st);
        Ok(Value::Null)
    }

    /// `P.RunModal()` on page variable `st`.
    pub(super) fn page_var_run_modal(&mut self, st: &St) -> Result<Value, Signal> {
        self.note_left_row_read(st);
        let asserted = self.run_modal_asserted();
        let mut s = st.borrow_mut();
        s.modal_run = ModalRun::Variable;
        s.run_asserted = asserted;
        let noted = s.selection_assumed.take().and_then(|_| s.selection.take());
        s.run_on_held_row = s.ran && s.cursor == Cursor::Row && !s.draft;
        drop(s);
        if let Some(fields) = noted {
            self.hold_noted_record(st, fields.into());
        }
        self.note_kept_run_modal(st);
        let handed_row = self.handed_by_set_record(st);
        let was_open = {
            let mut s = st.borrow_mut();
            // Only an open of this run counts: one that raises leaves it false.
            s.opened_on_no_row &= s.open;
            s.cleared_rec_pinned = false;
            s.open
        };
        let result = self.run_page_var(st, true);
        if !was_open && matches!(result, Err(Signal::Error(_))) {
            let no_row = !handed_row && st.borrow().opened_on_no_row && st.borrow().cursor != Cursor::Row;
            self.clear_failed_page_var(st);
            st.borrow_mut().opened_on_no_row = no_row;
        }
        result
    }

    /// The variable of a run that handed back another record than the row its page showed holds that record: the next run opens on
    /// it, and a blank one is no record it was handed (cells L2 of the matrix `record-after-close`, al-runner issue 12036).
    fn hold_noted_record(&mut self, st: &St, fields: al_builtins::record_fields::Fields) {
        let rec = self.page_rec(st);
        rec.borrow_mut().fields = fields;
        let blank = self
            .table(&rec)
            .is_ok_and(|t| Self::key_is_blank(&rec, &t).unwrap_or(false));
        if blank {
            let initial = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = initial;
        }
        let mut s = st.borrow_mut();
        s.run_on_held_row &= !blank;
        if let Some(view) = s.set_record.as_ref().filter(|_| s.set_view) {
            view.borrow_mut().fields = rec.borrow().fields.clone();
        }
    }

    /// `SetRecord(r)` after a cancelled run whose row had left the view: `GetRecord` hands back `r` then, not the noted record.
    /// On an open page it is the page's own `CurrPage.SetRecord`, noted for the close.
    pub(super) fn set_record_over_left_record(st: &St, r: &Rec) {
        let fields = || r.borrow().fields.clone().into_vec();
        let mut s = st.borrow_mut();
        if s.open {
            s.own_set_record.called(fields());
        } else if s.selection_assumed.is_some() {
            s.selection = Some(fields());
            s.selection_assumed = Some(EarlierRecord::Unknown);
        }
    }

    /// After a LookupOK the page variable holds the row the page closed on, and the next run of the variable opens on it; after
    /// OK it does not (corpus:"LT P106 Run Instance"/P106_Inst_RunModal_LookupMode, P106_Inst_RunModal_List). The filters an
    /// earlier `SetTableView` gave stay with the variable, on assumption `modal-builtin-ok-cancel-shapes`: the next run flags.
    pub(super) fn hold_row_after_lookup_ok(&mut self, st: &St) {
        let slot = self.engine.program.objects[st.borrow().object as usize].rec_slot;
        let (Some(inst), Some(slot)) = (st.borrow().instance.clone(), slot) else {
            return;
        };
        let Value::Record(src) = inst.borrow().globals[slot].clone() else {
            return;
        };
        let view = st.borrow().set_record.clone().filter(|_| st.borrow().set_view);
        if let Some(view) = view.filter(|v| !v.borrow().filters.is_empty()) {
            RecordState::copy_buffer(&view, &src, Transfer::PageGetRecord);
            crate::records::handed_back::mark(&mut view.borrow_mut());
            return;
        }
        // The row `GetRecord` hands out after `LookupOK`.
        let mut copy = src.borrow().transfer(Transfer::PageGetRecord);
        copy.filters.clear();
        st.borrow_mut().set_record = Some(Rc::new(RefCell::new(copy)));
        st.borrow_mut().variable_runs.record_of_lookup_ok = true;
    }

    /// Whether `SetRecord` handed the Page variable a record; `SetTableView` alone keeps a blank one beside its view.
    pub(super) fn handed_by_set_record(&mut self, st: &St) -> bool {
        let Some(handed) = st.borrow().set_record.clone() else {
            return false;
        };
        // Not `is_blank_row`: it calls no record of a table with a Blob field blank.
        let initial = self.initial_fields(handed.borrow().table as usize);
        !Self::same_stored_images(&handed.borrow().fields, &initial)
    }

    /// The `RunModal` whose handler closed the page with `TestPage.Close()` leaves `Rec` blank and without filters. For a
    /// Page variable's Card without OnInit and with a `Rec` that is not temporary, a procedure reads those blank field
    /// values after the error cleared the variable too
    /// (corpus:"LT BL Unopened CurrPage"/Update_Then_RunModal_Card_HandlerCloses `rec-after-close`), so such a read passes no
    /// assumption ([`Self::note_cleared_call`]).
    pub(super) fn blank_rec_after_close_in_handler(&mut self, st: &St) {
        let object = st.borrow().object as usize;
        let pinned = self.engine.object_facts[object].page_type_lower() == "card"
            && st.borrow().modal_run == ModalRun::Variable
            && !self.declares_or_ext_declares(st, "oninit");
        st.borrow_mut().cleared_rec_pinned = false;
        let Some(inst) = st.borrow().instance.clone() else {
            return;
        };
        if let Some(slot) = self.engine.program.objects[object].rec_slot
            && let Value::Record(r) = inst.borrow().globals[slot].clone()
        {
            let initial = self.initial_fields(r.borrow().table as usize);
            let mut r = r.borrow_mut();
            st.borrow_mut().cleared_rec_pinned = pinned && !r.temporary;
            r.fields = initial;
            r.filters.clear();
        }
    }

    /// A `RunModal` of the Page variable ended in an error: the variable starts again as a declared one, with no instance, no
    /// setting, no view and no row, and keeps its handle (assumption `modal-handler-error-close-outside-lookup`). The state notes
    /// it (`cleared_by_error`), and a later statement that reads the variable passes the assumption ([`Self::note_cleared_read`]).
    fn clear_failed_page_var(&mut self, st: &St) {
        if st.borrow().open {
            self.mark_closed(st);
        }
        let mut fresh = PageState::closed(st.borrow().object);
        fresh.cleared_by_error = true;
        fresh.cleared_rec_pinned = st.borrow().cleared_rec_pinned;
        fresh.variable_runs = st.borrow().variable_runs.after_error();
        *st.borrow_mut() = fresh;
    }

    /// A setting of a variable whose form is gone (an error cleared it, or a run released it), and a read of its LookupMode,
    /// Caption or Editable, makes the next form first: OnInit runs before the setting applies, and the setting wins. The
    /// assumption is the one that took the form, passed by [`Self::construct_page`]. `SetRecord`, `GetRecord` and
    /// `SetSelectionFilter` build the page themselves.
    pub(super) fn build_next_form(&mut self, st: &St) -> Result<(), Signal> {
        let cleared = st.borrow().cleared_by_error && self.declares_or_ext_declares(st, "oninit");
        self.note_unpinned_next_use(st);
        if cleared || self.is_released(st) {
            self.construct_page(st)?;
        }
        Ok(())
    }

    /// Of the next uses of a released variable the corpus measures a procedure call and a `Run()`
    /// (corpus:"W2 Init Tests"/PageVariable_RunThenGetter, PageVariable_RunTwice). Every other use comes here before it
    /// makes the next form, or before it applies to the variable, and runs under the assumption (corpus PR 2701).
    pub(crate) fn note_unpinned_next_use(&self, st: &St) {
        self.note_left_row_read(st);
        self.note_released_use(st);
    }

    /// A use of variable `st` after a run released its form.
    pub(super) fn note_released_use(&self, st: &St) {
        if self.is_released(st) {
            assume(Assumption::DialogCloseRefused);
        }
    }

    /// A run released the form of the variable (`platform_close.rs`) and nothing has used it since.
    pub(super) fn is_released(&self, st: &St) -> bool {
        matches!(st.borrow().variable_form, VariableForm::Released(_))
    }

    /// A statement reads what the Page variable holds: a setting, a global of the page or of an extension, the row, or all of it
    /// for a run. On a variable an error cleared ([`Self::clear_failed_page_var`]) that answer is the assumption's.
    pub(crate) fn note_cleared_read(&self, st: &St) {
        if st.borrow().cleared_by_error {
            assume(Assumption::ModalHandlerErrorCloseOutsideLookup);
        }
    }

    /// The page a `P.Proc()` of routine `routine` of `object` runs on.
    pub(crate) fn construct_for_call(
        &mut self,
        st: &St,
        object: usize,
        routine: usize,
    ) -> Result<Rc<RefCell<al_builtins::value::Instance>>, Signal> {
        let instance = self.construct_page(st)?;
        self.note_left_row_read(st);
        self.note_cleared_call(st, object, routine);
        Ok(instance)
    }

    /// `P.Proc()` of routine `routine` of `object` on a variable an error cleared: a routine that names no global but `CurrPage` and calls on nothing reads
    /// nothing the clear changed; the settings it reads through `CurrPage` pass [`Self::note_cleared_read`] themselves. Where
    /// the blank `Rec` is pinned ([`Self::blank_rec_after_close_in_handler`]), reading its field values is that too, and so
    /// is `Rec.GetFilters()` on a page without `SourceTableView`, whose blank `Rec` has no filter.
    fn note_cleared_call(&self, st: &St, object: usize, routine: usize) {
        if !st.borrow().cleared_by_error {
            return;
        }
        let curr_page = page_of(&self.engine, st).curr_page_slot;
        // Rec as the clear left it, where that is pinned: nothing has run the variable or handed it a row or a view since.
        let pinned_rec = {
            let s = st.borrow();
            (s.cleared_rec_pinned && !s.ran && s.set_record.is_none() && !s.set_view)
                .then(|| self.engine.program.objects[s.object as usize].rec_slot)
                .flatten()
        };
        let own = object == st.borrow().object as usize;
        let body = self.engine.program.objects[object].routines[routine].body.stmts();
        let properties = &self.engine.program.objects[object].properties;
        let viewed = properties
            .iter()
            .any(|(k, _)| k.eq_ignore_ascii_case("sourcetableview"));
        let read = own
            .then(|| globals_mentioned(body, pinned_rec, pinned_rec.filter(|_| !viewed)))
            .flatten();
        if read.is_none_or(|slots| slots.iter().any(|&slot| slot != curr_page)) {
            self.note_cleared_read(st);
        }
    }

    /// `Page.Caption` on a page variable whose page is not open, also after a run
    /// (corpus:"LT CapOpen Tests"/P187_SecondRun_Reassigned assigns between two runs). A read answers the page's own
    /// caption (Edit Dimension Set Entries.SetFormCaption reads it before Dimension Management runs the page), under 1031 the
    /// caption in force (`page_caption_read`).
    /// `None`: the rule of an open page answers.
    pub(super) fn closed_page_caption(&mut self, st: &St, args: &[Value]) -> Result<Option<Value>, Signal> {
        if st.borrow().open {
            return Ok(None);
        }
        let Some(assigned) = args.first() else {
            self.build_next_form(st)?;
            self.note_cleared_read(st);
            return Ok(Some(Value::Text(self.page_caption_read(st).into())));
        };
        let Some(text) = al_builtins::native::text_of(assigned) else {
            return Ok(None);
        };
        self.build_next_form(st)?;
        st.borrow_mut().assign_caption(text.to_string(), true);
        Ok(Some(Value::Null))
    }

    /// `P.LookupMode` of a Page variable.
    pub(super) fn page_var_lookup_mode(&mut self, st: &St) -> Result<Value, Signal> {
        self.build_next_form(st)?;
        self.note_cleared_read(st);
        let s = st.borrow();
        // The list a variable control's relation lookup opened answers No, although it closes with LookupOK or
        // LookupCancel (assumption lookup-variable-control; corpus PR 2881 LookupRelationVariable.al,
        // TestField_Lookup_CardVariableOkFirstRow_WritesIt `lookup=No`).
        Ok(Value::Boolean(
            s.lookup && s.relation_origin != Some(super::relation_lookup_close::RelationOrigin::Variable),
        ))
    }

    /// `P.Editable` of a Page variable whose page is not open: `Editable(x)` presets what a run opens with
    /// (`take_editable_preset`), `Editable()` reads it, else the page's own `Editable` property
    /// (corpus:"PW Page Editable Probe"/ViewPage_EditableTrueBeforeRunModal, EditablePage_CurrPageEditableInTriggers: a page
    /// with `Editable = false` reads No before it runs).
    pub(super) fn page_var_editable(&mut self, st: &St, args: &[Value]) -> Result<Value, Signal> {
        if let Some(v) = args.first() {
            let on = al_builtins::ops::truthy(v)?;
            self.build_next_form(st)?;
            let mut s = st.borrow_mut();
            s.editable_preset = Some(on);
            s.variable_preset = Some(on);
            return Ok(Value::Null);
        }
        self.build_next_form(st)?;
        self.note_cleared_read(st);
        let own = !self.says_editable_false(st);
        let s = st.borrow();
        let now = s.editable_preset.unwrap_or(own);
        // A run took the value (assumption trap-page-editable-preset).
        if now != s.variable_preset.unwrap_or(own) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TrapPageEditablePreset);
        }
        Ok(Value::Boolean(now))
    }

    /// `P.SetRecord(Rec)` hands the page variable the record it shows when it runs (corpus:"TSR Tests").
    pub(super) fn page_var_set_record(&mut self, st: &St, r: &Rec) -> Result<Value, Signal> {
        self.page_var_set_record_marked_only(st, r)?;
        crate::records::handed_back::note_read(r);
        Self::set_record_over_left_record(st, r);
        self.note_unpinned_next_use(st);
        // A call on a Page variable that never ran constructs the page, and its OnInit runs then
        // (corpus:"LT PgVar Tests"/PageVar_MethodCallBeforeRun `afterSetRecord = I`).
        if !st.borrow().typed_handler && !st.borrow().open {
            self.construct_page(st)?;
        }
        // Inside a Page-typed modal handler the page holds the record already
        // (corpus:"PS Modal Typed Probe": GetRecord answers the record SetRecord handed).
        if st.borrow().typed_handler && self.has_source(st) {
            let rec = self.page_rec(st);
            al_builtins::value::RecordState::copy_buffer(&rec, r, Transfer::PageSetRecord);
            st.borrow_mut().handler_set_record = true;
            return Ok(Value::Null);
        }
        st.borrow_mut().row_handed = true;
        if st.borrow().set_view {
            // The view is from before a trapped run: SetRecord finds the variable without it.
            self.drop_what_the_trap_took(st);
        }
        st.borrow_mut().variable_runs.taken_by_trap = false;
        let closed = !st.borrow().open && st.borrow().closed_by.is_some();
        st.borrow_mut().set_record_after_close |= closed;
        let kept = st.borrow().set_record.clone().filter(|_| st.borrow().set_view);
        if let Some(view) = kept.filter(|v| v.borrow().table == r.borrow().table) {
            al_builtins::value::RecordState::copy_buffer(&view, r, Transfer::PageSetRecord);
            self.seed_unopened_row(st);
            return Ok(Value::Null);
        }
        let copy = Self::record_for_a_page_variable(r);
        let mut s = st.borrow_mut();
        s.set_record = Some(copy);
        s.set_view = false;
        s.variable_runs.record_of_lookup_ok = false;
        drop(s);
        self.assume_released_row(st, true);
        self.seed_unopened_rec(st);
        Ok(Value::Null)
    }

    /// `P.SetRecord(Rec)` with a record whose MarkedOnly is on hands the page neither the marks nor MarkedOnly: the page shows all
    /// rows and stands on Rec's row (ui-handlers/Y41PageVarMarkedOnly.al:240 PVM_SetRecord_MarkedOnly, a record
    /// without filters, before any SetTableView). Inside a Page-typed handler, after a SetTableView and with filters on the record
    /// it is not pinned.
    pub(super) fn page_var_set_record_marked_only(&self, st: &St, r: &Rec) -> Result<(), Signal> {
        let r = r.borrow();
        let s = st.borrow();
        if r.marked_only && (s.typed_handler || s.set_view || !r.filters.is_empty()) {
            return unsupported(
                "SetRecord on a Page variable with a record whose MarkedOnly is on, in a handler, after SetTableView or with filters (not pinned)",
            );
        }
        Ok(())
    }

    /// The copy SetRecord keeps of a record on MarkedOnly drops the marks and MarkedOnly ([`Self::page_var_set_record_marked_only`]).
    pub(super) fn without_marked_only(copy: &Rec) {
        let mut c = copy.borrow_mut();
        if c.marked_only {
            c.marks.clear();
            c.marked_only = false;
        }
    }

    /// `P.SetSelectionFilter(Sel)` of a Page variable whose page SetTableView handed a record on MarkedOnly, after the page closed
    /// with LookupOK on one of the rows: Sel gets the marked set, not the row (the page's filters, marks and MarkedOnly; `Marked:
    /// Yes, Group: 1`, count 2), pinned for a Sel without filters or marks by ui-handlers/Y41PageVarMarkedOnly.al:158
    /// PVM_SetTableView_MarkedOnly_SelectionAfter and :186 _FilterGroups (`Marked: Yes`: the group-2 and OR filters of the view are
    /// not shown in group 0). Answers false when the page or Sel is not of that kind; another closing action is refused.
    pub(super) fn selection_of_a_closed_marked_only_page(&mut self, st: &St, dst: &Rec) -> Result<bool, Signal> {
        // Every SetSelectionFilter of a record comes here first: a variable a failed RunModal cleared stands on no row, the
        // kept page on its rows.
        self.note_cleared_read(st);
        let (closed, set_view, result) = {
            let s = st.borrow();
            (!s.open && s.instance.is_some(), s.set_view, s.result.clone())
        };
        if !closed || !set_view || !self.has_source(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if !rec.borrow().marked_only || Rc::ptr_eq(&rec, dst) {
            return Ok(false);
        }
        let plain = {
            let d = dst.borrow();
            d.filters.is_empty() && d.marks.is_empty() && !d.marked_only
        };
        if !plain || result.as_deref() != Some("LookupOK") {
            return unsupported(
                "Page.SetSelectionFilter of a page shown on MarkedOnly, into a record with filters or marks or after another action than LookupOK (not pinned)",
            );
        }
        let r = rec.borrow();
        let mut d = dst.borrow_mut();
        if d.table != r.table {
            // The caller raises the table mismatch (corpus PR 3022, cell MkO).
            return Ok(false);
        }
        d.filters.assign(r.filters.clone());
        d.filter_generation.bump();
        d.marks = r.marks.clone();
        d.marked_only = true;
        Ok(true)
    }

    /// A Page variable whose Page-typed ModalPageHandler called SetRecord, after the run: SetSelectionFilter hands the key filter on
    /// that row as on a row the page stands on, after LookupOK and LookupCancel, and replaces the record's filters, group 2 too
    /// (ui-handlers/Y41SelectionAfterClose.al:198 G401_PageVar_HandlerSetRecord_LookupOK `Id: 3`, count 1, :221
    /// _FilterGroup2View, corpus:"LT Y41 Sel After Close"/G401_PageVar_HandlerSetRecord_FilterGroup2View _Cancel).
    pub(super) fn closed_on_handler_set_record(&self, st: &St) -> bool {
        let s = st.borrow();
        s.handler_set_record && !s.open && !s.typed_handler && s.host.is_none()
    }

    /// The blank new row of a list opened with OpenNew: SetSelectionFilter in OnAfterGetCurrRecord hands the filter on the blank
    /// key, `Id: 0` and a count of 0 (ui-handlers/Y41SelectionAfterClose.al:309 G401_OpenNew_List_NoView).
    pub(super) fn on_open_new_row(&self, st: &St) -> bool {
        let s = st.borrow();
        s.open && s.draft && s.mode == PageMode::New && s.host.is_none() && self.is_list(st)
    }

    /// Whether `src` holds the initial values of its table in every field (the blank record).
    pub(super) fn is_blank_row(&mut self, src: &Rec) -> bool {
        let initial = self.initial_fields(src.borrow().table as usize);
        let s = src.borrow();
        s.fields.len() == initial.len()
            && s.fields
                .iter()
                .zip(&initial)
                .all(|(a, b)| al_builtins::ops::compare(a, b).ok() == Some(std::cmp::Ordering::Equal))
    }

    /// The new line of an editable list of its own, with the blank key (OnNewRecord may have filled other fields): SetSelectionFilter
    /// hands the filter on the blank key, `Id: 0` and a count of 0, and marks nothing, whether the list opened on the new line because its
    /// view has no row or Next moved past the last row onto it (corpus:"LT Y61 Sel Composite"/G612_EditableList_NewLine_OnNewRecordFills_NoRow
    /// G612_EditableList_NewLine_OnNewRecordFills_NoRow, corpus:"LT Y61 Sel Composite"/G612_EditableList_NewLine_OnNewRecordFills_Rows _Rows, corpus:"LT Y61 Sel Composite"/G612_EditableList_NewLine_NoOnNewRecord_NoRow, a List with
    /// DelayedInsert run from a Page variable whose Rec a procedure filtered).
    pub(super) fn on_list_new_line_blank_key(&mut self, st: &St, src: &Rec) -> Result<bool, Signal> {
        let on_line = {
            let s = st.borrow();
            s.open && s.draft && s.cursor == Cursor::NewLine && s.host.is_none()
        };
        if !on_line || !self.is_list(st) {
            return Ok(false);
        }
        let table = self.table(src)?;
        let initial = self.initial_fields(src.borrow().table as usize);
        let blank_key: Vec<Value> = table.keys[0].iter().map(|&f| initial[f].clone()).collect();
        Ok(Self::same_key(&self.row_key(src)?, &blank_key))
    }

    /// A Card or NavigatePage over a temporary table that SetRecord of a Page variable handed a record and that has no row: GetRecord
    /// after the run hands back what its Rec holds, the blank row with what an action assigned (pages/lt-y61-page-probes/
    /// corpus:"LT Y61 Stored Rec To Temp Card"/G617b_SetRecord_RunModal_Agree `getrecord` = `//Yes`, corpus:"LT Y61 Stored Rec To Temp Card"/G617b_SetRecord_RunModal_Ok _Ok `//No`, corpus:"LT Y61 Stored Rec To Temp Card"/G617b_NavigatePage_SetRecord_RunModal_Agree
    /// G617b_NavigatePage_SetRecord_RunModal_Agree `//Yes`).
    pub(super) fn empty_temp_card_by_set_record(&mut self, st: &St, src: &Rec) -> Result<bool, Signal> {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        if !src.borrow().temporary
            || st.borrow().set_record.is_none()
            || !matches!(page_type, Some(al_ir::PageType::Card | al_ir::PageType::NavigatePage))
        {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(src.borrow().working_copy()));
        probe.borrow_mut().filters.clear();
        self.ret_used = true;
        Ok(matches!(
            self.record_op(al_builtins::record_op::RecordOp::IsEmpty, &probe, &mut [])?,
            Value::Boolean(true)
        ))
    }

    /// A fresh destination, or one holding just the blank-key filter of an earlier selection
    /// (corpus:"LT HPSF Tests": `rec-before=Id: 0/0`).
    pub(super) fn plain_no_row_selection_destination(&self, dst: &Rec, initial: &[Value]) -> Result<bool, Signal> {
        let table = self.table(dst)?;
        let destination = dst.borrow();
        let key = &table.keys[0];
        Ok(destination.marks.is_empty()
            && !destination.marked_only
            && destination.filters.iter().all(|filter| {
                key.len() == 1
                    && filter.field == key[0]
                    && match &filter.expr {
                        al_builtins::filter::FilterExpr::Eq(value) => {
                            al_builtins::ops::compare(value, &initial[filter.field]).is_ok_and(|order| order.is_eq())
                        }
                        al_builtins::filter::FilterExpr::Range(Some(a), Some(b)) => {
                            let expected = &initial[filter.field];
                            al_builtins::ops::compare(a, expected).is_ok_and(|order| order.is_eq())
                                && al_builtins::ops::compare(b, expected).is_ok_and(|order| order.is_eq())
                        }
                        _ => false,
                    }
            }))
    }

    /// An action on the empty modal Worksheet of pages/currpage/SelectionFilterNoRow.al:346
    /// (Page_SetSelectionFilter_EmptyModalWorksheet_FiltersDefaultKey, page 67999) selects the default key: the selection
    /// filters the primary key on its blank value and finds nothing. Every fact required: the page ran by a statement
    /// `Page.RunModal(Page::X)` without a record and without its return value used, under a typed modal handler that invokes
    /// an action, the only call the handler made on the page so far, and no selection answered on the page before (the action
    /// makes one); a Worksheet on no row that declares OnOpenPage and no
    /// other trigger, no property but the plain ones, DelayedInsert = true and InsertAllowed = false, with no page extension
    /// and no event subscriber; its table "ALT Shape 06" (corpus:table:"ALT Shape 06") declares no code and has
    /// no table extension and no event subscriber; OnOpenPage is `open_page_filters_then_find`; Rec is stored and holds only
    /// OnOpenPage's `SetRange` of one `capital_word` Text value on a field outside its one-field Integer primary key, in filter group 2; the
    /// view is empty and no stored row has the blank key (the test stores Id 1, HIDDEN); the destination record is fresh:
    /// its initial fields, no filter, filter group 0, the primary key, ascending.
    pub(super) fn empty_modal_worksheet_selection(
        &mut self,
        st: &St,
        src: &Rec,
        dst: &Rec,
        initial: &[Value],
    ) -> Result<bool, Signal> {
        let object = {
            let page = st.borrow();
            if !page.open
                || !page.modal
                || page.modal_run != ModalRun::Static
                || page.lookup
                || page.statement_run
                || page.field_run
                || page.running_action.is_none()
                || page.host.is_some()
                || page.cursor != Cursor::None
                || page.empty_selection_given
            {
                return Ok(false);
            }
            page.object as usize
        };
        if !self.declares(st, "onopenpage")
            || !self.page_declares_within(st, &["onopenpage"], &["delayedinsert", "insertallowed"])
            || !open_page_filters_then_find(&self.engine.program, object, page_of(&self.engine, st))
            || Self::test_calls(st).as_deref() != Some(&[TestCall::Other(PageMethod::Invoke)])
        {
            return Ok(false);
        }
        let facts = &self.engine.object_facts[object];
        let delayed = self.engine.program.objects[object]
            .properties
            .iter()
            .any(|(key, value)| key.eq_ignore_ascii_case("DelayedInsert") && value.trim().eq_ignore_ascii_case("true"));
        if facts.page_type != Some(ir::PageType::Worksheet)
            || !delayed
            || self.ui_state.page_handler_depth == 0
            || !flag_denied(&self.engine, object, "InsertAllowed")?
            || table_code(&self.engine, src.borrow().table as usize) != Some((Vec::new(), false))
        {
            return Ok(false);
        }
        let source = src.borrow();
        let destination = dst.borrow();
        let fresh = destination.key == 0
            && destination.adhoc.is_none()
            && destination.ascending
            && destination.field_descending == 0
            && destination.fields.len() == initial.len()
            && destination
                .fields
                .iter()
                .zip(initial)
                .all(|(a, b)| al_builtins::ops::compare(a, b).is_ok_and(|order| order.is_eq()));
        if source.temporary
            || destination.temporary
            || !fresh
            || !destination.filters.is_empty()
            || destination.filter_group != 0
            || source.filter_group != 0
            || source.marked_only
            || !source.marks.is_empty()
        {
            return Ok(false);
        }
        let [filter] = source.filters.as_slice() else {
            return Ok(false);
        };
        let table = self.table(src)?;
        let key = &table.keys[0];
        let exact_text = match &filter.expr {
            al_builtins::filter::FilterExpr::Range(Some(Value::Text(lower)), Some(Value::Text(upper))) => {
                capital_word(lower) && lower == upper
            }
            _ => false,
        };
        if filter.group != 2
            || key.len() != 1
            || key.contains(&filter.field)
            || !matches!(initial[key[0]], Value::Integer(0))
            || !exact_text
            || !Self::same_key(&table.primary_key(&source.fields), &table.primary_key(initial))
        {
            return Ok(false);
        }
        let blank_key = al_builtins::filter::FieldFilter::new(
            key[0],
            al_builtins::filter::FilterExpr::Eq(initial[key[0]].clone()),
            0,
        );
        drop(source);
        drop(destination);
        Ok(self.view_row_count(st)? == 0 && self.stored_rows_passing(src, vec![blank_key])? == 0)
    }

    /// A TestPage whose own filter shows no row of a table that has rows hands the record that filter
    /// (corpus:"LT SSN Tests"/TestPage_FilteredToNothing: the page filter
    /// `Id: 99` on key field Id, `Count` 0, `Id: 99`). Only that shape (one range of one value on the first key
    /// field, a record without filters or marks) is pinned.
    pub(super) fn selection_of_a_test_page_filtered_to_nothing(
        &mut self,
        st: &St,
        src: &Rec,
        dst: &Rec,
    ) -> Result<bool, Signal> {
        let t = self.table(dst)?;
        let page_filters = src.borrow().filters.clone();
        let single_key_value = page_filters.len() == 1
            && page_filters[0].field == t.keys[0][0]
            && match &page_filters[0].expr {
                al_builtins::filter::FilterExpr::Eq(_) => true,
                al_builtins::filter::FilterExpr::Range(Some(a), Some(b)) => {
                    al_builtins::ops::compare(a, b).ok() == Some(std::cmp::Ordering::Equal)
                }
                _ => false,
            };
        if single_key_value
            && st.borrow().open
            && dst.borrow().filters.is_empty()
            && dst.borrow().marks.is_empty()
            && !dst.borrow().marked_only
        {
            let mut d = dst.borrow_mut();
            d.filters.assign(page_filters);
            d.filter_generation.bump();
            return Ok(true);
        }
        Ok(false)
    }
}

/// The global slots `body` mentions in a read or hands on by reference; `None` when it calls on. For the record global
/// `fields_of` a read of a field's value is no mention, and an assignment into it is one. `GetFilters()` of the record
/// global `filters_of` is no mention.
fn globals_mentioned(
    body: &[al_ir::Stmt],
    fields_of: Option<usize>,
    filters_of: Option<usize>,
) -> Option<std::collections::BTreeSet<usize>> {
    use al_builtins::builtin_id::BuiltinId;
    use al_ir::{Arg, Expr, Place};
    const GET_FILTERS: BuiltinId = BuiltinId::must("Record.GetFilters#1");
    fn root(p: &Place) -> Option<Option<usize>> {
        match p {
            Place::Local(_) => Some(None),
            Place::Global(n) => Some(Some(*n)),
            Place::BaseGlobal(_) | Place::ExtGlobal(..) => None,
            Place::Index(inner, _) | Place::Field(inner, _) | Place::RecGlobal(inner, ..) => root(inner),
        }
    }
    let mut read = std::collections::BTreeSet::new();
    let mut calls = false;
    let mut assigned_record = false;
    al_ir::types::stmt_assigns(body, &mut |p, _| {
        assigned_record |= fields_of.is_some() && root(p) == Some(fields_of);
    });
    al_ir::types::for_each_expr_post(body, &mut |e| {
        let mut note = |p: &Place| match root(p) {
            Some(slot) => read.extend(slot),
            None => calls = true,
        };
        match e {
            Expr::Load(Place::Field(inner, _)) if matches!(**inner, Place::Global(n) if Some(n) == fields_of) => {}
            Expr::Load(p) => note(p),
            Expr::Builtin { id, receiver, args, .. }
                if *id == GET_FILTERS
                    && args.is_empty()
                    && matches!(receiver.as_deref(), Some(Arg::Ref(Place::Global(n))) if Some(*n) == filters_of) => {}
            Expr::Call { .. } | Expr::InterfaceCall { .. } | Expr::ThisInstance | Expr::BaseInstance => calls = true,
            _ => al_ir::types::expr_refs(e, &mut note),
        }
    });
    if assigned_record {
        read.extend(fields_of);
    }
    (!calls).then_some(read)
}

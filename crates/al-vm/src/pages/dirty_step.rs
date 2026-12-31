//! The edit a TestPage holds is saved before the next step (corpus probe pages/actions/
//! corpus:"LT Y45 Save Before Action", file header lines 7-26, measured on BC 27.5, 28.5 and 29.0): an action, a RunObject codeunit or
//! page, Next, Previous, GoToRecord, GoToKey, OK and Close each save the dirty row first (OnModifyRecord, OnBeforeModifyEvent,
//! OnModify, OnAfterModifyEvent), then run.
//!
//! What the client saves before the next step (an action, a RunObject, a part's New) and a page that
//! holds a failed save or a refused entry (corpus pages/actions). An action on a new row of a Card or
//! Document page with parts whose key a SetValue typed is refused
//! (`refuse_action_on_new_host_with_parts`). Entry points: `save_before_action`, `test_page_op_held`,
//! `test_control_op_held`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::AlError;
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// A RunObject action on a top-level page whose row holds an edit: the row is saved first and nothing is read before the
    /// target runs (Y45SaveBeforeAction.al:98 Card_SetName_RunObjectCodeunit `step` `pM ...;eAM db=new/1;cu H1 rec=new/1
    /// db=new/1`, :128 Card_SetName_RunObjectPage `peek open f=H1 db=new/1`, :431 and :461 the same on a List, :670 on a
    /// Document page, :1596 Card_New_CodeThenName_RunObjectCodeunit on the row a SetValue inserted).
    /// What is saved before action control `idx` of page `st` runs, besides the page's own edit (which the action path saves
    /// in the shape each page needs). A part saves its own row first, as it always did (corpus
    /// testpage/TestPageAutoSplitKey_Tests.al:TestPage_ActionInvoke_OnANewSubpageRow_*), so nothing is read again before the
    /// action (Y45SaveBeforeAction.al:847 Doc_SetLine_LineAction `lpM...;lM ...;lact 10000 rec=new`); a part action saves the
    /// host's edit before that (:700 Doc_SetName_LineAction, :1015 CardPart_SetName_LineAction `pM ...;eAM db=new/1;lact 10000
    /// ... head=new/1`). A host action saves the edit or new line of each part first (:817 Doc_SetLine_Action, :1045
    /// CardPart_SetLine_Action `lpM ...;lM ...;R H1;act H1 ... l1=new`, :1748 Doc_Existing_NewLine_Action, :1778
    /// CardPart_Existing_NewLine_Action `lpI 30000 nl;eBIL nl;lI ...;R H1;act`).
    pub(super) fn save_before_action(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        self.refuse_action_on_new_host_with_parts(st)?;
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        if let Some(host) = host {
            self.early_store_ends(&host);
            if host.borrow().open && host.borrow().dirty && !host.borrow().draft && host.borrow().cursor == Cursor::Row
            {
                // A host whose save fails: the part action still runs (:1473 Doc_ModifyError_LineAction `pM boom/old;...;tM
                // boom/old db=old/1;lact 10000 rec=a db=a head=old/1`).
                let depth = self.frames.len();
                host.borrow_mut().save_failure_depth = None;
                let saved = self.save_row(&host);
                self.hold_failed_save(&host, depth, saved)?;
            }
            return self.save_row(st);
        }
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        for part in parts {
            if part.borrow().open && part.borrow().dirty {
                let new_line = part.borrow().draft;
                self.save_row(&part)?;
                let inserted = new_line && !part.borrow().draft && part.borrow().cursor == Cursor::Row;
                part.borrow_mut().inserted_before_host_action = inserted;
            }
        }
        // A host with a part linked by field(filter(...)) saves its edit before the action, and the part reads its rows once, at
        // the action's CurrPage.Update (corpus:"LT Y37 LF Tests"/LT_C311_Link_ValueChangedOnPage
        // `update log` `LP.c B2 ...` once, `rows after update` B1,B2, and after a reopen).
        let engine = self.engine();
        let filter_linked = page_of(&engine, st).controls.iter().any(|c| {
            c.part_link
                .as_ref()
                .is_some_and(|l| l.entries.iter().any(|e| matches!(e, ir::LinkEntry::FieldFilter(..))))
        });
        let edited = {
            let s = st.borrow();
            s.open && s.dirty && !s.draft && s.cursor == Cursor::Row
        };
        if filter_linked && edited && self.has_source(st) {
            self.save_row(st)?;
        }
        self.save_delayed_card_before_action(st, idx)?;
        self.save_before_run_object(st, idx)
    }

    /// SetValue on a control bound to a page variable saves the row the page holds an edit of first, then validates (inside the
    /// repeater on a page that has one); a control bound to a field of Rec saves nothing (al-runner issue 6629; corpus pages/actions/
    /// Y45SaveBeforeAction.al NextField_*, pinned since corpus 2c42c8aa, the same on BC 27.5, 28.5, 29.0: :2051 NextField_Worksheet_NameThenPageVar
    /// `set act` `pM new/old db=old/1;eBM new t=Yes db=old/1;tM new/old db=old/1;eAM db=new/1;pvAct rec=new/1 db=new/1`, the
    /// same on a Card :2206, a List :2356, a Document header :2445 and after GoToRecord :2534; :2085 NameThenRecField `set qty`
    /// `vQty 5;pvQty 5 db=old/1`). A new row is inserted first (:2603 NextField_Card_New_CodePageVarName `pI N1 ;eBI N1
    /// t=Yes;tI N1  db=none;pvAct rec=/0 db=/0`), a part saves its own line (:2704 NextField_Part_DescThenPageVar `lpM new/a
    /// db=a/1;lM new/a db=a/1;lpvAct rec=new/1 db=new/1 head=old/1`, :2883 NextField_Part_New_DescThenPageVar `lpI 30000 x;lI
    /// 30000 x db=none;lpvAct`).
    pub(super) fn save_before_page_var_validate(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        st.borrow_mut().rec_before_var_validate = None;
        self.save_before_page_var_validate_row(st, idx)?;
        // What the control's OnValidate writes into Rec in code is part of the row's edit (`after_validate_rows`).
        let engine = self.engine();
        let var_bound = matches!(
            page_of(&engine, st).controls[idx].binding,
            ir::Binding::Var(_) | ir::Binding::BaseVar(_)
        );
        let on_row = {
            let s = st.borrow();
            s.open && !s.draft && s.cursor == Cursor::Row
        };
        // Pinned inside the repeater of a Worksheet or List and on a Card; a page variable in a header group outside the
        // repeater moves Rec to other rows (the journal batch switch above), which is no edit.
        let has_repeater = page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Repeater);
        if var_bound && on_row && (!has_repeater || self.in_repeater(st, idx)) && self.has_source(st) {
            let fields = self.page_rec(st).borrow().fields.clone();
            st.borrow_mut().rec_before_var_validate = Some(fields.into_vec());
        }
        Ok(())
    }

    /// After a control validated: the row CurrPage.SaveRecord stored becomes xRec, and a change a page variable control's
    /// OnValidate made to Rec in code marks the row edited, so the next page variable SetValue, an action, Next or Close saves
    /// it (corpus:"LT Y65 Code Change Next Field"/Y65_Worksheet_Reporter_NameSecretActivate,
    /// corpus:"LT Y65 Code Change Next Field"/Y65_Worksheet_SecretOnlyThenActivate _SecretOnlyThenActivate, corpus:"LT Y65 Code Change Next Field"/Y65_Worksheet_SecretThenAction _SecretThenAction, corpus:"LT Y65 Code Change Next Field"/Y65_Worksheet_SecretThenClose _SecretThenClose, corpus:"LT Y65 Code Change Next Field"/Y65_Worksheet_SecretThenNext _SecretThenNext, corpus:"LT Y65 Code Change Next Field"/Y65_Card_NameSecretActivate Card, corpus:"LT Y65 Code Change Next Field"/Y65_List_NameSecretActivate List;
    /// writer Y65's corpus branch, assumption page-var-validate-code-change-saved until the pin).
    pub(super) fn after_validate_rows(&mut self, st: &St) {
        let pending_xrec = st.borrow_mut().xrec_after_validate.take();
        if let Some(fields) = pending_xrec {
            self.set_xrec_fields(st, fields);
        }
        let Some(before) = st.borrow_mut().rec_before_var_validate.take() else {
            return;
        };
        let on_row = {
            let s = st.borrow();
            s.open && !s.draft && s.cursor == Cursor::Row
        };
        let rec = self.page_rec(st);
        // A Rec moved to another row (its key changed) is no edit of the row.
        let Ok(key) = self.table(&rec).map(|t| t.keys[0].clone()) else {
            return;
        };
        let now = rec.borrow().fields.clone();
        let same_row = key.iter().all(|&k| Self::same_values(&now[k..=k], &before[k..=k]));
        if on_row && same_row && !Self::same_values(&now, &before) {
            st.borrow_mut().dirty = true;
        }
    }

    /// Before an action reads the row of a page that holds an edit again (it asks for that refresh here): a top-level page
    /// without row triggers saves the row first; the read clears the edit, which was lost before (corpus:"LT Y65 Code Change Next Field"/Y65_Worksheet_SecretThenAction
    /// Y65_Worksheet_SecretThenAction, corpus:"LT Y65 Code Change Next Field"/Y65_Card_TableTriggerChangeThenAction `peek db ... cnt=7`; writer Y65's corpus branch,
    /// assumption page-var-validate-code-change-saved until the pin; the save before an action is pinned for pages with row
    /// triggers by corpus:"LT Y45 Save Before Action", file header lines 7-26).
    pub(super) fn save_edit_before_action_read(&mut self, st: &St) -> Result<(), Signal> {
        let edited = {
            let s = st.borrow();
            s.open && s.dirty && !s.draft && s.cursor == Cursor::Row && s.host.is_none()
        };
        if edited && self.has_source(st) {
            // A page that declares no part, with a row trigger that reaches here (the shapes `action_invoke` pins save on their own paths):
            // the reporter of al-runner issue 8342 measured on BC 29.1 that a Worksheet without parts with OnAfterGetCurrRecord
            // alone saves the edit before the action runs, where this path saved nothing. Not pinned: refused. A page that declares
            // a part (shown or hidden), with a row trigger, keeps the earlier path, which saves nothing here (not pinned either).
            let row_trigger = self.declares(st, "onaftergetrecord") || self.declares(st, "onaftergetcurrrecord");
            let declares_part = page_of(&self.engine(), st)
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::Part);
            if row_trigger && !declares_part {
                return unsupported(
                    "an action on a row edited through the TestPage, on a page with a row trigger whose save before the action is not pinned",
                );
            }
            if !row_trigger {
                self.save_row(st)?;
            }
        }
        // The refresh the action asks for reads the row again.
        st.borrow_mut().refresh.ask_after_action();
        Ok(())
    }

    fn save_before_page_var_validate_row(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let engine = self.engine();
        if !matches!(
            page_of(&engine, st).controls[idx].binding,
            ir::Binding::Var(_) | ir::Binding::BaseVar(_)
        ) {
            return Ok(());
        }
        // The request page of a report saves nothing first: the row typed before stays an edit until the close
        // (corpus:"LT Y80 RX Tests" Y80_RX_SetBoth_OK `setnum log` empty).
        if self.is_request_page(st) {
            return Ok(());
        }
        // A page variable outside the repeater of a page that has one (a journal's batch field in a header group) saves
        // nothing first: its OnValidate runs, then its CurrPage.SaveRecord saves (pages/journal-batch-switch/
        // corpus:"LT Y17 JB Tests"/UpdWs_BatchSwitch_AfterEdit `validate log` `V:start 20000;M:B1/20000;...`).
        let has_repeater = page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Repeater);
        if has_repeater && !self.in_repeater(st, idx) {
            return Ok(());
        }
        let (open, dirty, draft, row) = {
            let s = st.borrow();
            (s.open, s.dirty, s.draft, s.cursor != Cursor::None)
        };
        if !open || !dirty || !row || !self.has_source(st) {
            return Ok(());
        }
        if draft {
            let object = st.borrow().object as usize;
            let delayed = engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("DelayedInsert") && v.trim().eq_ignore_ascii_case("true"));
            // A new row of a DelayedInsert ListPart on a Document host is not saved first: the control's OnValidate runs on the
            // typed row, and a CurrPage.Update() in it inserts the row (corpus:"PG NV New Row Page Variable"/Delayed_NewRow_RecordFieldsThenVariableWithUpdate
            // Delayed_NewRow_RecordFieldsThenVariableWithUpdate `V-UPD 0 | T-V 0 1 | INS 0 1`; corpus:"PG NV New Row Page Variable"/Delayed_NewRow_RecordFieldThenVariableNoUpdate without the update the row
            // is inserted at Close; the same with AutoSplitKey corpus:"PG NV New Row Page Variable"/DelayedSplit_NewRow_RecordFieldsThenVariableWithUpdate and PopulateAllFields corpus:"PG NV New Row Page Variable"/DelayedSplitPop_NewRow_RecordFieldsThenVariableWithUpdate).
            if delayed && self.new_row_part_pinned(st) {
                return Ok(());
            }
            if delayed || st.borrow().typed_before_key {
                return unsupported(
                    "SetValue on a page variable control of a new row typed before its key or on a DelayedInsert page (whether the row is inserted first is not pinned)",
                );
            }
        } else if Self::same_values(&self.page_rec(st).borrow().fields, &self.page_xrec_fields(st)) {
            // A stored row of a ListPart on a Document host set to the values it holds is not saved first, as an untouched one
            // (corpus:"PG NV New Row Page Variable"/Plain_StoredRow_SameValueThenVariableWithUpdate `V-UPD 10000 | T-V 10000 2 | MOD 10000 2`,
            // the same with DelayedInsert corpus:"PG NV New Row Page Variable"/Delayed_StoredRow_SameValueThenVariableWithUpdate, AutoSplitKey corpus:"PG NV New Row Page Variable"/Split_StoredRow_SameValueThenVariableWithUpdate, both corpus:"PG NV New Row Page Variable"/DelayedSplit_StoredRow_SameValueThenVariableWithUpdate and PopulateAllFields corpus:"PG NV New Row Page Variable"/DelayedSplitPop_StoredRow_SameValueThenVariableWithUpdate).
            if self.new_row_part_pinned(st) {
                return Ok(());
            }
            return unsupported(
                "SetValue on a page variable control of a row set to the values it holds (whether the row is saved first is not pinned)",
            );
        }
        match self.save_row(st) {
            Err(Signal::Error(_)) => {
                unsupported("an error while the row is saved before a page variable control validates (not pinned)")
            }
            other => other,
        }
    }

    fn save_before_run_object(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let engine = self.engine();
        let run_object = page_of(&engine, st).controls[idx].run_object.as_ref().map(|r| r.kind);
        if !matches!(run_object, Some(ir::RunKind::Codeunit | ir::RunKind::Page)) {
            return Ok(());
        }
        let edited = {
            let s = st.borrow();
            s.host.is_none() && s.open && s.dirty && !s.draft && s.cursor == Cursor::Row
        };
        if !edited || !self.has_source(st) {
            return Ok(());
        }
        self.save_row(st)?;
        st.borrow_mut().saved_before_run_object = run_object == Some(ir::RunKind::Codeunit);
        Ok(())
    }

    /// The page the client saves for: the page itself, or the host of a part.
    pub(super) fn top_page(st: &St) -> St {
        st.borrow()
            .host
            .as_ref()
            .and_then(|(h, _)| h.upgrade())
            .unwrap_or_else(|| st.clone())
    }

    /// The page at the root of `st`'s page tree: the page itself when it is no part, else the host above every level of parts.
    pub(super) fn root_page(st: &St) -> St {
        let mut top = st.clone();
        loop {
            let host = top.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
            let Some(host) = host else { break };
            top = host;
        }
        top
    }

    /// A save the client made before a step, at call depth `depth`, that failed with an AL error of the table's OnModify: no
    /// error reaches the test, GetLastErrorText holds it and the page counts one validation error on no control
    /// (Y45SaveBeforeAction.al:1808 Card_ModifyError_Action_PageState `last error` `Modify refused for boom.`, `page errors` 1,
    /// :1190 Card_ModifyError_Action `errors name` 0, `db after step` old/1, `page name` boom). Another error passes through.
    fn hold_failed_save(&mut self, st: &St, depth: usize, r: Result<(), Signal>) -> Result<(), Signal> {
        match r {
            Err(Signal::Error(e)) if e.code == "Dialog" && st.borrow().save_failure_depth == Some(depth) => {
                self.hold_save_error(st, *e)
            }
            other => other,
        }
    }

    /// The save of `st` before its own action failed with `e`: one validation error, and the action does not run. After a TestField
    /// error the edit waits for the close, which saves it (CS_T21, CS_P21, CS_S21, LS_T21, CS_E21); after another one nothing saves it.
    fn hold_save_error(&mut self, st: &St, e: AlError) -> Result<(), Signal> {
        {
            let mut s = st.borrow_mut();
            let left_for_close = e.code == "TestField";
            s.save_failed = !left_for_close;
            s.save_failed_beside_action = left_for_close;
            s.test_field_holds_actions = left_for_close;
            s.errors.push((usize::MAX, e.message.clone()));
        }
        self.hold_error(e)
    }

    /// Whether `code` is the error of a request page the modify code ran before any row was written. BC runs that request page
    /// (cells RR_N_S_nowrite and RR_H_S_nowrite); the runner stops there, because the page's own Modify counts as a write. The error
    /// is then not the save's and nothing holds it.
    pub(super) fn stopped_before_any_write(&self, code: &str) -> bool {
        self.pages.stopped_before_any_write && code == "DB:Ok"
    }

    /// Whether the action of `st` that is invoked holds every error of the save before it, whatever raised it (assumption
    /// `testpage-row-reread`, cells CS_, LS_ and DS_). Measured on a Card, a List and a Document page the test opened. Other pages
    /// hold an Error() of the modify code only.
    pub(super) fn holds_every_save_error(&self, st: &St) -> bool {
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        !st.borrow().modal
            && matches!(
                page_type,
                Some(al_ir::PageType::Card | al_ir::PageType::List | al_ir::PageType::Document)
            )
    }

    /// Whether the client's save of `st` before an action runs now, in which every error counts as the save's own.
    pub(super) fn saves_before_action(&self, st: &St) -> bool {
        st.borrow().save_before_action_depth == Some(self.frames.len())
    }

    /// OnModifyRecord of the page or of its extension failed in the save before an action: held as an error of the table's modify
    /// code (CS_P10, CS_P15, CS_E01, CS_E15).
    pub(super) fn note_page_trigger_failure(&self, st: &St) {
        if self.saves_before_action(st) {
            assume(Assumption::TestPageRowReread);
            st.borrow_mut().save_failure_depth = Some(self.frames.len());
        }
    }

    /// The duplicate Insert an OnAfterModify subscriber left waiting comes out in the save before an action, not at the action's
    /// first read (CS_S10, CO_S10).
    pub(super) fn send_insert_of_save(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        if !self.saves_before_action(st) {
            return Ok(());
        }
        let table = self.table(rec)?;
        self.raise_deferred_insert_of(&table, rec)
    }

    /// A top-level Card or List whose table's OnValidate refused the last entry (SetValue raised TestValidation): an action
    /// and Next run nothing and raise nothing, Next answers No (Y45SaveBeforeAction.al:1296 Card_ValidateError_Action and :1427
    /// List_ValidateError_Action `step` empty, :1342 Card_ValidateError_Next `next` No).
    fn refused_entry_held(&self, st: &St) -> bool {
        let s = st.borrow();
        s.host.is_none() && s.dirty && !s.trigger_errors.is_empty() && !s.errors.is_empty()
    }

    /// `TestPage.*` with the rules above in front. The page notes the call (`note_test_call`), so a rule pinned for one
    /// scenario knows what the test did since the page opened.
    pub(super) fn test_page_op_held(&mut self, method: PageOp, st: &St, args: &mut [Value]) -> Result<Value, Signal> {
        self.end_test_filter_steps_elsewhere(st, method);
        let call = self.note_test_call(st, method, None, args.len());
        self.end_read_at_test_call(st, call);
        self.served_part_read(st);
        Self::end_deferred_host_reread(st, call, method.method());
        self.end_assist_writes(st, call, None);
        self.refuse_after_pinned_end(st, call, None)?;
        self.filter_line_call_begins(st, call, None)?;
        self.call_on_held(st, call)?;
        Self::note_kept_view_touch(st, call);
        self.validate_view_call(st, call, None, args)?;
        self.get_record_only_read_row(st, call)?;
        self.refuse_off_factbox_row(st, call, None)?;
        self.coded_line_before_set_value(st, call)?;
        self.refuse_joined_visible_true(st, call)?;
        Self::refuse_ws_trigger_order_step(st, call)?;
        if call.is_none() {
            // Page code calls a method of the page (`CurrPage.Update`): no List-host cell does (`empty_part_rec`).
            self.end_empty_list_landing(st);
        }
        Self::refuse_call_after_typed_key_drop(st)?;
        // Any TestPage method ends the shape `next_held_row_read` reads in; a `Next` notes its row again.
        st.borrow_mut().next_held_row = None;
        let name = method.method();
        Self::note_page_call_before_new(st, name);
        self.before_call_after_new(st, None, name);
        match name {
            PageMethod::First => st.borrow_mut().first_since_open = true,
            PageMethod::OpenEdit | PageMethod::OpenView | PageMethod::OpenNew | PageMethod::Trap => {
                st.borrow_mut().first_since_open = false
            }
            _ => {}
        }
        if name == PageMethod::ValidationErrorCount
            && let Some(count) = self.error_count_after_failed_close(st)
        {
            return Ok(count);
        }
        let top = Self::top_page(st);
        if top.borrow().save_failed && top.borrow().open {
            // Next answers No, Close closes and runs nothing (:1228 Card_ModifyError_Next `next` No, `close` empty).
            return match name {
                PageMethod::Next if Rc::ptr_eq(&top, st) => Ok(Value::Boolean(false)),
                PageMethod::Close if Rc::ptr_eq(&top, st) => {
                    self.mark_closed(st);
                    Ok(Value::Null)
                }
                PageMethod::ValidationErrorCount => self.test_page_op(method, st, args),
                // The save's own text (`v1` of the cells CS_ and LS_).
                PageMethod::GetValidationError if matches!(args, [Value::Integer(1)]) => {
                    assume(Assumption::TestPageRowReread);
                    self.test_page_op(method, st, args)
                }
                _ => unsupported(format!(
                    "TestPage.{name} on a page whose save before a step failed (not pinned)"
                )),
            };
        }
        if let Some(answer) = self.failed_step_page_method(st, call.is_some(), name) {
            return answer;
        }
        // New() on a part of a host opened with OpenNew whose row a SetValue already inserted: the host's edit is saved first (Y45SaveBeforeAction.al:1684
        // Doc_New_HeadThenLine_Action `set line` `pM nn/ db=/0;eBM nn t=Yes db=/0;tM nn/ db=/0;eAM db=nn/0;lpN;lC 0;vDesc nl/`).
        if name == PageMethod::New && !Rc::ptr_eq(&top, st) {
            let stored_new = {
                let h = top.borrow();
                h.open && h.mode == PageMode::New && h.dirty && !h.draft && h.cursor == Cursor::Row
            };
            if stored_new {
                self.save_row(&top)?;
            }
        }
        if name == PageMethod::Next && self.is_card(st) && self.refused_entry_held(st) {
            return Ok(Value::Boolean(false));
        }
        // Close then runs no close trigger either (corpus:"LT AH Part Tests"/DocumentHost_PartEditExistingLine Card_ValidateError_Action `close` empty, the page's OnQueryClosePage
        // logs). It stores nothing and leaves the error as the last error, as `close_with` does after such a refusal
        // (corpus:"LT AH Card Tests"/Close_AfterRefusedOnValidate).
        if name == PageMethod::Close && (self.is_card(st) || self.is_list(st)) && self.refused_entry_held(st) {
            let trigger_errors = st.borrow().trigger_errors.clone();
            let error = match trigger_errors.as_slice() {
                [(_, message)] if !self.is_list(st) => al_builtins::native::AlError {
                    message: message.clone(),
                    code: "ClientValidateField:NSValidateField".into(),
                    ..Default::default()
                },
                _ => al_builtins::native::unpinned_error(),
            };
            self.replace_last_error(error);
            self.mark_closed(st);
            return Ok(Value::Null);
        }
        let card_next = name == PageMethod::Next && self.is_card(st) && st.borrow().host.is_none() && st.borrow().dirty;
        if !card_next {
            let lent = self.lend_view_line(st, call)?;
            let r = self.test_page_op(method, st, args);
            Self::end_view_line_step(st, lent);
            if name == PageMethod::First {
                Self::finish_scan_first(st, &r);
            }
            return Self::journal_next_after_turn(st, name, r);
        }
        let depth = self.frames.len();
        st.borrow_mut().save_failure_depth = None;
        let r = self.test_page_op(method, st, args);
        let failed = matches!(&r, Err(Signal::Error(_))) && st.borrow().save_failure_depth == Some(depth);
        if !failed {
            return r;
        }
        self.hold_failed_save(st, depth, r.map(|_| ()))?;
        Ok(Value::Boolean(false))
    }

    /// `TestField.*` and `TestAction.*` with the rules above in front.
    pub(super) fn test_control_op_held(
        &mut self,
        method: PageOp,
        c: &ControlRef,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let write = matches!(method.method(), PageMethod::SetValue)
            || (method.method() == PageMethod::Value && !args.is_empty());
        let eligible = write && Self::assist_argument(&c.page, method.method(), args);
        let result = self.test_control_step(method, c, args);
        if write && let ControlTarget::Control(idx) = c.target {
            self.note_assist_write(&c.page, idx, eligible && result.is_ok());
        }
        result
    }

    fn test_control_step(&mut self, method: PageOp, c: &ControlRef, args: &mut [Value]) -> Result<Value, Signal> {
        let st = &c.page;
        self.end_test_filter_steps_elsewhere(st, method);
        let validated = self.moved_rec_write_before(st, method, &c.target, args.len());
        let call = self.note_test_call(st, method, Some(&c.target), args.len());
        self.end_read_at_test_call(st, call);
        self.served_part_read(st);
        Self::end_deferred_host_reread(st, call, method.method());
        self.end_assist_writes(st, call, Some(&c.target));
        let scan = self.begin_saved_scan(st, call, method.method(), &c.target);
        self.refuse_after_pinned_end(st, call, Some(&c.target))?;
        self.filter_line_call_begins(st, call, Some(&c.target))?;
        self.call_on_held(st, call)?;
        Self::note_kept_view_touch(st, call);
        self.validate_view_call(st, call, Some(&c.target), args)?;
        self.get_record_only_read_row(st, call)?;
        let control = match c.target {
            ControlTarget::Control(i) => Some(i),
            _ => None,
        };
        self.refuse_off_factbox_row(st, call, control)?;
        self.coded_typed_begins(st, call, args)?;
        self.coded_line_before_set_value(st, call)?;
        self.coded_expressions_true(st, control, call)?;
        self.refuse_joined_visible_true(st, call)?;
        self.refuse_rec_control_after_open(st, control)?;
        Self::refuse_ws_trigger_order_step(st, call)?;
        self.moved_rec_before_validated_write(st, validated)?;
        // An Invoke of an action of a part that shows no row may be a read of its Rec a List-host cell measured.
        let typed_row = {
            let top = Self::top_page(st);
            let top = top.borrow();
            (top.typed_new_row, top.focus)
        };
        self.before_call_after_new(st, Some((&c.target, args)), method.method());
        let read = args.is_empty() && Self::field_read(method.method());
        if self.dropped_by_new_row(c, method.method(), args, typed_row)? {
            return Ok(Value::Null);
        }
        st.borrow_mut().moved_rec_write = validated;
        let result = self.reading_empty_list_rec(st, call, |s| s.test_control_op_noted(method, c, args));
        st.borrow_mut().moved_rec_write = None;
        self.note_control_call_before_new(c, method.method(), args, read, result.as_ref().err(), typed_row);
        if let Some(next) = scan {
            Self::finish_saved_scan(st, next, result.is_ok());
        }
        self.check_sourceless_view_blank_write(st, call, result.is_err())?;
        let r = result?;
        self.filter_line_call_ends(st)?;
        self.moved_rec_after_validated_write(st, validated)?;
        Ok(r)
    }

    /// `test_control_op_held` after the call is noted.
    fn test_control_op_noted(&mut self, method: PageOp, c: &ControlRef, args: &mut [Value]) -> Result<Value, Signal> {
        let m = method.method();
        let st = &c.page;
        Self::refuse_call_after_typed_key_drop(st)?;
        // Any TestField or TestAction call but SetValue ends the shape `next_held_row_read` reads in.
        if m != PageMethod::SetValue {
            st.borrow_mut().next_held_row = None;
        }
        let top = Self::top_page(st);
        if top.borrow().save_failed && top.borrow().open {
            let own = Rc::ptr_eq(&top, st);
            return match m {
                // :1808 Card_ModifyError_Action_PageState `set again error` (with the Refresh hint on a Card and a Document page),
                // :1907 List_ModifyError_Action_PageState (without it on a List); nothing runs (`set again` empty).
                PageMethod::SetValue if own => {
                    let ControlTarget::Control(idx) = c.target else {
                        return unsupported("SetValue on a page whose save before a step failed (not pinned)");
                    };
                    let engine = self.engine();
                    let name = page_of(&engine, st).controls[idx].name.clone();
                    Err(key_fields_not_valid(&name, !self.is_list(st)))
                }
                // `second action` empty, no error.
                PageMethod::Invoke if own => Ok(Value::Null),
                PageMethod::Value if args.is_empty() => self.test_control_op(method, c, args),
                PageMethod::ValidationErrorCount => self.test_control_op(method, c, args),
                _ => unsupported(format!("{m} on a page whose save before a step failed (not pinned)")),
            };
        }
        if m != PageMethod::Invoke || !matches!(c.target, ControlTarget::Control(_)) || st.borrow().host.is_some() {
            return self.test_control_op(method, c, args);
        }
        if (self.is_card(st) || self.is_list(st)) && self.refused_entry_held(st) {
            return Ok(Value::Null);
        }
        // The edit a TestField error left: a later action neither saves it nor runs (Invoke 2 of the T21 cells). `dirty` ends with
        // the row and with a save that succeeds.
        if st.borrow().test_field_holds_actions && st.borrow().dirty {
            return Ok(Value::Null);
        }
        let depth = self.frames.len();
        st.borrow_mut().save_failure_depth = None;
        let every_error = self.holds_every_save_error(st);
        let outer = std::mem::replace(
            &mut st.borrow_mut().save_before_action_depth,
            every_error.then_some(depth),
        );
        let r = self.test_control_op(method, c, args);
        st.borrow_mut().save_before_action_depth = outer;
        if !st.borrow().dirty || st.borrow().save_failure_depth != Some(depth) {
            return r;
        }
        match r {
            Err(Signal::Error(e)) if every_error && e.code != "Dialog" && !self.stopped_before_any_write(&e.code) => {
                assume(Assumption::TestPageRowReread);
                self.hold_save_error(st, *e).map(|()| Value::Null)
            }
            Err(Signal::Error(e)) => self
                .hold_failed_save(st, depth, Err(Signal::Error(e)))
                .map(|()| Value::Null),
            other => other,
        }
    }

    /// An action on a new row of a top-level Card or Document page with a part, whose key a SetValue typed (the key differs from
    /// the one the row started with, `PageState::draft_start`) and that is not stored: BC stores the row before the action and
    /// reads the host and its parts again in an order of its own (corpus:"TP HX Hidden Ext Part"/Hidden_OpenNew_Key_HostActions
    /// Hidden_OpenNew_Key_HostActions `plain` `3 [act-plain host-agcr(H3) ext-agcr(H3) fb-agr(H3) fb-agcr(H3)]`, shown the same;
    /// corpus:"LT HS Shape Hidden Raw"/HS07_ShapeHiddenRaw_OpenNewSetKeyInvokeAction HS07 `T:set;h3.getrec(2);sub.hold;action(2);h3.getrec(2);sub.hold;h3.getrec(2)`).
    /// Not implemented: refused before the action saves anything. A new row whose key nobody typed is not stored before the
    /// action (corpus:"TP HX Hidden Ext Part"/Hidden_OpenNew_ActionsBeforeTheKey#'plain' Hidden_OpenNew_ActionsBeforeTheKey `plain` `2 [act-plain]`) and runs as before;
    /// so does a card without parts (`card_draft_delayed`).
    fn refuse_action_on_new_host_with_parts(&mut self, st: &St) -> Result<(), Signal> {
        let new_row = {
            let s = st.borrow();
            s.open && s.draft && !s.draft_stored && s.dirty
        };
        if !new_row
            || !self.top_card_or_document(st)
            || Self::open_parts_with_hidden(st).is_empty()
            || !self.has_source(st)
        {
            return Ok(());
        }
        if self.key_typed_since_draft_start(st)? {
            return unsupported(
                "an action on a new row whose key was typed, on a page with parts (BC stores the row first and reads the page again; not implemented)",
            );
        }
        Ok(())
    }
}

/// The TestValidation error a SetValue of control `name` raises on a page whose save failed: "This field cannot be validated
/// since the key fields are not valid.", with the Refresh hint when `hint` (Y45SaveBeforeAction.al:1808
/// Card_ModifyError_Action_PageState, :1907 List_ModifyError_Action_PageState; after a save a part call swallowed,
/// `part_save_swallowed.rs`). Each caller decides `hint` from the page types its cells measure.
pub(super) fn key_fields_not_valid(name: &str, hint: bool) -> Signal {
    let hint = if hint {
        " (Select Refresh to discard errors)"
    } else {
        ""
    };
    error_code(
        format!(
            "Validation error for Field: {name},  Message = 'This field cannot be validated since the key fields are not valid.{hint}'"
        ),
        "TestValidation",
    )
}

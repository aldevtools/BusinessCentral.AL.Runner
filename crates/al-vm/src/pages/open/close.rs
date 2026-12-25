use super::*;
use crate::pages::close_save_failed::Route;
use crate::pages::page_run_close::PageRunClose;
use al_builtins::record_op::RecordOp;

impl Session {
    /// `TestPage.Close()`: the page closes the way a Cancel does (corpus
    /// testpage/lifecycle/TestPageClosingActions.al:Dialog arms, `qcp:Cancel` after Close()).
    pub(in crate::pages) fn page_close(&mut self, st: &St) -> Result<Value, Signal> {
        // Card, List, Document, Worksheet and ListPlus report OK (corpus:"Probe Close Action Types":
        // TestPageClose_IsOk_ForEveryPageType; a Card also in corpus:"Probe Page Close Selection":
        // OnQueryClosePage_PageAndExtension_BothRun_AndBothMustAgreeToClose); the dialogs report Cancel.
        // Other page types are not pinned and keep Cancel.
        let object = st.borrow().object as usize;
        let ok_type = self.engine.object_facts[object]
            .page_type
            .as_ref()
            .is_some_and(al_ir::PageType::is_plain);
        // A Card run modally, not in lookup mode, reports OK too (pages/triggers/PageModalQueryCloseVeto.al:177
        // Modal_HandlerClose_VetoAlways `seen=OK;`); a lookup-mode modal is not pinned and keeps Cancel.
        let modal_card = {
            let s = st.borrow();
            s.modal && !s.lookup && self.engine.object_facts[object].page_type_lower() == "card"
        };
        // A NavigatePage (temporary or real source, after a footer action, OpenEdit or OpenView), a CardPart and a ListPart
        // not run modally report OK too (corpus branch al-runtime-rs-staging-y65,
        // corpus:"LT Y65 QC Page Types"/Y65_Close_Navigate, corpus:"LT Y65 QC Page Types"/Y65_Close_Navigate_AfterFooterAction, corpus:"LT Y65 QC Page Types"/Y65_Close_Navigate_OpenView, corpus:"LT Y65 QC Page Types"/Y65_Close_NavigateRealTable, corpus:"LT Y65 QC Page Types"/Y65_Close_CardPart, corpus:"LT Y65 QC Page Types"/Y65_Close_ListPart; al-runner issue 6670). Not on the
        // pinned corpus yet: assumption close-action-ok-navigate-and-parts.
        let navigate_or_part = !st.borrow().modal
            && matches!(
                self.engine.object_facts[object].page_type_lower(),
                "navigatepage" | "cardpart" | "listpart"
            );
        let action = if let Some(action) = self.saves_nothing_at_close(st, Route::TestClose) {
            action
        } else if (ok_type && (!st.borrow().modal || modal_card)) || navigate_or_part {
            "OK"
        } else {
            "Cancel"
        };
        if let Some(r) = self.close_after_failed_save(st) {
            return r;
        }
        // After a part call's save was swallowed (`part_save_swallowed.rs`), Close saves nothing, or is refused after a TestField
        // error.
        self.close_after_swallowed_part_save(st)?;
        // The save of a value longer than its field fails at the Close with the code TestWrapped; the page stays open and a
        // second Close succeeds (corpus:"LT Y80 ST Tests" Y80_ST_Card_ShortCtl_Integers `close`, as corpus:"LT Y67 CS Tests"/R1_TableModifyError_SecondClose).
        let deferred = st.borrow_mut().deferred_overlong.take();
        if let Some((_, _, message)) = deferred {
            return Err(error_code(message, "TestWrapped"));
        }
        st.borrow_mut().close.test_close_started();
        self.pages.close_save_error = None;
        self.pages.test_close = true;
        let page_run = self.page_run_close(st, action, false, true)?;
        let format_procedures = self.format_procedures_close_saves(st)?;
        let (r, origin) = self.traced(st, |s| s.close_with(st, action, false, false));
        if let Some(r) = self.after_failed_close_save(st, &r) {
            return r;
        }
        if let Some(r) = self.after_open_new_temp_insert_failed(st, &r) {
            return r;
        }
        // A refused TestPage.Close() leaves the variable not open all the same (corpus
        // corpus:"QCV Close Veto Tests": PlainVeto_SecondCloseRaisesNotOpen), and so does an error of OnQueryClosePage
        // shown as an unhandled message (testpage/CcPageLeads.al:611-621 TriggerError_OnQueryClosePage).
        let r = match r {
            Err(Signal::Error(e)) if st.borrow().close.error() => {
                self.mark_closed(st);
                Err(Signal::Error(e))
            }
            // An error of OnClosePage comes wrapped, with the code TestWrapped, and the page is closed (CcPageLeads.al:624-633
            // TriggerError_OnClosePage `One or more errors occurred while closing the page.\\<text>`: the two CR LF between
            // the parts show as one backslash each in the error text, as `Error` shows a CR LF, corpus:"LT CC Page Leads"/TriggerError_OnClosePage,
            // corpus:"LT CH Report Leads"/CloseError_RunModal_Ok, corpus:"LT AC ControlAddIn"/TZ_CallInOnClosePage_TestPageClose). Pinned for an AL
            // Error (code Dialog) and for a control add-in call (corpus:"LT AC ControlAddIn" TZ_CallInOnClosePage_TestPageClose,
            // BC28PLUS); another error's text and code cannot be read.
            Err(Signal::Error(e)) if origin.as_deref() == Some("onclosepage") => {
                self.mark_closed(st);
                // A Confirm no handler took, in a relation lookup (corpus:"CEM Lookup Tests") or a pinned Page.Run page closed in its
                // handler (`page_run_test_close_confirm`).
                let confirm = (e.code == "MissingUIHandler" && self.relation_closed_in_handler(st))
                    || self.page_run_test_close_confirm(page_run, st, &e);
                if e.code != "Dialog" && e.code != crate::control_add_in::NOT_CREATED && !confirm {
                    return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error())));
                }
                // Pinned by corpus:"LT AC ControlAddIn" TZ_CallInOnAfterGetRecord_TestPageOpen, TZ_CallInOnAfterGetCurrRecord_TestPageOpen, TZ_CallInOnClosePage_TestPageClose, TZ_TwoProceduresFromActions_PageStaysUsable (was assumption `control-add-in-call-trigger-contexts`).
                Err(crate::pages::relation_lookup_close::closing_error(&e.message))
            }
            other => other,
        };
        if r.is_ok() {
            // A Close() the page's OnQueryClosePage refused inside the handler of a modal run closes the TestPage all the same;
            // RunModal then raises (PageModalQueryCloseVeto.al:167 Modal_HandlerClose_VetoAlways, :236
            // Modal_HandlerOkThenClose_VetoAlways).
            let vetoed_in_handler = {
                let s = st.borrow();
                s.close.vetoed() && s.modal && self.ui_state.page_handler_depth > 0
            };
            if vetoed_in_handler {
                st.borrow_mut().close.test_close_vetoed_in_handler();
            } else if st.borrow().modal && self.ui_state.page_handler_depth > 0 && !st.borrow().close.vetoed() {
                st.borrow_mut().close.test_close_closed_in_handler();
            } else if st.borrow().close.vetoed() {
                // A Close() the page's own OnQueryClosePage refused returns, and the veto is the last error, also inside a
                // TryFunction and over an earlier error (testpage/TestPageCloseVeto_Tests.al:245 RP_PlainVeto_LastErrorAfterClose,
                // :269 _LastErrorPerOpenMode, :335 _ReplacesAnEarlierLastError, :351 RP_ConfirmNoVeto_LastErrorAfterClose;
                // al-runner issue 5769). Pinned outside a page handler only.
                self.last_error = if self.ui_state.page_handler_depth == 0 {
                    crate::pages::state::veto_error()
                } else {
                    al_builtins::native::unpinned_error()
                };
            }
            self.mark_closed_by_test(st);
            self.format_procedures_after_close(st, format_procedures)?;
        }
        r
    }

    /// A StandardDialog in lookup mode whose code changed the primary key of its stored row (a field's OnValidate sets
    /// `Rec.Code := 'CUSTOM'`, the Select Sending Options shape): LookupOK and LookupCancel rename the row, with the other
    /// fields as the page holds them. The table's OnRename runs (xRec the old key), not OnModifyRecord or OnModify, before
    /// OnQueryClosePage; after LookupCancel OnAfterGetCurrRecord runs once more (corpus master 97c29f86,
    /// pages/save-deleted-row/Y17SaveRowGone.al:459 PgSave_TempKeyChangedByValidate_LookupOK `T.OnRename:CUSTOM x=DEF
    /// temp=Yes;P.OnQueryClosePage:LookupOK:CUSTOM`, :480 after a Copy from a stored row, :530 _Cancel `T.OnRename:CUSTOM x=DEF
    /// temp=Yes;P.AGCR:CUSTOM;P.OnQueryClosePage:LookupCancel:CUSTOM`, :551 a database source). Another page type, close action
    /// or a page with parts keeps the refusal of `save_row`.
    pub(super) fn rename_changed_key_at_close(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        let shape = {
            let s = st.borrow();
            s.dirty && !s.draft && s.cursor == Cursor::Row && s.host.is_none() && s.parts.is_empty()
        };
        let object = st.borrow().object as usize;
        if !shape
            || !self.has_source(st)
            || self.engine.object_facts[object].page_type != Some(al_ir::PageType::StandardDialog)
            || !matches!(action, "LookupOK" | "LookupCancel")
        {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let held = self.page_xrec_fields(st);
        let old_key = table.primary_key(&held);
        let mut new_key = table.primary_key(&rec.borrow().fields);
        if Self::same_key(&old_key, &new_key) {
            return Ok(());
        }
        // The row is renamed from the key the page read it under.
        {
            let mut r = rec.borrow_mut();
            for (&field, v) in table.keys[0].iter().zip(old_key.iter()) {
                r.fields[field] = v.clone();
            }
        }
        self.ret_used = false;
        self.tx.rename_from_al = false;
        self.record_op(RecordOp::Rename, &rec, &mut new_key)?;
        st.borrow_mut().dirty = false;
        self.set_xrec(st);
        if action == "LookupCancel" {
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        }
        Ok(())
    }

    /// OK on a request page with a changed row writes the row, and the report reads it through Rec (corpus
    /// corpus:"LT Y Request Page Tests"/RS_RequestPageRec_ReadInReportTriggers: `typed` set on a control bound to
    /// Rec, then `rows` `A/20000/typed` and `pre_rec` `[A/20000/typed]`). Pinned for a row of a table that runs no code when it is
    /// written (no trigger, extension trigger, event subscriber or global trigger) on a page without OnModifyRecord, whose
    /// ModifyAllowed is not false; whether such code runs, and any other shape, are not pinned and stay refused.
    pub(super) fn request_ok_writes_changed_row(&mut self, st: &St, action: &str) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        // Cancel writes it too, when ModifyAllowed is not false, before the row is read again (reports/request-page/
        // corpus:"LT Y80 RX Tests" Y80_RX_SetTxt_Cancel `rows` = `[10|typed|1]...`); OnModifyRecord of the page and of its
        // extension run first (`base modify typed | ext modify -`, Y80_RX_SetTxt_OK).
        if !matches!(action, "OK" | "Cancel")
            || st.borrow().draft
            || flag_denied(&self.engine(), object, "ModifyAllowed")?
        {
            return Ok(false);
        }
        if self.engine().events.is_subscribed(object, "onmodifyrecordevent") {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        if rec.borrow().temporary || self.global_enabled(&table, crate::globaltriggers::GlobalOp::Modify)? {
            return Ok(false);
        }
        // The table's own code at that write (OnModify, its extensions', the table events) is not observed by the pinning
        // cases, and no Microsoft test needs it, so it is refused (needs probe: docs/probes-needed.md
        // "request page close writes a changed row: table code").
        if self.has_write_hooks(&table)? {
            return unsupported(format!(
                "{action} on a request page with a changed row of a table that runs code when it is written (only a table without OnModify, extension triggers and table events is pinned)"
            ));
        }
        Ok(true)
    }

    /// Closes the page with `action`. The client first saves what was typed; a save the table
    /// refuses raises at Close() but not at an OK, which counts one validation error and leaves the
    /// page open (corpus:"TPC Closing Action Tests", Card_OK_AfterATableRefusedDuplicateKey_*,
    /// corpus:"IPF Tests"). Then OnQueryClosePage(action) decides, then
    /// OnClosePage runs (corpus:"TPC Closing Action Tests"/Card_OK_RaisesTheCloseTriggersOnce).
    pub(in crate::pages) fn close_with(
        &mut self,
        st: &St,
        action: &str,
        swallow_save_errors: bool,
        via_action: bool,
    ) -> Result<Value, Signal> {
        let test_close = std::mem::take(&mut self.pages.test_close);
        let handler_walk = std::mem::take(&mut self.pages.measured_close_walk);
        self.require_open(st)?;
        if !handler_walk {
            self.refuse_no_source_close_outside_walk(st)?;
        }
        self.rows_held_above_read_at_close(st, action, test_close || via_action)?;
        // After the read above a refilled part stands on the row it read last: it reads nothing more.
        self.read_refilled_parts_on_close(st)?;
        self.unlinked_parts_read_at_close(st, action)?;
        self.cursor_row_read_at_test_close(st, test_close)?;
        self.code_inserted_row_at_close(st)?;
        st.borrow_mut().close.close_started();
        self.note_relation_close(st, action, test_close, via_action);
        let page_run = self.page_run_close(st, action, via_action, test_close)?;
        let mapped = self.close_action(st, action);
        let action = mapped.as_str();
        // Cancel on a request page whose ModifyAllowed is false drops a changed row: no error, the stored row unchanged
        // (reports/request-page/YRequestPageTests.al:130-162, `modify = ok changed` then `rows` as seeded). OK writes it in the
        // shape `request_ok_writes_changed_row` names; with ModifyAllowed true at Cancel, or another shape at OK, what happens to a
        // changed row of a request page is not pinned.
        if self.is_request_page(st) && self.has_source(st) {
            let changed = {
                let s = st.borrow();
                s.dirty && s.cursor == Cursor::Row
            };
            if changed {
                let rec = self.page_rec(st);
                let differs = !Self::same_values(&rec.borrow().fields, &self.page_xrec_fields(st));
                let object = st.borrow().object as usize;
                // OK that writes the row leaves it changed for the save below (`request_ok_writes_changed_row`).
                let writes = differs && self.request_ok_writes_changed_row(st, action)?;
                if differs
                    && !writes
                    && (action != "Cancel"
                        || st.borrow().draft
                        || !flag_denied(&self.engine(), object, "ModifyAllowed")?)
                {
                    return unsupported(format!(
                        "{action} on a request page with a changed row (only Cancel with ModifyAllowed = false, and OK on a table that runs no code when it is written, are pinned)"
                    ));
                }
                if !writes {
                    st.borrow_mut().dirty = false;
                }
            }
        }
        if st.borrow().refused {
            // The refused line was reported when it was left; closing drops it.
            let mut s = st.borrow_mut();
            s.refused = false;
            s.draft = false;
            s.dirty = false;
        }
        // A page that still holds a refused entry drops its unsaved row when it closes (corpus:"LT AA Field Tests":
        // AA_CharAllowed_PageField `stored` and AA_CharAllowed_TableField `stored-after-page`: entries accepted before the refused one
        // are not stored either).
        // The same for a refused MinValue, MaxValue or number conversion (corpus:"LT AH Card Tests"/Close_AfterRefusedMaxValue_KeepsValidEdits, corpus:"LT AH Card Tests"/Close_AfterRefusedMinValueDecimal, corpus:"LT AH Card Tests"/Close_AfterFailedIntegerConversion, corpus:"LT AH Card Tests"/Close_AfterFailedDecimalConversion:
        // `stored` as seeded, Close answers Yes). A refusal raised by the table's or the control's OnValidate is validated again
        // at Close (corpus:"LT AH Card Tests"/Close_AfterRefusedOnValidate): Close answers Yes, stores nothing, and leaves that error as the last error with the code
        // ClientValidateField:NSValidateField. The trigger is not run again here: whether its other effects happen again at
        // Close is not pinned (docs/probes-needed.md). With two such refusals which error is left last is not pinned: the last
        // error then refuses to be read (corpus:"LT F3 Validation Error"/GetValidationError_TwoErrors closes such a page and reads nothing).
        // A list drops its row the same way after a refusal of an OnValidate trigger, a new row included (testpage/
        // PwCloseRevalidate.al:247 PW_List_RefusedOnValidate_ThenClose, :303 PW_List_NewRow_RefusedOnValidate_ThenClose: Close
        // answers ok, runs no OnModify, stores nothing); the last error it leaves is not pinned. After other refusals a list keeps
        // its edits (the earlier behavior; not pinned: docs/probes-needed.md, Close after a refused entry).
        let list = self.is_list(st);
        let list_trigger_refusal = list && !st.borrow().trigger_errors.is_empty();
        if !st.borrow().errors.is_empty() && (!list || list_trigger_refusal) {
            let trigger_errors = st.borrow().trigger_errors.clone();
            match trigger_errors.as_slice() {
                [] => {}
                _ if list => self.last_error = al_builtins::native::unpinned_error(),
                [(_, message)] => {
                    self.last_error = al_builtins::native::AlError {
                        message: message.clone(),
                        code: "ClientValidateField:NSValidateField".into(),
                        call_stack: String::new(),
                        ..Default::default()
                    };
                }
                _ => self.last_error = al_builtins::native::unpinned_error(),
            }
            let mut s = st.borrow_mut();
            s.draft = false;
            s.dirty = false;
        }
        // BC's client saves the child forms before the form's own record on a saving close
        // (corpus:"OKP Ok Part Row Tests"/OkInvoke_HeaderOnModifySeesThePartRowSavedFirst).
        let saved = self.save_parts(st);
        if let Some(end) = self.document_part_save_error(st, &saved, via_action)? {
            return end;
        }
        saved?;
        let pending = st.borrow_mut().pending.take();
        if let Some(fields) = pending {
            let rec = self.page_rec(st);
            rec.borrow_mut().fields = fields.into();
            self.ret_used = false;
            self.tx.immediate_errors = true;
            let inserted = self.record_op(RecordOp::Insert, &rec, &mut [Value::Boolean(true)]);
            self.tx.immediate_errors = false;
            inserted?;
        }
        self.rename_changed_key_at_close(st, action)?;
        let host_saves = st.borrow().dirty || st.borrow().draft;
        let quiet = self.quiet_parts_at_new_host_close(st)?;
        let route = match (test_close, swallow_save_errors && via_action) {
            (true, _) => Route::TestClose,
            (false, true) => Route::Builtin,
            (false, false) => Route::Other,
        };
        let save = self
            .close_denied_modify(st)
            .and_then(|()| self.close_save_row(st, route));
        for c in quiet {
            c.borrow_mut().quiet_at_close = false;
        }
        match save {
            Err(Signal::Error(e)) if swallow_save_errors && self.closes_despite_failed_save(st, action, &e) => {}
            Err(Signal::Error(e)) if swallow_save_errors => {
                self.refuse_page_run_save_error_at_action(page_run, st, &e)?;
                al_builtins::native::refuse_unpinned_text(&e, "The error list of a page row")?;
                let key_ctl = self.key_control(st);
                self.after_failed_builtin_save(st, &e)?;
                st.borrow_mut().errors.push((key_ctl, e.message));
                return Ok(Value::Null);
            }
            other => other?,
        }
        self.trapped_card_blank_part_saved(st)?;
        self.stale_parts_read_at_close(st, host_saves)?;
        let members: std::sync::Arc<[String]> = al_builtins::value::ACTION_MEMBERS
            .iter()
            .map(|m| m.to_string())
            .collect();
        let ordinal = al_builtins::value::ACTION_MEMBERS
            .iter()
            .position(|m| *m == action)
            .unwrap_or(0) as i32;
        // The parts are asked first, with the action None; the host's own OnQueryClosePage follows
        // (corpus:"Probe Part Close Link":
        // Parts_CloseTriggers_AllPartsQueryClose_ThenHost_ThenPartsClose_ThenHost).
        // A part hidden by a Visible expression opened with the host and closes with it; one a literal `Visible = false` left
        // out never opened (corpus:"W1 Parts Tests"/Part_HiddenByExpressionOrStatically_OnInit). When no shown part runs close code, a hidden part's close triggers run
        // as with no shown part (corpus:"TP HX Hidden Ext Part"/Hidden_OpenEdit_HostActions#'closed' Hidden_OpenEdit_HostActions `closed`
        // `[fb-query fb-close]`, its shown part Lines has none). Their order among shown parts that do run close code is not
        // pinned: refused.
        let open_parts = {
            let s = st.borrow();
            let mut all: Vec<(usize, St, bool)> = s
                .parts
                .iter()
                .map(|(i, c)| (*i, c.clone(), false))
                .chain(s.hidden_parts.iter().map(|(i, c)| (*i, c.clone(), true)))
                .filter(|(_, c, _)| c.borrow().open)
                .collect();
            all.sort_by_key(|(i, _, _)| *i);
            all
        };
        let observes = |hidden: bool| {
            open_parts
                .iter()
                .any(|(_, c, h)| *h == hidden && self.runs_close_code(c))
        };
        if observes(true) && observes(false) {
            return unsupported(
                "closing a host with a shown part and a part hidden by a Visible expression that both have close triggers (order not pinned)",
            );
        }
        let mut open_parts: Vec<St> = open_parts.into_iter().map(|(_, c, _)| c).collect();
        if handler_walk {
            self.modal_card_empty_read_at_close(st)?;
            if !self.handler_error_walk(st, &open_parts, ordinal)? {
                return Ok(Value::Null);
            }
            return self.finish_close(st, action, via_action, test_close);
        }
        self.no_source_host_part_close_order(st, &mut open_parts)?;
        let none_ordinal = al_builtins::value::ACTION_MEMBERS
            .iter()
            .position(|m| *m == "None")
            .unwrap_or(0) as i32;
        for part in &open_parts {
            if !part.borrow().parts.is_empty() {
                return unsupported("closing a host whose part page has parts of its own (close order not pinned)");
            }
            let answer = match self.query_close_answer(part, vec![Value::Option(none_ordinal, members.clone())]) {
                Err(Signal::Error(_)) => {
                    return unsupported("an error in a part's OnQueryClosePage (not pinned)");
                }
                other => other?,
            };
            // A modal page whose part's own OnQueryClosePage answers false is refused like the host's own veto, and the host
            // is not asked (pages/triggers/PageModalQueryCloseVeto.al:530 RP_ListWithFactBox_PartVetoes_HostAllows:
            // `part_noinvoke_hostcount` 0, None, FormCloseNotAllowed). A part's veto of a page not run modally is not pinned.
            if answer == Some(false) && st.borrow().modal {
                self.refuse_veto_after_previous_on_top_row(st)?;
                st.borrow_mut().close.vetoed_by_part();
                return Ok(Value::Null);
            }
            if answer == Some(false) || !self.page_event(part, "onqueryclosepageevent", Some(true), None)? {
                return unsupported("a part's OnQueryClosePage that refuses the close (not pinned)");
            }
        }
        // Cancelling a report's request page runs OnAfterGetCurrRecord once more before OnQueryClosePage; OK does not
        // (corpus:"LT RP CurrRec"/P195_RequestPage_Cancel_Order `e4`, _OpenThenOk_Order).
        if via_action
            && action == "Cancel"
            && !st.borrow().request_new_blank
            && self.engine.program.objects[st.borrow().object as usize].is_kind(al_ir::ObjKind::Report)
        {
            // With a source table the row is read again first (OnAfterGetRecord; reports/request-page/
            // corpus:"LT Y80 RX Tests" Y80_RX_ReadOnly_Cancel `after run log`).
            if self.has_source(st) {
                self.page_trigger(st, "onaftergetrecord", vec![])?;
            }
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
        }
        self.modal_card_empty_read_at_close(st)?;
        // An AL error raised in OnQueryClosePage is shown as a message and refuses the close
        // (corpus:"QCE Query Close Error Tests").
        let veto = match self.query_close_answer(st, vec![Value::Option(ordinal, members)]) {
            Err(Signal::Error(e)) => {
                // A Confirm with no ConfirmHandler at TestPage.Close() raises its own error (query_close_unhandled.rs).
                if let Some(raised) = test_close.then(|| self.unhandled_confirm_in_query_close(&e)).flatten() {
                    st.borrow_mut().close.refused_by_error();
                    return Err(raised);
                }
                if let Some(r) = self.page_run_query_close_error(page_run, st, &e) {
                    return r;
                }
                al_builtins::native::refuse_unpinned_text(&e, "The message shown for an error of OnQueryClosePage")?;
                st.borrow_mut().close.refused_by_error();
                // The error stays the last error once a MessageHandler consumed it: GetLastErrorText after Close() is its text, with
                // its code (corpus master corpus:"LT QCM Close Error Tests": clean row, row dirty from another
                // field, row dirty after a confirmed OnValidate; al-runner issue 7457).
                self.hold_error((*e).clone())?;
                self.ui_message(e.message)?;
                // With a MessageHandler, Close() returns and the variable is not open (corpus:"QCV Close Veto Tests"/ErrorConsumedByMessageHandler_SecondCloseRaisesNotOpen
                // ErrorConsumedByMessageHandler_SecondCloseRaisesNotOpen, corpus:"QCM Query Close Msg Tests"/ErrorInQueryClosePage_TestPageClose_MessageConsumed_CallerRegainsControl
                // ErrorInQueryClosePage_TestPageClose_MessageConsumed_CallerRegainsControl, corpus:"TPNO Never Opened Tests"/ErrorConsumedClose_VariableOpensAgain
                // ErrorConsumedClose_VariableOpensAgain).
                return Ok(Value::Null);
            }
            other => other?,
        };
        // A veto of a modal page with open parts answers as one without parts: the parts are asked first, with None, once per
        // close attempt (PageModalQueryCloseVeto.al:448 RP_ListWithFactBox_HandlerDoesNothing_HostVetoes, :463 _HandlerOk_HostVetoes,
        // :509 RP_CardWithListPart_HostVetoes; al-runner issue 5762).
        st.borrow_mut().close.query_answered(veto == Some(false));
        if veto == Some(false) {
            self.refuse_veto_after_previous_on_top_row(st)?;
            self.refuse_relation_close_veto(st)?;
            return Ok(Value::Null);
        }
        if !self.page_event(st, "onqueryclosepageevent", Some(true), None)? {
            return Ok(Value::Null);
        }
        self.run_close_page_code(st, action, via_action, test_close, page_run, &open_parts)
    }

    /// What a close OnQueryClosePage allowed runs, also when it was the second query of a close that first raised an error
    /// (corpus-pr2746:"TPG CAM Q Tests"/Page_CloseInAction_CpYes_Walk_ClosedBySecondQuery): the parts' and the page's
    /// OnClosePage and their subscribers, then `finish_close`.
    pub(in crate::pages) fn run_close_page_code(
        &mut self,
        st: &St,
        action: &str,
        via_action: bool,
        test_close: bool,
        page_run: Option<PageRunClose>,
        open_parts: &[St],
    ) -> Result<Value, Signal> {
        // Only an AL error of the page's own OnClosePage at TestPage.Close() is pinned (CcPageLeads.al:624-633, wrapped in
        // `page_close`). An error of a part's OnClosePage or of an OnClosePageEvent subscriber, and an OnClosePage error at a
        // close by an action or a handler, are refused.
        let refuse_error = |r: Result<Option<Value>, Signal>, what: &str| -> Result<(), Signal> {
            match r {
                Err(Signal::Error(_)) => unsupported(format!("an error in {what} while the page closes (not pinned)")),
                other => other.map(|_| ()),
            }
        };
        for part in open_parts {
            let r = self.page_trigger(part, "onclosepage", vec![]);
            refuse_error(r, "a part's OnClosePage")?;
            let r = self.page_event(part, "onclosepageevent", None, None).map(|_| None);
            refuse_error(r, "an OnClosePageEvent subscriber of a part")?;
        }
        let r = self.page_trigger(st, "onclosepage", vec![]);
        if test_close {
            r?;
        } else if let Some(e) = self.relation_close_page_error(st, &r) {
            return Err(e);
        } else if let Some(e) = self.document_close_page_error(st, &r)? {
            return Err(e);
        } else if let Some(closed) = self.page_run_close_page_error(page_run, st, &r) {
            closed?;
        } else {
            refuse_error(r, "OnClosePage at a close by an action or a handler")?;
        }
        let r = self.page_event(st, "onclosepageevent", None, None).map(|_| None);
        refuse_error(r, "an OnClosePageEvent subscriber")?;
        self.finish_close(st, action, via_action, test_close)
    }

    /// What a close that ran does after its close code: what SaveValues keeps, the row handed back, the page marked closed.
    fn finish_close(&mut self, st: &St, action: &str, via_action: bool, test_close: bool) -> Result<Value, Signal> {
        // SaveValues: what the page's variable-bound controls hold is stored unless the Cancel
        // action closed it (corpus:"Page SaveValues Tests", corpus:"TPC Closing Action Tests"/SaveValuesDialog_OK_StoresWhatWasTyped_AndTheReopenedPageShowsIt, corpus:"TPC Closing Action Tests"/SaveValuesDialog_Cancel_StoresNothing, corpus:"TPC Closing Action Tests"/SaveValuesCard_OK_StoresWhatWasTyped_AndTheReopenedPageShowsIt;
        // Close() and a platform close store too, docs/probes-needed.md).
        // A Cancel keeps what the earlier OK stored, filters included (corpus:"LT Y86 Filter Tests" Y86_CancelKeeps_*).
        if !(via_action && matches!(action, "Cancel" | "LookupCancel" | "No")) {
            self.store_page_values(st, via_action && action == "OK")?;
        }
        // Not on the blank new-line row of a page: corpus misc/lt-page-run-overloads RunModal_NonTempRecord_ShowsDbRows keeps
        // `Row.Code` = D1 after a handler that read the page down to its new line and pressed OK.
        // A line started with New() is the row the page ends on, blank or typed (pages/run-modal/
        // corpus:"LT Page RunModal Rec Close"/P174_NonTemp_StartA_HandlerNewRowThenOk, corpus:"LT Page RunModal Rec Close"/P174_NonTemp_StartA_HandlerNewRowTypedKeyThenOk, corpus:"LT Page RunModal Rec Close"/P174_NonTemp_StartA_HandlerNewRowThenCancel), and
        // Cancel leaves the row the cursor stood on in Rec as OK does (:P174_NonTemp_StartA_HandlerNextThenCancel).
        let on_row = st.borrow().cursor == Cursor::Row && !st.borrow().draft;
        let on_new = st.borrow().draft && st.borrow().new_by_call;
        // A page the platform closes after the handler returned hands back nothing on Cancel (handlers/
        // corpus:"TPARPR Tests"/PageRunModalTargetMovingItsRecAndTheCallersRecord).
        // `Page.RunModal(Id, Rec)` called as a statement closes with OK and Cancel. When the handler invoked one, the row is kept
        // to tell whether Rec would change (`hand_back_selection` refuses a later use of Rec then). A page the platform closes
        // leaves Rec as it was (corpus:"TPARPR Tests"/PageRunModalTargetMovingItsRecAndTheCallersRecord
        // PageRunModalTargetMovingItsRecAndTheCallersRecord, called as a statement: `Row` stays on B).
        let statement = st.borrow().statement_run;
        let hands_back = action == "LookupOK"
            || (action == "LookupCancel" && (via_action || st.borrow().field_run))
            || (statement && via_action && (action == "OK" || action == "Cancel"));
        if hands_back && self.has_source(st) && (on_row || on_new) {
            let fields = self.page_rec(st).borrow().fields.clone();
            st.borrow_mut().selection = Some(fields.into_vec());
        }
        let by = if test_close {
            ClosedBy::TestClose
        } else if via_action {
            ClosedBy::Action
        } else {
            ClosedBy::Platform
        };
        self.mark_closed_as(st, by);
        st.borrow_mut().result = Some(action.to_string());
        Ok(Value::Null)
    }

    /// The built-in actions a page type offers (corpus:"TBA Tests",
    /// the file header of corpus:"TPC Closing Action Tests": a card or a list offers OK and no Cancel; a
    /// StandardDialog both; a NavigatePage only OK; a PromptDialog Cancel, and OK unless it declares
    /// systemaction(OK); a ConfirmationDialog neither).
    /// Whether `OK` of a lookup-mode modal page is missing. Two answers: the pinned one
    /// (`lookup_ok_missing_as_pinned`) and the measured one (`lookup_ok_missing_as_measured`); where the second exists
    /// and differs, or the first refuses, it runs under an assumption.
    pub(in crate::pages) fn lookup_ok_on_no_row(&mut self, st: &St) -> Result<bool, Signal> {
        let (modal, lookup) = {
            let s = st.borrow();
            (s.modal, s.lookup)
        };
        if !modal || !lookup || self.is_request_page(st) || !self.has_source(st) {
            return Ok(false);
        }
        let page_type = {
            let engine = self.engine();
            engine.object_facts[st.borrow().object as usize]
                .page_type_lower()
                .to_string()
        };
        if matches!(
            page_type.as_str(),
            "confirmationdialog" | "standarddialog" | "promptdialog" | "navigatepage"
        ) {
            return Ok(false);
        }
        let measured = self.lookup_ok_missing_as_measured(st, &page_type)?;
        let pinned = self.lookup_ok_missing_as_pinned(st, &page_type);
        let Some(missing) = measured else {
            return pinned;
        };
        if !matches!(pinned, Ok(p) if p == missing) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ModalBuiltinOkCancelShapes);
        }
        Ok(missing)
    }

    /// The rule of corpus PR 2700 (BuiltinActionEnabled*.al, not pinned): OK is found while the page shows a record (the
    /// row under the cursor, also one deleted or changed out of the view meanwhile, or the line New() started while it is
    /// the draft), and else where the page shows an empty new line (`shows_new_line`). `None`: a run, a page type or a
    /// state without a measured cell.
    fn lookup_ok_missing_as_measured(&mut self, st: &St, page_type: &str) -> Result<Option<bool>, Signal> {
        if !matches!(page_type, "list" | "card" | "document" | "listplus" | "worksheet" | "")
            || !self.built_in_run_measured(st)
        {
            return Ok(None);
        }
        let (shows_record, hidden_by_find) = {
            let s = st.borrow();
            (
                s.cursor == Cursor::Row || (s.draft && s.new_by_call),
                s.find_trigger_hid_rows,
            )
        };
        if shows_record {
            return Ok(Some(false));
        }
        if !hidden_by_find && self.page_view_has_rows(st) {
            return Ok(None);
        }
        Ok(self.shows_new_line(st, page_type)?.map(|shows| !shows))
    }

    /// Whether a page that shows no record shows an empty new line: a page with a repeater, wherever the layout holds it,
    /// that is not a List, unless its Editable or InsertAllowed property is false or the variable set Editable(false).
    /// On a Worksheet, ListPlus or no-PageType page `ModifyAllowed`, `DeleteAllowed` and `CurrPage.Editable(false)` keep
    /// it. `None` (not measured): a repeater with a property, and a Card or Document with any of those switches.
    fn shows_new_line(&self, st: &St, page_type: &str) -> Result<Option<bool>, Signal> {
        if page_type == "list" || !self.is_list(st) {
            return Ok(Some(false));
        }
        let engine = self.engine();
        if page_of(&engine, st)
            .controls
            .iter()
            .any(|c| c.kind == ir::ControlKind::Repeater && !c.props.is_empty())
        {
            return Ok(None);
        }
        let object = st.borrow().object as usize;
        let denied = |name| super::super::flag_denied(&engine, object, name);
        let off = st.borrow().editable_preset == Some(false) || denied("Editable")? || denied("InsertAllowed")?;
        // Cards and Documents were measured with no switch set.
        if matches!(page_type, "card" | "document")
            && (off || st.borrow().editable_off || denied("ModifyAllowed")? || denied("DeleteAllowed")?)
        {
            return Ok(None);
        }
        Ok(Some(!off))
    }

    /// The pinned answers. Pinned for a list page variable with LookupMode(true) over a view filtered to no row
    /// (corpus:"LT P129 Page Misc"/TV_GetRecord_AfterLookupOk_FilteredToNoRow, corpus:"LT P129 Page Misc"/TV_GetRecord_AfterSetRecordAndLookupOk_FilteredToNoRow):
    /// the action is not found.
    fn lookup_ok_missing_as_pinned(&mut self, st: &St, page_type: &str) -> Result<bool, Signal> {
        let static_lookup = st.borrow().lookup_kind == LookupKind::StaticRunModal;
        if self.page_view_has_rows(st) {
            return Ok(false);
        }
        // A Worksheet a measured open over an empty view left on its new line offers OK (empty_view_open.rs, corpus PR 1873
        // EmptyLookupValidate.al:1210 RunModalWs_Empty_PkFg0 `action` = `LookupOK`).
        {
            let s = st.borrow();
            if s.empty_open_line_lookup && s.cursor == Cursor::NewLine {
                return Ok(false);
            }
        }
        // A Card that the static Page.RunModal(Id, Rec) opened on a record filtered to no row is the same (pages/lt-y61-page-probes/
        // corpus:"LT Y61 Stored Rec To Temp Card"/G617b_RecordFilteredToNoRow: OK is not found, the answer is LookupCancel), and so is a
        // Card page variable with LookupMode(true) over a view filtered to no row (pages/run-modal/
        // corpus:"LT Y68 Pg Tests"/Q3_TestPageHandler_OK_NoRow_Card, corpus master 0d01b0cc).
        if !self.is_list_page(st) && page_type != "card" {
            return Err(Signal::unsupported(format!(
                "OK of a {page_type} page in lookup mode that shows no row (only a list page is pinned)"
            )));
        }
        // The static Page.RunModal(Id, Rec) on a list that shows no row is the same: an empty table with Rec cleared or holding
        // values, a list with Editable = false, a table with rows and Rec filtered to none (corpus PR 896,
        // corpus:"LT Y9 Lookup No Row" Y9_Lookup_RunModalIdRec_EmptyTable_Ok, _PrefilledRec_Ok, _ReadOnlyList_Ok,
        // _FilteredToNoRow_Ok).
        if static_lookup {
            // Pinned for a page that showed no row from the start; one whose row left the view while it was open (the handler
            // changed the row in the database) is not.
            if st.borrow().cursor == Cursor::Row {
                return Err(Signal::Unsupported(
                    "OK of the lookup page of Page.RunModal(Id, Rec) whose row left its view while it was open (not pinned)".into(),
                ));
            }
        }
        Ok(true)
    }

    /// A list with a source table and no Editable property whose view shows no row of a table that has rows
    /// (testpage/P129PageMisc.al:675-818 on corpus master, writer TV: SetTableView to no row).
    pub(in crate::pages) fn plain_list_with_rows(&mut self, st: &St) -> bool {
        if !self.has_source(st) || !self.is_list_page(st) {
            return false;
        }
        let declares_editable = {
            let engine = self.engine();
            let object = st.borrow().object as usize;
            engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("Editable"))
        };
        // The view (the filters of SetTableView) shows no row; a typed handler's page whose view has rows is another case
        // (pages/run-modal/PageTypedHandlerRec.al:214-270, not pinned here).
        !declares_editable && !self.page_view_has_rows(st) && self.page_table_has_rows(st) == Some(true)
    }

    /// `Page.RunModal(Id, Rec)` leaves the row the lookup was closed on in `Rec` (Gen. Journal Management's template
    /// selection reads it). Pinned by corpus:"LT Page RunModal Rec Close"/P174_NonTemp_StartA_HandlerGoToKeyCThenOk and siblings.
    pub(in crate::pages) fn hand_back_selection(&mut self, st: &St, handed: &Option<Rec>, answer: &Value) {
        let statement = st.borrow().statement_run;
        let closed_on_row = matches!(answer, Value::Option(n, m) if m.get(*n as usize).is_some_and(|a| a == "LookupOK" || a == "LookupCancel"
            || (statement && (a == "OK" || a == "Cancel"))));
        let picked = st.borrow_mut().selection.take();
        // The test's Cancel of `Page.RunModal(0, Rec)` over a served empty view hands back the page's Rec (`empty_view_open.rs`).
        let picked = picked.or_else(|| self.empty_open_hand_back(st));
        // LookupOK from a page that shows no row (an empty view of a list without a new-row line,
        // corpus:"Test Modal New Row Line"/NotEditable_RunModalById_HasNoNewRowLine): what Rec holds then is not
        // pinned (only GetRecord of a page variable after OK on an empty table is, corpus:"LT P129 Page Misc"/P129_GetRecord_AfterRunModalOkOnEmptyTable
        // `id=0`), so a later use of Rec refuses. A partner test reached it.
        let lookup_ok = matches!(answer, Value::Option(n, m) if m.get(*n as usize).is_some_and(|a| a == "LookupOK" || statement && a == "OK"));
        if closed_on_row && !statement && Self::empty_open_line_rec_unpinned(st, handed) {
            return;
        }
        if let (true, false, Some(r), None) = (lookup_ok, statement, handed, picked.as_ref()) {
            if self.has_source(st) && !self.page_view_has_rows(st) {
                r.borrow_mut().unpinned_buffer = Some(
                    "Rec after Page.RunModal(Id, Rec) answered LookupOK on a page that shows no row (what Rec holds then is not pinned)",
                );
                return;
            }
        }
        if let (true, Some(r), Some(fields)) = (closed_on_row, handed, picked) {
            if r.borrow().fields.len() == fields.len() {
                // Called as a statement, Rec keeps its values after OK (corpus:"LT Y41 RunModal Stmt Rec"/RMS_Card_StaleRec_Ok, corpus:"LT Y41 RunModal Stmt Rec"/RMS_Card_PageEdits_Ok,
                // corpus:"LT Y41 RunModal Stmt Rec"/RMS_List_Next_Ok); after Cancel on another row that is not pinned, a later use of Rec refuses (docs/probes-needed.md:679).
                if statement {
                    if !lookup_ok && !Self::same_values(&r.borrow().fields, &fields) {
                        r.borrow_mut().unpinned_buffer = Some(
                            "Rec after Page.RunModal(Id, Rec) called as a statement, closed on another row (whether Rec takes that row is not pinned)",
                        );
                    }
                    return;
                }
                r.borrow_mut().fields = fields.into();
                al_builtins::value::RecordState::copy_buffer_marks(r, &self.page_rec(st));
            }
        }
    }

    /// Whether the table (or the temporary store) of the page's Rec holds a row, whatever its filters; `None` when the
    /// read raised.
    pub(in crate::pages) fn page_table_has_rows(&mut self, st: &St) -> Option<bool> {
        self.page_table_has_rows_in(st, false)
    }

    /// `page_table_has_rows`, of the database table when `stored` (whatever the page's Rec holds).
    pub(in crate::pages) fn page_table_has_rows_in(&mut self, st: &St, stored: bool) -> Option<bool> {
        let mut rec = self.page_rec(st).borrow().clone();
        if stored {
            rec.temporary = false;
            rec.temp_id = None;
        }
        let probe = Rc::new(RefCell::new(rec));
        self.ret_used = true;
        self.record_op(RecordOp::Reset, &probe, &mut []).ok()?;
        self.ret_used = true;
        match self.record_op(RecordOp::FindFirst, &probe, &mut []) {
            Ok(Value::Boolean(found)) => Some(found),
            _ => None,
        }
    }

    pub(in crate::pages) fn builtin_offered(&self, st: &St, which: &str) -> bool {
        if self.is_request_page(st) {
            return self.request_builtin_offered(st, which);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page_type = engine.object_facts[object].page_type_lower().to_string();
        let dialog = matches!(
            page_type.as_str(),
            "confirmationdialog" | "standarddialog" | "promptdialog" | "navigatepage"
        );
        // A lookup-mode modal offers OK and Cancel whatever its type (corpus
        // corpus:"MQC Tests" (b2) and (d)).
        if !dialog && matches!(which, "OK" | "Cancel") && st.borrow().modal && st.borrow().lookup {
            return !(which == "Cancel" && self.lookup_part_without_cancel(st));
        }
        match (page_type.as_str(), which) {
            ("confirmationdialog", "Yes" | "No") => true,
            ("confirmationdialog", _) => false,
            (_, "Yes" | "No") => false,
            ("standarddialog", _) => true,
            ("navigatepage", "Cancel") => false,
            ("promptdialog", "Cancel") => true,
            ("promptdialog", "OK") => !page_of(&engine, st)
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::SystemAction && c.name.eq_ignore_ascii_case("OK")),
            (_, "Cancel") => false,
            _ => true,
        }
    }

    /// The runs the OK probe measures: a modal page run by the static `Page.RunModal` of its id or of 0, or by a Page
    /// variable's `RunModal`, whose variable did not set `Editable(true)`, with no field argument, and whose code calls
    /// `LookupMode` in no place but OnOpenPage.
    fn built_in_run_measured(&self, st: &St) -> bool {
        let s = st.borrow();
        s.modal
            && s.editable_preset != Some(true)
            && !s.field_run
            && !s.lookup_mode_switched_unmeasured()
            && matches!(s.modal_run, ModalRun::Static | ModalRun::Variable)
    }

    /// `Enabled` of a built-in action the page offers: OK and Cancel of a modal List, Card, Document, ListPlus,
    /// Worksheet or no-PageType page,
    /// run by the static `Page.RunModal` or a Page variable's `RunModal`, are enabled. BC offers them by the lookup mode at
    /// the open, so where OnOpenPage switched it the action it does not offer is not found: Cancel of a page that was no
    /// lookup, and OK of a lookup without a record or new line (`shows_new_line`; corpus PR 2700, not pinned). `LookupMode`
    /// called anywhere else is not measured. The shapes `pinned_builtin_enabled` does not name run under an assumption.
    pub(in crate::pages) fn builtin_enabled(&self, st: &St, which: &str) -> Result<Value, Signal> {
        let object = st.borrow().object as usize;
        let engine = self.engine();
        let page_type = engine.object_facts[object].page_type_lower();
        let measured = matches!(which, "OK" | "Cancel")
            && matches!(page_type, "list" | "card" | "document" | "listplus" | "worksheet" | "")
            && !self.is_request_page(st)
            && st.borrow().modal
            && matches!(st.borrow().modal_run, ModalRun::Static | ModalRun::Variable);
        if !measured {
            return unsupported(format!(
                "Enabled of the built-in action {which} on this page (measured for OK and Cancel of a modal List, Card, Document, ListPlus or Worksheet)"
            ));
        }
        if st.borrow().lookup_mode_switched_unmeasured() {
            return unsupported(format!(
                "Enabled of the built-in action {which} on a page whose code calls LookupMode outside OnOpenPage (not measured)"
            ));
        }
        if !self.pinned_builtin_enabled(st, page_type) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ModalBuiltinOkCancelShapes);
        }
        let (switched_from, on_row) = {
            let s = st.borrow();
            (s.lookup_before_open_trigger, s.cursor == Cursor::Row)
        };
        // A page the platform opened as no lookup or lookup, whose OnOpenPage did not switch it, is answered by `OK()` and
        // `Cancel()` themselves (`builtin_offered`, `lookup_ok_on_no_row`).
        let missing = match switched_from {
            Some(false) => which == "Cancel",
            Some(true) => which == "OK" && !on_row && self.shows_new_line(st, page_type)? != Some(true),
            None => false,
        };
        if missing {
            return Err(error_code(
                format!("The built-in action = {which} is not found on the page."),
                "TestActionNotFound",
            ));
        }
        Ok(Value::Boolean(true))
    }

    /// The shapes of corpus:"PGA BA Builtin Action Enabled" (pages/run-modal/BuiltinActionEnabled.al:201-367): a page on
    /// a row with no trigger, extension, subscriber, `Editable`, `SourceTableView` or temporary source and no
    /// `SetRecord`, `SetTableView` or `Editable` call on its variable; a List run by `Page.RunModal` of its id with its
    /// return value used, with or without Rec, or by a variable; a Card or Worksheet run with Rec and the value used, or
    /// by a variable with `LookupMode(true)`. No field argument.
    fn pinned_builtin_enabled(&self, st: &St, page_type: &str) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let plain = page.triggers.is_empty()
            && page.ext_triggers.is_empty()
            && self.unextended_unsubscribed(st)
            && !engine.program.objects[st.borrow().object as usize]
                .properties
                .iter()
                .any(|(k, _)| {
                    ["Editable", "SourceTableTemporary", "SourceTableView"]
                        .iter()
                        .any(|p| k.eq_ignore_ascii_case(p))
                });
        let s = st.borrow();
        let used_static = s.modal_run == ModalRun::Static
            && s.lookup_kind == LookupKind::StaticRunModal
            && s.lookup
            && !s.field_run
            && !s.lookup_page_from_table;
        let variable =
            s.modal_run == ModalRun::Variable && s.set_record.is_none() && !s.set_view && s.editable_preset.is_none();
        plain
            && s.cursor == Cursor::Row
            && match page_type {
                "list" => used_static || variable,
                "card" | "worksheet" => (used_static && s.static_run_record) || (variable && s.lookup),
                _ => false,
            }
    }

    /// Whether closing part page `st` runs AL code: its or a page extension's OnQueryClosePage or OnClosePage, or a subscriber
    /// of their events.
    pub(in crate::pages) fn runs_close_code(&self, st: &St) -> bool {
        ["onqueryclosepage", "onclosepage"]
            .iter()
            .any(|t| self.declares_or_ext_declares(st, t))
            || self.close_events_subscribed(st)
    }

    /// A subscriber listens to the OnQueryClosePageEvent or OnClosePageEvent of page `st`.
    pub(in crate::pages) fn close_events_subscribed(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        ["onqueryclosepageevent", "onclosepageevent"]
            .iter()
            .any(|e| self.engine().events.is_subscribed(object, e))
    }
}

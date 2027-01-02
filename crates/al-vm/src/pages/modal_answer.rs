//! What a modal page offers and answers, one rule for every page type and run form (assumption `modal-builtin-ok-cancel-shapes`):
//! the lookup mode is the one the page was opened in; which built-in actions exist follows from the page type, that mode and
//! what the page shows (`modal_builtin_found`); the `Action` it returns (`close_action`, `unattended_action`); and the record
//! the caller gets back (`note_left_record`, `hand_back_selection`).

use super::relation_lookup_close::RelationClose;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_fields::Fields;
use al_builtins::record_op::RecordOp;

impl Session {
    /// The built-in action name `close_with` is asked for, as the `Action` the page reports. A
    /// lookup-mode modal reads OK and Cancel as LookupOK and LookupCancel; a page closing itself
    /// (`CurrPage.Close()`) reads as OK in a plain modal and as LookupCancel in lookup mode (corpus
    /// corpus:"MQC Tests", corpus:"MQC Self Close Tests").
    pub(super) fn close_action(&self, st: &St, requested: &str) -> String {
        self.by_opened_mode(
            st,
            |lookup| self.close_action_in(st, requested, lookup),
            Self::action_seen,
        )
    }

    fn close_action_in(&self, st: &St, requested: &str, lookup: bool) -> String {
        let (modal, object) = {
            let s = st.borrow();
            (s.modal, s.object as usize)
        };
        // A confirmation dialog stays Cancel even where the lookup form reads Cancel as LookupCancel (misc/lt-probes-needed-7/
        // corpus:"LT PnG Action Ordinals"/ModalResultsOfAConfirmationDialog `nothing-invoked`).
        if let Some(a) = self.relation_close_action(st) {
            return a.into();
        }
        if requested == "Cancel" && self.engine.object_facts[object].page_type_lower() == "confirmationdialog" {
            return "Cancel".into();
        }
        if !modal && lookup && self.run_in_lookup_mode(st) {
            return if requested == "OK" { "LookupOK" } else { "LookupCancel" }.into();
        }
        match (requested, modal, lookup) {
            ("OK", true, true) if self.lookup_reads_plain_ok(st) => "OK".into(),
            ("OK", true, true) => "LookupOK".into(),
            ("Cancel", true, true) => "LookupCancel".into(),
            ("Close", true, true) => "LookupCancel".into(),
            ("Close", true, false) => "OK".into(),
            ("Close", false, _) => "OK".into(),
            (other, _, _) => other.into(),
        }
    }

    /// What a modal page reports when its handler invoked nothing: the page type decides (corpus
    /// corpus:"TBA Tests" (i)-(k), corpus:"MQC Tests" (b) and (e)).
    pub(super) fn unattended_action(&self, st: &St) -> &'static str {
        self.by_opened_mode(st, |lookup| self.unattended_action_in(st, lookup), Self::action_seen)
    }

    fn unattended_action_in(&self, st: &St, lookup: bool) -> &'static str {
        let object = st.borrow().object as usize;
        let page_type = self.engine.object_facts[object].page_type_lower().to_string();
        match page_type.as_str() {
            "standarddialog" if lookup && self.run_in_lookup_mode(st) => "LookupCancel",
            "standarddialog" | "promptdialog" | "confirmationdialog" => "Cancel",
            _ if lookup && self.lookup_reads_plain_ok(st) => "OK",
            _ if lookup => "LookupCancel",
            _ => "OK",
        }
    }

    /// Whether the measured rule covers page `st`: a modal page with a source table, of one of the nine page types, run by the
    /// static `Page.RunModal` without a field argument, a Page variable or a TableRelation lookup, answered by a TestPage handler. A TableRelation lookup
    /// onto a dialog is not measured (BC raises there).
    /// The page counts as modal from its run on, also after it closed (`relation_row_written` and `GetRecord` ask then).
    pub(super) fn modal_rule(&self, st: &St) -> bool {
        let s = st.borrow();
        let page_type = self.engine.object_facts[s.object as usize].page_type_lower();
        let dialog = matches!(page_type, "navigatepage" | "confirmationdialog" | "standarddialog");
        let runs = match s.lookup_kind {
            LookupKind::Relation => !dialog,
            _ => matches!(s.modal_run, ModalRun::Static | ModalRun::Variable),
        };
        let types = dialog || matches!(page_type, "list" | "card" | "document" | "listplus" | "worksheet" | "");
        s.last_run_modal == Some(true)
            && runs
            && types
            && !s.typed_run_handler
            && !s.field_run
            && !self.is_request_page(st)
            && self.has_source(st)
    }

    /// `modal_rule` for the record the caller gets back: measured over database rows only, after an action that took the row out
    /// of the view only for the pages of `left_row_page`, and with a filtered record of SetRecord only while no code wrote a
    /// filter on the same field.
    pub(super) fn modal_record_rule(&self, st: &St) -> bool {
        self.modal_rule(st)
            && !st.borrow().left_row_unmeasured
            && !self.page_rec(st).borrow().temporary
            && !self.set_record_filters_overwritten(st)
    }

    /// The lookup mode page `st` is in now and the one it was opened in: `CurrPage.LookupMode` in its OnOpenPage does not change
    /// what the page offers and answers. Outside `modal_rule` the mode of now counts.
    fn lookup_modes(&self, st: &St) -> (bool, bool) {
        let (now, opened) = {
            let s = st.borrow();
            (s.lookup, s.opened_as_lookup())
        };
        (
            now,
            if now != opened && self.modal_rule(st) {
                opened
            } else {
                now
            },
        )
    }

    /// `answer` for the lookup mode page `st` was opened in. Assumed where the switched mode gives another one and `seen` says
    /// that AL code can read it.
    fn by_opened_mode<T: PartialEq>(&self, st: &St, answer: impl Fn(bool) -> T, seen: fn(&Self, &St) -> bool) -> T {
        let (now, opened) = self.lookup_modes(st);
        let answered = answer(opened);
        if now != opened && answered != answer(now) && seen(self, st) {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
        answered
    }

    /// AL code reads the `Action` page `st` closes with: its OnQueryClosePage, or the caller of the run (a static
    /// `Page.RunModal` called as a statement drops it; a TableRelation lookup keeps it to itself, `relation_row_written`).
    pub(super) fn action_seen(&self, st: &St) -> bool {
        let returned = {
            let s = st.borrow();
            s.modal_run == ModalRun::Variable || Self::static_run_modal(&s)
        };
        returned || self.declares_or_ext_declares(st, "onqueryclosepage")
    }

    /// The page was run by the static `Page.RunModal` that hands the `Action` back to its caller.
    pub(super) fn static_run_modal(s: &PageState) -> bool {
        s.modal_run == ModalRun::Static && s.lookup_kind == LookupKind::StaticRunModal
    }

    /// The built-in actions a page offers by its type and the lookup mode it was opened in (corpus:"TBA Tests",
    /// the file header of corpus:"TPC Closing Action Tests": a card or a list offers OK and no Cancel; a
    /// StandardDialog both; a NavigatePage only OK; a PromptDialog Cancel, and OK unless it declares
    /// systemaction(OK); a ConfirmationDialog neither). A lookup offers OK and Cancel (corpus:"MQC Tests" (b2) and (d)).
    pub(in crate::pages) fn builtin_offered(&self, st: &St, which: &str) -> bool {
        if self.is_request_page(st) {
            return self.request_builtin_offered(st, which);
        }
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        match (page_type, which) {
            ("confirmationdialog", _) => matches!(which, "Yes" | "No"),
            (_, "Yes" | "No") => false,
            ("standarddialog", _) | ("promptdialog", "Cancel") => true,
            ("navigatepage", _) => which != "Cancel",
            ("promptdialog", "OK") => !page_of(&engine, st)
                .controls
                .iter()
                .any(|c| c.kind == ir::ControlKind::SystemAction && c.name.eq_ignore_ascii_case("OK")),
            (_, "Cancel") => {
                if st.borrow().modal && self.by_opened_mode(st, |lookup| lookup, |_, _| true) {
                    !self.lookup_part_without_cancel(st)
                } else {
                    self.lookup_run_offers_cancel(st)
                }
            }
            _ => true,
        }
    }

    /// Whether the page has the built-in action `which` now. A lookup has OK only while it shows a record or an empty new line.
    pub(in crate::pages) fn modal_builtin_found(&mut self, st: &St, which: &str) -> Result<bool, Signal> {
        if !self.builtin_offered(st, which) {
            return Ok(false);
        }
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        if which != "OK"
            || !st.borrow().modal
            || self.is_request_page(st)
            || !self.has_source(st)
            || matches!(page_type, "confirmationdialog" | "promptdialog" | "navigatepage")
        {
            return Ok(true);
        }
        let (now, opened) = self.lookup_modes(st);
        let pinned = if now {
            self.lookup_ok_pinned(st, page_type)?
        } else {
            Some(true)
        };
        let measured = match (self.modal_rule(st), opened) {
            (false, _) => None,
            (true, false) => Some(true),
            (true, true) => self.shows_record_or_new_line(st, page_type)?,
        };
        if measured.is_some() && measured != pinned {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
        let answer = measured.or(pinned);
        let refusal =
            || format!("OK of a {page_type} page in lookup mode that shows no row (only a list page is pinned)");
        if opened
            && let Some(ok) = self.lookup_ok_after_open_assignment(st, page_type)?
            && answer != Some(ok)
        {
            assume(Assumption::LookupOkOpenEditableAssigned);
            // Only where the earlier rules gave an OK did they also run the close: that one keeps what they did.
            if answer != Some(true) {
                st.borrow_mut().close.refusal_if_query_raises = Some(refusal());
            }
            return Ok(ok);
        }
        answer.ok_or_else(|| Signal::unsupported(refusal()))
    }

    /// The pinned answers: a view with rows has OK, and so has a Worksheet left on its new line over an empty view (corpus PR
    /// 1873 EmptyLookupValidate.al:1210 RunModalWs_Empty_PkFg0); a List or a Card that shows no row from the start has none
    /// (corpus:"LT P129 Page Misc"/TV_GetRecord_AfterLookupOk_FilteredToNoRow, corpus:"LT Y9 Lookup No Row",
    /// corpus:"LT Y61 Stored Rec To Temp Card"/G617b_RecordFilteredToNoRow, corpus:"LT Y68 Pg Tests"/Q3_TestPageHandler_OK_NoRow_Card).
    /// The Worksheet of `worksheet_no_row_has_no_ok` has none on its own assumption.
    fn lookup_ok_pinned(&mut self, st: &St, page_type: &str) -> Result<Option<bool>, Signal> {
        // The client still shows the marked row an OnValidate unmarked, so OK is there (`marked_only_action.rs`).
        let shows_marked_row = Self::shows_marked_view(st) && st.borrow().cursor == Cursor::Row;
        if shows_marked_row || page_type == "standarddialog" || self.page_view_has_rows(st) {
            return Ok(Some(true));
        }
        if st.borrow().empty_open_line_lookup && st.borrow().cursor == Cursor::NewLine {
            return Ok(Some(true));
        }
        if self.worksheet_no_row_has_no_ok(st)? {
            return Ok(Some(false));
        }
        let s = st.borrow();
        let row_left_view = s.lookup_kind == LookupKind::StaticRunModal && s.cursor == Cursor::Row;
        Ok((matches!(page_type, "list" | "card") && !row_left_view).then_some(false))
    }

    /// The page shows a record (the row under the cursor, also one deleted or changed out of the view meanwhile, or the line
    /// New() started) or an empty new line: a typable repeater on a page that is no List and no TableRelation lookup.
    fn shows_record_or_new_line(&mut self, st: &St, page_type: &str) -> Result<Option<bool>, Signal> {
        let (record, relation) = {
            let s = st.borrow();
            let record = s.cursor == Cursor::Row || (s.draft && s.new_by_call);
            (record, s.lookup_kind == LookupKind::Relation)
        };
        if record || (!self.declares(st, "onfindrecord") && self.page_view_has_rows(st)) {
            return Ok(Some(true));
        }
        if page_type == "list" || relation {
            return Ok(Some(false));
        }
        self.typable_repeater(st)
    }

    /// Whether the page has a repeater of its own (not one in a part) the user can type a new row in: neither the repeater nor
    /// the page is `Editable = false` and the page allows an insert (corpus PRs 2804 and 2700 for the page). `ShowCaption` and
    /// `Visible` of the repeater change nothing. `Editable = false` on it decides whatever else it declares, in any order
    /// (corpus PR 2804, the `PLR Repeater Props` codeunits). `None`, not measured: another property of a repeater that is not
    /// `Editable = false`, and a repeater one can type in on a page
    /// with `DeleteAllowed = false` or whose open triggers set `CurrPage.Editable` (OK of those: `lookup_ok_assigned.rs`).
    fn typable_repeater(&self, st: &St) -> Result<Option<bool>, Signal> {
        let engine = self.engine();
        let (object, preset) = (st.borrow().object as usize, st.borrow().editable_preset);
        let page_editable = !flag_denied(&engine, object, "Editable")?;
        if !page_editable && preset == Some(true) {
            return Ok(None);
        }
        if !page_editable || preset == Some(false) || flag_denied(&engine, object, "InsertAllowed")? {
            return Ok(Some(false));
        }
        let page_measured =
            !flag_denied(&engine, object, "DeleteAllowed")? && st.borrow().open_editable == OpenEditable::Unset;
        Ok(match self.own_typable_repeater(st) {
            Some(true) => page_measured.then_some(true),
            other => other,
        })
    }

    /// Of the page's own repeaters: `Some(true)`, one can be typed in; `Some(false)`, none; `None`, not measured.
    pub(super) fn own_typable_repeater(&self, st: &St) -> Option<bool> {
        let engine = self.engine();
        let mut measured = Some(false);
        let controls = &page_of(&engine, st).controls;
        for c in controls.iter().filter(|c| c.kind == ir::ControlKind::Repeater) {
            let not_editable = c.props.iter().any(|(n, v)| {
                n.eq_ignore_ascii_case("Editable")
                    && matches!(v, ir::PropVal::Lit(v) if v.eq_ignore_ascii_case("false"))
            });
            if not_editable {
                continue;
            }
            let decides_nothing = |n: &str| n.eq_ignore_ascii_case("ShowCaption") || n.eq_ignore_ascii_case("Visible");
            if c.props.iter().all(|(n, _)| decides_nothing(n)) {
                return Some(true);
            }
            measured = None;
        }
        measured
    }

    /// `Enabled` of a built-in action the page has (`modal_builtin_found` answered when the handler named it): true, assumed outside the
    /// shapes `pinned_builtin_enabled` names.
    pub(in crate::pages) fn builtin_enabled(&self, st: &St, which: &str) -> Result<Value, Signal> {
        self.mark_new_lookup(st, which, true)?;
        if which == "Preview" && self.is_request_page(st) && self.request_preview_enabled(st) {
            return Ok(Value::Boolean(true));
        }
        if !self.modal_rule(st) {
            return unsupported(format!(
                "Enabled of the built-in action {which} on this page (not measured)"
            ));
        }
        if !self.pinned_builtin_enabled(st) {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
        Ok(Value::Boolean(true))
    }

    /// The shapes of corpus:"PGA BA Builtin Action Enabled" (pages/run-modal/BuiltinActionEnabled.al:201-367): a page on
    /// a row with no trigger, extension, subscriber, `Editable`, `SourceTableView` or temporary source and no
    /// `SetRecord`, `SetTableView` or `Editable` call on its variable; a List run by `Page.RunModal` of its id with its
    /// return value used, with or without Rec, or by a variable; a Card or Worksheet run with Rec and the value used, or
    /// by a variable with `LookupMode(true)`. No field argument.
    fn pinned_builtin_enabled(&self, st: &St) -> bool {
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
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
        let used_static = Self::static_run_modal(&s) && s.lookup && !s.field_run && !s.lookup_page_from_table;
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

    /// Notes the record a closing page hands back ([`Self::record_after_close`]) for `hand_back_selection` and `GetRecord`. Of a
    /// page an action left on another row (`modal_after_action.rs`) it is an assumption, and so is what its close code sees.
    pub(in crate::pages) fn note_left_record(&mut self, st: &St, action: &str, via_action: bool) -> Result<(), Signal> {
        if !self.has_source(st) {
            return Ok(());
        }
        let before = st.borrow().row_before_action.clone();
        let left_row = before.is_some();
        if left_row && self.runs_close_code(st) {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
        if let Some((fields, assumed)) = self.record_after_close(st, action, via_action)? {
            let earlier = (assumed || left_row).then(|| self.earlier_record(st, before, action, via_action));
            let mut s = st.borrow_mut();
            s.selection = Some(fields.into_vec());
            s.selection_assumed = earlier;
        }
        Ok(())
    }

    /// Whether the page stands on a row, and whether on the line its own `New()` call started.
    fn on_row_or_new_line(s: &PageState) -> (bool, bool) {
        (s.cursor == Cursor::Row && !s.draft, s.draft && s.new_by_call)
    }

    /// The record the rule before the assumption leaves when page `st`, on `before` or on the row its Rec holds, closes: that row
    /// after a LookupOK and after a Cancel of a lookup, else `Rec` as it was handed. `GetRecord` of a Page variable reads the row
    /// after every close. LookupOK of a page without a row was refused (`hand_back_selection`).
    fn earlier_record(&self, st: &St, before: Option<EarlierRecord>, action: &str, via_action: bool) -> EarlierRecord {
        let s = st.borrow();
        let variable = s.modal_run == ModalRun::Variable;
        if !variable && action != "LookupOK" && !(action == "LookupCancel" && (via_action || s.field_run)) {
            return EarlierRecord::Callers;
        }
        let (on_row, on_new) = Self::on_row_or_new_line(&s);
        match before {
            Some(before) => before,
            None if on_row || on_new => EarlierRecord::Row(self.page_rec(st).borrow().fields.to_vec()),
            None if variable || action == "LookupOK" => EarlierRecord::Unknown,
            None => EarlierRecord::Callers,
        }
    }

    /// The record the caller gets when page `st` closes, and whether it is an assumption; `None`: nothing to note, `GetRecord`
    /// reads the page's own Rec and `Page.RunModal(Id, Rec)` leaves `Rec` as it is. The one owner of that decision:
    ///
    /// - A statement `Page.RunModal(Id, Rec)` leaves `Rec` alone. The row a Cancel closed on is noted, for `keep_statement_rec` to tell
    ///   whether that can be seen; measured is the test's Cancel of a StandardDialog run by its id
    ///   (corpus-pr2804:"BA StandardDialog Actions 2", the SRStmt cells).
    /// - Cancel of a lookup: [`Self::record_after_cancel`].
    /// - Every other close hands back the row the page shows (corpus:"LT Page RunModal Rec Close"/P174_NonTemp_StartA_HandlerGoToKeyCThenOk
    ///   and siblings), as the page read it when it was changed or deleted meanwhile
    ///   (corpus:"LT Y68 Pg Tests"/Q6_LookupRunModal_RowChangedOutOfView, corpus:"LT Y68 Pg Tests"/Q6_LookupRunModal_RowDeleted), blank
    ///   for a line New() started or no row. A page that reads the record it was handed by its key hands back that stored row
    ///   where it shows none.
    pub(super) fn record_after_close(
        &mut self,
        st: &St,
        action: &str,
        via_action: bool,
    ) -> Result<Option<(Fields, bool)>, Signal> {
        let own_set_record = std::mem::take(&mut st.borrow_mut().own_set_record);
        let rec = self.page_rec(st);
        let row = rec.borrow().fields.clone();
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        let (on_row, on_new, on_line, field_run, used, of_id) = {
            let s = st.borrow();
            let (on_row, on_new) = Self::on_row_or_new_line(&s);
            (
                on_row,
                on_new,
                s.cursor == Cursor::NewLine,
                s.field_run,
                Self::static_run_modal(&s),
                s.static_run_record_only && !s.lookup_page_from_table,
            )
        };
        let lookup_cancel = action == "LookupCancel" && (via_action || field_run);
        let measured = self.modal_record_rule(st);
        if st.borrow().statement_run {
            let cancelled = lookup_cancel || (action == "Cancel" && via_action);
            let assumed = via_action && of_id && page_type == "standarddialog" && measured;
            return Ok((cancelled && (on_row || on_new)).then_some((row, assumed)));
        }
        let pinned = action == "LookupOK" || lookup_cancel;
        let nothing_shown = !on_row && !on_new;
        if !measured
            || st.borrow().lookup_kind == LookupKind::Relation
            || (nothing_shown && self.unmeasured_set_record(st))
        {
            return Ok((pinned && (on_row || on_new)).then_some((row, false)));
        }
        if nothing_shown && st.borrow().empty_after_action && !self.runs_record_triggers(st) {
            return Ok(Some((row, true)));
        }
        let typable = self.line_to_type_in(st, page_type)?;
        let view = self.view_at_close(st, &rec);
        let has_rows = self.view_has_rows(&view);
        let cancelled = on_row && via_action && action == "LookupCancel";
        let by_key = self.reads_by_key(st, page_type, typable);
        match own_set_record {
            // A Card on `SetTableView` whose OnClosePage called `CurrPage.SetRecord` hands back that record
            // (tests/neighbors/fix-11518-record-after-cancel/src/CloseTrigger.al SetRecordInOnClosePage, BC `SET///7`). Every
            // other call of the page's own code keeps the answer for a row that stayed.
            OwnSetRecord::InClose(fields)
                if cancelled
                    && !has_rows
                    && st.borrow().modal_run == ModalRun::Variable
                    && st.borrow().set_view
                    && page_type == "card"
                    && typable == Some(false) =>
            {
                return Ok(Some((fields.into(), true)));
            }
            OwnSetRecord::BeforeClose | OwnSetRecord::InClose(_) => {}
            _ if cancelled => {
                let left = self.record_after_cancel(st, &rec, &view, has_rows, typable, by_key)?;
                let left = left.filter(|fields| !Self::same_stored_images(&row, fields));
                return Ok(left.map(|fields| (fields, true)).or(Some((row, false))));
            }
            _ => {}
        }
        // An unanswered ConfirmationDialog, and one over an empty view, leave Rec alone.
        if page_type == "confirmationdialog" && (action == "Cancel" || (nothing_shown && !has_rows)) {
            return Ok(None);
        }
        if !nothing_shown {
            // A Page variable's own copy takes the row too: its next run opens on it (`reopen_kept_form`).
            return Ok((used || pinned).then_some((row, !pinned)));
        }
        // The new line under the rows the handler walked past is measured on a Worksheet (cells Nxt of the matrix); a row that came
        // in later is not measured.
        let walked = on_line && page_type == "worksheet";
        if has_rows && !walked && (on_line || !self.declares(st, "onfindrecord")) {
            return Ok(None);
        }
        if by_key {
            // The page's Rec is blank now: the key is the one of the record as it was handed. A Card handed one outside its view
            // opened blank (cells C_VB0_None and C_VB1_None of the matrix).
            let set = st.borrow().set_record.clone().filter(|_| page_type == "card");
            let handed = set.or_else(|| st.borrow().rec_before_onopenpage.clone());
            let handed = handed.unwrap_or_else(|| rec.clone());
            if let Some(stored) = self.stored_row(&handed)? {
                return Ok(Some((self.with_page_flowfields(st, &rec, stored.into())?, true)));
            }
        }
        let blank = self.initial_fields(rec.borrow().table as usize);
        Ok(used.then_some((blank, true)))
    }

    /// The record after the test's Cancel of a lookup that shows a row: the client reads the row again in the view. `None`: the row
    /// as the page holds it. Matrix `record-after-close` of corpus PR 2804.
    ///
    /// 1. The stored row, where the view holds it (another code's change comes back).
    /// 2. The view holds other rows: `Find('=<>')` on a page with a repeater, the page's row on a page without one.
    /// 3. The view is empty: the stored row on a page that reads the record it was handed by its key, unless the view filters that
    ///    whole key to one value (cells CQK and CNK, DOK, LGK, PGK); else a blank record, with the value of each field the view
    ///    filters to a single one where the page has no line to type in.
    ///
    /// Not measured, so the page's row: 1 and 2 on a page with a trigger that runs per row, 3 where `typable` is not known.
    fn record_after_cancel(
        &mut self,
        st: &St,
        rec: &Rec,
        view: &Rec,
        has_rows: bool,
        typable: Option<bool>,
        by_key: bool,
    ) -> Result<Option<Fields>, Signal> {
        if has_rows {
            if self.runs_record_triggers(st) {
                return Ok(None);
            }
            let listed = self.has_own_repeater(st);
            let read = Rc::new(RefCell::new(view.borrow().working_copy()));
            self.ret_used = true;
            let found = self.record_op(RecordOp::Find, &read, &mut [Value::Text("=<>".into())])?;
            let row = read.borrow().fields.clone();
            let fields = self.with_page_flowfields(st, rec, row)?;
            let taken = matches!(found, Value::Boolean(true))
                && (listed || Self::same_key(&self.row_key(&read)?, &self.row_key(rec)?));
            return Ok(taken.then_some(fields));
        }
        let Some(typable) = typable else {
            return Ok(None);
        };
        if by_key
            && !self.names_its_key(view)?
            && let Some(stored) = self.stored_row(rec)?
        {
            return self.with_page_flowfields(st, rec, stored.into()).map(Some);
        }
        Ok(Some(self.blank_in_view(view, typable)))
    }

    /// Whether `view` filters every field of the primary key to a single value.
    fn names_its_key(&mut self, view: &Rec) -> Result<bool, Signal> {
        let table = self.table(view)?;
        Ok(table.keys[0]
            .iter()
            .all(|&pos| matches!(Self::single_filter_value(view, pos), Some((_, false)))))
    }

    /// `row` as the closing page reads it: with the FlowFields the page shows (the FlowField cells of the matrix
    /// `record-after-close`, corpus PR 2804). `rec` is the page's Rec and keeps its row.
    pub(super) fn with_page_flowfields(&mut self, st: &St, rec: &Rec, row: Fields) -> Result<Fields, Signal> {
        let page_row = std::mem::replace(&mut rec.borrow_mut().fields, row);
        let calculated = self.calc_row_flowfields(st);
        let fields = std::mem::replace(&mut rec.borrow_mut().fields, page_row);
        calculated.map(|()| fields)
    }

    /// A page that shows one record and no line to type in (`typable`, of `line_to_type_in`) reads the record it was handed by
    /// its key, also outside the view.
    pub(super) fn reads_by_key(&mut self, st: &St, page_type: &str, typable: Option<bool>) -> bool {
        Self::reads_one_record(page_type)
            && typable == Some(false)
            && (Self::static_run_modal(&st.borrow())
                || st.borrow().statement_run
                || st.borrow().run_on_held_row
                || self.handed_by_set_record(st))
    }

    /// Whether page `st`, closed on no row, is a Page variable's with SetRecord where that is not measured. It is measured on a
    /// Card (cells C_VB of the matrix `record-after-close`, corpus PR 2804) and a Document (cells D_VB), neither with
    /// OnFindRecord. The other pages that read by key keep the earlier rules.
    pub(super) fn unmeasured_set_record(&mut self, st: &St) -> bool {
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type_lower();
        Self::reads_one_record(page_type)
            && (!matches!(page_type, "card" | "document") || self.declares(st, "onfindrecord"))
            && self.handed_by_set_record(st)
    }

    /// The page types that read the record they were handed by its key.
    pub(super) fn reads_one_record(page_type: &str) -> bool {
        matches!(page_type, "" | "card" | "document" | "listplus")
    }

    /// Whether page `st` has a repeater of its own, not one in a part.
    pub(super) fn has_own_repeater(&self, st: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        page.controls.iter().any(|c| c.kind == ir::ControlKind::Repeater)
    }

    /// Whether page `st` has a line to type a new row in. A List has none while it is a lookup, whatever its repeater.
    pub(super) fn line_to_type_in(&self, st: &St, page_type: &str) -> Result<Option<bool>, Signal> {
        if page_type == "list" && self.lookup_modes(st).1 {
            return Ok(Some(false));
        }
        self.typable_repeater(st)
    }

    /// A blank record of `view`, with the value of each field it filters to a single one where the page has no line to type in.
    pub(super) fn blank_in_view(&mut self, view: &Rec, typable: bool) -> Fields {
        let mut blank = self.initial_fields(view.borrow().table as usize);
        for pos in (0..blank.len()).filter(|_| !typable) {
            // Two filters on one field, in two filter groups, are not copied, not even equal ones.
            if let Some((value, false)) = Self::single_filter_value(view, pos) {
                blank[pos] = value;
            }
        }
        blank
    }

    /// A copy of the view page `st` closes with, for the close to read in. It takes no mark of the view: no AL code reads it
    /// (tests/neighbors/fix-11518-record-after-cancel, "Card Variable" Clean_Set_Record). The filters that came with the record
    /// of `SetRecord` are not in it (cells VR1 of the matrix `record-after-close`, al-runner issue 12036).
    pub(super) fn view_at_close(&self, st: &St, rec: &Rec) -> Rec {
        let mut view = rec.borrow().working_copy();
        view.view_assumptions.clear();
        if let Some(given) = Self::given_by_set_record(st) {
            let given = given.borrow();
            let one = std::slice::from_ref;
            let came_with_it = |f: &al_builtins::filter::FieldFilter| {
                given
                    .filters
                    .iter()
                    .any(|g| crate::records::same_filters(one(f), one(g)))
            };
            view.filters.retain(|f| !came_with_it(f));
        }
        Rc::new(RefCell::new(view))
    }

    /// `Page.RunModal(Id, Rec)` called as a statement leaves `Rec` alone after OK and after a close by the platform
    /// (corpus:"LT Y41 RunModal Stmt Rec", corpus:"TPARPR Tests"/PageRunModalTargetMovingItsRecAndTheCallersRecord), and
    /// after a Cancel where the row the page showed differs from `Rec`: `Rec` is marked for the measured Cancel
    /// (corpus-pr2804:"BA StandardDialog Actions 2"/StandardDialog_SRStmt_true_plain_ModOut `Cancel>rec=A/caller`;
    /// corpus-pr2804:"RCA D Tests 1"/D_ST_Row_Cancel and D_ST_SetV_Cancel), else
    /// a later use of it refuses.
    fn keep_statement_rec(st: &St, r: &Rec, answer: &Value) {
        let Some(row) = st.borrow_mut().selection.take() else {
            return;
        };
        let cancelled = Self::action_is(answer, "Cancel") || Self::action_is(answer, "LookupCancel");
        if !cancelled || r.borrow().fields.len() != row.len() || Self::same_values(&r.borrow().fields, &row) {
            return;
        }
        if st.borrow().selection_assumed.is_some() {
            crate::records::handed_back::mark(&mut r.borrow_mut());
        } else {
            r.borrow_mut().unpinned_buffer = Some(
                "Rec after Page.RunModal(Id, Rec) called as a statement, closed on another row (whether Rec takes that row is not pinned)",
            );
        }
    }

    /// Whether a TableRelation lookup writes the row its page `related` shows into the field: on LookupOK; from a plain field of a
    /// Card (`from_card`) only while that row is still stored, and then also when the handler invoked nothing or an action that only
    /// closes the page, although the page reports LookupCancel. Measured for a relation without a condition; the lookup of any
    /// other one (`relation`) writes as before.
    pub(super) fn relation_row_written(
        &mut self,
        related: &St,
        from_card: bool,
        relation: &[ir::RelationArm],
        outcome: &Value,
    ) -> Result<bool, Signal> {
        let ok = Self::action_is(outcome, "LookupOK");
        let (switched, on_row, left_alone) = {
            let s = related.borrow();
            let without_ok = matches!(
                s.relation_close,
                Some(RelationClose::Platform | RelationClose::ClosingAction)
            );
            let left_alone = without_ok && !s.open && Self::action_is(outcome, "LookupCancel");
            (
                s.lookup != s.opened_as_lookup(),
                s.cursor == Cursor::Row && !s.draft,
                left_alone,
            )
        };
        // The answer without the measured cells: a page whose OnOpenPage switched the mode off reads OK as plain OK.
        let earlier = ok && !switched;
        let unconditional =
            matches!(relation, [arm] if arm.conditions.is_empty() && arm.wheres.as_ref().is_some_and(Vec::is_empty));
        let written = if !unconditional {
            earlier
        } else if !from_card || !self.modal_record_rule(related) {
            ok
        } else if on_row && (ok || left_alone) {
            let row = self.page_rec(related);
            self.stored_row(&row)?.is_some()
        } else {
            earlier
        };
        if written != earlier {
            assume(Assumption::ModalBuiltinOkCancelShapes);
        }
        Ok(written)
    }

    /// The `Action` a page answered is `name`.
    pub(super) fn action_is(answer: &Value, name: &str) -> bool {
        matches!(answer, Value::Option(n, members) if members.get(*n as usize).is_some_and(|m| m == name))
    }

    /// Writes what `note_left_record` noted into the record `Page.RunModal(Id, Rec)` was given.
    pub(in crate::pages) fn hand_back_selection(&mut self, st: &St, handed: &Option<Rec>, answer: &Value) {
        // What a Page variable's run noted stays for its `GetRecord`; `handed` is then the variable's own copy.
        let for_get_record = {
            let s = st.borrow();
            s.modal_run == ModalRun::Variable && s.selection_assumed.is_some()
        };
        let Some(r) = handed.as_ref().filter(|_| !for_get_record) else {
            return;
        };
        if st.borrow().statement_run {
            Self::keep_statement_rec(st, r, answer);
            return;
        }
        let picked = st.borrow_mut().selection.take();
        let lookup_ok = Self::action_is(answer, "LookupOK");
        let lookup_close = lookup_ok || Self::action_is(answer, "LookupCancel");
        if lookup_close && Self::empty_open_line_rec_unpinned(st, handed) {
            return;
        }
        // The test's Cancel of `Page.RunModal(0, Rec)` over a served empty view hands back the page's Rec (`empty_view_open.rs`).
        let left = || lookup_close.then(|| self.empty_open_hand_back(st)).flatten();
        // Its answer is pinned and known only once the page closed, so it goes before a noted record that is an assumption.
        let mut assumed = st.borrow_mut().selection_assumed.take();
        let picked = if assumed.is_some() {
            let pinned = left();
            assumed = assumed.filter(|_| pinned.is_none());
            pinned.or(picked)
        } else {
            picked.or_else(left)
        };
        let Some(fields) = picked else {
            if lookup_ok && self.has_source(st) && !self.page_view_has_rows(st) {
                r.borrow_mut().unpinned_buffer = Some(
                    "Rec after Page.RunModal(Id, Rec) answered LookupOK on a page that shows no row (what Rec holds then is not pinned)",
                );
            }
            return;
        };
        if r.borrow().fields.len() == fields.len() {
            // The read of the record flags the test, not this write (`records/handed_back.rs`). Values it held before say nothing.
            match assumed {
                None => crate::records::handed_back::end(&mut r.borrow_mut()),
                Some(earlier) => crate::records::handed_back::mark_differing(&mut r.borrow_mut(), &fields, &earlier),
            }
            r.borrow_mut().fields = fields.into();
            let as_read = al_builtins::marks::Transfer::PageGetRecord;
            al_builtins::value::RecordState::copy_buffer_marks(r, &self.page_rec(st), as_read);
        }
    }
}

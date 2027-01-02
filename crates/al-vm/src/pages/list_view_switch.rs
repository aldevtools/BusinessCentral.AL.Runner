//! TestPage View() and Edit() on a list without a card (al-runner issues 6977, 8501). On a list opened for edit View switches the
//! page to view mode and drops the new-row line (corpus:"TP R6977 Probe"/TP6977_PageRun_View_FirstNextWalk, corpus:"TP R6977 Probe"/TP6977_PageRun_NoView_FirstNextWalk, corpus:"TP R6977 Probe"/TP6977_PageRun_InsertNotAllowed_View_FirstNextWalk, corpus:"TP R6977 Probe"/TP6977_OpenEditFiltered_View_FirstNextWalk; R6977ListAfterView.al:125,
//! :142, :164); Edit then switches it back (corpus:"TP R6977B After View"/TP6977B_View_ThenEditInvoke). After that second switch only what the probes read is
//! measured; the rest is refused here. BC reads the row again on each switch (corpus PR 1467, merged): on the list of that probe
//! (`reopen_probe_list`) the switch reads it, Edit also switches the list opened for view, and the page opens again after a
//! Close; on another list the switch runs without a read, as on main, only where `switch_read_unseen` holds.
//!
//! View and Edit on a list without a card switch its own mode (`switch_list_without_card`; without a
//! read, as on main, only where `switch_read_unseen` holds; View on any other page of PageType List
//! opened for edit reads its row, `testpage-row-reread`), and the calls refused after Edit
//! switched it back or switched a list opened for view (`refuse_after_list_edit_back`,
//! `refuse_after_list_edit_back_control`). On the list of corpus PR 1467 only (`reopen_probe_list`:
//! page, table and log procedure line for line, `pinned_body`): the row read of the switch
//! (assumption `list-mode-switch-reads-row`, `measured_switch_read`) and the opens after it
//! (assumption `list-reopen-after-mode-switch`, `reopen_after_switch_measured`).

use super::pinned_body::{Callees, Names, callees_are_or_trace, page_is, table_is};
use super::read_page_again::PartsOfGoneRow;
use super::state::ListViewSwitch;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

const EDIT_BACK: &str =
    "after the built-in View and then Edit switched a list without a card back to edit mode (not pinned)";

const EDIT_FROM_VIEW: &str =
    "after the built-in Edit switched a list without a card opened for view to edit mode (not pinned)";

/// The lines of the probe's page 75641 "RLS Lines" (`pinned_body::page_lines`; corpus PR 1467, merged, at corpus commit 5e238026:
/// testpage/lifecycle/ReopenAfterListModeSwitch.al:39-88). `«T»` is the table's name.
const PROBE_PAGE: [&str; 13] = [
    "PageType = List",
    "SourceTable = \"«T»\"",
    "ApplicationArea = All",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field Line No. in Rows = Line No. {applicationarea=All}",
    "field Description in Rows = Description {applicationarea=All}",
    "field Opens in Rows = var OpenCount: Integer {applicationarea=All; caption='Opens'; editable=false}",
    "trigger onopenpage: begin OpenCount := (OpenCount + 1); Log.Add('open'); end",
    "trigger onaftergetrecord: begin Log.Add((('agr(' + Format(Rec.\"Line No.\")) + ')')); end",
    "trigger onaftergetcurrrecord: begin Log.Add((('agcr(' + Format(Rec.\"Line No.\")) + ')')); end",
    "trigger onnewrecord: begin Log.Add('new'); end",
    "trigger onclosepage: begin Log.Add('close'); end",
];

/// The lines of its table 75640 "RLS Line" (ReopenAfterListModeSwitch.al:23-37; `pinned_body::table_lines`).
const PROBE_TABLE: [&str; 4] = [
    "DataClassification = SystemMetadata",
    "field 1 \"Line No.\": Integer",
    "field 2 \"Description\": Text[30]",
    "key \"Line No.\" {Clustered=true}",
];

/// The procedure the page calls (`pinned_body::callees_are`): Add of codeunit 75642 "RLS Log" (`«L»`;
/// ReopenAfterListModeSwitch.al:102-107).
const PROBE_CALLEES: [&str; 1] = [
    "\"«L»\".Add: begin if (Entries <> '') then begin Entries := (Entries + ' '); end; Entries := (Entries + Line); end",
];

/// The row a View or Edit of a list reads (`Session::list_switch_row`).
enum ListSwitchRow {
    /// The row the list stands on.
    Current,
    /// None: View of a list in LookupMode.
    Unread,
    /// That row is gone: this one beside it (`row_beside_gone_row`), and what the content parts showed.
    Beside(Vec<Value>, PartsOfGoneRow),
}

impl Session {
    /// The enabled built-in Edit or View of a list without a card, invoked. View on the list opened for edit switches the page to
    /// view: a First/Next walk then visits only the rows, no blank new-row line (corpus:"TP R6977 Probe"/TP6977_PageRun_View_FirstNextWalk, corpus:"TP R6977 Probe"/TP6977_PageRun_InsertNotAllowed_View_FirstNextWalk, corpus:"TP R6977 Probe"/TP6977_OpenEditFiltered_View_FirstNextWalk
    /// `n=3`; corpus:"TP R6977 Probe"/TP6977_PageRun_NoView_FirstNextWalk without View `0/; n=4`). The page and its fields are then not editable, SetValue still types into the row,
    /// and Edit is enabled, View not (corpus:"TP R6977B After View"/TP6977B_View_FieldEditable, corpus:"TP R6977B After View"/TP6977B_View_SetValue, corpus:"TP R6977B After View"/TP6977B_View_EditViewActions): view mode serves these. Edit after that View
    /// switches the page back to edit on the same row (corpus:"TP R6977B After View"/TP6977B_View_ThenEditInvoke `back|page=Yes;back|description=Yes;
    /// back|editEnabled=No;back|viewEnabled=Yes;back|row=10000`); whether the new-row line comes back is not pinned
    /// (`refuse_after_list_edit_back`). The pinned lists have no code and no FlowField: on another list the switch runs without a
    /// read only where `switch_read_unseen` holds. On the probe's list each switch reads the row again, and Edit
    /// switches the list opened for view to edit (`measured_switch_read`); Edit on another list opened for view is refused.
    pub(super) fn switch_list_without_card(&mut self, st: &St, edit: bool) -> Result<Value, Signal> {
        let state = st.borrow().list_view;
        let to = match (edit, state) {
            (false, _) => {
                if st.borrow().cursor != Cursor::Row || st.borrow().draft {
                    return unsupported(
                        "TestAction View of a list without a card that stands on the new-row line, a typed row or no row",
                    );
                }
                PageMode::View
            }
            // Edit is enabled only in view mode: after View, or on the list opened for view.
            (true, ListViewSwitch::InView | ListViewSwitch::EditBackThenView | ListViewSwitch::None) => PageMode::Edit,
            (true, ListViewSwitch::EditBack | ListViewSwitch::EditFromView) => return Ok(Value::Null),
        };
        let name = if edit { "Edit" } else { "View" };
        let read = self.reopen_probe_list(st)?;
        let row = if read {
            self.measured_switch_read(st, edit)?
        } else {
            None
        };
        if read && row.is_none() {
            return unsupported(format!(
                "TestAction.Invoke of the built-in {name} of a list without a card that reads its row again, not on the first \
                 stored, unchanged row of a page the test opened in this test method, or in a state not measured (corpus PR \
                 1467)"
            ));
        }
        // Any other page of PageType List reads the row it stands on too (`testpage-row-reread`, corpus PR 3047 "RV List View
        // Tests": triggers, extension, subscriber, expression, FlowField, filter, changed row), and a modal or temporary list
        // what `list_switch_row` says. Refused there: a Worksheet (BC raises a NullReferenceException, Worksheet_View).
        let seen = !read && !self.switch_read_unseen(st)?;
        if seen
            && self.is_list_page(st)
            && let Some(row) = self.list_switch_row(st, edit, state)?
        {
            return self.switch_list_and_read(st, edit, row);
        }
        if seen {
            return unsupported(format!(
                "TestAction.Invoke of the built-in {name} of a list without a card where a page trigger, a page extension, a \
                 subscriber, a FlowField, an expression or part control or a changed row could see the row read again (BC \
                 reads it on the switch, corpus PR 1467)"
            ));
        }
        if (edit, state, read) == (true, ListViewSwitch::None, false) {
            return unsupported(
                "TestAction.Invoke of the built-in Edit of a list without a card opened for view (measured on one list only, \
                 corpus PR 1467)",
            );
        }
        {
            let mut s = st.borrow_mut();
            match (edit, state) {
                (false, _) => {
                    s.new_line = false;
                    s.list_view.switched_to_view();
                }
                (true, ListViewSwitch::None) => s.list_view.edited_from_view(),
                (true, _) => {
                    s.list_view.edit_invoked();
                }
            }
        }
        let switched = self.switch_mode(st, to)?;
        if let Some(stored) = row {
            assume(Assumption::ListModeSwitchReadsRow);
            self.read_row_on_switch(st, stored)?;
        }
        Ok(switched)
    }

    /// What View on the list `st` opened for edit, or Edit after that View, reads when the read can be seen. `None`: not
    /// measured, the switch is refused. Edit after View is measured on a list with parts (B1_ListPart_Rows to
    /// B6_Both_Empty_Write), on a temporary source (B7_TempList) and on a modal list, a row that is gone on a modal list and one the test opened for edit.
    fn list_switch_row(&mut self, st: &St, edit: bool, state: ListViewSwitch) -> Result<Option<ListSwitchRow>, Signal> {
        let to_view = !edit && state == ListViewSwitch::None;
        let back_to_edit = edit && state == ListViewSwitch::InView;
        if !to_view && !back_to_edit {
            return Ok(None);
        }
        let (modal, lookup) = {
            let s = st.borrow();
            (s.modal, s.modal && s.lookup)
        };
        let rec = self.page_rec(st);
        let temporary = rec.borrow().temporary;
        // C_ListLookup_View_Same, _Changed, _Deleted, _OutOfView.
        if lookup && to_view {
            return Ok(Some(ListSwitchRow::Unread));
        }
        // A content part without rows is measured on a Card only (C_List, C_ListPart).
        let content = self.content_parts(st);
        if content.iter().any(|p| p.borrow().cursor != Cursor::Row) {
            return Ok(None);
        }
        let with_parts = !st.borrow().parts.is_empty();
        if self.page_row_in_view(st)? {
            let measured = to_view || modal || temporary || with_parts;
            return Ok(measured.then_some(ListSwitchRow::Current));
        }
        // C_List_View_Deleted, _OutOfView, C_List_Edit_Deleted, _OutOfView; with parts A_Modal_Deleted, A_Lookup_Deleted,
        // A_Open_Deleted; the last row G06LastDeleted0Parts, G09LastDeleted0PartsEdit, G11LastOutOfView0Parts.
        let (measured_open, stored) = {
            let s = st.borrow();
            (modal || s.opened_by_test, !temporary)
        };
        if !measured_open || !stored || self.declares(st, "onfindrecord") {
            return Ok(None);
        }
        let Some(parts) = self.parts_beside_gone_row(st)? else {
            return Ok(None);
        };
        let Some(row) = self.row_beside_gone_row(st)? else {
            return Ok(None);
        };
        // A followed row without part rows is measured on View only (V2MidTargetWithoutLines).
        if !to_view && !self.parts_have_rows_at(st, &row)? {
            return Ok(None);
        }
        Ok(Some(ListSwitchRow::Beside(row, parts)))
    }

    /// The View or Edit of a list whose read of the row can be seen.
    fn switch_list_and_read(&mut self, st: &St, edit: bool, row: ListSwitchRow) -> Result<Value, Signal> {
        {
            let mut s = st.borrow_mut();
            if edit {
                s.list_view.edit_invoked();
            } else {
                s.new_line = false;
                s.list_view.switched_to_view();
            }
        }
        let mode = if edit { PageMode::Edit } else { PageMode::View };
        match row {
            ListSwitchRow::Current => self.switch_mode_and_read(st, mode),
            ListSwitchRow::Unread => {
                assume(Assumption::TestPageRowReread);
                self.switch_mode(st, mode)
            }
            ListSwitchRow::Beside(row, parts) => {
                let v = self.switch_mode(st, mode)?;
                self.move_list_from_gone_row(st, row, parts, edit)?;
                Ok(v)
            }
        }
    }

    /// Whether `st` is the list of corpus PR 1467 (merged; testpage/lifecycle/ReopenAfterListModeSwitch.al, measured on a local BC
    /// of each supported major): not a part; the page, its source table and the procedure the page calls read line for line as
    /// the probe's (`PROBE_PAGE`, `PROBE_TABLE`, `PROBE_CALLEES`), under any object names, with no extension and no subscriber
    /// of the page, the table or the log codeunit (`pinned_body::page_is`, `table_is`, `callees_are_or_trace`: or the shared
    /// trace's Add); Rec in the plain view of
    /// its primary key (no filter, ascending, no marks). The table's lines leave out the platform's own fields (ids from
    /// 2000000000): the probe gave the same result on BC 27, 28 and 29, and on BC 29 every table has the platform's user-name
    /// FlowFields; the page's lines show none of them. The rules of `list-mode-switch-reads-row`, `list-reopen-after-mode-switch`
    /// and `mode-actions-bound-to-earlier-open` are measured on it only.
    pub(super) fn reopen_probe_list(&self, st: &St) -> Result<bool, Signal> {
        let code = {
            let engine = self.engine();
            let object = st.borrow().object as usize;
            let table = self.page_rec(st).borrow().table as usize;
            let (mut callees, mut names) = (Callees::new(), Names::default());
            page_is(&engine, object, &PROBE_PAGE, &mut callees, &mut names)
                && table_is(&engine, table, &PROBE_TABLE, &mut callees, &mut names)
                && callees_are_or_trace(&engine, &[table], &callees, &PROBE_CALLEES, &mut names)
        };
        Ok(code && st.borrow().host.is_none() && self.rec_view_is(st, 0))
    }

    /// Whether nothing on the list `st` can see its row read again, as on the pinned lists (corpus:page:"TP R6977B Lines",
    /// corpus:page:"TP R6977 Lines", corpus:page:"TP R6977 Lines No Insert", corpus:page:"TPMS Plain List": no trigger, fields of Rec). BC reads the row on the
    /// switch (corpus PR 1467, merged: ReopenAfterListModeSwitch.al `view-1`, `edit-1`); main's switch without a read is kept only
    /// where: the page and its page extensions have no OnAfterGetRecord or OnAfterGetCurrRecord; nothing subscribes to the page's
    /// events; no part; every field control is bound to a Normal field of Rec, a page variable or a caption; and the row the page
    /// stands on is as stored, as the window read it and as the page shows it. Other page triggers (OnFindRecord, OnNextRecord)
    /// are not checked.
    fn switch_read_unseen(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object as usize;
        let code_unseen = {
            let engine = self.engine();
            let page = page_of(&engine, st);
            let fields = &engine.field_facts[table];
            let reads = |n: &str| matches!(n, "onaftergetrecord" | "onaftergetcurrrecord");
            page.triggers.iter().all(|(n, _)| !reads(n))
                && page.ext_triggers.iter().all(|(n, _, _)| !reads(n))
                && !engine.events.any_subscriber_of(st.borrow().object as usize)
                && page.controls.iter().all(|c| match (&c.kind, &c.binding) {
                    (
                        ir::ControlKind::Repeater
                        | ir::ControlKind::Group
                        | ir::ControlKind::CueGroup
                        | ir::ControlKind::Action
                        | ir::ControlKind::ActionGroup
                        | ir::ControlKind::SystemAction,
                        _,
                    ) => true,
                    (ir::ControlKind::Field, ir::Binding::Field(f)) => {
                        fields.get(*f).is_some_and(|x| x.class == ir::FieldClass::Normal)
                    }
                    (ir::ControlKind::Field, ir::Binding::Var(_) | ir::Binding::Caption) => true,
                    _ => false,
                })
        };
        if !code_unseen {
            return Ok(false);
        }
        let key = self.row_key(&rec)?;
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let s = st.borrow();
        Ok(Self::same_values(&rec.borrow().fields, &stored)
            && s.window.iter().any(|w| {
                Self::same_key(&w.key, &key)
                    && Self::same_values(&w.stored, &stored)
                    && Self::same_values(&w.shown, &stored)
            }))
    }

    /// The switch of `switch_list_without_card` on the probe's list reads its row the way the probe measured: View on the page
    /// the test opened for edit, before any switch (`view-1` of every cell: `[agr(10000) agcr(10000)]`); Edit after that View
    /// (`edit-1`); Edit on the page the test opened for view (OpenView_Edit_Close_OpenEdit_Reads `edit-1`, `edit1|page = Yes`).
    /// Each with the page on its first row, which is stored and unchanged since the page showed it, nothing typed, the page
    /// opened in the running test method. The stored row when it does.
    fn measured_switch_read(&mut self, st: &St, edit: bool) -> Result<Option<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let stored = self.stored_row(&rec)?;
        let s = st.borrow();
        let state = match (edit, s.list_view) {
            (false, ListViewSwitch::None) => s.mode == PageMode::Edit && !s.mode_switched_since_open,
            (true, ListViewSwitch::InView) => s.mode == PageMode::View,
            (true, ListViewSwitch::None) => s.mode == PageMode::View && !s.mode_switched_since_open,
            (
                _,
                ListViewSwitch::InView
                | ListViewSwitch::EditBack
                | ListViewSwitch::EditBackThenView
                | ListViewSwitch::EditFromView,
            ) => false,
        };
        let first = s.window.from_start
            && s.window.first().is_some_and(|w| {
                Self::same_key(&w.key, &key) && stored.as_ref().is_some_and(|v| Self::same_values(&w.stored, v))
            });
        let measured = state
            && first
            && s.opened_by_test
            && s.opened_in_test_method == self.pages.test_methods_started
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty;
        Ok(stored.filter(|_| measured))
    }

    /// The row the page stands on, read again from the table (`stored`): OnAfterGetRecord, then OnAfterGetCurrRecord
    /// (ReopenAfterListModeSwitch.al `view-1`, `edit-1`: `[agr(10000) agcr(10000)]`). The window keeps what the read showed.
    fn read_row_on_switch(&mut self, st: &St, stored: Vec<Value>) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        rec.borrow_mut().fields = stored.clone().into();
        self.populate_current(st)?;
        let shown = rec.borrow().fields.clone();
        let at = st.borrow().window.at(&key);
        if let Some(at) = at {
            let window = &mut st.borrow_mut().window;
            window[at].stored = stored;
            window.row_read(at, shown.into_vec());
        }
        self.current_record_trigger(st, None)
    }

    /// A page call after View and then Edit on a list without a card: Editable, ValidationErrorCount, Close and taking the
    /// built-in Edit and View actions are pinned (corpus:"TP R6977B After View"/TP6977B_View_ThenEditInvoke, corpus:"TP R6977B After View"/TypeDescription). After Edit on a list opened for
    /// view Editable, Close and taking the actions are measured (ReopenAfterListModeSwitch.al OpenView_Edit_Close_OpenEdit_Reads).
    /// The opens `reopen_after_switch_measured` names pass. A walk, New and the rest are not: whether the new-row line comes
    /// back is unmeasured.
    pub(super) fn refuse_after_list_edit_back(&self, st: &St, m: PageMethod) -> Result<(), Signal> {
        let state = st.borrow().list_view;
        // The Page variable's GetRecord after its RunModal (C_List_Edit_Same, C_List_Edit_Deleted).
        let ran_modal = st.borrow().modal || st.borrow().last_run_modal == Some(true);
        if state == ListViewSwitch::EditBack && m == PageMethod::GetRecord && ran_modal {
            assume(Assumption::TestPageRowReread);
            return Ok(());
        }
        let (allowed, after) = match state {
            ListViewSwitch::EditBack | ListViewSwitch::EditBackThenView => (
                matches!(
                    m,
                    PageMethod::Editable
                        | PageMethod::ValidationErrorCount
                        | PageMethod::Close
                        | PageMethod::Edit
                        | PageMethod::View
                ),
                EDIT_BACK,
            ),
            ListViewSwitch::EditFromView => (
                matches!(
                    m,
                    PageMethod::Editable | PageMethod::Close | PageMethod::Edit | PageMethod::View
                ),
                EDIT_FROM_VIEW,
            ),
            ListViewSwitch::None | ListViewSwitch::InView => return Ok(()),
        };
        if allowed {
            return Ok(());
        }
        if self.reopen_after_switch_measured(st, m)? {
            assume(Assumption::ListReopenAfterModeSwitch);
            return Ok(());
        }
        unsupported(format!("TestPage.{m} {after}"))
    }

    /// The opens of the probe's list after a switch that ReopenAfterListModeSwitch.al measured (corpus PR 1467, merged): after View
    /// and Edit and a clean `TestPage.Close()`, OpenEdit, OpenView and OpenNew open a fresh page (ViewEdit_Close_OpenEdit_Reads,
    /// _Walk, _SwitchAgain, ViewEdit_SetValue_Close_OpenEdit_ShowsValue, ViewEdit_Close_OpenView_Reads, _WalkThenEdit,
    /// ViewEdit_Close_OpenNew_Reads; `list_view` is reset at open); OpenEdit on that page still open raises 'The TestPage is
    /// already open.' and changes nothing (ViewEdit_OpenEditWithoutClose, `page_open`); after Edit on the list opened for view
    /// and a clean Close, OpenEdit opens a fresh page (OpenView_Edit_Close_OpenEdit_Reads). Each in the test method the earlier
    /// page opened in: the probe measures nothing across two test methods.
    fn reopen_after_switch_measured(&self, st: &St, m: PageMethod) -> Result<bool, Signal> {
        let measured = {
            let s = st.borrow();
            let after_close = !s.open && s.closed_by == Some(ClosedBy::TestClose);
            let this_test_method = s.opened_in_test_method == self.pages.test_methods_started;
            this_test_method
                && match (s.list_view, m) {
                    (ListViewSwitch::EditBack, PageMethod::OpenEdit) => after_close || s.open,
                    (ListViewSwitch::EditBack, PageMethod::OpenView | PageMethod::OpenNew) => after_close,
                    (ListViewSwitch::EditFromView, PageMethod::OpenEdit) => after_close,
                    _ => false,
                }
        };
        Ok(measured && self.reopen_probe_list(st)?)
    }

    /// A control call in the same states. After View and Edit the fields are pinned (Editable, Value, SetValue:
    /// corpus:"TP R6977B After View"/TP6977B_View_ThenEditInvoke, corpus:"TP R6977B After View"/TypeDescription) and so are Enabled reads of the built-in actions (corpus:"TP R6977B After View"/TP6977B_View_ThenEditInvoke); invoking Edit or
    /// View again is not. After Edit on a list opened for view only Editable of a field and Enabled of the built-in actions are
    /// measured (ReopenAfterListModeSwitch.al OpenView_Edit_Close_OpenEdit_Reads `edit1|desc`, `edit1|editEnabled`).
    pub(super) fn refuse_after_list_edit_back_control(&self, c: &ControlRef, m: PageMethod) -> Result<(), Signal> {
        let state = c.page.borrow().list_view;
        match (state, &c.target) {
            (ListViewSwitch::EditBack | ListViewSwitch::EditBackThenView, ControlTarget::BuiltIn(name))
                if m == PageMethod::Invoke && matches!(name.as_str(), "Edit" | "View") =>
            {
                unsupported(format!("TestAction.{m} of the built-in {name} {EDIT_BACK}"))
            }
            (ListViewSwitch::EditFromView, ControlTarget::Control(_)) if m == PageMethod::Editable => Ok(()),
            (ListViewSwitch::EditFromView, ControlTarget::BuiltIn(name))
                if m == PageMethod::Enabled && matches!(name.as_str(), "Edit" | "View") =>
            {
                Ok(())
            }
            (ListViewSwitch::EditFromView, _) => unsupported(format!("{m} of a control {EDIT_FROM_VIEW}")),
            _ => Ok(()),
        }
    }
}

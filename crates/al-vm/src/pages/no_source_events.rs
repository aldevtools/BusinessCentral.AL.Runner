//! The platform page events of a page without a source table (al-runner issue 7430; corpus
//! corpus:"LT PNS Events" with its fixtures NoSourcePageFixtures.al). Such a page raises only OnOpenPageEvent,
//! OnAfterGetCurrRecordEvent, OnQueryClosePageEvent and OnClosePageEvent, each after the page's own trigger of that name; the
//! record events never fire (there is no record), and a subscriber cannot take Rec or xRec (AL0441). Pinned for these page
//! types: Card, List, Worksheet, ListPlus, StandardDialog, NavigatePage, CardPart and ListPart; every other page type (a Role
//! Center among them) is refused at the open. Each further rule below names the page types and the shape its pins cover; a
//! neighbor keeps the earlier behavior or is refused.
//!
//! Pages without a source table as corpus:"LT PNS Events" pins them (al-runner
//! issue 7430): the four platform events such a page raises, OpenNew by page type, the refresh after
//! an action, New/Next/Previous/First/Last, Cancel in lookup mode, the close after a handler error,
//! CurrPage.Close in OnOpenPage, the part close order of a host Card, Processing actions of a
//! StandardDialog. Each rule is limited to the page types and shape its pins cover; "opened with
//! OpenEdit" is `PageState::test_open_edit` (the test's own OpenEdit, top level, not modal, not a
//! trapped run). A Role Center is refused. Entry points: `no_source_page_event` (by `page_event`),
//! `no_source_event_refusal`, `no_source_move` (by `page_move`), `no_source_open_new`.

use super::*;
use al_builtins::page_op::PageMethod;

/// The page types whose open and close corpus:"LT PNS Events" pins (`""` is a page without a PageType, a Card). A Role Center
/// is not one: its parts open and close in their own order there (corpus:"LT PNS Events"/NoSourceRoleCenter_OpenView_EventLog), which the client does not build.
const PINNED_TYPES: [&str; 9] = [
    "",
    "card",
    "list",
    "worksheet",
    "listplus",
    "standarddialog",
    "navigatepage",
    "cardpart",
    "listpart",
];

/// The page types on which an action is pinned to run OnAfterGetCurrRecord once after it, also after CurrPage.Update(true) and
/// Update(false) (corpus:"LT PNS Events"/NoSourceCard_Action_UpdateTrue_EventLog, corpus:"LT PNS Events"/NoSourceCard_Action_UpdateFalse_EventLog UpdateFalse, corpus:"LT PNS Events"/NoSourceList_Action_UpdateTrue_EventLog, corpus:"LT PNS Events"/NoSourceList_Action_UpdateFalse_EventLog, corpus:"LT PNS Events"/NoSourceList_Action_CloseSelf_EventLog List,
/// corpus:"LT PNS Events"/NoSourceWorksheet_Action_UpdateTrue_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Action_UpdateFalse_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Action_CloseSelf_EventLog Worksheet, corpus:"LT PNS Events"/NoSourceListPlus_Action_UpdateTrue_EventLog, corpus:"LT PNS Events"/NoSourceListPlus_Action_UpdateFalse_EventLog, corpus:"LT PNS Events"/NoSourceListPlus_Action_CloseSelf_EventLog ListPlus, corpus:"LT PNS Events"/NoSourceNavPage_Action_UpdateTrue_EventLog, corpus:"LT PNS Events"/NoSourceNavPage_Action_UpdateFalse_EventLog, corpus:"LT PNS Events"/NoSourceNavPage_Action_CloseSelf_EventLog NavigatePage; the card also corpus:"LT P146 Page Expr SetValue"/P146_NoSourceTable_SetValue_And_Action).
const ACTION_TYPES: [&str; 6] = ["", "card", "list", "worksheet", "listplus", "navigatepage"];

/// The page types on which New, Next, Previous, First and Last are pinned, each after OpenEdit (corpus:"LT PNS Events"/NoSourceCard_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Last_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Last_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Last_EventLog).
const NAVIGATE_TYPES: [&str; 4] = ["", "card", "list", "worksheet"];

/// The page types on which an action after a SetValue on an expression control is pinned: the page refreshes after the action
/// and the expression controls read as they are now (corpus:"W1 Controls Tests"/TempRecordControl_SetValue on a Card,
/// testpage/no-source-controls/NoSourceArrayAndWizard.al:302 Wizard_SetValues_ThenNextAction_EnabledAndVisible on a NavigatePage).
const EXPR_SET_ACTION_TYPES: [&str; 3] = ["", "card", "navigatepage"];

/// The page types on which a ModalPageHandler error closes the page with its close triggers (corpus:"LT PNS Events"/NoSourceNavPage_RunModal_Cancel_EventLog
/// NavigatePage, corpus:"LT PNS Events"/NoSourceCardPart_RunModal_Cancel_EventLog CardPart, corpus:"LT PNS Events"/NoSourceListPart_RunModal_Cancel_EventLog ListPart).
const HANDLER_ERROR_CLOSE_TYPES: [&str; 3] = ["navigatepage", "cardpart", "listpart"];

/// The page types on which Cancel of a modal run in lookup mode runs OnAfterGetCurrRecord before it closes
/// (corpus:"LT PNS Events"/NoSourceCard_RunModal_Cancel_EventLog, corpus:"LT PNS Events"/NoSourceList_RunModal_Cancel_EventLog List, corpus:"LT PNS Events"/NoSourceWorksheet_RunModal_Cancel_EventLog Worksheet, corpus:"LT PNS Events"/NoSourceListPlus_RunModal_Cancel_EventLog ListPlus, corpus:"LT PNS Events"/NoSourceStdDialog_RunModal_Cancel_EventLog StandardDialog).
const LOOKUP_CANCEL_TYPES: [&str; 6] = ["", "card", "list", "worksheet", "listplus", "standarddialog"];

/// The `Editable` values of a List over no table that corpus PR 2024 measured for a static run.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum NoSourceListEditable {
    /// No Editable property (the pins of corpus:"LT PNS Events"/NoSourceList_RunModal_OK_EventLog are this page).
    Unset,
    /// `Editable = false`.
    False,
}

/// The record a static `Page.Run` or `Page.RunModal` was handed.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum RunRecord {
    None,
    /// A Record variable of the database with no filter, mark or other company.
    Plain,
    /// A temporary or filtered record, or a RecordRef.
    Other,
}

/// What OpenNew does on a page over no table.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(in crate::pages) enum NoSourceNew {
    /// Fails with DB:ClientInsertDenied after OnOpenPage and OnOpenPageEvent.
    Denied,
    /// Opens as OpenView does.
    AsView,
}

/// The events such a page raises, with the parameters other than Rec their subscribers may take.
const RAISED: [&str; 4] = [
    "onopenpageevent",
    "onaftergetcurrrecordevent",
    "onqueryclosepageevent",
    "onclosepageevent",
];

impl Session {
    /// Whether `st` is a page over no table, not a request page (it has its own rules), of a page type in `types`.
    fn no_source_of(&self, st: &St, types: &[&str]) -> bool {
        let object = st.borrow().object as usize;
        !self.has_source(st)
            && !self.is_request_page(st)
            && types.contains(&self.engine.object_facts[object].page_type_lower())
    }

    /// The `Editable` of a List over no table that a static `Page.Run` or `Page.RunModal` runs, when it is one of the two values
    /// the probe of corpus PR 2024 measured (`Unset`, `False`); a List with Editable = true, a property, a control other than a field or a page extension the probe pages lacked, another page type, a page with a
    /// source table and a request page give `None` and keep what they had.
    pub(in crate::pages) fn no_source_static_list(&self, st: &St) -> Option<NoSourceListEditable> {
        if !self.no_source_of(st, &["list"]) {
            return None;
        }
        let object = st.borrow().object as usize;
        let only_measured_properties = self.engine.program.objects[object].properties.iter().all(|(k, _)| {
            ["PageType", "ApplicationArea", "UsageCategory", "Editable"]
                .iter()
                .any(|p| k.eq_ignore_ascii_case(p))
        });
        // The probe pages had field controls only and no page extension; a part, an action, a group or an extension may add an
        // open or close trigger or an action the probe did not run.
        let only_measured_layout = self.engine.program.objects[object]
            .page
            .as_ref()
            .is_some_and(|p| p.extensions.is_empty() && p.controls.iter().all(|c| c.kind == al_ir::ControlKind::Field));
        if !only_measured_properties || !only_measured_layout {
            return None;
        }
        match self.object_property(object, "Editable") {
            None => Some(NoSourceListEditable::Unset),
            Some(v) if v.eq_ignore_ascii_case("false") => Some(NoSourceListEditable::False),
            Some(_) => None,
        }
    }

    /// A static `Page.Run` or `Page.RunModal` of a List over no table (`no_source_static_list`), checked before anything opens.
    /// A Record variable of the database (`RunRecord::Plain`) handed to it is of another table than the page's, which BC
    /// refuses with `The table IDs do not match.` before a trigger, an event or the handler runs, whether the result is used
    /// (corpus PR 2024: Unset_RunModalIdRec_ResultUsed_NoRow_TableIdMismatch, Unset_RunModalIdRec_Statement_TableIdMismatch,
    /// Unset_RunModalIdRec_InIf_TableIdMismatch, Unset_RunIdRec_TableIdMismatch and the same for False;
    /// `assumption sourceless-list-record-table-mismatch`). Install code keeps the install rule first (`run_page_ui_with`: it
    /// refuses a record there, and nothing measured the error's priority). The other shapes (a temporary or filtered record, a
    /// RecordRef, a field argument, a page name, id 0, Editable = true, another page type) keep what they had.
    pub(in crate::pages) fn sourceless_static_list_run(
        &self,
        st: &St,
        handed: RunRecord,
        field: bool,
        explicit_id: bool,
    ) -> Result<(), Signal> {
        if handed != RunRecord::Plain || field || !explicit_id || self.install_run_without_client() {
            return Ok(());
        }
        if self.no_source_static_list(st).is_none() {
            return Ok(());
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SourcelessListRecordTableMismatch);
        Err(table_id_mismatch())
    }

    /// After the TestPage handler of a static `Page.RunModal` whose result is used ran, over a page with no table: main read the
    /// page's Rec for the hand-back (`empty_open_hand_back`) and panicked for `Page.RunModal(0, Rec)` and for a List with
    /// `Editable = false`. The List of the probe (`no_source_static_list` = `False`, an explicit id) answers as the pinned List
    /// with Editable unset does: OK reads LookupOK, Cancel LookupCancel with one more OnAfterGetCurrRecord pair after the
    /// handler (corpus PR 2024: False_RunModalId_OK_ActionAndEventLog, False_RunModalId_Cancel_ActionAndEventLog;
    /// `assumption sourceless-list-readonly-runmodal`). The rest of the shapes main panicked on stay not run.
    pub(in crate::pages) fn sourceless_hand_back_measured(&self, st: &St) -> Result<(), Signal> {
        let (static_lookup, zero) = {
            let s = st.borrow();
            (
                s.lookup && s.lookup_kind == LookupKind::StaticRunModal && !s.statement_run,
                s.lookup_page_from_table,
            )
        };
        let object = st.borrow().object as usize;
        let list = self.engine.object_facts[object].page_type == Some(al_ir::PageType::List);
        let readonly = self
            .object_property(object, "Editable")
            .is_some_and(|v| v.eq_ignore_ascii_case("false"));
        let main_read_rec = static_lookup
            && !self.has_source(st)
            && (zero || list && readonly && self.object_property(object, "SourceTableTemporary").is_none());
        if !main_read_rec {
            return Ok(());
        }
        if !zero && self.no_source_static_list(st) == Some(NoSourceListEditable::False) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SourcelessListReadonlyRunmodal);
            return Ok(());
        }
        unsupported(
            "the hand-back of Page.RunModal over a page without a source table, other than the measured read-only List (not pinned)",
        )
    }

    /// A page over no table of a page type corpus:"LT PNS Events" pins for open and close.
    pub(in crate::pages) fn no_source_type_pinned(&self, st: &St) -> bool {
        self.no_source_of(st, &PINNED_TYPES)
    }

    /// A page over no table on which an action runs OnAfterGetCurrRecord once after it (`ACTION_TYPES`).
    pub(in crate::pages) fn no_source_action_refresh_pinned(&self, st: &St) -> bool {
        self.no_source_of(st, &ACTION_TYPES)
    }

    /// A page over no table on which an action after a SetValue on an expression control is pinned (`EXPR_SET_ACTION_TYPES`).
    pub(in crate::pages) fn no_source_expr_set_action_pinned(&self, st: &St) -> bool {
        self.no_source_of(st, &EXPR_SET_ACTION_TYPES)
    }

    /// A page over no table that a ModalPageHandler error closes with its close triggers (`HANDLER_ERROR_CLOSE_TYPES`).
    pub(in crate::pages) fn no_source_handler_error_close_pinned(&self, st: &St) -> bool {
        self.no_source_of(st, &HANDLER_ERROR_CLOSE_TYPES)
    }

    /// The one entry condition of New, Next, Previous, First and Last on a page over no table. Everything else (OpenView,
    /// OpenNew, a page a Page variable or Page.Run ran that the test trapped, a modal page in its handler, a part, another page
    /// type) is refused as before.
    fn no_source_navigate_pinned(&self, st: &St) -> bool {
        // The page type: a Card, a List or a Worksheet over no table (corpus:"LT PNS Events"/NoSourceCard_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Last_EventLog Card, corpus:"LT PNS Events"/NoSourceList_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Last_EventLog List,
        // corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Last_EventLog Worksheet).
        self.no_source_of(st, &NAVIGATE_TYPES)
            // The open: the test's own `P.OpenEdit()` on the top-level page (corpus:"LT PNS Events"/NoSourceCard_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Next_EventLog
            // Next, corpus:"LT PNS Events"/NoSourceCard_Navigate_Previous_EventLog Previous, corpus:"LT PNS Events"/NoSourceCard_Navigate_First_EventLog First, corpus:"LT PNS Events"/NoSourceCard_Navigate_Last_EventLog Last; corpus:"LT PNS Events"/NoSourceList_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Last_EventLog List, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_New_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Last_EventLog Worksheet).
            && st.borrow().test_open_edit()
    }

    /// TestPage.New() on a page over no table is denied as InsertAllowed = false denies it, with the same text and code
    /// (corpus:"LT PNS Events"/NoSourceCard_Navigate_New_EventLog `New method failed because Insert is not allowed. Page = LT
    /// PNS Card, Id = 97610.`, DB:ClientInsertDenied, nothing runs; corpus:"LT PNS Events"/NoSourceList_Navigate_New_EventLog List, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_New_EventLog Worksheet; all after OpenEdit).
    pub(in crate::pages) fn no_source_new_denied(&self, st: &St) -> bool {
        self.no_source_navigate_pinned(st)
    }

    /// Next, Previous, First and Last on a page over no table (`page_move` sends such a page here, `result_used` the use of the
    /// answer). Next, Previous and First run OnAfterGetCurrRecord and its event, Last runs nothing, and none fails
    /// (corpus:"LT PNS Events"/NoSourceCard_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceCard_Navigate_Previous_EventLog Previous, corpus:"LT PNS Events"/NoSourceCard_Navigate_First_EventLog First, corpus:"LT PNS Events"/NoSourceCard_Navigate_Last_EventLog Last `log after Last`
    /// empty; the same for a List, corpus:"LT PNS Events"/NoSourceList_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceList_Navigate_Last_EventLog, and a Worksheet, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Next_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Previous_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_First_EventLog, corpus:"LT PNS Events"/NoSourceWorksheet_Navigate_Last_EventLog; all after OpenEdit). The Boolean they answer is not
    /// observed there: a call that uses it is refused, as is another page type or open mode.
    pub(in crate::pages) fn no_source_move(
        &mut self,
        st: &St,
        how: PageMethod,
        result_used: bool,
    ) -> Result<Value, Signal> {
        if !self.no_source_navigate_pinned(st) || result_used {
            return unsupported(format!("{how}() on a page without a source table (not pinned)"));
        }
        match how {
            PageMethod::Next | PageMethod::Previous | PageMethod::First => {
                self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
                self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
            }
            PageMethod::Last => {}
            _ => return unsupported(format!("{how}() on a page without a source table (not pinned)")),
        }
        Ok(Value::Boolean(false))
    }

    /// Cancel of a modal run in lookup mode of a page over no table runs OnAfterGetCurrRecord and its event before the page
    /// closes (`LOOKUP_CANCEL_TYPES`); a non-modal StandardDialog runs nothing there (corpus:"LT PNS Events"/NoSourceStdDialog_OpenView_ThenCancelAction_EventLog
    /// NoSourceStdDialog_OpenView_ThenCancelAction_EventLog).
    pub(in crate::pages) fn no_source_lookup_cancel_reads(&mut self, st: &St) -> Result<(), Signal> {
        let shape = {
            let s = st.borrow();
            s.modal && s.lookup && s.host.is_none()
        };
        if shape && self.no_source_of(st, &LOOKUP_CANCEL_TYPES) {
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        }
        Ok(())
    }

    /// What OpenNew does on a page over no table. A Card fails with DB:ClientInsertDenied after OnOpenPage, and no other trigger
    /// runs (corpus:"LT P146 Page Expr SetValue"/QG_NoSource_OpenNew_StepLog `qg open;`); so do a List, a ListPlus, a CardPart
    /// and a ListPart, after OnOpenPage and OnOpenPageEvent (corpus:"LT PNS Events"/NoSourceCard_OpenNew_EventLog,
    /// corpus:"LT PNS Events"/NoSourceList_OpenNew_EventLog List, corpus:"LT PNS Events"/NoSourceListPlus_OpenNew_EventLog ListPlus, corpus:"LT PNS Events"/NoSourceCardPart_OpenNew_EventLog CardPart, corpus:"LT PNS Events"/NoSourceListPart_OpenNew_EventLog ListPart). A StandardDialog and a NavigatePage open as with OpenView (corpus:"LT PNS Events"/NoSourceStdDialog_OpenNew_EventLog,
    /// corpus:"LT PNS Events"/NoSourceNavPage_OpenNew_EventLog). A Worksheet fails before (`open_page_as`); another page type is not pinned.
    pub(in crate::pages) fn no_source_open_new(&self, st: &St) -> Result<NoSourceNew, Signal> {
        let object = st.borrow().object as usize;
        match self.engine.object_facts[object].page_type_lower() {
            "" | "card" | "list" | "listplus" | "cardpart" | "listpart" => Ok(NoSourceNew::Denied),
            "standarddialog" | "navigatepage" => Ok(NoSourceNew::AsView),
            _ => unsupported("OpenNew of a page without a source table of this page type (not pinned)"),
        }
    }

    /// Raises `event` of a page without a source table (`page_event` sends such a page here). OnQueryClosePageEvent hands
    /// `AllowClose`, as on a page with a source table; the other three hand nothing.
    pub(super) fn no_source_page_event(&mut self, st: &St, event: &str, allow: Option<bool>) -> Result<bool, Signal> {
        if !RAISED.contains(&event) {
            return unsupported(format!(
                "page event {event} on a page without a source table (not pinned)"
            ));
        }
        let object = st.borrow().object as usize;
        let (names, mut args): (Vec<String>, Vec<Value>) = if event == "onqueryclosepageevent" {
            (vec!["AllowClose".into()], vec![Value::Boolean(true)])
        } else {
            (vec![], vec![])
        };
        let call = crate::dispatch::EventCall {
            object,
            event,
            element: None,
            isolated: false,
            names: &names,
            sender: None,
        };
        self.raise(&call, &mut args)?;
        Ok(match (allow, args.last()) {
            (Some(_), Some(Value::Boolean(b))) => *b,
            _ => true,
        })
    }

    /// The reason to refuse the open of a page without a source table that a subscriber of a platform page event listens to: a
    /// page type corpus:"LT PNS Events" does not pin.
    pub(super) fn no_source_event_refusal(&self, engine: &Engine, st: &St, o: usize, ev: &str) -> Option<String> {
        let object = st.borrow().object as usize;
        let is_platform_event = al_ir::RAISED_PAGE_EVENTS.contains(&ev) || ev == "ondeleterecordevent";
        let action_event = matches!(ev, "onbeforeactionevent" | "onafteractionevent");
        if o != object || !is_platform_event || action_event || engine.program.objects[object].rec_slot.is_some() {
            return None;
        }
        let kind = engine.object_facts[object].page_type_lower();
        if PINNED_TYPES.contains(&kind) {
            return None;
        }
        Some(format!(
            "page event {ev} on a page without a source table (PageType {kind}): when the test client raises it there is not pinned"
        ))
    }

    /// A ModalPageHandler that raised an error left a page over no table open (it has no parts): the platform closes it with its
    /// close triggers and their events, and RunModal raises the handler's error (corpus:"LT PNS Events"/NoSourceNavPage_RunModal_Cancel_EventLog
    /// NoSourceNavPage_RunModal_Cancel_EventLog `handler NavPage;NavPage.page.OnQueryClosePage;NavPage.OnQueryClosePageEvent;
    /// NavPage.page.OnClosePage;NavPage.OnClosePageEvent;`, TestActionNotFound; corpus:"LT PNS Events"/NoSourceCardPart_RunModal_Cancel_EventLog CardPart, corpus:"LT PNS Events"/NoSourceListPart_RunModal_Cancel_EventLog ListPart). A close the page
    /// refuses is not pinned.
    pub(in crate::pages) fn close_no_source_modal_after_handler_error(&mut self, st: &St) -> Result<(), Signal> {
        let a = self.unattended_action(st);
        self.close_with(st, a, false, false)?;
        if st.borrow().open {
            return unsupported(
                "a page without a source table left open by a ModalPageHandler that raised an error, whose close it refused (not pinned)",
            );
        }
        Ok(())
    }

    /// An action in `area(Processing)` of a StandardDialog over no table is not on the page: invoking it raises
    /// `The action with ID = n is not found on the page.` (TestActionNotFound) and runs nothing (corpus:"LT PNS Events"/NoSourceStdDialog_Action_UpdateTrue_EventLog
    /// NoSourceStdDialog_Action_UpdateTrue_EventLog, corpus:"LT PNS Events"/NoSourceStdDialog_Action_UpdateFalse_EventLog UpdateFalse, corpus:"LT PNS Events"/NoSourceStdDialog_Action_CloseSelf_EventLog CloseSelf). Another area is not pinned and runs
    /// as before.
    pub(in crate::pages) fn no_source_dialog_action_absent(&self, st: &St, idx: usize) -> bool {
        let object = st.borrow().object as usize;
        if self.has_source(st)
            || self.is_request_page(st)
            || self.engine.object_facts[object].page_type_lower() != "standarddialog"
        {
            return false;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        if page.controls[idx].kind != ir::ControlKind::Action {
            return false;
        }
        let mut root = idx;
        while let Some(p) = page.controls[root].parent {
            root = p;
        }
        page.action_areas
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("processing") && a.roots.contains(&root))
    }

    /// `CurrPage.Close()` in OnOpenPage of a Card over no table that the test opened with OpenEdit does nothing: the open goes
    /// on (OnOpenPageEvent, OnAfterGetCurrRecord and its event) and a later TestPage.Close runs the close triggers once
    /// (corpus:"LT PNS Events"/NoSourceCard_CurrPage_CloseInOpen_EventLog). Another page type, open mode or run is not pinned
    /// and closes as before.
    pub(in crate::pages) fn no_source_close_in_open_ignored(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        // The open: the test's own OpenEdit (corpus:"LT PNS Events"/NoSourceCard_CurrPage_CloseInOpen_EventLog through TryOpenEditCard, corpus:"LT PNS Events"/TryOpenEditCard), while OnOpenPage runs.
        let shape = {
            let s = st.borrow();
            s.opening && s.test_open_edit()
        };
        shape
            && self.no_source_of(st, &PINNED_TYPES)
            && matches!(self.engine.object_facts[object].page_type_lower(), "" | "card")
    }

    /// OnAfterGetCurrRecordEvent of the one row a page over no table shows when it opens. An error a subscriber raises there at
    /// OpenEdit of a Card keeps its text and gets `:TargetInvocation` added to its code (corpus:"LT PNS Events"/NoSourceCard_SubscriberError_OnAfterGetCurrRecordEvent
    /// NoSourceCard_SubscriberError_OnAfterGetCurrRecordEvent `Dialog:TargetInvocation`). Another page type or open mode is not
    /// pinned: refused.
    pub(in crate::pages) fn no_source_open_current_record_event(&mut self, st: &St) -> Result<(), Signal> {
        match self.page_event(st, "onaftergetcurrrecordevent", None, None) {
            Ok(_) => Ok(()),
            Err(Signal::Error(mut e)) if self.no_source_of(st, &PINNED_TYPES) => {
                let object = st.borrow().object as usize;
                // The open: the test's own OpenEdit of a Card (:2525).
                let card_edit = st.borrow().test_open_edit()
                    && matches!(self.engine.object_facts[object].page_type_lower(), "" | "card");
                if !card_edit {
                    return unsupported(
                        "an error in an OnAfterGetCurrRecordEvent subscriber while a page without a source table opens, other than OpenEdit of a Card (not pinned)",
                    );
                }
                e.code = format!("{}:TargetInvocation", e.code);
                Err(Signal::Error(e))
            }
            Err(e) => Err(e),
        }
    }

    /// The order the parts of a Card over no table are asked and closed in: the last declared first, in both rounds
    /// (corpus:"LT PNS Events"/NoSourceHostCard_OpenView_PartsAndHostLog, a CardPart then a ListPart declared: `ListPart.page.
    /// OnQueryClosePage;...;CardPart.page.OnQueryClosePage;...;Host.OnQueryClosePageEvent;ListPart.page.OnClosePage;...;CardPart.
    /// page.OnClosePage;...`). Pinned for two parts over no table that run close code; more of them is refused, and a host with
    /// a source table or a part with one keeps the declared order.
    pub(in crate::pages) fn no_source_host_part_close_order(&self, st: &St, parts: &mut [St]) -> Result<(), Signal> {
        if !self.no_source_of(st, &PINNED_TYPES) || parts.iter().any(|p| self.has_source(p)) {
            return Ok(());
        }
        let object = st.borrow().object as usize;
        let card = matches!(self.engine.object_facts[object].page_type_lower(), "" | "card");
        let closing_code = parts.iter().filter(|p| self.runs_close_code(p)).count();
        if closing_code < 2 {
            return Ok(());
        }
        if !card || parts.len() != 2 {
            return unsupported(
                "closing a page without a source table whose parts run close code, other than a Card with two parts (order not pinned)",
            );
        }
        parts.reverse();
        Ok(())
    }

    /// `CurrPage.Close()` or a Page variable's `Close()` that does nothing: a Page variable not shown (`page_var_not_shown`) or
    /// the close in OnOpenPage `no_source_close_in_open_ignored` names.
    pub(in crate::pages) fn close_does_nothing(&self, st: &St) -> bool {
        self.page_var_not_shown(st) || self.no_source_close_in_open_ignored(st)
    }
}

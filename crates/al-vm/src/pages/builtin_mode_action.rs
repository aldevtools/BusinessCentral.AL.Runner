//! The built-in View and Edit actions of a TestPage (`P.View()`, `P.Edit()`): taking one from the variable, and what Visible,
//! Enabled and Invoke of it answer. A list without a card switches its own mode (`list_view_switch.rs`); an action the variable
//! handed out on an earlier open stays bound to it (`state/mode_actions.rs`).
//!
//! The built-in View and Edit actions of a TestPage: taking one from the variable
//! (`take_mode_action`, by `pageops.rs`), Visible, Enabled and Invoke on a card and on a list
//! (`builtin_mode_action`, by `test_control_op`), and an action bound to an earlier open of the
//! variable (`bound_mode_action`).

use super::state::EarlierOpen;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// `P.View()` or `P.Edit()` (`m`) on the open page `st`: the action. The variable binds it to this open when it had not handed
    /// it out yet (`ModeActions::taken`).
    pub(super) fn take_mode_action(&mut self, st: &St, m: PageMethod) -> Result<Value, Signal> {
        self.require_open(st)?;
        st.borrow_mut().mode_actions.taken(m == PageMethod::Edit);
        Ok(test_control(st.clone(), ControlTarget::BuiltIn(m.to_string())))
    }

    /// Visible, Enabled and Invoke of the built-in Edit or View action (`name`) of page `st`. An action the variable handed out on
    /// an earlier open answers for that open (`bound_mode_action`).
    pub(super) fn builtin_mode_action(&mut self, st: &St, name: &str, m: PageMethod) -> Result<Value, Signal> {
        let edit = name == "Edit";
        let bound = st.borrow().mode_actions.bound(edit);
        if let Some(earlier) = bound {
            return self.bound_mode_action(st, edit, earlier, m);
        }
        // On a card the built-in Edit and View switch the open page's mode in place; both stay
        // visible, and only the one the current mode does not already have is enabled (corpus
        // testpage/TestPageModeSwitchAction_Tests.al:Claim 1 and 2). A list opens its card
        // instead, like a RunObject action with RunPageOnRec, answered by a page handler (corpus
        // corpus:"TPVE Tests"/ListViewActionOpensTheCardOnTheListsCurrentRowReadOnly,
        // ListEditActionOpensTheCardOnTheListsCurrentRowEditable).
        if self.is_list(st) {
            // Both actions are visible on a list whether or not it names a card; on a list that names one, View is
            // enabled, Edit only when that card can be edited, and a disabled action does nothing (corpus
            // corpus:"TPMS Tests":
            // PlainListWithoutCardPageIdOffersBothActionsAndEnablesOnlyView,
            // ListWhoseCardIsReadOnlyLeavesTheEditActionVisibleButNotEnabled,
            // ListWithAnEditableCardPageIdEnablesBothActions).
            let card = self.list_card_page(st)?;
            // A list without a card switches the mode of its own page, as a card does: opened for view,
            // Edit is enabled and View is not; opened for edit, the other way round. A list that names a
            // card with no row to open it for has both disabled (corpus:"W2 List Action Tests"/NoCard_WithRows,
            // List_NoRows, BC 27.5 and 29.0).
            let no_rows = st.borrow().cursor == Cursor::None;
            let editable = st.borrow().mode != PageMode::View;
            let enabled = match (edit, card) {
                (_, None) => edit == !editable,
                (_, Some(_)) if no_rows => false,
                (false, _) => true,
                (true, Some(target)) => self.card_allows_edit(target)?,
            };
            return match m {
                PageMethod::Visible => Ok(Value::Boolean(true)),
                PageMethod::Enabled => Ok(Value::Boolean(enabled)),
                // A list without a card switches its own mode (`switch_list_without_card`).
                PageMethod::Invoke if enabled && card.is_none() => self.switch_list_without_card(st, edit),
                PageMethod::Invoke if !enabled || card.is_none() => Ok(Value::Null),
                PageMethod::Invoke => self.list_card_action(st, edit),
                other => unsupported(format!(
                    "TestAction.{other} of the built-in {name} action of a list page"
                )),
            };
        }
        let editable = st.borrow().mode != PageMode::View;
        let applies = edit == !editable;
        match m {
            PageMethod::Visible => Ok(Value::Boolean(true)),
            PageMethod::Enabled => Ok(Value::Boolean(applies)),
            PageMethod::Invoke => {
                if applies {
                    let mode = if edit { PageMode::Edit } else { PageMode::View };
                    return self.switch_mode_and_read(st, mode);
                }
                Ok(Value::Null)
            }
            other => unsupported(format!("TestAction.{other}")),
        }
    }

    /// The built-in Edit (`edit`) or View action of `st`, taken on the `earlier` open of the variable
    /// (corpus:"RLS Reopen After Switch", testpage/lifecycle/ReopenAfterListModeSwitch.al). Pinned on the probe's list (`reopen_probe_list`), reopened by the test in the test
    /// method of the earlier open, after an earlier page that a clean `TestPage.Close()` closed in edit or view mode: Enabled
    /// answers what it answered when that page closed (`reopened|editEnabled`, `reopened|viewEnabled` of every reopen cell;
    /// Close_Reopen_Modes_PerOpenMode `view then openNew = Yes|Yes|Yes|No`), and Invoke, after an earlier page that closed in edit
    /// mode, on the reopened page in edit or view mode standing on a row, raises 'Server page is not open.' and runs nothing
    /// (ViewEdit_Close_OpenEdit_SwitchAgain `view-2`, `edit-2`; ReadViewEnabled_Close_OpenEdit_View;
    /// ViewEdit_Close_OpenView_WalkThenEdit `edit-2`). The text is the platform's (corpus:"LT P105 RpClose Tests"/P105_RequestPage_Close); its
    /// code is not pinned here. These neighbors run under the assumption `mode-action-bound-other-open`: Enabled of an Edit from
    /// an open that closed in view mode, on a page in view mode; Invoke of View on a page in view mode; Enabled with the page on no
    /// stored row (the new line, an empty list), not opened with OpenNew, or opened with OpenNew and off its new line; and Enabled
    /// with the page on another row than its first, with a value typed and not saved, switched by its other action, or after an
    /// earlier page that closed on another row than its first. Invoke answers in those last four states too, but only after an earlier
    /// page that closed in edit mode, on a page in edit or view mode that stands on a row. Every other shape refuses.
    fn bound_mode_action(&mut self, st: &St, edit: bool, earlier: EarlierOpen, m: PageMethod) -> Result<Value, Signal> {
        let mode = earlier.mode;
        let measured = earlier.test_close
            && earlier.test_method == self.pages.test_methods_started
            && st.borrow().opened_by_test
            && matches!(mode, PageMode::Edit | PageMode::View)
            && self.reopen_probe_list(st)?;
        if measured {
            let (now, cursor) = (st.borrow().mode, st.borrow().cursor);
            let other_row = cursor == Cursor::Row && !self.on_first_row_of_view(&self.page_rec(st))?;
            // The pinned reads off a row are those of a page opened with OpenNew (Close_Reopen_Modes_PerOpenMode).
            let no_stored_row = cursor != Cursor::Row && now != PageMode::New;
            // No pinned test types a value, leaves the new line of OpenNew, or switches the reopened page with its other action
            // before the call, and each earlier page closed on its first row.
            let other_state = {
                let s = st.borrow();
                s.dirty || s.draft != (now == PageMode::New) || s.mode_switched_since_open || !earlier.on_first_row
            };
            let unpinned = other_row || no_stored_row || other_state;
            match m {
                PageMethod::Enabled => {
                    if unpinned || edit && mode == PageMode::View && now == PageMode::View {
                        assume(Assumption::ModeActionBoundOtherOpen);
                    }
                    return Ok(Value::Boolean(edit == (mode == PageMode::View)));
                }
                PageMethod::Invoke
                    if mode == PageMode::Edit
                        && matches!(now, PageMode::Edit | PageMode::View)
                        && cursor == Cursor::Row =>
                {
                    if unpinned || (!edit && now == PageMode::View) {
                        assume(Assumption::ModeActionBoundOtherOpen);
                    }
                    return Err(Signal::Error(Box::new(AlError {
                        message: "Server page is not open.".into(),
                        code: al_builtins::native::UNPINNED_ERROR.into(),
                        call_stack: String::new(),
                        ..Default::default()
                    })));
                }
                _ => {}
            }
        }
        let name = if edit { "Edit" } else { "View" };
        unsupported(format!(
            "TestAction.{m} of the built-in {name} action taken on an earlier open of the TestPage (measured only for Enabled and \
             Invoke on one list without a card, corpus PR 1467)"
        ))
    }
}

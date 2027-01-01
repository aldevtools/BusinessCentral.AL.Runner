//! A Confirm with no ConfirmHandler in OnQueryClosePage while `TestPage.Close()` closes the page, under Microsoft's Test
//! Runner codeunit (the default runner mode): the Close raises `Unhandled UI: Confirm <question>` with the code TestWrapped,
//! not the message an AL error of the trigger is shown as (corpus CI run 41345957702 of corpus branch
//! al-runtime-rs-staging-y65, every major it runs: testpage/lifecycle/Y65ClosePageTypes.al:690
//! Y65_Close_Card_Ask_NoHandler, :704 Y65_Close_Navigate_Ask_NoHandler, :945 _AskDefaultFalse_NoHandler, :961
//! _AskNoDefault_NoHandler `close = error:Unhandled UI: Confirm Close the card page?|TestWrapped`; al-runner issue 6673).
//! Under `--dev-endpoint-ui` the Confirm answers its default and raises nothing. Not on the pinned corpus yet: assumption
//! test-page-close-query-close-unhandled. That the TestPage is closed after the error, as after an error of the trigger
//! shown as a message, is part of the assumption.

use super::*;
use crate::pages::lookup_ok_assigned::refuse_raising_query;
use crate::pages::page_run_close::PageRunClose;

impl Session {
    /// The error `TestPage.Close()` raises for an error of OnQueryClosePage, when it is an unhandled Confirm.
    pub(super) fn unhandled_confirm_in_query_close(&self, e: &al_builtins::native::AlError) -> Option<Signal> {
        if e.code != "MissingUIHandler" || !e.message.starts_with("Unhandled UI: Confirm ") {
            return None;
        }
        Some(error_code(e.message.clone(), "TestWrapped"))
    }

    /// Shows the error `e` of an OnQueryClosePage that ran while `st` closes, as a message, and refuses the close.
    pub(in crate::pages) fn show_query_close_error(
        &mut self,
        st: &St,
        e: Box<al_builtins::native::AlError>,
        page_run: Option<PageRunClose>,
    ) -> Result<Value, Signal> {
        if let Some(r) = self.page_run_query_close_error(page_run, st, &e) {
            return r;
        }
        al_builtins::native::refuse_unpinned_text(&e, "The message shown for an error of OnQueryClosePage")?;
        st.borrow_mut().close.refused_by_error(&e.code);
        // The error stays the last error once a MessageHandler consumed it: GetLastErrorText after Close() is its text, with
        // its code (corpus master corpus:"LT QCM Close Error Tests": clean row, row dirty from another
        // field, row dirty after a confirmed OnValidate; al-runner issue 7457).
        self.hold_error((*e).clone())?;
        let shown = self.ui_message(e.message);
        let mut shown = self.request_ext_query_error_shown(st, shown);
        if let Err(Signal::Error(delivery)) = &mut shown {
            refuse_raising_query(st)?;
            st.borrow_mut()
                .close
                .query_message_failed(delivery, &mut self.pages.query_message_deliveries);
        }
        shown?;
        // With a MessageHandler, Close() returns and the variable is not open (corpus:"QCV Close Veto Tests"/ErrorConsumedByMessageHandler_SecondCloseRaisesNotOpen
        // ErrorConsumedByMessageHandler_SecondCloseRaisesNotOpen, corpus:"QCM Query Close Msg Tests"/ErrorInQueryClosePage_TestPageClose_MessageConsumed_CallerRegainsControl
        // ErrorInQueryClosePage_TestPageClose_MessageConsumed_CallerRegainsControl, corpus:"TPNO Never Opened Tests"/ErrorConsumedClose_VariableOpensAgain
        // ErrorConsumedClose_VariableOpensAgain).
        Ok(Value::Null)
    }
}

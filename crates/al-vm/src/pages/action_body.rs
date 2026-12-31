//! The body of an action with an OnAction trigger, between what the client saves before it and the refresh after it: the
//! action's events and extension triggers around OnAction (corpus:"LT P114 Page Events"), and the read of a
//! part a Visible expression hid that the body made visible (`provider_hidden.rs`).
//!
//! The body of an action with OnAction: its events and extension triggers around the trigger, then
//! `read_hidden_parts_the_action_showed`. Entry points: `run_action_body` (by `action_invoke_body`).

use super::*;

/// The extension triggers of an action, as (extension, routine) pairs.
type ExtTriggers<'a> = &'a [(usize, usize)];

impl Session {
    /// `run_action_triggers`, then, when it did not fail, the test's filters back on the parts whose `Rec` its code changed
    /// (`client_part_filters.rs`).
    #[allow(clippy::too_many_arguments)]
    pub(super) fn run_action_body(
        &mut self,
        st: &St,
        idx: usize,
        r: usize,
        element: &str,
        before_ext: ExtTriggers,
        after: ExtTriggers,
        shown_outer: Option<Box<crate::pages::state::ShownRow>>,
        no_edit: bool,
    ) -> Result<Value, Signal> {
        let held = self.hold_test_filtered_parts(st)?;
        self.note_rows_beside_action(st)?;
        let v = self
            .run_action_triggers(st, idx, r, element, before_ext, after, shown_outer, no_edit)
            .inspect_err(|_| self.forget_rows_beside_action())?;
        self.restore_test_filtered_parts(st, held)?;
        Ok(v)
    }

    /// Runs OnBeforeActionEvent and the extensions' OnBeforeAction, OnAction (routine `r` of control `idx`), the extensions'
    /// OnAfterAction, puts `shown_outer` back as the row the action shows, then OnAfterActionEvent. Subscribers run before the
    /// trigger (what they write to Rec the trigger reads) and after it when it did not fail. `no_edit`: the page and its parts
    /// held no unsaved edit when the action was invoked.
    #[allow(clippy::too_many_arguments)]
    fn run_action_triggers(
        &mut self,
        st: &St,
        idx: usize,
        r: usize,
        element: &str,
        before_ext: ExtTriggers,
        after: ExtTriggers,
        shown_outer: Option<Box<crate::pages::state::ShownRow>>,
        no_edit: bool,
    ) -> Result<Value, Signal> {
        let filters_before = self.filter_reading_action_started(st);
        // An action with an extension trigger or a subscriber around it runs code no cell ran: the page keeps main's text.
        let object = st.borrow().object as usize;
        if !before_ext.is_empty() || !after.is_empty() || self.engine().events.any_subscriber_of(object) {
            st.borrow_mut().filter_reading.foreign_code();
        }
        // A body the Card cells ran, on an action with no extension trigger around it (no cell has one).
        let card_start = (before_ext.is_empty() && after.is_empty())
            .then(|| self.action_body_measured(st, idx, r))
            .flatten()
            .and_then(|end| self.card_action_start(st).map(|start| (start, end)));
        let hidden_before = self.before_action_body(st, no_edit)?;
        // The action's code runs from here to `after_code`. Only an error of OnAction itself has cells.
        let stage = std::mem::take(&mut st.borrow_mut().host_action_stage);
        let mut on_action_failed = false;
        let v = match self
            .page_action_event(st, "onbeforeactionevent", element)
            .and_then(|()| self.run_ext_after_action(st, before_ext))
        {
            Ok(()) => self
                .in_page_trigger(st, "onaction", |s| s.control_routine(st, idx, r))
                .inspect_err(|_| on_action_failed = true),
            err => err.map(|()| Value::Null),
        };
        let v = match v {
            Ok(v) => self.run_ext_after_action(st, after).map(|()| v),
            err => err,
        };
        if v.is_ok() {
            self.filter_reading_action_ended(st, &filters_before);
        }
        st.borrow_mut().action_shown_row = shown_outer;
        let v = v.and_then(|v| self.page_action_event(st, "onafteractionevent", element).map(|()| v));
        st.borrow_mut().host_action_stage = stage.after_code(on_action_failed);
        let v = v?;
        self.read_hidden_parts_the_action_showed(st, &hidden_before)?;
        self.card_lands_after_action(st, card_start)?;
        self.filter_reading_card_without_a_row(st, &filters_before);
        Ok(v)
    }
}

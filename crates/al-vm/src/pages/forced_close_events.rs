//! The close of a Card or Document that closes because an action deleted its row: its close code, the close events, what a
//! subscriber that vetoes or raises leaves, and the close code of a part. Entry points: `run_forced_close_code` (by
//! `card_closes_itself`) and `kept_page_query_error` (by a later close). corpus-pr3152:"EVT GoneClose Tests" measures the
//! pages without a part and without an error; pages with parts and raising subscribers were measured for the same change
//! and have no corpus case yet (entry `forced-close-events`).

use super::modal_close_outside_lookup::EMPTY_ERROR_TEXT;
use super::page_run_close::PageRunClose;
use super::relation_lookup_close::closing_error;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

const CLOSE_EVENTS: [&str; 2] = ["onqueryclosepageevent", "onclosepageevent"];
const CLOSE_TRIGGERS: [&str; 2] = ["onqueryclosepage", "onclosepage"];

/// Whether an error with `code` is one of a subscriber's own statements, as measured on a later close: `Error` and
/// `TestField`. An unhandled dialog of the subscriber is none.
pub(super) fn is_kept_page_error(code: &str) -> bool {
    matches!(code, "Dialog" | "TestField")
}

/// What a forced close ends with: the page closes, a subscriber keeps it open, or it closes and an error comes out.
pub(super) enum ForcedClose {
    Closes,
    Stays,
    Raised(Signal),
}

impl Session {
    /// Whether the forced close of page `st` raises OnQueryClosePageEvent and OnClosePageEvent: a measured route and shape
    /// with a subscriber that runs. Every other one raises neither, the answer before the rule.
    fn forced_close_raises_events(&self, st: &St, row_deleted: bool) -> bool {
        if !row_deleted || self.page_rec(st).borrow().temporary {
            return false;
        }
        let (object, route) = {
            let s = st.borrow();
            // The action is the page's OnAction, and the page was opened by the test (OpenEdit, OpenView), by a static
            // `Page.RunModal(Id, Rec)` used as a function, or by a static `Page.Run(Id, Rec)` the test trapped.
            let opened = Self::opened_by_test_for_edit_or_view(&s) && !s.caught_by_trap
                || s.static_run_modal_with_record() && !s.statement_run && s.lookup_kind == LookupKind::StaticRunModal
                || s.caught_by_trap && !s.modal && s.trapped_static_record;
            (s.object as usize, s.settling_on_action && opened)
        };
        let engine = self.engine();
        let events = &engine.events;
        let heard = CLOSE_EVENTS
            .iter()
            .any(|e| events.is_heard(object, e, |o| self.is_bound_object(o)));
        // A subscriber without compiled code cannot run: the event is not raised.
        let runs = !CLOSE_EVENTS.iter().any(|e| events.lacks_code(object, e));
        let page = page_of(&engine, st);
        route
            && heard
            && runs
            && matches!(engine.object_facts[object].page_type_lower(), "card" | "document")
            && !page.ext_triggers.iter().any(|(n, _, _)| CLOSE_TRIGGERS.contains(&n.as_str()))
            // No cell has a page that finds its own rows.
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
    }

    /// The part whose close code runs with the forced close. Measured: one shown part that declares both close triggers, on
    /// a page whose events are raised, beside any number of parts that run no close code. Another part that declares a close
    /// trigger refuses, as before the rule; hidden parts and parts with only an extension or a subscriber keep the close
    /// without events.
    fn forced_close_part(&self, st: &St, events: bool) -> Result<(bool, Option<St>), Signal> {
        let (shown, hidden) = {
            let s = st.borrow();
            let clone = |v: &[(usize, St)]| v.iter().map(|(_, p)| p.clone()).collect::<Vec<_>>();
            (clone(&s.parts), clone(&s.hidden_parts))
        };
        let declaring: Vec<&St> = shown
            .iter()
            .filter(|p| CLOSE_TRIGGERS.iter().any(|t| self.declares(p, t)))
            .collect();
        let running = shown.iter().chain(&hidden).filter(|p| self.runs_close_code(p)).count();
        match declaring[..] {
            [] => Ok((events && running == 0, None)),
            [part]
                if events
                    && running == 1
                    && CLOSE_TRIGGERS.iter().all(|t| self.declares(part, t))
                    && !self.close_events_subscribed(part) =>
            {
                Ok((true, Some(part.clone())))
            }
            _ => unsupported("a card closed by a deleted row whose parts declare close triggers (not pinned)"),
        }
    }

    /// An `OnAction` is about to settle: what an earlier veto left no longer counts.
    pub(super) fn start_on_action_settle(&mut self, st: &St) {
        let mut s = st.borrow_mut();
        s.forced_close_vetoed_in_action = false;
        s.forced_close_vetoed = None;
        s.settling_on_action = true;
    }

    /// Raises OnQueryClosePageEvent: `Closes` goes on with the close. A veto keeps the page open. An error of a subscriber
    /// is shown as a message: a handler that takes it leaves the page open as a veto does, and without one the page closes
    /// with no further close code and the unhandled message comes out, `TestWrapped` where no row is left. An empty error
    /// shows nothing and keeps the page open.
    fn forced_close_query_event(&mut self, st: &St) -> Result<ForcedClose, Signal> {
        let stays = match self.page_event(st, "onqueryclosepageevent", Some(true), None) {
            Ok(allow) => !allow,
            Err(Signal::Error(e)) if e.message.is_empty() => true,
            // An unhandled dialog of the subscriber is no message to show: it comes out as it is, a Confirm `TestWrapped`.
            Err(Signal::Error(mut e)) if e.code == "MissingUIHandler" => {
                if e.message.starts_with("Unhandled UI: Confirm ") {
                    e.code = "TestWrapped".into();
                }
                return Ok(ForcedClose::Raised(Signal::Error(e)));
            }
            Err(Signal::Error(e)) => {
                let row_left = st.borrow().gone_closed_on_row;
                match self.ui_message(e.message) {
                    Ok(()) => true,
                    // The unhandled message of a page with a row left comes out as it is, with no row `TestWrapped`. An
                    // error of the message handler comes out of `ui_message` wrapped already.
                    Err(Signal::Error(mut out)) => {
                        if !row_left && out.code == "MissingUIHandler" {
                            out.code = format!("TestWrapped:{}", out.code);
                        }
                        return Ok(ForcedClose::Raised(Signal::Error(out)));
                    }
                    Err(other) => return Err(other),
                }
            }
            Err(other) => return Err(other),
        };
        if !stays {
            return Ok(ForcedClose::Closes);
        }
        self.stay_after_vetoed_forced_close(st)?;
        Ok(ForcedClose::Stays)
    }

    /// A later close of a page a veto kept open, by the test's `Close()` or the platform at the end of its handler: an
    /// `Error` of the subscriber is shown and refuses the close, as one of the page's own trigger does, and the call
    /// returns. An empty one shows nothing.
    pub(super) fn kept_page_query_error(
        &mut self,
        st: &St,
        e: Box<al_builtins::native::AlError>,
        page_run: Option<PageRunClose>,
    ) -> Result<Value, Signal> {
        assume(Assumption::ForcedCloseEvents);
        if !e.message.is_empty() {
            return self.show_query_close_error(st, e, page_run);
        }
        st.borrow_mut().close.refused_by_error(&e.code);
        self.hold_error(*e)?;
        Ok(Value::Null)
    }

    /// Raises OnClosePageEvent: the page closes, and an error of a subscriber comes out as the error of the close.
    fn forced_close_closed_event(&mut self, st: &St) -> Result<ForcedClose, Signal> {
        match self.page_event(st, "onclosepageevent", None, None) {
            Ok(_) => Ok(ForcedClose::Closes),
            Err(Signal::Error(e)) if e.message.is_empty() => Ok(ForcedClose::Raised(closing_error(EMPTY_ERROR_TEXT))),
            Err(Signal::Error(e)) => Ok(ForcedClose::Raised(closing_error(&e.message))),
            Err(other) => Err(other),
        }
    }

    /// The part's OnQueryClosePage, the page's, its event, the part's OnClosePage, the page's, its event.
    pub(super) fn run_forced_close_code(&mut self, st: &St, row_deleted: bool) -> Result<ForcedClose, Signal> {
        let events = self.forced_close_raises_events(st, row_deleted);
        let (events, part) = self.forced_close_part(st, events)?;
        if let Some(part) = &part {
            let none = vec![crate::pages::platform_close::action_value("None")];
            if self.query_close_answer(part, none)? == Some(false) {
                return unsupported("a part whose OnQueryClosePage vetoes the close a deleted row forces (not pinned)");
            }
        }
        self.card_query_close_before_forced_close(st)?;
        if events {
            assume(Assumption::ForcedCloseEvents);
            match self.forced_close_query_event(st)? {
                ForcedClose::Closes => {}
                ended => return Ok(ended),
            }
        }
        if let Some(part) = &part {
            self.page_trigger(part, "onclosepage", vec![])?;
        }
        self.page_trigger(st, "onclosepage", vec![])?;
        if events {
            return self.forced_close_closed_event(st);
        }
        Ok(ForcedClose::Closes)
    }

    /// The page a subscriber kept open: the row it moved to is read again (OnAfterGetRecord, OnAfterGetCurrRecord, then its
    /// parts), and with no row left it shows none. The last error is the one of a close the page answered.
    fn stay_after_vetoed_forced_close(&mut self, st: &St) -> Result<(), Signal> {
        let row_left = {
            let mut s = st.borrow_mut();
            s.forced_close_vetoed_in_action = true;
            s.refresh.cancel();
            std::mem::take(&mut s.gone_closed_on_row)
        };
        let rec = self.page_rec(st);
        if row_left {
            st.borrow_mut().window.clear();
            self.arrive(st)?;
        } else {
            self.show_no_row(st, &rec);
        }
        self.sync_parts(st)?;
        let shown = rec.borrow().fields.to_vec();
        st.borrow_mut().forced_close_vetoed = Some(shown);
        self.note_page_close_request();
        Ok(())
    }

    /// The close is left as the last error, code PageCloseRequest with no text; Invoke itself returns (corpus master
    /// 97c29f86, corpus:"LT Y17 SR Tests"/PgSave_ActionDeletesEditedRow_Card `invoke|code`).
    pub(super) fn note_page_close_request(&mut self) {
        self.replace_last_error(al_builtins::native::AlError {
            message: String::new(),
            code: "PageCloseRequest".into(),
            ..Default::default()
        });
    }

    /// Whether page `st` still shows what the veto of its forced close left.
    pub(super) fn keeps_vetoed_forced_close(&self, st: &St) -> bool {
        let s = st.borrow();
        // The mark is asked first: a page without a source table has no record.
        s.forced_close_vetoed
            .as_ref()
            .is_some_and(|left| Self::same_stored_images(left, &self.page_rec(st).borrow().fields))
    }
}

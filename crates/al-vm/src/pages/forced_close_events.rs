//! The close of a Card or Document that closes because an action deleted its row, in two phases: what is asked before the
//! close (`ASKED`) and what runs in it (`CLOSING`). An error means one thing per phase, whatever step raised it:
//! `asked_error` and `closing_step_error` are the only places that say what. Entry points: `run_forced_close_code` (by
//! `card_closes_itself`), `settle_on_action` (by `action_invoke_body`) and `kept_page_query_error` (by a later close).
//! corpus-pr3152:"EVT GoneClose Tests" measures the pages without a part and without an error; the other cells are named in
//! the entry `forced-close-events`.

use super::modal_close_outside_lookup::EMPTY_ERROR_TEXT;
use super::page_run_close::PageRunClose;
use super::relation_lookup_close::closing_error;
use super::state::ModalRun;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::AlError;
use al_builtins::record_fields::Fields;
use al_builtins::record_op::RecordOp;

const CLOSE_EVENTS: [&str; 2] = ["onqueryclosepageevent", "onclosepageevent"];
const CLOSE_TRIGGERS: [&str; 2] = ["onqueryclosepage", "onclosepage"];
const PART_REFUSAL: &str = "a card closed by a deleted row whose parts declare close triggers (not pinned)";

/// What a forced close ends with: the page closes, it stays open, or it closes and an error comes out.
pub(super) enum ForcedClose {
    Closes,
    Stays,
    Raised(Signal),
}

/// Whose code a step of the forced close runs.
#[derive(Clone, Copy, PartialEq)]
enum Step {
    Part,
    Page,
    Event,
}

/// OnQueryClosePage of the part, of the page, and OnQueryClosePageEvent: a step that keeps the page open or raises ends it.
const ASKED: [Step; 3] = [Step::Part, Step::Page, Step::Event];
/// OnClosePage of the part, of the page, and OnClosePageEvent.
const CLOSING: [Step; 3] = [Step::Part, Step::Page, Step::Event];

/// An error that is no AL statement's own: a dialog nobody handled, or what a handler raised (`dispatch_ui` wraps it).
fn is_ui_error(e: &AlError) -> bool {
    e.code == "MissingUIHandler" || e.code.starts_with("TestWrapped")
}

/// What an error of any step of the closing phase comes out as; an unhandled dialog is one of them.
fn closing_step_error(e: &AlError) -> Signal {
    closing_error(if e.message.is_empty() {
        EMPTY_ERROR_TEXT
    } else {
        &e.message
    })
}

impl Session {
    /// Whether the forced close of page `st` raises OnQueryClosePageEvent and OnClosePageEvent: a measured shape with a
    /// subscriber that runs, closed by the page's OnAction. Every other one raises neither, the answer before the rule.
    /// How the page was opened is no fact: 48 openings by the test, `Page.Run`, `Page.RunModal`, a Page variable, a RunObject
    /// action, a card of a list and a lookup all raise them (standalone probes R6 and R7 of the entry).
    fn forced_close_raises_events(&self, st: &St, row_deleted: bool) -> bool {
        if !row_deleted || self.page_rec(st).borrow().temporary {
            return false;
        }
        let (object, on_action) = {
            let s = st.borrow();
            (s.object as usize, s.settling_on_action)
        };
        let engine = self.engine();
        let events = &engine.events;
        let heard = CLOSE_EVENTS
            .iter()
            .any(|e| events.is_heard(object, e, |o| self.is_bound_object(o)));
        // A subscriber without compiled code cannot run: the event is not raised.
        let runs = !CLOSE_EVENTS.iter().any(|e| events.lacks_code(object, e));
        let page = page_of(&engine, st);
        on_action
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
            _ => unsupported(PART_REFUSAL),
        }
    }

    /// Settles page `st` after its `OnAction`, the one route the close events are measured on. The mark of the route ends
    /// with the call, also when it returns an error; what an earlier veto left stays (a second action raises no close event
    /// and the next close is refused as the first, cells *veto_again and *veto_run).
    /// `settle`: the action left something to settle.
    pub(super) fn settle_on_action(&mut self, st: &St, settle: bool, moved_other: bool) -> Result<(), Signal> {
        st.borrow_mut().forced_close_vetoed_in_action = false;
        if !settle {
            return Ok(());
        }
        st.borrow_mut().settling_on_action = true;
        let settled = if moved_other {
            self.settle_after_action(st)
        } else {
            match self.modal_page_left_its_row(st) {
                Ok(false) => self.settle_after_action(st),
                other => other.map(|_| ()),
            }
        };
        st.borrow_mut().settling_on_action = false;
        settled
    }

    /// The close code of the forced close. Without the events only the page's own triggers run, and an error of theirs comes
    /// out as it is: the answer before the rule.
    pub(super) fn run_forced_close_code(&mut self, st: &St, row_deleted: bool) -> Result<ForcedClose, Signal> {
        let events = self.forced_close_raises_events(st, row_deleted);
        let (events, part) = self.forced_close_part(st, events)?;
        if !events {
            self.card_query_close_before_forced_close(st)?;
            self.page_trigger(st, "onclosepage", vec![])?;
            return Ok(ForcedClose::Closes);
        }
        assume(Assumption::ForcedCloseEvents);
        let ended = match self.ask_forced_close(st, part.as_ref())? {
            ForcedClose::Closes => self.run_forced_closing(st, part.as_ref())?,
            ended => ended,
        };
        if st.borrow().modal && !matches!(ended, ForcedClose::Stays) {
            // A plain modal page answers OK, one in lookup mode LookupCancel, also when a step raised.
            let answer = self.close_action(st, "Close");
            st.borrow_mut().result = Some(answer);
        }
        Ok(ended)
    }

    /// The phase before the close. A step that refuses, or whose error was shown, keeps the page open.
    fn ask_forced_close(&mut self, st: &St, part: Option<&St>) -> Result<ForcedClose, Signal> {
        let row = self.page_rec(st).borrow().fields.clone();
        for step in ASKED {
            let answer = match (step, part) {
                (Step::Part, None) => continue,
                (Step::Part, Some(part)) => {
                    let none = vec![crate::pages::platform_close::action_value("None")];
                    match self.query_close_answer(part, none) {
                        Ok(Some(false)) => {
                            return unsupported(
                                "a part whose OnQueryClosePage vetoes the close a deleted row forces (not pinned)",
                            );
                        }
                        other => other.map(|_| true),
                    }
                }
                (Step::Page, _) => self.card_query_close_before_forced_close(st).map(|()| true),
                (Step::Event, _) => self.page_event(st, "onqueryclosepageevent", Some(true), None),
            };
            match answer {
                Ok(true) => continue,
                Ok(false) => {}
                Err(Signal::Error(e)) => {
                    if let Some(raised) = self.asked_error(st, *e)? {
                        return Ok(ForcedClose::Raised(raised));
                    }
                }
                Err(other) => return Err(other),
            }
            self.stay_after_refused_forced_close(st, row)?;
            return Ok(ForcedClose::Stays);
        }
        Ok(ForcedClose::Closes)
    }

    /// What an error of the phase before the close becomes: `None` keeps the page open, `Some` closes it and comes out.
    ///
    /// - A dialog the code called and nobody handled, and an error of a handler that answered one, come out `TestWrapped`.
    /// - `Error('')` shows nothing and keeps the page open.
    /// - Any other error is shown as a message. A handler that takes it keeps the page open. With none the unhandled message
    ///   comes out, `TestWrapped` where no row is left; so does an error of the handler.
    fn asked_error(&mut self, st: &St, mut e: AlError) -> Result<Option<Signal>, Signal> {
        if is_ui_error(&e) {
            if e.code == "MissingUIHandler" {
                e.code = "TestWrapped".into();
            }
            return Ok(Some(Signal::Error(Box::new(e))));
        }
        if e.message.is_empty() {
            return Ok(None);
        }
        let row_left = st.borrow().gone_closed_on_row;
        match self.ui_message(e.message) {
            Ok(()) => Ok(None),
            Err(Signal::Error(mut out)) => {
                if !row_left && out.code == "MissingUIHandler" {
                    out.code = format!("TestWrapped:{}", out.code);
                }
                Ok(Some(Signal::Error(out)))
            }
            Err(other) => Err(other),
        }
    }

    /// The phase of the close: the page closes whatever a step raises. An error of the part's OnClosePage stops nothing, one
    /// of the page's OnClosePage skips the event; the first error comes out (cells CE2pc, E2tc_again, F_CE2pc_tc, F_CE2pc_c).
    fn run_forced_closing(&mut self, st: &St, part: Option<&St>) -> Result<ForcedClose, Signal> {
        let mut raised = None;
        for step in CLOSING {
            let ran = match (step, part) {
                (Step::Part, None) => continue,
                (Step::Part, Some(part)) => self.page_trigger(part, "onclosepage", vec![]).map(|_| ()),
                (Step::Page, _) => self.page_trigger(st, "onclosepage", vec![]).map(|_| ()),
                (Step::Event, _) => self.page_event(st, "onclosepageevent", None, None).map(|_| ()),
            };
            match ran {
                Ok(()) => {}
                Err(Signal::Error(e)) => {
                    raised.get_or_insert_with(|| closing_step_error(&e));
                    if step == Step::Page {
                        break;
                    }
                }
                Err(other) => return Err(other),
            }
        }
        Ok(raised.map_or(ForcedClose::Closes, ForcedClose::Raised))
    }

    /// OnQueryClosePageEvent of a later close. A page its refused forced close left (`kept`, from `begin_later_close`) keeps
    /// that mark, whatever the trigger or subscriber writes into Rec (cells F_E2veto_set, E1q_mod_h, G_ModOkTq2).
    pub(super) fn later_query_close_event(&mut self, st: &St, kept: bool) -> Result<bool, Signal> {
        let allowed = self.page_event(st, "onqueryclosepageevent", Some(true), None);
        if kept {
            self.mark_refused_forced_close(st)?;
        }
        allowed
    }

    fn mark_refused_forced_close(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let stored = self.gate_read(|s| s.stored_row(&rec))?.is_some();
        let shown = rec.borrow().fields.to_vec();
        st.borrow_mut().forced_close_vetoed = Some((shown, stored));
        Ok(())
    }

    /// Before anything of a later close runs: whether the page still shows what its refused forced close left, asked before a
    /// trigger writes into Rec (cell G_ModOkTq2). A page that stayed open on a stored row that is gone now, as after a rolled
    /// back delete, is refused: BC hands the triggers that row's values (cells F_RolledTry, F_RolledPlain), the page here a
    /// blank record.
    pub(super) fn begin_later_close(&mut self, st: &St) -> Result<bool, Signal> {
        if let Some((shown, true)) = st.borrow().forced_close_vetoed.clone() {
            let rec = self.page_rec(st);
            let kept = Rc::new(RefCell::new(rec.borrow().clone()));
            kept.borrow_mut().fields = shown.into();
            if self.gate_read(|s| s.stored_row(&kept))?.is_none() {
                return unsupported(
                    "a close of a page that stayed open over a deleted row whose shown row is gone (not pinned)",
                );
            }
        }
        Ok(self.keeps_refused_forced_close(st))
    }

    /// Whether the error `e` of the OnQueryClosePageEvent of a later close is shown and refuses it (`kept_page_query_error`):
    /// an error of the subscriber's own statements on a page that stayed open.
    pub(super) fn is_kept_page_error(&self, st: &St, e: &AlError) -> bool {
        self.keeps_refused_forced_close(st) && !is_ui_error(e)
    }

    /// A later close of a page that stayed open, by the test's `Close()` or the platform at the end of its handler: an error
    /// of the subscriber is shown and refuses the close, as one of the page's own trigger does, and the call returns. An
    /// empty one shows nothing.
    pub(super) fn kept_page_query_error(
        &mut self,
        st: &St,
        e: Box<AlError>,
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

    /// The page stays open: the row it moved to is read again (OnAfterGetRecord, OnAfterGetCurrRecord, then its parts), and
    /// with no row left it shows none. The last error is the one of a close the page answered.
    /// `row`: Rec before the page was asked. What a trigger or subscriber wrote into Rec since is lost with a row left (cells
    /// E2q_mod_h, F_E2tq_mod_h, F_E2veto_set) and stays in Rec with none (E1q_mod_h, F_E1tq_mod_h, F_E1veto_set).
    fn stay_after_refused_forced_close(&mut self, st: &St, row: Fields) -> Result<(), Signal> {
        let row_left = {
            let mut s = st.borrow_mut();
            s.forced_close_vetoed_in_action = true;
            s.refresh.cancel();
            std::mem::take(&mut s.gone_closed_on_row)
        };
        let rec = self.page_rec(st);
        if row_left {
            st.borrow_mut().window.clear();
            rec.borrow_mut().fields = row;
            self.ret_used = true;
            self.record_op(RecordOp::Find, &rec, &mut [Value::Text("=".into())])?;
            self.arrive(st)?;
            self.sync_parts(st)?;
        } else {
            let written = rec.borrow().fields.clone();
            self.show_no_row(st, &rec);
            self.sync_parts(st)?;
            rec.borrow_mut().fields = written;
        }
        self.mark_refused_forced_close(st)?;
        self.note_page_close_request();
        Ok(())
    }

    /// The close is left as the last error, code PageCloseRequest with no text; Invoke itself returns (corpus master
    /// 97c29f86, corpus:"LT Y17 SR Tests"/PgSave_ActionDeletesEditedRow_Card `invoke|code`).
    pub(super) fn note_page_close_request(&mut self) {
        self.replace_last_error(AlError {
            message: String::new(),
            code: "PageCloseRequest".into(),
            ..Default::default()
        });
    }

    /// Whether page `st`, kept open by a refused forced close, was opened by a relation lookup: `TestPage.Close()` in the
    /// handler closes it and the lookup comes back without an error (cells A_RelLook_V1, _V2, standalone probe R7 of the
    /// entry).
    pub(super) fn relation_closes_kept_page(&self, st: &St) -> bool {
        st.borrow().modal_run == ModalRun::Other && self.keeps_refused_forced_close(st)
    }

    /// Whether page `st` still shows what its refused forced close left.
    pub(super) fn keeps_refused_forced_close(&self, st: &St) -> bool {
        let s = st.borrow();
        // The mark is asked first: a page without a source table has no record.
        s.forced_close_vetoed
            .as_ref()
            .is_some_and(|(left, _)| Self::same_stored_images(left, &self.page_rec(st).borrow().fields))
    }
}

//! The blank round that a TestPage `New()` of a host owes its list part that shows no row (assumption `host-new-empty-part`,
//! runner issue 12042). `New()` runs no trigger of the part, clears the part's Rec and leaves the part owing its round
//! (OnNewRecord and OnAfterGetCurrRecord on the blank line, with the page extension and the subscribers). The next call that
//! needs the page runs that round first and then does its own work: a SetValue on the host, an action of the host or the
//! part, a read of a part control. Reads of the host and Close leave it owed. How often the round runs is not decided here:
//! the part is linked afresh (`sync_part`) and `land_on_part_open_line_runs` or the view landing counts, as at the open.
//!
//! One fact, `PageState::owed_round` of the part, set by `parts_after_host_new` and cleared by every refill (`sync_part`).

use super::super::part_held_row::HeldXRec;
use super::*;
use crate::pages::parts::LINK_GROUP;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// What a part owes since the `New()` of its host.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum OwedRound {
    #[default]
    Nothing,
    /// The round.
    Owed(Unmeasured),
    /// The round ran, and the part is still the one of that `New()`.
    Ran(Unmeasured),
    /// The rounds of a non-key field typed on a host opened for view ran: only host reads and Close are measured after it.
    RanAtName(Unmeasured),
}

/// What a call that is not measured does on the line of `New()`: what it does without this module.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Unmeasured {
    /// `New()` ran nothing of the part there either and went on.
    GoesOn,
    /// `New()` is refused there.
    Refused,
}

impl OwedRound {
    /// The part was linked afresh, which is the round it owed.
    pub fn after_refill(self) -> Self {
        match self {
            OwedRound::Nothing => OwedRound::Nothing,
            OwedRound::Owed(u) | OwedRound::Ran(u) => OwedRound::Ran(u),
            OwedRound::RanAtName(u) => OwedRound::RanAtName(u),
        }
    }
}

/// The refusal main raises at `New()`, raised at the first call after it that is not measured.
fn refuse_unmeasured_call() -> Result<(), Signal> {
    unsupported(
        "OnAfterGetCurrRecord of an empty part while its host runs New() (whether and how often BC runs it is not pinned)",
    )
}

impl Session {
    /// Whether part `st` is of the shape whose rounds after the host's `New()` are measured: a ListPart without OnFindRecord,
    /// linked by at most one entry and no Provider, on a Card, Document, ListPlus, List or Worksheet host that is no part.
    pub(in crate::pages) fn owed_round_shape(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.clone().and_then(|(h, c)| h.upgrade().map(|h| (h, c))) else {
            return false;
        };
        let part = st.borrow().object as usize;
        let object = host.borrow().object as usize;
        host.borrow().host.is_none()
            && self.engine.object_facts[part].page_type_lower() == "listpart"
            && !self.declares_or_ext_declares(st, "onfindrecord")
            && matches!(
                self.engine.object_facts[object].page_type_lower(),
                "card" | "document" | "listplus" | "list" | "worksheet"
            )
            && page_of(&self.engine, &host).controls[control]
                .part_link
                .as_ref()
                .is_none_or(|link| link.provider.is_none() && link.entries.len() <= 1)
            && (host.borrow().mode == PageMode::View || self.three_rounds_at_open(st, &host, control))
    }

    /// Whether BC runs the three rounds of the editable landing for part `st`. A part in the FactBoxes, or one whose page or
    /// control says that it takes no line, runs fewer, which the landing does not count yet: such a part keeps the answer it
    /// had without this module.
    fn three_rounds_at_open(&self, st: &St, host: &St, control: usize) -> bool {
        let page = page_of(&self.engine, host);
        let control = &page.controls[control];
        let object = st.borrow().object as usize;
        !control.factbox
            && !crate::pages::part_field_gate::literal_false(control.prop("editable"))
            && ["Editable", "InsertAllowed"].iter().all(|name| {
                effective_prop(&self.engine, object, name)
                    .is_ok_and(|v| v.is_none_or(|v| !v.trim().eq_ignore_ascii_case("false")))
            })
    }

    /// Whether part `st` is linked afresh by the running `New()` of its host, which runs none of its triggers.
    pub(in crate::pages) fn host_new_skips_part_triggers(&self, st: &St) -> bool {
        self.host_of(st).is_some_and(|h| h.borrow().new_saving) && self.owed_round_shape(st)
    }

    /// Whether the host of part `st` stands on the line its `New()` started, and the part is of the measured shape.
    pub(in crate::pages) fn on_line_of_host_new(&self, st: &St) -> bool {
        self.host_of(st).is_some_and(|h| {
            let h = h.borrow();
            h.draft && h.new_by_call && !h.new_saving
        }) && self.owed_round_shape(st)
    }

    fn host_of(&self, st: &St) -> Option<St> {
        st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade())
    }

    /// Part `st` skipped a round that is refused without this module.
    pub(super) fn skip_refused_round(&self, st: &St) {
        assume(Assumption::HostNewEmptyPart);
        st.borrow_mut().owed_round = OwedRound::Owed(Unmeasured::Refused);
    }

    /// Before `New()` of host `st` touches its parts. A part that shows no row, and that no host move handed one, has no
    /// line of before: its rounds see a blank xRec (corpus PR 2952, HostNew_Document_EditRow_Key_KeyRunsPart6Times).
    pub(in crate::pages) fn note_lines_before_new(&mut self, st: &St) {
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        for part in parts {
            let none = {
                let p = part.borrow();
                if p.owed_round != OwedRound::Nothing {
                    continue;
                }
                p.cursor != Cursor::Row && p.held_row.is_none()
            };
            let blank = (none && self.has_source(&part)).then(|| {
                let table = self.page_rec(&part).borrow().table as usize;
                HeldXRec::read(self.initial_fields(table).into_vec())
            });
            part.borrow_mut().line_before_new = blank;
        }
    }

    /// `New()` of the host leaves part `st` on no row: every round until the host moves sees the line the part held before
    /// that `New()` in xRec, also after the host is stored and after a second `New()`.
    pub(super) fn hold_line_before_new(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().line_before_new.is_none() {
            let held = self.held_row_on_blank_landing(st)?;
            st.borrow_mut().line_before_new = Some(held);
        }
        Ok(())
    }

    /// The line of `hold_line_before_new`, for a part whose host did not move since.
    pub(super) fn line_before_new(&self, st: &St) -> Option<HeldXRec> {
        let s = st.borrow();
        (s.owed_round != OwedRound::Nothing)
            .then(|| s.line_before_new.clone())
            .flatten()
    }

    /// Runs `step` of `TestPage.New()` on page `st` (the new line itself, or the refill of the parts): no part trigger runs.
    pub(in crate::pages) fn within_host_new<T>(
        &mut self,
        st: &St,
        step: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let before = std::mem::replace(&mut st.borrow_mut().new_saving, true);
        let r = step(self);
        st.borrow_mut().new_saving = before;
        r
    }

    /// The refill of the parts after `New()` of host `st`. Then each measured part without a row owes its round and its Rec
    /// is blank.
    pub(in crate::pages) fn parts_after_host_new(&mut self, st: &St, from_row: bool) -> Result<(), Signal> {
        self.within_host_new(st, |s| s.sync_parts_after_new(st, from_row))?;
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, c)| c.clone()).collect();
        for part in parts {
            if part.borrow().cursor == Cursor::Row || !self.has_source(&part) || !self.on_line_of_host_new(&part) {
                continue;
            }
            let owed = part.borrow().owed_round;
            if !matches!(owed, OwedRound::Owed(_)) {
                if !self.observes_owed_round(&part) && !self.link_field_validates(&part)? {
                    continue;
                }
                part.borrow_mut().owed_round = OwedRound::Owed(match owed {
                    OwedRound::Ran(u) | OwedRound::RanAtName(u) => u,
                    _ => Unmeasured::GoesOn,
                });
            }
            let rec = self.page_rec(&part);
            let blank = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = blank;
            // On a host opened for view the round sees a blank xRec too, on an editable one the line of before.
            if st.borrow().mode == PageMode::View {
                self.set_xrec(&part);
            }
        }
        Ok(())
    }

    /// After an action of part `st` since its host's `New()`, also once the host is stored: the part is linked afresh once
    /// more. An action of the host is followed by none while the host is not stored.
    pub(in crate::pages) fn round_after_part_action(&mut self, method: PageOp, st: &St) -> Result<(), Signal> {
        let host = st.borrow().host.clone().and_then(|(h, c)| h.upgrade().map(|h| (h, c)));
        let Some((host, control)) = host.filter(|_| method == PageOp::TestActionInvoke) else {
            return Ok(());
        };
        let ran = matches!(st.borrow().owed_round, OwedRound::Ran(_));
        if !ran || st.borrow().cursor == Cursor::Row || !self.observes_owed_round(st) {
            return Ok(());
        }
        assume(Assumption::HostNewEmptyPart);
        self.sync_part(&host, control, st)
    }

    /// Whether code of the part can see that the round is missing where `New()` went on without this module. A part with
    /// OnNewRecord alone keeps the earlier answer: every measured part page has OnAfterGetCurrRecord too, or alone.
    fn observes_owed_round(&self, part: &St) -> bool {
        self.declares_or_ext_declares(part, "onaftergetcurrrecord")
            || self
                .engine
                .events
                .is_subscribed(part.borrow().object as usize, "onaftergetcurrrecordevent")
    }

    /// Whether the part's table runs code as the round validates a linked field.
    fn link_field_validates(&self, part: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(part);
        let table = self.table(&rec)?;
        let engine = self.engine();
        let linked: Vec<usize> = rec
            .borrow()
            .filters
            .iter()
            .filter(|f| f.group == LINK_GROUP)
            .map(|f| f.field)
            .collect();
        Ok(linked
            .into_iter()
            .any(|f| crate::pages::code_inserted_coded::field_validates(&engine.program, &table, f)))
    }

    /// A test call on a page or one of its controls, before it does its own work: the parts of the host that owe their round
    /// run it when the call needs the page.
    pub(in crate::pages) fn pay_owed_rounds(
        &mut self,
        method: PageOp,
        st: &St,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) -> Result<(), Signal> {
        let on_part = self.host_of(st);
        let host = on_part.clone().unwrap_or_else(|| st.clone());
        let parts: Vec<(usize, St)> = {
            let h = host.borrow();
            let since_new = |c: &St| c.borrow().owed_round != OwedRound::Nothing;
            h.parts.iter().filter(|(_, c)| since_new(c)).cloned().collect()
        };
        if parts.is_empty() || method.recv() == PageRecv::Page {
            return Ok(());
        }
        let control = matches!(target, Some(ControlTarget::Control(_)));
        let reads = Self::host_read_call(method, args);
        let action = control && method == PageOp::TestActionInvoke;
        let types = control && on_part.is_none() && method == PageOp::TestFieldSetValue;
        let (line, dirty, view) = {
            let h = host.borrow();
            (h.draft && h.new_by_call, h.dirty, h.mode == PageMode::View)
        };
        if !line {
            // The host is stored. A call that can move it ends what is known of its parts.
            if !(reads || action || types || on_part.is_some()) {
                for (_, part) in &parts {
                    part.borrow_mut().owed_round = OwedRound::Nothing;
                }
            }
            return Ok(());
        }
        // The insert of the host at the first read of a part of an editable host links the part afresh, which is the round.
        let part_read = on_part.is_some() && control && reads;
        if (on_part.is_none() && (reads || method.method() == PageMethod::New))
            || method == PageOp::TestPageClose
            || (part_read && !view)
        {
            return Ok(());
        }
        let owing: Vec<(usize, St)> = parts
            .iter()
            .filter(|(_, c)| matches!(c.borrow().owed_round, OwedRound::Owed(_)))
            .cloned()
            .collect();
        let pays = !(on_part.is_some() && action && (dirty || !view))
            && (part_read || action || (types && self.set_value_pays(&host, target)?));
        // A field other than the key, typed on a Document opened for view: the round runs twice, and Close runs none.
        let at_name = view && types && pays && self.types_name_on_view_document(&host, target)?;
        let after_name = parts
            .iter()
            .any(|(_, c)| matches!(c.borrow().owed_round, OwedRound::RanAtName(_)));
        if after_name {
            // Nothing else is measured after it: falls to the refusal below.
        } else if on_part.is_some() && action && (dirty || !view) {
            // After a typed key on a host opened for view the action sees the new link value, which is not implemented.
            if !view && self.part_action_stores_host(&host, st) {
                return self.store_host_before_part_action(&host, method.method(), dirty);
            }
        } else if !owing.is_empty() && pays {
            assume(Assumption::HostNewEmptyPart);
            for (control, part) in owing {
                self.sync_part(&host, control, &part)?;
                if at_name {
                    self.sync_part(&host, control, &part)?;
                    let owed = part.borrow().owed_round;
                    if let OwedRound::Ran(u) = owed {
                        part.borrow_mut().owed_round = OwedRound::RanAtName(u);
                    }
                }
            }
            return Ok(());
        } else if owing.is_empty() && if dirty { !action } else { pays } {
            return Ok(());
        }
        for (_, part) in parts {
            let owed = std::mem::take(&mut part.borrow_mut().owed_round);
            if matches!(
                owed,
                OwedRound::Owed(Unmeasured::Refused)
                    | OwedRound::Ran(Unmeasured::Refused)
                    | OwedRound::RanAtName(Unmeasured::Refused)
            ) {
                return refuse_unmeasured_call();
            }
        }
        Ok(())
    }

    /// Whether an action of part `st` is measured to store its host first: a field-linked part on a Card, Document or
    /// ListPlus host.
    fn part_action_stores_host(&self, host: &St, st: &St) -> bool {
        let object = host.borrow().object as usize;
        matches!(
            self.engine.object_facts[object].page_type_lower(),
            "card" | "document" | "listplus"
        ) && self.part_is_linked(host, st)
            && self.observes_owed_round(st)
    }

    /// Whether a SetValue types a field other than the key on a Document host.
    fn types_name_on_view_document(&self, host: &St, target: Option<&ControlTarget>) -> Result<bool, Signal> {
        let object = host.borrow().object as usize;
        let key = self.only_key_control(host)?;
        Ok(self.engine.object_facts[object].page_type_lower() == "document"
            && matches!(target, Some(&ControlTarget::Control(c)) if key != Some(c)))
    }

    /// Whether every part of host `st` owes, or ran, a round on the line its `New()` started on a host opened for view: the
    /// Close of that row runs none, with or without a typed key.
    pub(in crate::pages) fn parts_quiet_at_view_close(&self, st: &St) -> bool {
        st.borrow().mode == PageMode::View
            && st
                .borrow()
                .parts
                .iter()
                .all(|(_, c)| matches!(c.borrow().owed_round, OwedRound::RanAtName(_)) && self.on_line_of_host_new(c))
    }

    /// The insert of host `host`, on the line `New()` started, before an action of its part: with the key that was typed
    /// (`dirty`), or blank. The parts are linked afresh, which is the round they owe. A failed insert is not measured.
    fn store_host_before_part_action(&mut self, host: &St, m: PageMethod, dirty: bool) -> Result<(), Signal> {
        assume(Assumption::HostNewEmptyPart);
        let stored = if dirty {
            self.save_row(host)
        } else {
            self.insert_new_host_for_part(host, m, true, false).map(|_| ())
        };
        match stored {
            Err(Signal::Error(_)) => unsupported(
                "a failed insert of the host's new row before an action of its part (what the action then does is not pinned)",
            ),
            r => r,
        }
    }

    /// The SetValue calls measured to pay: the key's, any field's on a List host, and any field's of the record on a
    /// Document host opened for view.
    fn set_value_pays(&self, host: &St, target: Option<&ControlTarget>) -> Result<bool, Signal> {
        let object = host.borrow().object as usize;
        let key = self.only_key_control(host)?;
        let Some(&ControlTarget::Control(control)) = target else {
            return Ok(false);
        };
        let page_type = self.engine.object_facts[object].page_type_lower();
        Ok(page_type == "list"
            || key == Some(control)
            || (page_type == "document"
                && host.borrow().mode == PageMode::View
                && matches!(
                    page_of(&self.engine, host).controls[control].binding,
                    ir::Binding::Field(_)
                )))
    }
}

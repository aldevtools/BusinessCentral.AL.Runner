//! The rounds that a TestPage `New()` of a host owes its list part that shows no row on the new line (assumption
//! `host-new-empty-part`, runner issue 12042). `New()` leaves the part alone: no trigger of it runs and its Rec stays. The
//! next call that needs the page links the part afresh first, one pass, and then does its own work.
//!
//! A pass is one refill of the part (`sync_part`): OnFindRecord when the part has it, then the rounds. A round is OnNewRecord
//! and OnAfterGetCurrRecord on the blank line, with the page extension and the subscribers.
//! - How many rounds a pass has: `rounds_of_pass`, read by the landing of the part.
//! - How many passes a call owes, and whether the host is stored first: `due_before`, paid by `pay_owed_rounds`.
//! - The pass after an action, and the host an action moved: `owed_call_ended`.
//!
//! The fact is `PageState::owed_round` of the part, set by `new_leaves_part_alone` and moved on by every refill.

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
    /// The pass.
    Owed(Unmeasured),
    /// The pass ran, and the part is still the one of that `New()`.
    Ran(Unmeasured),
    /// `Ran`, while an action of the host or the part runs on a host opened for edit that is stored: the pass it makes looks
    /// for the line the part showed before `New()` first, OnFindRecord(`=>`); a part that showed none looks for none.
    RanInAction(Unmeasured),
    /// Only host reads and Close are measured from here: the passes of a non-key field typed on a host opened for view ran, or
    /// the part is linked by const or filter entries only, whose passes are not measured.
    OnlyQuiet(Unmeasured),
}

/// The line a part held before the `New()` of its host (`PageState::line_before_new`).
#[derive(Clone, Debug)]
pub struct LineBeforeNew {
    line: HeldXRec,
    /// The part showed the line as this `New()` ran; else it is left from an earlier one and gives xRec only.
    at_this_new: bool,
}

impl LineBeforeNew {
    fn shown(line: HeldXRec) -> Self {
        LineBeforeNew {
            line,
            at_this_new: true,
        }
    }

    fn of_earlier_new(self) -> Self {
        LineBeforeNew {
            at_this_new: false,
            ..self
        }
    }
}

/// What a call that is not measured does on the line of `New()`: what it does without this module.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Unmeasured {
    /// `New()` links the part afresh without a refusal; `from_row`: it left a row (`Session::host_new_running`).
    GoesOn { from_row: bool },
    /// `New()` is refused there.
    Refused,
}

impl OwedRound {
    pub(super) fn unmeasured(self) -> Option<Unmeasured> {
        match self {
            OwedRound::Nothing => None,
            OwedRound::Owed(u) | OwedRound::Ran(u) | OwedRound::RanInAction(u) | OwedRound::OnlyQuiet(u) => Some(u),
        }
    }

    /// Whether the part is still the one of that `New()`.
    pub(super) fn since_new(self) -> bool {
        self.unmeasured().is_some()
    }
}

/// The answer of `Session::empty_part_at_host_new`: OnAfterGetCurrRecord of an empty part while its host runs `New()`.
pub(super) enum EmptyPartAtNew {
    /// It does not run.
    Measured,
    /// It does not run, by the assumption of a Card trapped in a local (this host).
    LocalTrapped(St),
    Unmeasured,
}

/// A test call on the line of `New()`.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Step {
    /// A read of the host, `New()` again, or Close: owes nothing.
    Quiet,
    HostAction,
    /// A SetValue on the host.
    Key,
    OtherField,
    PartRead,
    PartAction,
    Other,
}

/// What runs before a call does its own work.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Due {
    Nothing,
    /// This many passes, the host not stored.
    Passes(usize),
    /// The insert of the host, whose refill is the pass.
    StoreHost,
    Unmeasured,
}

/// The refusal main raises at `New()`, raised at the first call after it that is not measured.
pub(super) fn refuse_unmeasured_call() -> Result<(), Signal> {
    unsupported(
        "OnAfterGetCurrRecord of an empty part while its host runs New() (whether and how often BC runs it is not pinned)",
    )
}

impl Session {
    pub(super) fn host_control_of(st: &St) -> Option<(St, usize)> {
        let s = st.borrow();
        let (host, control) = s.host.as_ref()?;
        Some((host.upgrade()?, *control))
    }

    pub(super) fn host_page_type(&self, host: &St) -> &str {
        self.engine.object_facts[host.borrow().object as usize].page_type_lower()
    }

    /// Whether part `st` is of the shape that the host's `New()` leaves alone: a ListPart linked by at least one entry, no
    /// Provider, on a Card, Document, ListPlus, List or Worksheet host that is no part. A part without a link and a part whose
    /// only code is OnFindRecord are refilled as without this module.
    fn owed_round_shape(&self, st: &St) -> bool {
        let Some((host, control)) = Self::host_control_of(st) else {
            return false;
        };
        let part = st.borrow().object as usize;
        // On a host with DelayedInsert the second pass of a typed key is linked to that key already (standalone cells
        // DO_CU_ok0, DO_CU_dup0), which is not implemented.
        let host_object = host.borrow().object as usize;
        let delayed = !effective_prop(&self.engine, host_object, "DelayedInsert")
            .is_ok_and(|v| v.is_none_or(|v| v.trim().eq_ignore_ascii_case("false")));
        !delayed
            && host.borrow().host.is_none()
            && self.engine.object_facts[part].page_type_lower() == "listpart"
            && matches!(
                self.host_page_type(&host),
                "card" | "document" | "listplus" | "list" | "worksheet"
            )
            && !self.declares_or_ext_declares(st, "onnextrecord")
            && page_of(&self.engine, &host).controls[control]
                .part_link
                .as_ref()
                .is_some_and(|l| l.provider.is_none() && !l.entries.is_empty())
            && (self.part_observes(st, "onnewrecord")
                || self.part_observes(st, "onaftergetcurrrecord")
                || !self.declares(st, "onfindrecord"))
            && (host.borrow().mode == PageMode::View || self.takes_lines_on_edit_host(st, &host, control))
    }

    /// Whether the part's page, a page extension or a subscriber runs code on `trigger`.
    fn part_observes(&self, part: &St, trigger: &str) -> bool {
        let object = part.borrow().object as usize;
        self.declares_or_ext_declares(part, trigger)
            || self.engine.events.is_subscribed(object, &format!("{trigger}event"))
    }

    /// Whether the runner answers something else than BC for the empty part before the `New()` already, so that a pass here
    /// would hide it. Called with the fresh link filters on the part.
    /// - A Worksheet host opened for view: BC runs three rounds at the open (corpus PR 2952, HostNew_Worksheet_ViewRow).
    /// - A const link on a host opened for view on no row: BC leaves the part's Rec blank (HostNew_DocConst_ViewEmpty).
    /// - An action of a host opened for view between its open and the `New()`: BC holds the link value on the part's Rec
    ///   (cell NoLine_H0_View).
    /// - A part with OnFindRecord on a host opened for edit that went to a key: the runner gives another xRec to that
    ///   OnFindRecord than BC (cells DO_FC_empty, DO_FC_twice).
    fn differs_before_new(&mut self, host: &St, control: usize, child: &St, from_row: bool) -> Result<bool, Signal> {
        let engine = self.engine();
        let link = page_of(&engine, host).controls[control].part_link.as_ref();
        let h = host.borrow();
        if h.mode != PageMode::View {
            return Ok(h.mode == PageMode::Edit
                // A GoToKey that found no row: any part (standalone cell DO_CU_miss0).
                && (h.tree_call_set.page_missed_key()
                    || h.tree_call_set.page_went_to_key() && self.declares(child, "onfindrecord")));
        }
        if self.host_page_type(host) == "worksheet" || h.tree_call_set.page_action() {
            return Ok(true);
        }
        drop(h);
        let consts: Vec<usize> = link
            .into_iter()
            .flat_map(|l| &l.entries)
            .filter_map(|e| match e {
                ir::LinkEntry::Filter(field, _) => Some(*field),
                _ => None,
            })
            .collect();
        Ok(!from_row
            && self
                .filter_stamps(child)?
                .1
                .iter()
                .any(|(field, _)| consts.contains(field)))
    }

    /// A part in the FactBoxes, or whose page or control says by a literal that it takes no line, has another number of rounds
    /// on a host opened for edit, at the open already: it keeps the answer it had without this module.
    fn takes_lines_on_edit_host(&self, st: &St, host: &St, control: usize) -> bool {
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

    /// The rounds of one pass of part `st` on an editable landing: three; since the `New()` of its host two under a control or
    /// group whose Editable is false now, and one on the unsaved line of a List host whose part showed a line before.
    pub(super) fn rounds_of_pass(&mut self, st: &St) -> Result<usize, Signal> {
        let Some((host, control)) = Self::host_control_of(st).filter(|_| st.borrow().owed_round.since_new()) else {
            return Ok(3);
        };
        if st.borrow().line_before_new.is_some() && self.unsaved_list(&host) {
            return Ok(1);
        }
        let engine = self.engine();
        let mut at = Some(control);
        while let Some(c) = at {
            if !self.prop_bool_now(&host, c, "editable", true)? {
                return Ok(2);
            }
            at = page_of(&engine, &host).controls[c].parent;
        }
        Ok(3)
    }

    /// Whether the host of part `st` stands on the line its `New()` started, and the part owes, or ran, its pass there.
    pub(in crate::pages) fn on_line_of_host_new(&self, st: &St) -> bool {
        st.borrow().owed_round.since_new()
            && Self::host_control_of(st).is_some_and(|(h, _)| {
                let h = h.borrow();
                h.draft && h.new_by_call && !h.new_saving
            })
    }

    /// Whether `host` is a List whose new line is not stored. A part that showed a line before `New()` runs one round there, with
    /// a blank xRec (HostNewTiming_List_Edit_PartRead); once the List is stored, the rounds of any other host (cells B4_LI_*).
    fn unsaved_list(&self, host: &St) -> bool {
        host.borrow().draft && self.host_page_type(host) == "list"
    }

    /// `line_before_new` as xRec of the first and third round: the line the part held before `New()`, blank when it showed
    /// none and on an unsaved List host. `None` for a part that is not in that state.
    pub(super) fn line_before_new(&mut self, st: &St) -> Option<HeldXRec> {
        if !st.borrow().owed_round.since_new() {
            return None;
        }
        let unsaved_list = Self::host_control_of(st).is_some_and(|(h, _)| self.unsaved_list(&h));
        let held = st.borrow().line_before_new.clone().filter(|_| !unsaved_list);
        Some(held.map(|h| h.line).unwrap_or_else(|| {
            let table = self.page_rec(st).borrow().table as usize;
            HeldXRec::read(self.initial_fields(table).into_vec())
        }))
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

    /// A `New()` of host `st` ends what its parts owed for an earlier one, so that every gate and `line_before_new` are read
    /// again from each part as it stands; the refills of this one `New()` share them. A part that shows no row since the
    /// earlier one keeps that one's line (cell M_Doc_ProcNewKey). A `New()` that starts no line, because it fails or stays on
    /// the line whose insert failed, changes neither.
    pub(in crate::pages) fn host_new<T>(
        &mut self,
        st: &St,
        step: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let ran = |c: &St| matches!(c.borrow().owed_round, OwedRound::Ran(_) | OwedRound::RanInAction(_));
        let parts = Self::parts_since_new(st);
        if self.unsaved_list(st) && !st.borrow().dirty && parts.iter().any(|(_, c)| ran(c)) {
            // A List whose untyped new line had an action: not implemented (standalone cell LI_CU_afterHA0).
            self.leave_line_unmeasured(st, &parts)?;
        }
        let earlier: Vec<_> = Self::open_parts_with_hidden(st)
            .into_iter()
            .map(|(_, part)| {
                let mut p = part.borrow_mut();
                let line = p.line_before_new.take();
                // The parts are refilled after this call (`PageMethod::New`), so the line of an earlier `New()` stays here
                // and any older one goes.
                if p.owed_round.since_new() {
                    p.line_before_new = line.clone().map(LineBeforeNew::of_earlier_new);
                }
                let owed = std::mem::take(&mut p.owed_round);
                drop(p);
                (part, owed, line)
            })
            .collect();
        let r = self.within_host_new(st, step);
        if r.is_err() || Self::stayed_on_failed_line(st) {
            for (part, owed, line) in earlier {
                let mut p = part.borrow_mut();
                p.owed_round = owed;
                p.line_before_new = line;
            }
        }
        if r.is_ok() && Self::stayed_on_failed_line(st) {
            // BC runs one more round at the next key (standalone cell DO_CU_dup0), which is not implemented.
            self.leave_line_unmeasured(st, &Self::parts_since_new(st))?;
        }
        r
    }

    /// Whether the last `New()` of `st` started no line: the insert of its new line failed and it stays there
    /// (`leave_row`). `start_draft` clears the fact.
    fn stayed_on_failed_line(st: &St) -> bool {
        let s = st.borrow();
        s.draft && s.refused
    }

    /// The refill of part `child` by the running `New()` of `host`: whether BC leaves the part alone, which then owes its
    /// pass. A part that shows a row on the new line, or whose code cannot see the pass, is refilled as before.
    pub(in crate::pages) fn new_leaves_part_alone(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
    ) -> Result<bool, Signal> {
        if !host.borrow().new_saving || !self.has_source(child) || !self.owed_round_shape(child) {
            return Ok(false);
        }
        if Self::stayed_on_failed_line(host) {
            return Ok(false);
        }
        let typed = child.borrow().dirty;
        self.save_row(child)?;
        let rec = self.page_rec(child);
        let filters = rec.borrow().filters.clone();
        let engine = self.engine();
        if let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() {
            let (fresh, fields) = self.link_filters(host, control, child, link)?;
            self.replace_link_filters(child, &fields, fresh);
        }
        let from_row = self.host_new_running.unwrap_or(host.borrow().cursor == Cursor::Row);
        let alone =
            !self.page_view_has_rows(child) && (self.observes_pass(child) || self.link_field_validates(child)?);
        let differs = alone && self.differs_before_new(host, control, child, from_row)?;
        rec.borrow_mut().filters = filters;
        if !alone {
            return Ok(false);
        }
        let owed = child.borrow().owed_round;
        // The passes after `New()` are measured for a part linked by at least one field, not by const or filter only.
        let passes_measured = self.part_is_linked(host, child);
        let unmeasured = match owed.unmeasured() {
            Some(u) => u,
            None => {
                let Some(u) = self.new_without_this_module(host, child, from_row) else {
                    return Ok(false);
                };
                let shown = child.borrow().cursor == Cursor::Row && !child.borrow().draft;
                // The open that landed such a part on a row left out its OnFindRecord(`=`) (cells A_FC_E_CL, A_FNC_V_CL).
                let open_differs = (shown || child.borrow().held_row.is_some()) && self.finds_current_row(child);
                let as_before = match u {
                    // BC stores a line that was typed into the part at the next key of the host, not at `New()` (cells
                    // DO_CU_line, LI_CU_line).
                    Unmeasured::Refused => typed || open_differs || differs,
                    Unmeasured::GoesOn { .. } => !passes_measured,
                };
                if as_before {
                    return Ok(false);
                }
                // Set only when the part was still that of an earlier `New()` (`host_new`). It goes before the row held
                // since then, which is the blank one of that `New()` (cell M_Doc_ProcNewKey).
                let earlier = child.borrow().line_before_new.clone();
                let held = if shown {
                    Some(LineBeforeNew::shown(HeldXRec::read(rec.borrow().fields.to_vec())))
                } else if earlier.is_none() && child.borrow().held_row.is_some() {
                    Some(LineBeforeNew::shown(self.held_row_on_blank_landing(child)?))
                } else {
                    earlier
                };
                child.borrow_mut().line_before_new = held;
                u
            }
        };
        // Elsewhere `New()` runs no trigger of the part without this module either, as pinned (codeunit 51749,
        // HostNewWithEmptyPartTrace).
        let ran_code = self.declares(child, "onfindrecord")
            || (host.borrow().mode == PageMode::View && self.part_observes(child, "onaftergetcurrrecord"));
        if unmeasured == Unmeasured::Refused || ran_code {
            assume(Assumption::HostNewEmptyPart);
        }
        child.borrow_mut().owed_round = if passes_measured {
            OwedRound::Owed(unmeasured)
        } else {
            OwedRound::OnlyQuiet(unmeasured)
        };
        Ok(true)
    }

    /// What `New()` does to part `child` without this module; `None` for a trapped host, which keeps its own assumption.
    fn new_without_this_module(&self, host: &St, child: &St, from_row: bool) -> Option<Unmeasured> {
        let observes = |trigger: &str| {
            self.declares(child, trigger)
                || self
                    .engine
                    .events
                    .is_subscribed(child.borrow().object as usize, &format!("{trigger}event"))
        };
        let refused = if host.borrow().mode == PageMode::View {
            observes("onnewrecord")
        } else if observes("onaftergetcurrrecord") {
            match self.empty_part_at_host_new(child, from_row) {
                EmptyPartAtNew::Measured => false,
                EmptyPartAtNew::LocalTrapped(_) => return None,
                EmptyPartAtNew::Unmeasured => true,
            }
        } else {
            false
        };
        Some(if refused {
            Unmeasured::Refused
        } else {
            Unmeasured::GoesOn { from_row }
        })
    }

    /// Whether BC asks the part OnFindRecord(`=`) before OnAfterGetCurrRecord on a stored row it lands on.
    fn finds_current_row(&self, part: &St) -> bool {
        self.declares(part, "onfindrecord") && self.declares(part, "onaftergetcurrrecord")
    }

    /// Part `st` lands on a stored row in an action after the `New()` of its host: OnFindRecord(`=`) (cell A_FC_N_REP). A part with
    /// OnAfterGetRecord asks it in `populate_window`.
    pub(in crate::pages) fn find_landed_row(&mut self, st: &St) -> Result<(), Signal> {
        if matches!(st.borrow().owed_round, OwedRound::RanInAction(_))
            && self.finds_current_row(st)
            && !self.declares(st, "onaftergetrecord")
        {
            assume(Assumption::HostNewEmptyPart);
            self.page_trigger(st, "onfindrecord", vec![Value::Text("=".into())])?;
        }
        Ok(())
    }

    /// Whether code of the part can see a pass.
    fn observes_pass(&self, part: &St) -> bool {
        self.declares(part, "onfindrecord")
            || ["onnewrecord", "onaftergetcurrrecord"]
                .iter()
                .any(|t| self.part_observes(part, t))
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

    /// Whether the `New()` that part `st` is still the one of is refused without this module.
    pub(super) fn new_refused(st: &St) -> bool {
        st.borrow().owed_round.unmeasured() == Some(Unmeasured::Refused)
    }

    /// The parts of `host`, hidden ones too, that owe or ran their pass since its `New()`.
    pub(super) fn parts_since_new(host: &St) -> Vec<(usize, St)> {
        let mut parts = Self::open_parts_with_hidden(host);
        parts.retain(|(_, c)| c.borrow().owed_round.since_new());
        parts
    }

    /// A test call on a page or one of its controls, before it does its own work: pays what it owes (`due_before`). Answers
    /// the key of the host's Rec for an action, which `owed_call_ended` compares.
    pub(in crate::pages) fn pay_owed_rounds(
        &mut self,
        method: PageOp,
        st: &St,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) -> Result<Option<Vec<Value>>, Signal> {
        let host = Self::host_control_of(st).map_or_else(|| st.clone(), |(h, _)| h);
        let on_part = !Rc::ptr_eq(&host, st);
        let parts = Self::parts_since_new(&host);
        if parts.is_empty() || method.recv() == PageRecv::Page {
            return Ok(None);
        }
        let step = self.owed_step(method, &host, on_part, target, args)?;
        let line = {
            let h = host.borrow();
            h.draft && h.new_by_call
        };
        if step == Step::Other && !on_part {
            // The host can leave the row of `New()`, stored or not. BC's rounds for the rows it walks and lands on are measured
            // (runner issue 12803) and not implemented.
            self.leave_line_unmeasured(&host, &parts)?;
            return Ok(None);
        }
        if line {
            match self.due_before(step, &host, st, &parts) {
                Due::Nothing => {}
                Due::Passes(passes) => {
                    assume(Assumption::HostNewEmptyPart);
                    for (control, part) in &parts {
                        for _ in 0..passes {
                            self.sync_part(&host, *control, part)?;
                        }
                        let owed = part.borrow().owed_round;
                        if let (Step::OtherField, true, Some(u)) = (step, passes == 2, owed.unmeasured()) {
                            part.borrow_mut().owed_round = OwedRound::OnlyQuiet(u);
                        }
                    }
                }
                Due::StoreHost => self.store_host_for_part(&host, (st, target), method.method(), &parts)?,
                Due::Unmeasured => self.leave_line_unmeasured(&host, &parts)?,
            }
        }
        let action = matches!(step, Step::HostAction | Step::PartAction);
        let stored_for_edit = !host.borrow().draft && host.borrow().mode != PageMode::View;
        for (_, part) in &parts {
            let owed = &mut part.borrow_mut().owed_round;
            if let OwedRound::Ran(u) | OwedRound::RanInAction(u) = *owed {
                *owed = if action && stored_for_edit {
                    OwedRound::RanInAction(u)
                } else {
                    OwedRound::Ran(u)
                };
            }
        }
        Ok(if action {
            Some(self.row_key(&self.page_rec(&host))?)
        } else {
            None
        })
    }

    /// `sync_part` links part `child` afresh: that is the pass it owes.
    pub(in crate::pages) fn refill_is_owed_pass(&mut self, child: &St) -> Result<(), Signal> {
        let owed = child.borrow().owed_round;
        match owed {
            OwedRound::Owed(u) => child.borrow_mut().owed_round = OwedRound::Ran(u),
            OwedRound::RanInAction(_)
                if child.borrow().cursor != Cursor::Row
                    // Also a line left from an earlier `New()` (standalone cells DO_FN_afterHA1, DO_FN_ok1).
                    && child.borrow().line_before_new.is_some()
                    && self.declares(child, "onfindrecord") =>
            {
                assume(Assumption::HostNewEmptyPart);
                self.page_trigger(child, "onfindrecord", vec![Value::Text("=>".into())])?;
            }
            _ => {}
        }
        Ok(())
    }

    fn owed_step(
        &self,
        method: PageOp,
        host: &St,
        on_part: bool,
        target: Option<&ControlTarget>,
        args: &[Value],
    ) -> Result<Step, Signal> {
        let control = match target {
            Some(&ControlTarget::Control(c)) => Some(c),
            _ => None,
        };
        let reads = Self::host_read_call(method, args);
        Ok(match (on_part, control) {
            _ if method == PageOp::TestPageClose => Step::Quiet,
            (false, _) if reads || method.method() == PageMethod::New => Step::Quiet,
            (true, Some(_)) if reads => Step::PartRead,
            (true, Some(_)) if method == PageOp::TestActionInvoke => Step::PartAction,
            (false, Some(_)) if method == PageOp::TestActionInvoke => Step::HostAction,
            (false, Some(c)) if method == PageOp::TestFieldSetValue => {
                if self.only_key_control(host)? == Some(c) {
                    Step::Key
                } else if matches!(page_of(&self.engine, host).controls[c].binding, ir::Binding::Field(_)) {
                    Step::OtherField
                } else {
                    Step::Other
                }
            }
            _ => Step::Other,
        })
    }

    /// What call `step` owes on the line of `New()`, by the host's page type and open mode, whether something was typed into
    /// the host (`dirty`), and whether the pass ran before.
    fn due_before(&self, step: Step, host: &St, st: &St, parts: &[(usize, St)]) -> Due {
        let (view, edit, dirty) = {
            let h = host.borrow();
            (h.mode == PageMode::View, h.mode == PageMode::Edit, h.dirty)
        };
        let has = |f: fn(OwedRound) -> bool| parts.iter().any(|(_, c)| f(c.borrow().owed_round));
        if step == Step::Quiet {
            return Due::Nothing;
        }
        if has(|o| matches!(o, OwedRound::OnlyQuiet(_))) {
            return Due::Unmeasured;
        }
        let owing = has(|o| matches!(o, OwedRound::Owed(_)));
        let pass = if owing { Due::Passes(1) } else { Due::Nothing };
        let host_type = self.host_page_type(host);
        let field_linked = self.part_is_linked(host, st);
        let showed_line = parts.iter().any(|(_, c)| c.borrow().line_before_new.is_some());
        match step {
            // BC runs three rounds a pass here and not the one of a read (cells B4_LI_*_KPA_L).
            Step::Key | Step::OtherField if host_type == "list" && showed_line => Due::Unmeasured,
            Step::HostAction if owing || !dirty => pass,
            Step::Key => pass,
            Step::OtherField if host_type == "list" => pass,
            Step::OtherField if view && host_type == "document" && owing => Due::Passes(2),
            Step::OtherField if dirty && !owing => Due::Nothing,
            Step::PartRead if view || host_type == "list" => pass,
            // `new_host_on_part_access` stores a Card or Document host, and the host of a part without a link.
            Step::PartRead if matches!(host_type, "listplus" | "worksheet") && field_linked && !dirty => Due::StoreHost,
            Step::PartRead => Due::Nothing,
            Step::PartAction if view && !dirty => pass,
            // List and Worksheet hosts are measured opened for edit (cells B4_*).
            Step::PartAction if field_linked && !view && (edit || !matches!(host_type, "list" | "worksheet")) => {
                Due::StoreHost
            }
            Step::Other if dirty && !owing => Due::Nothing,
            _ => Due::Unmeasured,
        }
    }

    /// An unmeasured call on the line of `New()`, or a host that moved unmeasured: refused where `New()` is refused without
    /// this module, else the parts are refilled now as `New()` does it there.
    pub(super) fn leave_line_unmeasured(&mut self, host: &St, parts: &[(usize, St)]) -> Result<(), Signal> {
        for (control, part) in parts {
            let owed = std::mem::take(&mut part.borrow_mut().owed_round);
            part.borrow_mut().line_before_new = None;
            match owed.unmeasured() {
                Some(Unmeasured::Refused) => return refuse_unmeasured_call(),
                Some(Unmeasured::GoesOn { from_row }) if matches!(owed, OwedRound::Owed(_)) => {
                    let before = self.host_new_running.replace(from_row);
                    let r = self.sync_part(host, *control, part);
                    self.host_new_running = before;
                    r?;
                }
                _ => {}
            }
        }
        Ok(())
    }

    /// The end of an action; `key` is what `pay_owed_rounds` answered.
    /// - An action of the part is followed by one more pass, also once the host is stored.
    /// - An action of the host that moved Rec: measured for a stored host and a part that shows a row neither before `New()`
    ///   nor after the move, which goes on as it is.
    pub(in crate::pages) fn owed_call_ended(&mut self, st: &St, key: Option<Vec<Value>>) -> Result<(), Signal> {
        let Some(key) = key else {
            return Ok(());
        };
        if let Some((host, control)) = Self::host_control_of(st) {
            let ran = matches!(st.borrow().owed_round, OwedRound::Ran(_) | OwedRound::RanInAction(_));
            if !ran || st.borrow().cursor == Cursor::Row || !self.observes_pass(st) {
                return Ok(());
            }
            assume(Assumption::HostNewEmptyPart);
            return self.sync_part(&host, control, st);
        }
        let parts = Self::parts_since_new(st);
        if !st.borrow().open || parts.is_empty() || Self::same_key(&key, &self.row_key(&self.page_rec(st))?) {
            return Ok(());
        }
        let no_line = |c: &St| c.borrow().line_before_new.is_none() && c.borrow().cursor != Cursor::Row;
        if !st.borrow().draft && parts.iter().all(|(_, c)| no_line(c)) {
            return Ok(());
        }
        self.leave_line_unmeasured(st, &parts)
    }

    /// Whether the parts of host `st` ran the passes of a non-key field typed on a host opened for view: the Close of that row
    /// runs none. A host without such a part keeps its own rule.
    pub(in crate::pages) fn parts_quiet_at_view_close(&self, st: &St) -> bool {
        let parts = Self::open_parts_with_hidden(st);
        st.borrow().mode == PageMode::View
            && !parts.is_empty()
            && parts
                .iter()
                .all(|(_, c)| matches!(c.borrow().owed_round, OwedRound::OnlyQuiet(_)) && self.on_line_of_host_new(c))
    }
}

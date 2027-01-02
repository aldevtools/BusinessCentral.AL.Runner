//! A custom action of a ListPlus host, or of its ListPart, while the part stands on the row its OnOpenPage left Rec on
//! (`open/part_rec_row.rs` `open_part_on_moved_rec`, al-runner issue 10534), as probe PR 2186
//! (pages/parts/PartOpenMovedRecCodeCalls.al, codeunit 97619 "LT PE Call Tests", the same on 27.5, 28.5 and 29.0)
//! measured it, the action the first call after the open:
//! - the host's action reads the row the part stands on first (`P2;`, the read its open left for later), runs, then the
//!   part reads its window again as it opened, ending on the read its next call or the close makes
//!   (`OpenEdit_HostAction_DoesNothing_ ThenClose` `action` `P2;A;P2;...;P21;P2;P1;`, `close` `P2;`);
//! - the part's own action: the row read first, the part's own read before its action, the action, the row, then the
//!   window (`OpenEdit_PartAction_DoesNothing_ThenClose` `partaction` `P2;P2;B;P2;P2;...;P21;P2;P1;`, `close` `P2;`);
//! - when the part's `Update` is asked by the host's OnAfterGetRecord or by the action, the part reads its row again
//!   before its window (`OpenEdit_HostActionAsksPart_ThenClose` `P2;A;U(Z);P2;P2;...;P21;P2;P1;`,
//!   `OpenEdit_HostReadAsks_HostAction_ ThenClose` `P2;U(G);A;U(G);P2;U(G);P2;...;P21;P2;P1;`).
//! - a host action that logs and then calls `CurrPage.Update(false)`, `(true)` or `()` reads as the action that does
//!   not (probe PR 2201 pages/parts/PartOpenMovedRecWalksUpdate.al
//!   `HostAction_UpdateFalse_MovedRecPart_RereadsWindowFromItsRow` `action` `2|P2;A;P2;...;P21;P2;P1;`, `close` `P2;`).
//!
//! - the part's own field whose OnValidate logs and calls `CurrPage.Update(true)`, `(false)` or `()`
//!   (`WriteCode::LogsUpdate`): the row, the log, then the window again (probe PR 2248
//!   `PartOpenMovedRecPartValidateUpdate.al`
//!   `Part_ValidateLogsUpdate*_MovedRecRow{2Of10,2Of30,25Of60}_ReadsRowThenWindowAgain`).
//!
//! No body reads differently by the row the part stands on or by the rows left unread around its window; only the
//! Cancel is held to the window its one cell had (`moved_rec_cancel_no_op`). A part on row 1 keeps its mark through the
//! calls with a row-1 cell alone (`moved_rec_unmark_row_one`; probe PR 2516, every body on rows 2, 3, the middle and
//! the last of 10, 30 and 60 rows: pages/parts/PartOpenMovedRecCodeCalls.al:41, PartOpenMovedRecSequences.al:45,
//! PartOpenMovedRecPositions.al:41, PartOpenMovedRecPartValidateUpdate.al:26, PartOpenMovedRecWalksUpdate.al:38,
//! PartOpenOnMovedRecCalls.al:50).
//!
//! Served for a host and part `moved_rec_action_served` names: one ListPart over a temporary source without a link on a
//! ListPlus host the test's OpenEdit opened, only value reads before the action. Under assumption
//! `plain-part-get-later-row`; any other host, part or call takes main's path.

use super::part_refill_at_open::WriteCode;
use super::part_refill_from_host::HostRefill;
use super::pinned_body::{Names, callees_with_calls_are, routine_text};
use super::pinned_shape::TestCall;
use super::state::UnreadEdges;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// The bodies of the action triggers of the cells, as `pinned_body::routine_text` writes them, each with the window
/// states it was measured in. `«C»` is the host's part control, put in by name (`exact_control`): a name slot would
/// take the rest of a longer body for a control name. A host's action that logs: probe PR 2239
/// `PartOpenMovedRecPositions.al` `OpenEdit_N{10R2,60R25,60R58}_ HostAction_LogsA`; a part's: `..._PartAction_LogsB`;
/// one that asks the part: probe PR 2186 `OpenEdit_HostActionAsksPart_ThenClose`.
const ACTION_BODIES: &[&str] = &[
    "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); end",
    ASK_ACTION_BODY,
    "begin «V».Add('«a»'); end",
];
/// The host's action that asks its part.
const ASK_ACTION_BODY: &str = "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.«C».Ask('«b»', false); end";

/// The bodies of a host's action that asks its own page's `CurrPage.Update` after the log (probe PR 2201
/// pages/parts/PartOpenMovedRecWalksUpdate.al, codeunit "LT PL Walk Update Tests", the same on 27.5, 28.5 and 29.0:
/// `HostAction_UpdateFalse_MovedRecPart_RereadsWindowFromItsRow`,
/// `HostAction_UpdateTrue_MovedRecPart_RereadsWindowFromItsRow`,
/// `HostAction_UpdateNoArgument_MovedRecPart_RereadsWindowFromItsRow`).
const HOST_UPDATE_BODIES: &[&str] = &[
    // Probe PR 2239 `PartOpenMovedRecPositions.al` `OpenEdit_N{10R2,60R25,60R58}_HostAction_LogsAThenUpdateFalse`.
    "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(false); end",
    // Probe PR 2239 `PartOpenMovedRecSequences.al` `OpenEdit_AskHost_Action_UpdateTrue` and `_UpdateNoArgument` on the
    // asking host too.
    "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(true); end",
    "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(); end",
    // Twice: the part reads its window once (probe PR 2239 pages/parts/PartOpenMovedRecSequences.al
    // `OpenEdit_MovingPart_HostActionUpdateFalseTwice` `action` `A|2|P2;A;P2;...;P10;P2;P1;`, `close` `P2;`).
    "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(false); CurrPage.Update(false); end",
];

/// The OnValidate bodies of a host's control that call one procedure of its part's page (probe PR 2173
/// pages/parts/PartOpenOnMovedRecCalls.al, codeunit 70661 in the neighbor app, the same on 27.5, 28.5 and 29.0:
/// `OpenEdit_NoAsk_HostValidateAsksPart_ThenClose`, `OpenEdit_NoAsk_HostValidateMovesPart_ThenClose`): the part asks
/// its `Update(false)`, or gets row 4 of its own rows.
const VALIDATE_ASK_BODIES: &[&str] = &["begin CurrPage.«C».Ask('«a»'); end"];
const VALIDATE_MOVE_BODIES: &[&str] = &["begin CurrPage.«C».GoToRow(4); end"];

/// The procedures those bodies call, and the log codeunit's.
const VALIDATE_CALLEES: &[&str] = &[
    "\"«P»\".Ask: begin «V».Add((('U(' + Who) + ')')); if «V».Asks() then begin CurrPage.Update(false); end; end",
    "\"«P»\".GoToRow: begin if Rec.Get(No) then begin «V».Add(('G' + Format(Rec.\"«N»\"))); end; end",
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".Asks: begin exit((Kind <> 0)); end",
];

/// The OnValidate body of a part's control that logs the row it stands on (probe PR 2239
/// pages/parts/PartOpenMovedRecPositions.al `OpenEdit_N10R2_PartField_ValidatedWrite`: `Walker.Add('V' +
/// Format(Rec."No."))`), and the procedure it calls.
const VALIDATE_LOG_BODIES: &[&str] = &["begin «V».Add(('V' + Format(Rec.\"«N»\"))); end"];
const VALIDATE_LOG_CALLEES: &[&str] = &["\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end"];

/// The OnValidate body of a part's control that logs the row it stands on and then calls `CurrPage.Update` with `true`,
/// `false` or nothing, by the log codeunit's `Mode` (probe PR 2248 pages/parts/PartOpenMovedRecPartValidateUpdate.al,
/// the `OnValidate` of `LT PVU Moving Part`: `call` `2|P2;V2;` then the window again, `close` `P2;`), and the
/// procedures it calls.
const VALIDATE_LOG_UPDATE_BODIES: &[&str] = &[
    "begin «V».Add(('V' + Format(Rec.\"«N»\"))); case «V».Mode() of 0: begin CurrPage.Update(true); end; 1: begin CurrPage.Update(false); end; 2: begin CurrPage.Update(); end; end; end",
];
const VALIDATE_LOG_UPDATE_CALLEES: &[&str] = &[
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".Mode: begin exit(UpdateMode); end",
];

/// The procedures those bodies call.
const ACTION_CALLEES: &[&str] = &[
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«P»\".Ask: begin «V».Add((('U(' + Who) + ')')); CurrPage.Update(Save); end",
];

/// `body` with the host's part control `«C»` written as `control`: the pin names that one control, and a name slot
/// would take the rest of a longer body for a name (review of runner PR 10543, round 9).
fn exact_control(body: &str, control: Option<&str>) -> String {
    match control {
        Some(c) => body.replace("«C»", c),
        None => body.to_string(),
    }
}

impl Session {
    /// The host `host` has one part and is a top-level page: the object of that part's page and the name of its
    /// control.
    fn only_part_control(&self, host: &St) -> Option<(usize, String)> {
        let engine = self.engine();
        let h = host.borrow();
        match h.parts.as_slice() {
            [(i, part)] if h.host.is_none() => Some((
                part.borrow().object as usize,
                page_of(&engine, host).controls[*i].name.clone(),
            )),
            _ => None,
        }
    }

    /// The host and its part that page `st` (the host with one part, or that part) belongs to when the part is one of
    /// the shape this module serves: one ListPart over a temporary source without a link, on a ListPlus host the test's
    /// OpenEdit opened, in the primary key ascending, holding the row it opened on as the cells opened it, and not
    /// moved since, with only value reads before.
    pub(super) fn moved_rec_served_part(&self, st: &St) -> Option<(St, St)> {
        self.moved_rec_served_part_as(st, false)
    }

    /// `moved_rec_served_part`; `linked_list`: a ListPart over a stored source linked by fields is served too (the
    /// cells of `WriteCode::UpdateTrue`).
    fn moved_rec_served_part_as(&self, st: &St, linked_list: bool) -> Option<(St, St)> {
        let (host, part) = match st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) {
            Some(host) => (host, st.clone()),
            None => {
                let parts = &st.borrow().parts;
                let [(_, part)] = parts.as_slice() else {
                    return None;
                };
                (st.clone(), part.clone())
            }
        };
        let (list_plus, edit, no_hidden, top, no_other_calls) = {
            let h = host.borrow();
            (
                self.engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::ListPlus),
                h.test_open_edit(),
                h.hidden_parts.is_empty() && h.parts.len() == 1,
                h.host.is_none(),
                h.calls_after_open.moves().is_some_and(|m| m.only_host_moves(0)),
            )
        };
        let list_part = matches!(
            &self.engine.object_facts[part.borrow().object as usize].page_type,
            Some(al_ir::PageType::Other(t)) if t == "listpart"
        );
        (list_plus
            && edit
            && no_hidden
            && top
            && no_other_calls
            && list_part
            // A part without a source table holds no row and has no Rec to ask.
            && self.has_source(&part)
            && Self::in_primary_key_ascending(&self.page_rec(&part).borrow())
            && Self::holds_moved_rec_row(&part)
            && self.moved_rec_part_measured_as(&part, linked_list))
        .then_some((host, part))
    }

    /// The part `part` holds the row it opened on in its window. No call moved it (`only_host_moves(0)`), so the window
    /// is the open's.
    fn holds_moved_rec_row(part: &St) -> bool {
        let p = part.borrow();
        (p.part_opened_on_moved_rec.as_ref()).is_some_and(|o| p.window.iter().any(|w| Self::same_key(&w.key, &o.key)))
    }

    /// The part an action `idx` of page `st` (the host, or a part) is measured on: `Some((host, part))`.
    fn moved_rec_action_part(&self, st: &St, idx: usize) -> Option<(St, St)> {
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        if c.trigger("onaction").is_none()
            || c.run_object.is_some()
            || !c.ext_triggers.is_empty()
            || c.owner.is_some()
            || !self.unextended_unsubscribed(st)
        {
            return None;
        }
        let (host, part) = self.moved_rec_served_part(st)?;
        let row_one = (part.borrow().part_opened_on_moved_rec.as_ref()).is_some_and(|o| o.row_one);
        self.moved_rec_action_body(st, idx, row_one).then_some((host, part))
    }

    /// The OnAction of action `idx` of `st` is a body the cells measured and the procedures it calls are the ones they
    /// called: it logs a constant through a log codeunit's `Add`, and the host's may then ask the part's
    /// `Update(false)` through the part's `Ask` (probe PR 2186 `PartOpenMovedRecCodeCalls.al` pages 56931, 56934 and
    /// 56938: `OpenEdit_HostAction_DoesNothing_ThenClose`, `OpenEdit_PartAction_DoesNothing_ThenClose`,
    /// `OpenEdit_HostActionAsksPart_ThenClose`). Any other body (an `Error`, a write, a `Close`, a move of the part's
    /// Rec, a call of another page) takes main's path. `row_one`: the part stands on row 1, where the cells ran the
    /// host's action that asks its part and those that update the host alone (`PartOpenMovedRecCodeCalls.al`
    /// `OpenEdit_N{10,30,60}R1_HostActionAsksPart`, `PartOpenMovedRecSequences.al` `..R1_AskHost_Update{True,NoArg}`
    /// and `..R1_HostActionUpdateTwice`, `PartOpenMovedRecWalksUpdate.al`
    /// `HostAction_Update{False,True}_PartOnRow1_RereadsWindowFromRow1` and `..R1_PlainHost_Update{True,NoArg}`): no
    /// part's action and no host's that only logs.
    fn moved_rec_action_body(&self, st: &St, idx: usize, row_one: bool) -> bool {
        let engine = self.engine();
        let Some(r) = page_of(&engine, st).controls[idx].trigger("onaction") else {
            return false;
        };
        let mut callees = Vec::new();
        let Some(text) = routine_text(&engine.program, st.borrow().object as usize, r, &mut callees) else {
            return false;
        };
        let mut names = Names::default();
        let host_update = st.borrow().host.is_none();
        // The host's action that asks its part names the part's control; a part's action has no such control to name.
        let control = self.only_part_control(st).map(|(_, c)| c);
        let host_bodies: &[&str] = if host_update { HOST_UPDATE_BODIES } else { &[] };
        let own_bodies: &[&str] = match (row_one, host_update) {
            (false, _) => ACTION_BODIES,
            (true, true) => &[ASK_ACTION_BODY],
            (true, false) => &[],
        };
        let found = own_bodies
            .iter()
            .filter(|w| !w.contains("«C»") || control.is_some())
            .chain(host_bodies)
            .any(|w| names.line_is(&text, &exact_control(w, control.as_deref())));
        found && callees_with_calls_are(&engine, &callees, ACTION_CALLEES, &mut names)
    }

    /// A value typed into control `idx` of part `st` (or, for `CurrPage.Update(false)` alone, of its host,
    /// `moved_rec_running_host_call`) whose OnValidate holds nothing or that call alone, and otherwise runs no code
    /// (`write_code`): the part reads its row at once, and with the Update its window again too (probe PR 2186
    /// `OpenEdit_PartFieldEmptyOnValidate_ThenClose` `setvalue` `A|2|P2;`, `close` empty;
    /// `OpenEdit_PartFieldOnValidateUpdates_ThenClose` `setvalue` `A|2|P2;P2;...;P21;P2;P1;`, `close` `P2;`; no
    /// OnValidate: `OpenEdit_PartFieldNoOnValidate_ThenClose` reads nothing, `close` `P2;`).
    pub(super) fn moved_rec_validated_write(&self, st: &St, idx: usize) -> Option<WriteCode> {
        let on_part = st.borrow().host.is_some();
        let code = self.write_code(st, idx)?;
        // The host's field whose OnValidate updates the host with `true` was measured with a stored linked ListPart as
        // well as the temporary one (probe PR 2239 `OpenEdit_LinkedStoredPart_HostNoteValidateUpdateTrue`,
        // `OpenEdit_MovingPart_HostNote ValidateUpdateTrue`).
        self.moved_rec_served_part_as(st, code == WriteCode::UpdateTrue)?;
        match code {
            WriteCode::Empty | WriteCode::Logs | WriteCode::LogsUpdate => on_part,
            WriteCode::UpdateFalse => true,
            WriteCode::AsksPart | WriteCode::MovesPart | WriteCode::UpdateTrue => !on_part,
            WriteCode::None => false,
        }
        .then_some(code)
    }

    /// What the OnValidate routine `r` of the control of host `host` that calls one procedure of its part's page holds:
    /// one of `VALIDATE_ASK_BODIES` or `VALIDATE_MOVE_BODIES`, with the procedures it calls the ones the cells made and
    /// all of them of the host's only part's page or the log codeunit's. `None` for any other body.
    pub(super) fn validate_part_call_code(&self, host: &St, r: usize) -> Option<WriteCode> {
        let engine = self.engine();
        let (part, control) = self.only_part_control(host)?;
        let mut callees = Vec::new();
        let text = routine_text(&engine.program, host.borrow().object as usize, r, &mut callees)?;
        let mut names = Names::default();
        let reads_as = |names: &mut Names, bodies: &[&str]| {
            bodies
                .iter()
                .any(|w| names.line_is(&text, &exact_control(w, Some(&control))))
        };
        let code = if reads_as(&mut names, VALIDATE_ASK_BODIES) {
            WriteCode::AsksPart
        } else if reads_as(&mut names, VALIDATE_MOVE_BODIES) {
            WriteCode::MovesPart
        } else {
            return None;
        };
        (callees.iter().all(|&(o, _)| o == part)
            && callees_with_calls_are(&engine, &callees, VALIDATE_CALLEES, &mut names))
        .then_some(code)
    }

    /// What the OnValidate routine `r` of a control of `page` holds when it is one of `VALIDATE_LOG_BODIES` and calls
    /// the log codeunit's `Add` alone (`Some(WriteCode::Logs)`), or one of `VALIDATE_LOG_UPDATE_BODIES`
    /// (`Some(WriteCode::LogsUpdate)`); `None` for any other body.
    pub(super) fn validate_log_code(&self, page: &St, r: usize) -> Option<WriteCode> {
        let engine = self.engine();
        let mut callees = Vec::new();
        let text = routine_text(&engine.program, page.borrow().object as usize, r, &mut callees)?;
        let mut names = Names::default();
        if VALIDATE_LOG_BODIES.iter().any(|w| names.line_is(&text, w))
            && callees_with_calls_are(&engine, &callees, VALIDATE_LOG_CALLEES, &mut names)
        {
            return Some(WriteCode::Logs);
        }
        (VALIDATE_LOG_UPDATE_BODIES.iter().any(|w| names.line_is(&text, w))
            && callees_with_calls_are(&engine, &callees, VALIDATE_LOG_UPDATE_CALLEES, &mut names))
        .then_some(WriteCode::LogsUpdate)
    }

    /// The write the test's call is, when it is a validated write of a served part (`moved_rec_validated_write`), told
    /// before the call runs: the call's own end changes what the part is measured on.
    pub(super) fn moved_rec_write_before(
        &self,
        st: &St,
        method: PageOp,
        target: &ControlTarget,
        args: usize,
    ) -> Option<WriteCode> {
        match target {
            ControlTarget::Control(i)
                if method.method() == PageMethod::SetValue || (method.method() == PageMethod::Value && args > 0) =>
            {
                self.moved_rec_validated_write(st, *i)
            }
            _ => None,
        }
    }

    /// The test's SetValue on a part control starts, and its OnValidate logs (`WriteCode::Logs`): the part reads the
    /// row its open left for later first, then the OnValidate runs (probe PR 2239
    /// pages/parts/PartOpenMovedRecPositions.al `OpenEdit_N10R2_PartField_ ValidatedWrite` `call` `2|P2;V2;`,
    /// `OpenEdit_N60R25_...` `25|P25;V25;`, `close` empty).
    pub(super) fn moved_rec_before_validated_write(&mut self, st: &St, code: Option<WriteCode>) -> Result<(), Signal> {
        if matches!(code, Some(WriteCode::Logs | WriteCode::LogsUpdate)) {
            assume(Assumption::PlainPartGetLaterRow);
            self.read_deferred_row(st)?;
        }
        Ok(())
    }

    /// The test's SetValue on a part control ended: a part whose OnValidate is empty reads its row
    /// (`moved_rec_validated_write`).
    pub(super) fn moved_rec_after_validated_write(&mut self, st: &St, code: Option<WriteCode>) -> Result<(), Signal> {
        match code {
            Some(WriteCode::Empty) => {
                assume(Assumption::PlainPartGetLaterRow);
                self.read_deferred_row(st)?;
            }
            Some(code @ (WriteCode::AsksPart | WriteCode::MovesPart)) => self.moved_rec_after_part_call(st, code)?,
            _ => {}
        }
        Ok(())
    }

    /// The test's SetValue on a control of the host `host` ended, whose OnValidate called a procedure of the part's
    /// page (`validate_part_call_code`). The part's `Update(false)` it asked reads its row and its window again as at
    /// the open, after the OnValidate (probe PR 2173 `OpenEdit_NoAsk_HostValidateAsksPart_ThenClose` `setvalue`
    /// `2|U(V);P2;P2;...;P21;P2;P1;`, `close` `P2;`). The part's Rec the OnValidate moved by a Get shows what it
    /// showed: the client stays on the row it stood on, and nothing is read until the test's next call that is no value
    /// read or Close, which reads the row it stands on (`OpenEdit_NoAsk_HostValidateMovesPart_ThenClose` `setvalue`
    /// `2|G4;`, `close` `P2;`; `PageState::client_row`). When the part did not do what the cell's did (asked once, or
    /// moved off the row it opened on, over its own rows and view), the call is none of the cells': the part reads as
    /// on main from here.
    fn moved_rec_after_part_call(&mut self, host: &St, code: WriteCode) -> Result<(), Signal> {
        let part = host.borrow().parts.first().map(|(_, p)| p.clone());
        let Some(part) = part else {
            return Ok(());
        };
        let stands = self.moved_rec_part_stands(&part)?;
        let served = match code {
            WriteCode::AsksPart => {
                stands == Some(true) && part.borrow().refresh.asked() && !host.borrow().refresh.asked()
            }
            _ => stands == Some(false) && !part.borrow().refresh.asked(),
        };
        if !served {
            host.borrow_mut().calls_after_open.mark_unmeasured();
            return Ok(());
        }
        assume(Assumption::PlainPartGetLaterRow);
        if code == WriteCode::AsksPart {
            return self.reread_moved_rec_part(&part);
        }
        let opened = part.borrow().part_opened_on_moved_rec.clone();
        let row = opened.and_then(|o| {
            let p = part.borrow();
            (p.window.iter())
                .find(|w| Self::same_key(&w.key, &o.key))
                .map(|w| w.stored.clone())
        });
        match row {
            Some(row) => part.borrow_mut().client_row = Some(row),
            None => host.borrow_mut().calls_after_open.mark_unmeasured(),
        }
        Ok(())
    }

    /// The part `st` asked `CurrPage.Update(false)` from its control's OnValidate that the test's SetValue runs and its
    /// refresh comes (`parts.rs` `part_update_host_unchanged`): the row, then the window as at the open. True when it
    /// did.
    pub(super) fn moved_rec_validate_update(&mut self, st: &St) -> Result<bool, Signal> {
        let code = st.borrow().moved_rec_write;
        if !matches!(code, Some(WriteCode::UpdateFalse | WriteCode::LogsUpdate)) {
            return Ok(false);
        }
        assume(Assumption::PlainPartGetLaterRow);
        // A logging OnValidate read the row before it ran (`moved_rec_before_validated_write`); the OnValidate that is
        // the Update alone has not.
        if code == Some(WriteCode::UpdateFalse) && !self.moved_rec_on_row_one(st)? {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        self.reread_moved_rec_part(st)?;
        Ok(true)
    }

    /// The host action that runs now calls `CurrPage.Update` on a served part (`moved_rec_action_part`: its body is one
    /// of the `HOST_UPDATE_BODIES` the cells of probe PR 2201 measured): the part reads as after the action alone, so
    /// that Update is not refused (`refuse_update_in_action`).
    pub(super) fn moved_rec_update_in_action_served(&self, st: &St) -> bool {
        let running = st.borrow().running_action;
        running.is_some_and(|idx| self.moved_rec_action_part(st, idx).is_some())
    }

    /// Whether the test's call of action `idx` of `st` is one probe PR 2186 measured (`after_open_call`).
    pub(super) fn moved_rec_action_served(&self, st: &St, idx: usize) -> bool {
        self.moved_rec_action_part(st, idx).is_some()
    }

    /// The test's `Cancel()` of page `st` raises for a built-in action the page does not have, as the first call after
    /// the open of the moved-Rec part this module serves: nothing is read, and the close reads the part's row (probe PR
    /// 2173 `OpenEdit_NoAsk_HostCancel_ThenClose` `cancel error|text` `The built-in action = Cancel is not found on the
    /// page.`, `cancel` `2|`, `close` `P2;`). Its one cell stood on the second row of the open's window with rows left
    /// unread below only; on any other the Cancel takes main's path.
    pub(super) fn moved_rec_cancel_no_op(&self, st: &St) -> bool {
        st.borrow().host.is_none()
            && (self.moved_rec_served_part(st)).is_some_and(|(_, part)| Self::on_second_row_with_rows_below(&part))
            && !self.builtin_offered(st, "Cancel")
    }

    fn on_second_row_with_rows_below(part: &St) -> bool {
        let p = part.borrow();
        let below = Some(UnreadEdges {
            above: false,
            below: true,
            stood_first: false,
            row_one: false,
            above_read: false,
            unmeasured: false,
        });
        p.moved_rec_open_partial == below
            && (p.part_opened_on_moved_rec.as_ref())
                .is_some_and(|o| p.window.get(1).is_some_and(|w| Self::same_key(&w.key, &o.key)))
    }

    /// Before the test's `call` on `st` runs: a part marked on row 1 (`open/part_rec_row.rs` `open_part_on_moved_rec`)
    /// keeps the mark through the calls the cells made on row 1 alone (`moved_rec_row_one_call`). Any other call drops
    /// it, so every reader of the mark gives the part main's path from that call on.
    pub(super) fn moved_rec_unmark_row_one(&self, st: &St, root: &St, call: TestCall, control: Option<usize>) {
        let marked: Vec<St> = (root.borrow().parts.iter())
            .filter(|(_, p)| (p.borrow().part_opened_on_moved_rec.as_ref()).is_some_and(|o| o.row_one))
            .map(|(_, p)| p.clone())
            .collect();
        if marked.is_empty() || self.moved_rec_row_one_call(st, call, control) {
            return;
        }
        for part in marked {
            let mut p = part.borrow_mut();
            p.part_opened_on_moved_rec = None;
            p.host_refill = HostRefill::None;
            p.client_row = None;
        }
    }

    /// The calls with a row-1 cell (probe PR 2516): a value read, the host's Close, a validated write of each
    /// `WriteCode` (`PartOpenMovedRecCodeCalls.al` `OpenEdit_N{10,30,60}R1_{Host,Part}EmptyOnValidate` and
    /// `..R1_PartValidateOnlyUpdateFalse`, `PartOpenMovedRecSequences.al` `..R1_HostNoteUpdateTrue`,
    /// `PartOpenOnMovedRecCalls.al` `..R1_HostValidate{UpdatesHost,AsksPart,MovesPart}`,
    /// `PartOpenMovedRecPartValidateUpdate.al` `Part_ValidateLogsUpdate{True,False}_RecOnRow1_LogsThenWindowAgain`,
    /// `PartOpenMovedRecPositions.al` `OpenEdit_N60R1_PartField_ValidatedWrite`) and the actions
    /// `moved_rec_action_body` names. No row-1 cell made a part or host move, a part's action, a Cancel, an OK or a
    /// write that runs no code.
    fn moved_rec_row_one_call(&self, st: &St, call: TestCall, control: Option<usize>) -> bool {
        match call {
            TestCall::Read => true,
            TestCall::Other(m) if Self::field_read(m) => true,
            TestCall::Page(PageMethod::Close) => st.borrow().host.is_none(),
            TestCall::Write(i) => {
                self.moved_rec_validated_write(st, i).is_some()
                    || (self.write_code(st, i) == Some(WriteCode::Empty) && self.runs_only_the_write(st, i))
            }
            TestCall::Other(PageMethod::Invoke) => control.is_some_and(|i| self.moved_rec_action_served(st, i)),
            _ => false,
        }
    }

    /// The part reads the row it stands on when it read another one last (the read its open left for later), as at the
    /// close (`part_refill_from_host.rs` `read_refilled_parts_on_close`).
    fn read_deferred_row(&mut self, part: &St) -> Result<(), Signal> {
        let stands_on = self.row_key(&self.page_rec(part))?;
        if part
            .borrow()
            .agr_row
            .as_ref()
            .is_some_and(|k| !Self::same_key(k, &stands_on))
        {
            self.page_trigger(part, "onaftergetrecord", vec![])?;
        }
        Ok(())
    }

    /// The body of action `idx` of `st` with what a moved-Rec part does around it: the part reads the row its open left
    /// for later before the action, and reads its window again after the action of the part itself
    /// (`moved_rec_host_reread` does it for the host's action).
    pub(super) fn moved_rec_action_around(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        self.moved_rec_before_action(st, idx)?;
        let log = self.tx.write_log_mark();
        let r = self.action_invoke_body(st, idx);
        // A row-1 temporary list is measured after an action that ran to its end and wrote and committed nothing
        // (`note_row_one_call`). A Commit ends the log (`None`); every insert, modify and delete is an entry of it.
        if r.is_err() || self.tx.writes_since(log).is_none_or(|w| !w.is_empty()) {
            Self::mark_row_one_unmeasured(&mut st.borrow_mut());
        }
        match r {
            Ok(v) if st.borrow().host.is_some() => self.moved_rec_after_part_action(st, idx).map(|()| v),
            other => other,
        }
    }

    /// Before action `idx` of `st` runs: the part reads the row its open left for later.
    pub(super) fn moved_rec_before_action(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let Some((_, part)) = self.moved_rec_action_part(st, idx) else {
            return Ok(());
        };
        assume(Assumption::PlainPartGetLaterRow);
        self.read_deferred_row(&part)
    }

    /// The host's action `idx` ran and its refresh comes (`run_refresh`): the part reads its window again as it opened,
    /// after the read of its row when its `Update` was asked. True when it did, so the host's refresh reads no part of
    /// its own.
    pub(super) fn moved_rec_host_reread(&mut self, host: &St) -> Result<bool, Signal> {
        let Some(part) = self.moved_rec_running_host_call(host) else {
            return Ok(false);
        };
        if !self.moved_rec_part_kept(&part)? {
            return Ok(false);
        }
        self.reread_after_action(&part)?;
        Ok(true)
    }

    /// The part of the host `host` the test's call that runs now is served on: its custom action
    /// `moved_rec_action_part` names, or a value typed into a field of the host whose OnValidate holds
    /// `CurrPage.Update(false)` alone (told at the call's start, `PageState::moved_rec_write`; probe PR 2173
    /// `OpenEdit_NoAsk_HostValidateUpdatesHost_ThenClose` `setvalue` `2|P2;P2;...;P21;P2;P1;`, `close` `P2;`: the part
    /// reads as after the action that updates the host).
    fn moved_rec_running_host_call(&self, host: &St) -> Option<St> {
        let (top, running, write) = {
            let h = host.borrow();
            (h.host.is_none(), h.running_action, h.moved_rec_write)
        };
        if !top {
            return None;
        }
        if let Some(idx) = running {
            return self.moved_rec_action_part(host, idx).map(|(_, p)| p);
        }
        let part = matches!(write, Some(WriteCode::UpdateFalse | WriteCode::UpdateTrue))
            .then(|| host.borrow().parts.first().map(|(_, p)| p.clone()));
        part.flatten()
    }

    /// The part's action `idx` ran: the part reads its window again as it opened (`moved_rec_host_reread`).
    pub(super) fn moved_rec_after_part_action(&mut self, part: &St, idx: usize) -> Result<(), Signal> {
        let Some((_, p)) = self.moved_rec_action_part(part, idx) else {
            return Ok(());
        };
        if self.moved_rec_part_kept(&p)? {
            self.reread_after_action(&p)?;
        }
        Ok(())
    }

    fn reread_after_action(&mut self, part: &St) -> Result<(), Signal> {
        assume(Assumption::PlainPartGetLaterRow);
        self.reread_moved_rec_part(part)
    }

    /// The host's refresh after its action `idx` reads its own row (`run_refresh`): a part whose `Update` was asked
    /// reads its row before that read (`OpenEdit_HostReadAsks_HostAction_ThenClose` `P2;U(G);A;U(G);P2;U(G);P2;...`).
    pub(super) fn moved_rec_row_before_host_refresh(&mut self, host: &St) -> Result<(), Signal> {
        match self.moved_rec_running_host_call(host) {
            Some(part) if part.borrow().refresh.asked() && self.moved_rec_part_kept(&part)? => {
                assume(Assumption::PlainPartGetLaterRow);
                self.page_trigger(&part, "onaftergetrecord", vec![]).map(|_| ())
            }
            _ => Ok(()),
        }
    }
}

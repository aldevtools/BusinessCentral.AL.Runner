//! A custom action of a ListPlus host, or of its ListPart, while the part stands on the row its OnOpenPage left Rec on
//! (`open/part_rec_row.rs` `open_part_on_moved_rec`, al-runner issue 10534), as probe PR 2186
//! (pages/parts/PartOpenMovedRecCodeCalls.al, codeunit 97619 "LT PE Call Tests", the same on 27.5, 28.5 and 29.0) measured it,
//! the action the first call after the open:
//! - the host's action reads the row the part stands on first (`P2;`, the read its open left for later), runs, then the part
//!   reads its window again as it opened, ending on the read its next call or the close makes (`OpenEdit_HostAction_DoesNothing_
//!   ThenClose` `action` `P2;A;P2;...;P21;P2;P1;`, `close` `P2;`);
//! - the part's own action: the row read first, the part's own read before its action, the action, the row, then the window
//!   (`OpenEdit_PartAction_DoesNothing_ThenClose` `partaction` `P2;P2;B;P2;P2;...;P21;P2;P1;`, `close` `P2;`);
//! - when the part's `Update` is asked by the host's OnAfterGetRecord or by the action, the part reads its row again before
//!   its window (`OpenEdit_HostActionAsksPart_ThenClose` `P2;A;U(Z);P2;P2;...;P21;P2;P1;`, `OpenEdit_HostReadAsks_HostAction_
//!   ThenClose` `P2;U(G);A;U(G);P2;U(G);P2;...;P21;P2;P1;`).
//! - a host action that logs and then calls `CurrPage.Update(false)`, `(true)` or `()` reads as the action that does not (probe PR 2201
//!   pages/parts/PartOpenMovedRecWalksUpdate.al `HostAction_UpdateFalse_MovedRecPart_RereadsWindowFromItsRow` `action`
//!   `2|P2;A;P2;...;P21;P2;P1;`, `close` `P2;`).
//!
//! - the windows of probe PR 2239 pages/parts/PartOpenMovedRecPositions.al and PartOpenMovedRecSequences.al (`Window`: the state of
//!   the unread rows around the part's window and whether the part stands on its second row, per body of `ACTION_BODIES`,
//!   `HOST_UPDATE_BODIES` and each validated write): a body that logs, or one that logs and calls `CurrPage.Update(false)`, in each
//!   of the four states (`OpenEdit_N{10R2,60R25,60R58}_*`); a part's logging write in three of them (`..._PartField_ValidatedWrite`);
//!   `Update(true)` and `Update()` of an asking host (`OpenEdit_AskHost_Action_UpdateTrue`, `..._UpdateNoArgument`) and `Update(false)`
//!   twice (`OpenEdit_MovingPart_HostActionUpdateFalseTwice`), each in the one window its cell measured.
//! - the part's own field whose OnValidate logs and calls `CurrPage.Update(true)`, `(false)` or `()` (`WriteCode::LogsUpdate`): the row, the
//!   log, then the window again, on the three rows its cells stood on (probe PR 2248 `PartOpenMovedRecPartValidateUpdate.al`
//!   `Part_ValidateLogsUpdate*_MovedRecRow{2Of10,2Of30,25Of60}_ReadsRowThenWindowAgain`).
//!
//! Served for a host and part `moved_rec_action_served` names: one ListPart over a temporary source without a link on a ListPlus
//! host the test's OpenEdit opened, only value reads before the action. Under assumption `plain-part-get-later-row`; any other
//! host, part or call takes main's path.

use super::part_refill_at_open::WriteCode;
use super::pinned_body::{Names, callees_with_calls_are, routine_text};
use super::state::UnreadEdges;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// The open windows a call was measured on, each by the edges with rows left unread behind them (`PageState::
/// moved_rec_open_partial`: `None` for none, `below`, both, `above`), the row the part opened on in it and its length: the cells of
/// probe PR 2239 pages/parts/PartOpenMovedRecPositions.al at the second of 10 rows (`TEN_R2`, no edge), the 25th of 60
/// (`SIXTY_R25`, both) and the 58th of 60 (`SIXTY_R58`, above), the cells of probes 2173, 2186, 2201 and 2248 at the second of 30
/// (`THIRTY_R2`, below). A call is served only on a window a cell of it measured; any other row or window length takes main's path
/// (review of runner PR 10543, round 9, HIGH 2).
#[derive(Clone, Copy)]
pub(super) struct Window {
    cells: &'static [At],
}

/// One measured open window: its unread edges, the index of the part's row in it and its length.
#[derive(Clone, Copy, PartialEq)]
struct At {
    edges: Option<UnreadEdges>,
    row: usize,
    len: usize,
}

const NO_EDGE: Option<UnreadEdges> = None;
const BELOW: Option<UnreadEdges> = Some(UnreadEdges {
    above: false,
    below: true,
});
const BOTH: Option<UnreadEdges> = Some(UnreadEdges {
    above: true,
    below: true,
});
const ABOVE: Option<UnreadEdges> = Some(UnreadEdges {
    above: true,
    below: false,
});

/// Rows 1 to 10, the part on row 2: the window holds all ten.
const TEN_R2: At = At {
    edges: NO_EDGE,
    row: 1,
    len: 10,
};
/// Rows 1 to 30, the part on row 2: the window holds rows 1 to 21.
const THIRTY_R2: At = At {
    edges: BELOW,
    row: 1,
    len: 21,
};
/// Rows 1 to 60, the part on row 25: the window holds rows 5 to 44.
const SIXTY_R25: At = At {
    edges: BOTH,
    row: 20,
    len: 40,
};
/// Rows 1 to 60, the part on row 58: the window holds rows 38 to 60.
const SIXTY_R58: At = At {
    edges: ABOVE,
    row: 20,
    len: 23,
};

impl Window {
    /// The host's and the part's logging actions: probe PR 2239 `OpenEdit_N{10R2,60R25,60R58}_{HostAction_LogsA,PartAction_LogsB,
    /// HostAction_LogsAThenUpdateFalse}`, probes 2186 and 2201 at the second of 30.
    pub(super) const EVERY: Window = Window {
        cells: &[TEN_R2, THIRTY_R2, SIXTY_R25, SIXTY_R58],
    };
    /// A validated write on the part's field that logs (`OpenEdit_N10R2_` and `OpenEdit_N60R25_PartField_ValidatedWrite`). BC
    /// 29.0.54011.55816 gave two results for the open of that write's cell at the 58th of 60 (`OpenEdit_N60R58_...`, dropped from
    /// probe PR 2239 in 6f14b9ade): the part takes the path of a part on its first row there.
    const WRITE: Window = Window {
        cells: &[TEN_R2, SIXTY_R25],
    };
    /// The part's logging OnValidate that calls `CurrPage.Update` (probe PR 2248
    /// `Part_ValidateLogsUpdate*_MovedRecRow{2Of10,2Of30,25Of60}_ReadsRowThenWindowAgain`).
    const LOG_UPDATE: Window = Window {
        cells: &[TEN_R2, THIRTY_R2, SIXTY_R25],
    };
    /// The second of 30 rows (probes 2173, 2186 and 2201).
    pub(super) const SECOND_OF_30: Window = Window { cells: &[THIRTY_R2] };
    /// The second of 10 rows (probe PR 2239 `PartOpenMovedRecSequences.al`).
    const SECOND_OF_10: Window = Window { cells: &[TEN_R2] };

    /// The part `part` holds the window its open read left, the row it opened on in it, in a state `self` names. No call moved it
    /// (`only_host_moves(0)`), so the window is the open's.
    fn holds(self, part: &St) -> bool {
        let p = part.borrow();
        let at = (p.part_opened_on_moved_rec.as_ref())
            .and_then(|o| p.window.iter().position(|w| Session::same_key(&w.key, &o.key)));
        at.is_some_and(|row| {
            self.cells.contains(&At {
                edges: p.moved_rec_open_partial,
                row,
                len: p.window.len(),
            })
        })
    }
}

/// The bodies of the action triggers of the cells, as `pinned_body::routine_text` writes them, each with the window states it was
/// measured in. `«C»` is the host's part control, put in by name (`exact_control`): a name slot would take the rest of a longer body
/// for a control name. A host's action that logs: probe PR 2239 `PartOpenMovedRecPositions.al` `OpenEdit_N{10R2,60R25,60R58}_
/// HostAction_LogsA`; a part's: `..._PartAction_LogsB`; one that asks the part: probe PR 2186 `OpenEdit_HostActionAsksPart_ThenClose`.
const ACTION_BODIES: &[(&str, Window)] = &[
    ("var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); end", Window::EVERY),
    (
        "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.«C».Ask('«b»', false); end",
        Window::SECOND_OF_30,
    ),
    ("begin «V».Add('«a»'); end", Window::EVERY),
];

/// The bodies of a host's action that asks its own page's `CurrPage.Update` after the log (probe PR 2201
/// pages/parts/PartOpenMovedRecWalksUpdate.al, codeunit "LT PL Walk Update Tests", the same on 27.5, 28.5 and 29.0:
/// `HostAction_UpdateFalse_MovedRecPart_RereadsWindowFromItsRow`, `HostAction_UpdateTrue_MovedRecPart_RereadsWindowFromItsRow`,
/// `HostAction_UpdateNoArgument_MovedRecPart_RereadsWindowFromItsRow`).
const HOST_UPDATE_BODIES: &[(&str, Window)] = &[
    // Probe PR 2239 `PartOpenMovedRecPositions.al` `OpenEdit_N{10R2,60R25,60R58}_HostAction_LogsAThenUpdateFalse`.
    (
        "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(false); end",
        Window::EVERY,
    ),
    // Probe PR 2239 `PartOpenMovedRecSequences.al` `OpenEdit_AskHost_Action_UpdateTrue` and `_UpdateNoArgument` on the asking host too.
    (
        "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(true); end",
        Window::SECOND_OF_30,
    ),
    (
        "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(); end",
        Window::SECOND_OF_30,
    ),
    // Twice: the part reads its window once (probe PR 2239 pages/parts/PartOpenMovedRecSequences.al
    // `OpenEdit_MovingPart_HostActionUpdateFalseTwice` `action` `A|2|P2;A;P2;...;P10;P2;P1;`, `close` `P2;`).
    (
        "var «V»: Codeunit \"«W»\"; begin «V».Add('«a»'); CurrPage.Update(false); CurrPage.Update(false); end",
        Window::SECOND_OF_10,
    ),
];

/// The OnValidate bodies of a host's control that call one procedure of its part's page (probe PR 2173
/// pages/parts/PartOpenOnMovedRecCalls.al, codeunit 70661 in the neighbor app, the same on 27.5, 28.5 and 29.0:
/// `OpenEdit_NoAsk_HostValidateAsksPart_ThenClose`, `OpenEdit_NoAsk_HostValidateMovesPart_ThenClose`): the part asks its `Update(false)`,
/// or gets row 4 of its own rows.
const VALIDATE_ASK_BODIES: &[&str] = &["begin CurrPage.«C».Ask('«a»'); end"];
const VALIDATE_MOVE_BODIES: &[&str] = &["begin CurrPage.«C».GoToRow(4); end"];

/// The procedures those bodies call, and the log codeunit's.
const VALIDATE_CALLEES: &[&str] = &[
    "\"«P»\".Ask: begin «V».Add((('U(' + Who) + ')')); if «V».Asks() then begin CurrPage.Update(false); end; end",
    "\"«P»\".GoToRow: begin if Rec.Get(No) then begin «V».Add(('G' + Format(Rec.\"«N»\"))); end; end",
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«W»\".Asks: begin exit((Kind <> 0)); end",
];

/// The OnValidate body of a part's control that logs the row it stands on (probe PR 2239 pages/parts/PartOpenMovedRecPositions.al
/// `OpenEdit_N10R2_PartField_ValidatedWrite`: `Walker.Add('V' + Format(Rec."No."))`), and the procedure it calls.
const VALIDATE_LOG_BODIES: &[&str] = &["begin «V».Add(('V' + Format(Rec.\"«N»\"))); end"];
const VALIDATE_LOG_CALLEES: &[&str] = &["\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end"];

/// The OnValidate body of a part's control that logs the row it stands on and then calls `CurrPage.Update` with `true`, `false` or
/// nothing, by the log codeunit's `Mode` (probe PR 2248 pages/parts/PartOpenMovedRecPartValidateUpdate.al, the `OnValidate` of
/// `LT PVU Moving Part`: `call` `2|P2;V2;` then the window again, `close` `P2;`), and the procedures it calls.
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

/// `body` with the host's part control `«C»` written as `control`: the pin names that one control, and a name slot would take the
/// rest of a longer body for a name (review of runner PR 10543, round 9).
fn exact_control(body: &str, control: Option<&str>) -> String {
    match control {
        Some(c) => body.replace("«C»", c),
        None => body.to_string(),
    }
}

impl Session {
    /// The host `host` has one part and is a top-level page: the object of that part's page and the name of its control.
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

    /// The host and its part that page `st` (the host with one part, or that part) belongs to when the part is one of the
    /// shape this module serves: one ListPart over a temporary source without a link, on a ListPlus host the test's OpenEdit
    /// opened, in the primary key ascending, standing on the row it opened on as the cells opened it, in a window state `window` names,
    /// and not moved since, with only value reads before.
    pub(super) fn moved_rec_served_part(&self, st: &St, window: Window) -> Option<(St, St)> {
        self.moved_rec_served_part_as(st, false, window)
    }

    /// `moved_rec_served_part`; `linked_list`: a ListPart over a stored source linked by fields is served too (the cells of
    /// `WriteCode::UpdateTrue`).
    fn moved_rec_served_part_as(&self, st: &St, linked_list: bool, window: Window) -> Option<(St, St)> {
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
            && Self::in_primary_key_ascending(&self.page_rec(&part).borrow())
            && window.holds(&part)
            && self.moved_rec_part_measured_as(&part, linked_list))
        .then_some((host, part))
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
        let window = self.moved_rec_action_body_window(st, idx)?;
        self.moved_rec_served_part(st, window)
    }

    /// The window states the cells measured the OnAction of action `idx` of `st` in, when it is a body they measured and the
    /// procedures it calls are the ones they called:
    /// it logs a constant through a log codeunit's `Add`, and the host's may then ask the part's `Update(false)` through the
    /// part's `Ask` (probe PR 2186 `PartOpenMovedRecCodeCalls.al` pages 56931, 56934 and 56938: `OpenEdit_HostAction_DoesNothing_ThenClose`,
    /// `OpenEdit_PartAction_DoesNothing_ThenClose`, `OpenEdit_HostActionAsksPart_ThenClose`). Any other body (an `Update(true)`, a
    /// write, an `Error`, a `Close`, a move of the part's Rec, a call of another page) takes main's path.
    fn moved_rec_action_body_window(&self, st: &St, idx: usize) -> Option<Window> {
        let engine = self.engine();
        let r = page_of(&engine, st).controls[idx].trigger("onaction")?;
        let mut callees = Vec::new();
        let text = routine_text(&engine.program, st.borrow().object as usize, r, &mut callees)?;
        let mut names = Names::default();
        let host_update = st.borrow().host.is_none();
        // The host's action that asks its part names the part's control; a part's action has no such control to name.
        let control = self.only_part_control(st).map(|(_, c)| c);
        let host_bodies: &[(&str, Window)] = if host_update { HOST_UPDATE_BODIES } else { &[] };
        let window = ACTION_BODIES
            .iter()
            .filter(|(w, _)| !w.contains("«C»") || control.is_some())
            .chain(host_bodies)
            .find(|(w, _)| names.line_is(&text, &exact_control(w, control.as_deref())))
            .map(|(_, window)| *window)?;
        callees_with_calls_are(&engine, &callees, ACTION_CALLEES, &mut names).then_some(window)
    }

    /// A value typed into control `idx` of part `st` (or, for `CurrPage.Update(false)` alone, of its host,
    /// `moved_rec_running_host_call`) whose OnValidate holds nothing or that call alone, and otherwise runs no code
    /// (`write_code`): the part reads its row at once, and with the Update its window again too (probe PR 2186
    /// `OpenEdit_PartFieldEmptyOnValidate_ThenClose` `setvalue` `A|2|P2;`, `close` empty;
    /// `OpenEdit_PartFieldOnValidateUpdates_ThenClose` `setvalue` `A|2|P2;P2;...;P21;P2;P1;`, `close` `P2;`; no OnValidate:
    /// `OpenEdit_PartFieldNoOnValidate_ThenClose` reads nothing, `close` `P2;`).
    pub(super) fn moved_rec_validated_write(&self, st: &St, idx: usize) -> Option<WriteCode> {
        let on_part = st.borrow().host.is_some();
        let code = self.write_code(st, idx)?;
        // The host's field whose OnValidate updates the host with `true` was measured with a stored linked ListPart as well as the
        // temporary one (probe PR 2239 `OpenEdit_LinkedStoredPart_HostNoteValidateUpdateTrue`, `OpenEdit_MovingPart_HostNote
        // ValidateUpdateTrue`), at the second of 10 rows; the part's field that logs on the rows its cells stood on (probe PR 2239
        // `PartOpenMovedRecPositions.al` `PartField_ValidatedWrite`); the other writes at the second of 30 rows (probes 2173, 2186).
        let (linked_list, window) = match code {
            WriteCode::UpdateTrue => (true, Window::SECOND_OF_10),
            WriteCode::Logs => (false, Window::WRITE),
            WriteCode::LogsUpdate => (false, Window::LOG_UPDATE),
            _ => (false, Window::SECOND_OF_30),
        };
        self.moved_rec_served_part_as(st, linked_list, window)?;
        match code {
            WriteCode::Empty | WriteCode::Logs | WriteCode::LogsUpdate => on_part,
            WriteCode::UpdateFalse => true,
            WriteCode::AsksPart | WriteCode::MovesPart | WriteCode::UpdateTrue => !on_part,
            WriteCode::None => false,
        }
        .then_some(code)
    }

    /// What the OnValidate routine `r` of the control of host `host` that calls one procedure of its part's page holds: one of
    /// `VALIDATE_ASK_BODIES` or `VALIDATE_MOVE_BODIES`, with the procedures it calls the ones the cells made and all of them of the
    /// host's only part's page or the log codeunit's. `None` for any other body.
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

    /// What the OnValidate routine `r` of a control of `page` holds when it is one of `VALIDATE_LOG_BODIES` and calls the log
    /// codeunit's `Add` alone (`Some(WriteCode::Logs)`), or one of `VALIDATE_LOG_UPDATE_BODIES` (`Some(WriteCode::LogsUpdate)`);
    /// `None` for any other body.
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

    /// The write the test's call is, when it is a validated write of a served part (`moved_rec_validated_write`), told before the call
    /// runs: the call's own end changes what the part is measured on.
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

    /// The test's SetValue on a part control starts, and its OnValidate logs (`WriteCode::Logs`): the part reads the row its open left
    /// for later first, then the OnValidate runs (probe PR 2239 pages/parts/PartOpenMovedRecPositions.al `OpenEdit_N10R2_PartField_
    /// ValidatedWrite` `call` `2|P2;V2;`, `OpenEdit_N60R25_...` `25|P25;V25;`, `close` empty).
    pub(super) fn moved_rec_before_validated_write(&mut self, st: &St, code: Option<WriteCode>) -> Result<(), Signal> {
        if matches!(code, Some(WriteCode::Logs | WriteCode::LogsUpdate)) {
            assume(Assumption::PlainPartGetLaterRow);
            self.read_deferred_row(st)?;
        }
        Ok(())
    }

    /// The test's SetValue on a part control ended: a part whose OnValidate is empty reads its row (`moved_rec_validated_write`).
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

    /// The test's SetValue on a control of the host `host` ended, whose OnValidate called a procedure of the part's page
    /// (`validate_part_call_code`). The part's `Update(false)` it asked reads its row and its window again as at the open, after
    /// the OnValidate (probe PR 2173 `OpenEdit_NoAsk_HostValidateAsksPart_ThenClose` `setvalue` `2|U(V);P2;P2;...;P21;P2;P1;`, `close`
    /// `P2;`). The part's Rec the OnValidate moved by a Get shows what it showed: the client stays on the row it stood on, and
    /// nothing is read until the test's next call that is no value read or Close, which reads the row it stands on
    /// (`OpenEdit_NoAsk_HostValidateMovesPart_ThenClose` `setvalue` `2|G4;`, `close` `P2;`; `PageState::client_row`). When the
    /// part did not do what the cell's did (asked once, or moved off the row it opened on, over its own rows and view), the call
    /// is none of the cells': the part reads as on main from here.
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

    /// The part `st` asked `CurrPage.Update(false)` from its control's OnValidate that the test's SetValue runs and its refresh comes
    /// (`parts.rs` `part_update_host_unchanged`): the row, then the window as at the open. True when it did.
    pub(super) fn moved_rec_validate_update(&mut self, st: &St) -> Result<bool, Signal> {
        let code = st.borrow().moved_rec_write;
        if !matches!(code, Some(WriteCode::UpdateFalse | WriteCode::LogsUpdate)) {
            return Ok(false);
        }
        assume(Assumption::PlainPartGetLaterRow);
        // A logging OnValidate read the row before it ran (`moved_rec_before_validated_write`); the OnValidate that is the Update alone has not.
        if code == Some(WriteCode::UpdateFalse) {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        self.reread_moved_rec_part(st)?;
        Ok(true)
    }

    /// The host action that runs now calls `CurrPage.Update` on a served part (`moved_rec_action_part`: its body is one of the
    /// `HOST_UPDATE_BODIES` the cells of probe PR 2201 measured): the part reads as after the action alone, so that Update is not
    /// refused (`refuse_update_in_action`).
    pub(super) fn moved_rec_update_in_action_served(&self, st: &St) -> bool {
        let running = st.borrow().running_action;
        running.is_some_and(|idx| self.moved_rec_action_part(st, idx).is_some())
    }

    /// Whether the test's call of action `idx` of `st` is one probe PR 2186 measured (`after_open_call`).
    pub(super) fn moved_rec_action_served(&self, st: &St, idx: usize) -> bool {
        self.moved_rec_action_part(st, idx).is_some()
    }

    /// The test's `Cancel()` of page `st` raises for a built-in action the page does not have, as the first call after the open
    /// of the moved-Rec part this module serves: nothing is read, and the close reads the part's row (probe PR 2173
    /// `OpenEdit_NoAsk_HostCancel_ThenClose` `cancel error|text` `The built-in action = Cancel is not found on the page.`,
    /// `cancel` `2|`, `close` `P2;`).
    pub(super) fn moved_rec_cancel_no_op(&self, st: &St) -> bool {
        st.borrow().host.is_none()
            && self.moved_rec_served_part(st, Window::SECOND_OF_30).is_some()
            && !self.builtin_offered(st, "Cancel")
    }

    /// The part reads the row it stands on when it read another one last (the read its open left for later), as at the close
    /// (`part_refill_from_host.rs` `read_refilled_parts_on_close`).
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

    /// The body of action `idx` of `st` with what a moved-Rec part does around it: the part reads the row its open left for later
    /// before the action, and reads its window again after the action of the part itself (`moved_rec_host_reread` does it for the
    /// host's action).
    pub(super) fn moved_rec_action_around(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        self.moved_rec_before_action(st, idx)?;
        let r = self.action_invoke_body(st, idx);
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

    /// The host's action `idx` ran and its refresh comes (`run_refresh`): the part reads its window again as it opened, after
    /// the read of its row when its `Update` was asked. True when it did, so the host's refresh reads no part of its own.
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

    /// The part of the host `host` the test's call that runs now is served on: its custom action `moved_rec_action_part` names, or
    /// a value typed into a field of the host whose OnValidate holds `CurrPage.Update(false)` alone (told at the call's start,
    /// `PageState::moved_rec_write`; probe PR 2173 `OpenEdit_NoAsk_HostValidateUpdatesHost_ThenClose` `setvalue` `2|P2;P2;...;P21;P2;P1;`,
    /// `close` `P2;`: the part reads as after the action that updates the host).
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

    /// The host's refresh after its action `idx` reads its own row (`run_refresh`): a part whose `Update` was asked reads its row
    /// before that read (`OpenEdit_HostReadAsks_HostAction_ThenClose` `P2;U(G);A;U(G);P2;U(G);P2;...`).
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

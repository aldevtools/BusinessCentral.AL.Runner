//! A ListPart's `CurrPage.Update` that its host's OnAfterGetRecord asked for while the host read its row at the open of
//! `TestPage.OpenEdit` or `OpenView`: after the part's open read, the part reads its rows a second time. A part with
//! OnFindRecord reads as after a host control's OnValidate asked the same (`part_refill_from_host.rs` `refill_part`); a part
//! without reads again as it opened. Al-runner issue 10489: the runner read the part once.
//!
//! Measured by corpus PR 2007 (pages/parts/PartRefillFromHostVariable.al, codeunit 69434 "PAG RH Refill Tests", the same
//! on each supported major): `OpenEdit_Open_PartReadsTwice` logs the host's call (`U(G/0):0`), the part's open read
//! (`F(=><)=Y:30;R30;N(1)=1:31;...;R49;R30;N(-1)=-1:29;...;R10;`), then the row it stands on, `OnFindRecord('=>')` and the
//! same window again (`R30;F(=>)=Y:30;R30;...;R49;R30;...;R10;`). The controls read once, as main does:
//! `Page.RunModal(Id, Rec)` of the same host (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `open`), OpenEdit of a host
//! that also declares OnAfterGetCurrRecord (`OpenEdit_CurrHost_Open_PartReadsOnce` `U(G/0):0;HC;F(=><)=Y:30;...;R10;`) and a
//! host without OnAfterGetRecord (`RunModal_PlainHost_LengthTenOnDayThirty`).
//!
//! The shapes next to it, measured by probe PR 2050 (pages/parts/PartOpenReadsTwiceShapes.al, codeunit 69909 "PAG OR Open
//! Read Tests", the same on each supported major): the same second read on OpenView, on a Card host, with `Update(true)`
//! or two `Update(false)`, with the rows kept and with two host rows (`OpenEdit_Open_PartReadsTwice`,
//! `OpenView_Open_PartReadsTwice`, `OpenEdit_CardHost_PartReadsTwice`, `OpenView_CardHost_PartReadsTwice`,
//! `OpenEdit_UpdateTrue_PartReadsTwice`, `OpenEdit_TwoUpdates_PartReadsTwice`, `OpenEdit_RowsKept_PartReadsTwice`,
//! `OpenEdit_TwoHostRows_HostNextRefillsThePart`); none when the procedure asks no Update (`OpenEdit_NoUpdate_PartReadsOnce`)
//! or when the host's OnOpenPage asks it (`OpenEdit_AskFromOnOpenPage_PartReadsOnce`). After the second read the part stands
//! as after a host control's refill: Next and Previous read nothing, Close reads the row it stands on (`R30;`, `R31;` after
//! Next, `R29;` after Previous), and the host's Next refills it (`hostnext` `U(G);R30;F(=>)=Y:30;...`). A plain ListPart
//! (rows from its OnOpenPage, no OnFindRecord) on a ListPlus host reads again as it opened, from its first row
//! (`OpenEdit_PlainPart_ReadsAgainFromFirstRow`, `OpenView_PlainPart_ReadsAgainFromFirstRow` `U(G);P1;...;P20;P1;P1;...`).
//!
//! Served for the cells only, under assumption `openedit-part-second-read` until the probes are pinned
//! (`part_open_pins.rs` `open_cell`: the host, its part, their tables and the procedures they call line for line, the route,
//! the asks and the host's rows of a measured cell): the part's `Update` asked from the host's first OnAfterGetRecord of the
//! open read, nothing else asking a part's Update before the open ends and none waiting before the read. A find part reads a
//! second time as after a host control's refill, with or without an empty OnOpenPage of its own (probe PR 2071
//! `OpenEdit_ListPlus_PartEmptyOnOpenPage`); the plain part reads again as it opened. When the host asks its own
//! `Update(false)` too, BC reads the part's row again with `OnFindRecord('=')`, runs the host's OnAfterGetRecord again and then
//! reads the part a second time without reading its row first (probe PR 2071 `OpenEdit_HostOwnUpdateAfterPart`,
//! `OpenEdit_HostOwnUpdateBeforePart`). After the second read, the host's close reads the row the part stands on and, on the
//! cells whose host moves were measured (probe PRs 2118 and 2768), the host's read of a move refills the part, only after
//! the calls the cells made
//! (`after_open_calls_measured`); a close after any other call is refused. Every other shape keeps main's path (one read). A find part whose OnOpenPage ends with FindFirst
//! or Get asks `=>` at its open read too (probe PR 2071 `OpenView_CardHost_PartFindFirst`,
//! `OpenEdit_ListPlus_PartFindFirst`, `OpenView_CardHost_PartGetDay29`; with no earlier open of the host, probe PR 2694);
//! after it the calls are those of the cells above, the host's moves, OK and a value typed again among them (probe PRs 2747
//! and 2768, `after_open_calls_measured`).
//!
//! A part that opened on the row its OnOpenPage left Rec on (`open/part_rec_row.rs` `open_part_on_moved_rec`, al-runner
//! issue 10534) reads again from that row after one ask of its host's read, measured by probe PRs 2071 and 2119 on any
//! host and part that rule opens (`moved_rec_part_asked_at_open`); no cell is needed there, and any other ask takes
//! main's refresh. A move of its host that lands reads it again the same way when the host's read asks it once, and
//! leaves it alone otherwise (`moved_rec_part_after_host_read`, by `part_refill_from_host.rs`
//! `refill_part_after_host_read`).
//!
//! Entry points: `note_part_update_in_host_open_read` (by `pageops.rs` `ask_update_refresh`), `refill_part_asked_at_open`
//! (by `fn_controls.rs` `refresh_parts_then_fn_tail`).

use super::code_close_veto::TriggerKind;
use super::moved_rec_parts::ask_flags;
use super::part_open_pins::OpenRead;
use super::part_refill_from_host::{AsksInHostCall, HostRefill, RefillFrom};
use super::pinned_shape::TestCall;
use super::state::{AfterOpenCall, Moves};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The calls of the test `moved_rec_actions.rs` serves, told before the call starts (`Session::note_tree_call`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Served {
    /// Any other call.
    No,
    /// A custom action.
    Action,
    /// A call that raises and changes nothing.
    NoOp,
    /// A value typed into a control of the host whose OnValidate calls a procedure of its part's page
    /// (`moved_rec_actions.rs` `validate_part_call_code`).
    PartCall,
}

/// When a part its host's read asked reads again (`reread_moved_rec_parts_pending`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Reread {
    /// Before the host's next read of the move.
    BeforeHostRead,
    /// After the host's move ended, before main's refresh of the parts asked.
    EndOfMove,
}

/// What the OnValidate of the control a value is typed into holds (`Session::write_code`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum WriteCode {
    /// No OnValidate.
    None,
    /// An OnValidate without statements.
    Empty,
    /// An OnValidate that calls `CurrPage.Update(false)` and nothing else.
    UpdateFalse,
    /// An OnValidate that calls `CurrPage.Update(true)` and nothing else (a host's control only,
    /// `moved_rec_validated_write`).
    UpdateTrue,
    /// An OnValidate of a host's control that calls one procedure of its part's page, which asks the part's
    /// `Update(false)` (`moved_rec_actions.rs` `validate_part_call_code`).
    AsksPart,
    /// An OnValidate of a host's control that calls one procedure of its part's page, which moves the part's Rec by a
    /// Get.
    MovesPart,
    /// An OnValidate of a part's control that logs a constant and a field of Rec through the log codeunit's `Add` and
    /// nothing else (`moved_rec_actions.rs` `validate_log_code`).
    Logs,
    /// An OnValidate of a part's control that logs as `Logs` and then calls `CurrPage.Update` (`true`, `false` or none)
    /// by the log codeunit's `Mode` (probe PR 2248 `PartOpenMovedRecPartValidateUpdate.al`).
    LogsUpdate,
}

impl WriteCode {
    /// The OnValidate calls a procedure of the host's part (`AsksPart`, `MovesPart`).
    pub(crate) fn calls_part(self) -> bool {
        matches!(self, WriteCode::AsksPart | WriteCode::MovesPart)
    }
}

impl Session {
    /// Part `st` asked for `CurrPage.Update(save)`. When its host is a top-level page and the innermost page trigger running
    /// is that host's OnAfterGetRecord, the host notes the ask: as an ask of its open read when it reads its first row at the
    /// open, else as an ask of the read of a row a move landed on. Any other ask of one of its parts after an ask of the open
    /// read, before the open ends, is noted as other code (`state/open_read_asks.rs`).
    pub(super) fn note_part_update_in_host_open_read(&self, st: &St, save: bool) {
        let Some((host, idx)) = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, i)| h.upgrade().map(|h| (h, *i)))
        else {
            // The page has no host: its own `Update` (probe PR 2071 `OpenEdit_HostOwnUpdateAfterPart`: a cell of its own,
            // `part_open_pins.rs` `OpenRead::HostOwn`).
            st.borrow_mut().open_read_asks.host_asked_its_own();
            return;
        };
        let (in_host_read, open_read) = {
            let h = host.borrow();
            let in_host_read = h.host.is_none()
                && self.pages.trigger_kinds.last().is_some_and(|t| {
                    t.page == Rc::as_ptr(&host) && t.kind == TriggerKind::AfterGetRecord && t.open_id == h.open_id
                });
            (in_host_read, h.before_first_open_row)
        };
        let mut h = host.borrow_mut();
        match (in_host_read, open_read) {
            (true, true) => h.open_read_asks.host_read_asked(idx, save),
            // The host's read of a row a move of the test landed on (`part_refill_from_host.rs`
            // `refill_part_after_host_read` takes it).
            (true, false) => h.open_read_asks.host_move_read_asked(idx, save),
            _ => h.open_read_asks.other_asked(),
        }
    }

    /// At the end of the open of `st`, before main's refresh of the parts its code asked (`refresh_parts_asked_by_host`):
    /// the part whose `Update` the host's OnAfterGetRecord asked at the open read reads its rows again when the host, the
    /// asks and the part are a measured cell (`part_open_pins.rs`); `waiting`: the parts whose refresh was asked before the
    /// open read. Any other shape keeps main's path.
    pub(super) fn refill_part_asked_at_open(&mut self, st: &St, waiting: &[(usize, St)]) -> Result<(), Signal> {
        if self.moved_rec_part_asked_at_open(st, waiting)? {
            return Ok(());
        }
        let Some((asks, host_own)) = st.borrow_mut().open_read_asks.take_from_host_read() else {
            return Ok(());
        };
        let saves: Vec<bool> = asks.iter().map(|(_, save)| *save).collect();
        let Some((part_idx, part)) = Self::only_part_asked(&st.borrow(), &asks) else {
            return Ok(());
        };
        // A part whose OnOpenPage asked its own Update(false) once is still waiting; BC reads it twice all the same
        // (probe PR 2838 `OpenView_Card_UpdateRec_Close`; no other ask of the part's own was measured).
        let own_ask_only = part.borrow().onopenpage_asked_one_update && waiting.iter().all(|(i, _)| *i == part_idx);
        if !(waiting.is_empty() || own_ask_only) || !part.borrow().refresh.asked() {
            return Ok(());
        }
        let Some(read) = self.open_cell(st, &part, &saves, host_own)? else {
            return Ok(());
        };
        // `ReadsOnce` reads nothing here: the close read it arms is what marks the assumption.
        if read != OpenRead::ReadsOnce {
            assume(Assumption::OpenEditPartSecondRead);
        }
        match read {
            // The refill leaves the part as after a host control's refill: the host's close reads the row it stands on and
            // its Next refills it (probe PR 2050 `OpenEdit_Open_PartReadsTwice` `close` `R30;`, `OpenEdit_PartNext_ReadsNothing`
            // `R31;`, `OpenEdit_TwoHostRows_HostNextRefillsThePart` `U(G);R30;F(=>)=Y:30;...`).
            OpenRead::Second => self.refill_part(&part, RefillFrom::Open),
            // The second read, then the close read as after `ReadsOnce`; the host's moves after it stay on main's path (corpus
            // PR 3228 `Close_*_OpenEdit_*` and `Close_*_RunModal_*` read the same row at close).
            OpenRead::SecondOnly => {
                self.refill_part(&part, RefillFrom::Open)?;
                part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::OpenClose, AsksInHostCall::default());
                st.borrow_mut().close_calls.opened_at = Some((self.write_mark(), self.writes.unstamped()));
                Ok(())
            }
            // The `=>` cells of an OnOpenPage with FindFirst or Get go on as these after the part's calls (probe PR 2747
            // `OpenView_CardFindFirst_PartNext_Close` `R31;`, `OpenEdit_PlusFindFirst_PartFirst_Close` nothing).
            OpenRead::ForwardSecond => self.refill_part(&part, RefillFrom::OpenForward),
            OpenRead::SecondHostMoves => self.refill_part(&part, RefillFrom::OpenHostMoves),
            OpenRead::ForwardPartMoves => self.refill_part(&part, RefillFrom::OpenPartMoves),
            // A part without OnFindRecord reads again as it opened, from its first row
            // (`OpenEdit_PlainPart_ReadsAgainFromFirstRow` `U(G);P1;...;P20;P1;P1;...;P20;P1;`, the close reads nothing).
            OpenRead::Plain => {
                part.borrow_mut().refresh.cancel();
                self.sync_part(st, part_idx, &part)
            }
            OpenRead::HostOwn => self.refill_part_after_host_own_update(st, &part),
            // As after a refill whose part moves and host OK were measured: the close reads the row it stands on.
            OpenRead::ReadsOnce => {
                part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::OpenClose, AsksInHostCall::default());
                st.borrow_mut().close_calls.opened_at = Some((self.write_mark(), self.writes.unstamped()));
                Ok(())
            }
        }
    }

    /// The host's only part, its control index and page, when every ask of `asks` is for it (a second part is not measured
    /// at the open).
    pub(super) fn only_part_asked(host: &PageState, asks: &[(usize, bool)]) -> Option<(usize, St)> {
        match (&host.parts[..], host.hidden_parts.is_empty()) {
            ([(i, p)], true) if asks.iter().all(|(a, _)| a == i) => Some((*i, p.clone())),
            _ => None,
        }
    }

    /// At the end of the open of `host`, when its parts opened on the row their OnOpenPage left Rec on
    /// (`open/part_rec_row.rs` `open_part_on_moved_rec`): with no `Update` asked, each keeps its open read (probe PR
    /// 2119 `OpenEdit_ListPlus_NoAsk_PlainPartGetDay2`). One `Update(false)` or `Update(true)` of each such part its
    /// host's first OnAfterGetRecord asked, with the part still on that row over the rows it opened with, makes each
    /// read again from the row, in the order of the parts (`reread_moved_rec_part`; probe PR 2071
    /// `OpenEdit_ListPlus_PlainPartGetDay2`, probe PR 2119 `OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2` and the
    /// other asking cells; two such parts: probe PR 2173 `OpenEdit_TwoParts_UpdateFalse_HostNext_ThenClose` `open`
    /// `2|O2;R2;U(G);U(G);P2;...;P2;P1;Q2;...;Q2;Q1;P2;P2;...;P2;P1;Q2;Q2;...;Q2;Q1;`; one to four parts on the hosts
    /// probe PR 2186 measured them on, with the asks it measured, `moved_rec_parts_measured`:
    /// `PartOpenMovedRecPartCounts.al` `OpenEdit_ListPlus_{1,2,3,4}ListParts_AskUpdateFalse_HostNext`,
    /// `OpenEdit_{Card,Document,Worksheet}_2ListParts_AskUpdateFalse_HostNext`,
    /// `OpenEdit_ListPlus_2ListParts_AskUpdateTrue_HostNext`), under assumption `plain-part-get-later-row` alone:
    /// `openedit-part-second-read` describes the cells `open_cell` gates, which this read does not go through (review
    /// of runner PR 10543, round 3, HIGH 5). Any other ask is not measured: main's refresh reads the parts asked, from
    /// the row each stands on. True when the host has such a part.
    fn moved_rec_part_asked_at_open(&mut self, host: &St, waiting: &[(usize, St)]) -> Result<bool, Signal> {
        let moved: Vec<(usize, St)> = (host.borrow().parts.iter())
            .filter(|(_, p)| p.borrow().part_opened_on_moved_rec.is_some())
            .cloned()
            .collect();
        if moved.is_empty() {
            return Ok(false);
        }
        let asks = host.borrow_mut().open_read_asks.take_from_host_read();
        // A set of such parts or asks no cell measured on this host: each keeps its open read, and main's path runs
        // from there (its refresh if asked; no served move, write or close: `host_refill` gates them all).
        let ask_list: &[(usize, bool)] = asks.as_ref().map_or(&[], |(a, _)| a);
        if !self.moved_rec_parts_measured(host, &moved, ask_list) {
            for (_, part) in &moved {
                part.borrow_mut().host_refill = HostRefill::None;
            }
            return Ok(true);
        }
        let asked = moved.iter().filter(|(_, p)| p.borrow().refresh.asked()).count();
        if asks.is_none() && asked == 0 && waiting.is_empty() {
            return Ok(true);
        }
        // Each part asked once (`moved_rec_parts::ask_flags`): the parts read once.
        let order: Vec<usize> = moved.iter().map(|(i, _)| *i).collect();
        let one_each = matches!(&asks, Some((a, false)) if ask_flags(a, &order).is_some());
        let mut kept = true;
        for (_, part) in &moved {
            kept = kept && self.moved_rec_part_kept(part)?;
        }
        // Any other ask: main's refresh of the parts asked (`refresh_parts_asked_by_host`), from the row each stands on
        // (review of runner PR 10543, round 6, HIGH 4: no refusal main did not have).
        if !one_each || asked != moved.len() || !waiting.is_empty() || !kept {
            return Ok(true);
        }
        for (_, part) in &moved {
            self.reread_moved_rec_part(part)?;
        }
        Ok(true)
    }

    /// Part `part`, opened on the row its OnOpenPage left Rec on, still stands there: open, on a row it has not
    /// changed, in the view it opened with, with no write to its table since (review of runner PR 10543, round 3, HIGH
    /// 4: a count let a second read run over other rows; round 4, MED 1: told without reading a row).
    pub(in crate::pages) fn moved_rec_part_kept(&mut self, part: &St) -> Result<bool, Signal> {
        Ok(self.moved_rec_part_stands(part)? == Some(true))
    }

    /// Part `part`, opened on the row its OnOpenPage left Rec on, still has Rec on that row of the view it opened with,
    /// whatever was written to its table since (a value typed into it is such a write): the row main's part stands on
    /// as its first row.
    pub(in crate::pages) fn moved_rec_part_on_opened_row(&mut self, part: &St) -> Result<bool, Signal> {
        let Some(opened) = part.borrow().part_opened_on_moved_rec.clone() else {
            return Ok(false);
        };
        if !part.borrow().open {
            return Ok(false);
        }
        let rec = self.page_rec(part);
        let stands = Self::same_key(&opened.key, &self.row_key(&rec)?);
        Ok(stands && Self::same_view(&rec.borrow(), &opened.view))
    }

    /// Where part `part`, opened on the row its OnOpenPage left Rec on, stands now: `Some(true)` on that row,
    /// `Some(false)` on another one (its own code moved Rec), over the view it opened with and with no write to its
    /// table since; `None` when it is not open on a row, was edited, or its view or rows changed (`moved_rec_part_kept`
    /// is `Some(true)`).
    pub(in crate::pages) fn moved_rec_part_stands(&mut self, part: &St) -> Result<Option<bool>, Signal> {
        let opened_on = part.borrow().part_opened_on_moved_rec.clone();
        let open = {
            let p = part.borrow();
            p.open && p.cursor == Cursor::Row && !p.draft && !p.dirty
        };
        let Some(opened) = opened_on.filter(|_| open) else {
            return Ok(None);
        };
        let rec = self.page_rec(part);
        // Only the part's own table: a stored source shares its store with every other table, and a write to another
        // one (a log table a trigger writes) leaves the part's rows as they were (review of runner PR 10543, round 4b,
        // HIGH 2).
        let table = rec.borrow().table;
        let written = match self.store_for(&rec) {
            Ok(store) => store.tables_changed_since(opened.changes).contains(&table),
            Err(_) => true,
        };
        let stands = Self::same_key(&opened.key, &self.row_key(&rec)?);
        Ok((!written && Self::same_view(&rec.borrow(), &opened.view)).then_some(stands))
    }

    /// The part that opened on the row its OnOpenPage left Rec on reads again: the row it stands on, when it read
    /// another row last (the read its open left for later), then as it opened (`open_part_on_moved_row`). Its host's
    /// close reads the row the same way (probe PR 2071 `OpenEdit_ListPlus_PlainPartGetDay2` `open`
    /// `2|O2;U(G);P2;...;P21;P2;P1;P2;P2;...;P21;P2;P1;`, `close` `P2;`; probe PR 2119
    /// `OpenEdit_ListPlus_CardPartGetDay2` `2|O2;U(G);P2;P2;`, `close` empty).
    pub(super) fn reread_moved_rec_part(&mut self, part: &St) -> Result<(), Signal> {
        assume(Assumption::PlainPartGetLaterRow);
        {
            let mut p = part.borrow_mut();
            p.refresh.cancel();
            p.window.clear();
            p.host_refill = HostRefill::None;
        }
        let rec = self.page_rec(part);
        let stands_on = self.row_key(&rec)?;
        let read_last = part.borrow().agr_row.clone();
        // In a second key the open read reads that row first anyway, and that read is the one: the second block equals
        // the first (probe PR 2164 `OpenEdit_ListPart_UpdateFalse_SecondKeyAsc_GetRow5`
        // `5|O5;U(G);P5;P5;P6;P7;P5;P4;P3;P2;P1;P5;P5;P6;P7;P5;P4;P3;P2;P1;`).
        let reads_row_first = rec.borrow().temporary && rec.borrow().key != 0;
        if !reads_row_first
            && read_last.is_some_and(|k| !Self::same_key(&k, &stands_on))
            && !self.moved_rec_on_row_one(part)?
        {
            self.page_trigger(part, "onaftergetrecord", vec![])?;
        }
        self.open_part_on_moved_row(part)?;
        part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::MovedRec, AsksInHostCall::default());
        Ok(())
    }

    /// Part `part` stands on the first row of its view in the primary key ascending: neither a read of the part after a
    /// host move nor the host's close reads that row by itself (probe PR 2516
    /// pages/parts/PartOpenMovedRecPartCounts.al:42, a part its own Previous moved to row 1).
    pub(super) fn moved_rec_on_row_one(&mut self, part: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(part);
        let ascending = Self::in_primary_key_ascending(&rec.borrow());
        Ok(ascending && self.on_first_row_of_view(&rec)?)
    }

    /// The host `host` read the row a move of the test landed on, its OnAfterGetRecord asking `asked` (`(part, save)`):
    /// each part that opened on the row its OnOpenPage left Rec on, without a link over a temporary source and still on
    /// that row over the rows it opened with, reads again as at the open's second read when the read asked its
    /// `Update(false)` once, and is left alone when it asked nothing. The move's own reads of its parts leave it alone
    /// either way (`RefillFrom::MovedRecHostMove`). Measured for every move of the host that lands, on a ListPlus host
    /// the test's OpenEdit or OpenView opened and on a Card, Document or Worksheet host its OpenEdit opened, with one
    /// or two such parts (probe PR 2164 pages/parts/PartOpenOnMovedRecCloses.al
    /// `OpenEdit_ListPart_UpdateFalse_HostNext_ThenClose` `hostnext` `Yes|2|U(G);P2;P2;...;P21;P2;P1;`,
    /// `OpenEdit_ListPart_NoAsk_HostGoToRecord_ThenClose` `Yes|2|`; probe PR 2173
    /// pages/parts/PartOpenOnMovedRecCalls.al, the same on each supported major:
    /// `OpenEdit_{NoAsk,UpdateFalse}_HostLast_ThenClose`, `..._HostNextThenFirst_ThenClose`,
    /// `..._HostNextThenPrevious_ThenClose`, `OpenEdit_NoAsk_HostGoToKeyC_ThenClose` `Yes|C|2|`;
    /// `OpenEdit_{CardHost,DocHost}_{NoAsk,UpdateFalse}_HostNext_ThenClose`, `OpenView_ListPlus_..._HostNext_ThenClose`
    /// `Yes|B|2|` and `Yes|B|2|U(G);P2;P2;...;P21;P2;P1;`; `OpenEdit_TwoParts_NoAsk_HostNext_ThenClose`; `close`
    /// `P2;`).
    ///
    /// A part with a link reads for the host's new row, as main does (probe PR 2173
    /// `OpenEdit_Linked_NoAsk_HostNext_ThenClose` `Yes|B|21|P21;...;P25;P21;`, `close` empty). Any other host type or
    /// route, any other ask (the GoToKey whose read asks three times, probe PR 2173
    /// `OpenEdit_UpdateFalse_HostGoToKeyC_ThenClose`, reads the part after each ask, which the runner's one refill
    /// after the host's read does not do), or a part no longer as it opened takes main's path from here: the move's own
    /// reads of its parts read it as on main, and its host's close reads it as on main (`HostRefill::None`). So do a
    /// linked part whose host's read asks its Update (probe PR 2173 measured the GoToRecord: BC asks it and reads it
    /// again on the row its OnOpenPage left Rec on, then asks it and reads it for the new row,
    /// `OpenEdit_Linked_UpdateFalse_HostGoToRecordB_ThenClose`
    /// `Yes|B|21|U(G);P12;P12;...;P15;P12;P11;U(G);P21;...;P25;P21;`; main's path reads the new row only), a part in
    /// any order but the primary key ascending (every host move was measured there only), and a move after a call the
    /// moved-Rec close does not take (`after_open_calls_measured`; review of runner PR 10543, round 6, HIGH 3).
    pub(super) fn moved_rec_part_after_host_read(&mut self, host: &St, asked: &[(usize, bool)]) -> Result<(), Signal> {
        let moved: Vec<(usize, St)> = (host.borrow().parts.iter())
            .filter(|(_, p)| {
                matches!(
                    p.borrow().host_refill,
                    HostRefill::Done(RefillFrom::MovedRec | RefillFrom::MovedRecHostMove, _)
                )
            })
            .cloned()
            .collect();
        let measured_host = {
            let h = host.borrow();
            let route = match &self.engine.object_facts[h.object as usize].page_type {
                Some(al_ir::PageType::ListPlus) => h.test_open_edit() || h.test_open_view(),
                Some(al_ir::PageType::Card | al_ir::PageType::Document | al_ir::PageType::Worksheet) => {
                    h.test_open_edit()
                }
                _ => false,
            };
            route && h.calls_after_open.last_is_host_move() && h.calls_after_open.moves().is_some()
        };
        // The parts and the host's calls are steps (`moved_rec_steps_measured`), and the read asked each part's
        // `Update(false)` or nothing. Two parts or more that are no steps were measured on one Next from the open and
        // nothing else (`moved_rec_set_calls_measured`); any other move of such a set takes main's path.
        let steps = asked.iter().all(|(_, save)| !save) && self.moved_rec_steps_measured(host, &moved);
        let set_measured = self.moved_rec_parts_measured(host, &moved, asked)
            && (moved.len() < 2 || steps || Self::moved_rec_set_calls_measured(host));
        let order: Vec<usize> = moved.iter().map(|(i, _)| *i).collect();
        // Each part's flag of the asks of the move's read, one round of one ask per part (`ask_flags`).
        let saves = if asked.is_empty() {
            Vec::new()
        } else {
            ask_flags(asked, &order).unwrap_or_default()
        };
        for (n, (idx, part)) in moved.iter().enumerate() {
            let asks: Vec<bool> = (asked.iter())
                .filter(|(p, _)| p == idx)
                .map(|(_, save)| *save)
                .collect();
            // One part: `Update(false)` once; two or more: the flags `moved_rec_parts_measured` took (`saves`).
            let asked_once = part.borrow().refresh.asked()
                && if moved.len() == 1 {
                    asks == [false]
                } else {
                    asks.len() == 1 && saves.get(n) == asks.first()
                };
            let unlinked = page_of(&self.engine(), host).controls[*idx].part_unlinked();
            // A linked part reads again on its old rows before the host's next read of a GoToRecord, and leaves the
            // last one to main's refresh (`moved_rec_linked_asks_between_reads`).
            if !unlinked
                && measured_host
                && set_measured
                && asked_once
                && self.moved_rec_linked_asks_between_reads(host, *idx, part, &asks)
                && self.moved_rec_part_kept(part)?
            {
                let mut p = part.borrow_mut();
                p.moved_reread_pending = true;
                p.host_refill = HostRefill::None;
                continue;
            }
            let served = measured_host
                && set_measured
                && unlinked
                && self.page_rec(part).borrow().temporary
                && Self::in_primary_key_ascending(&self.page_rec(part).borrow())
                && (asks.is_empty() || asked_once)
                && match self.moved_rec_part_stands(part)? {
                    Some(true) => true,
                    // A part its own Next or Previous, or a host move before, left on another row.
                    Some(false) => steps,
                    None => false,
                };
            if !served {
                part.borrow_mut().host_refill = HostRefill::None;
                continue;
            }
            // The part reads again once the move's reads of the host's linked parts ended, in part order (probe PR 2186
            // `OpenEdit_ListPlus_LinkedAndTemporary_AskUpdateFalse_HostNext` `hostnext`
            // `U(G1);U(G2);P21;...;P25;P21;Q2;...;Q2;Q1;`: the linked part reads first, then the temporary one), see
            // `reread_moved_rec_parts_pending`.
            part.borrow_mut().moved_reread_pending = asked_once;
            part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::MovedRecHostMove, AsksInHostCall::default());
        }
        Ok(())
    }

    /// Each part the host's read of the move asked (`moved_rec_part_after_host_read`) reads again as at the open, in
    /// part order, at `when`: before the host's next read of the same move (`pages.rs` `page_trigger`), for the parts
    /// that are due then; once the move's reads of the host's linked parts ended, before main's refresh of the parts
    /// asked (`refresh_parts_asked_by_host`), which the reread answers.
    pub(super) fn reread_moved_rec_parts_pending(&mut self, host: &St, when: Reread) -> Result<(), Signal> {
        let parts = host.borrow().parts.clone();
        // The cells' host: a ListPlus page the test's OpenEdit opened, with one part, and one GoToRecord or GoToKey as
        // the only move.
        let one_list_part_on_list_plus = parts.len() == 1
            && {
                let h = host.borrow();
                h.test_open_edit()
                    && self.engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::ListPlus)
            }
            && (Self::moved_rec_one_host_move(host, PageMethod::GoToRecord)
                || Self::moved_rec_one_host_move(host, PageMethod::GoToKey));
        // A GoToRecord among steps asks and reads every part twice, as one alone does (probe PR 2516
        // pages/parts/PartOpenMovedRecPartCounts.al:42).
        let moved: Vec<(usize, St)> = (parts.iter())
            .filter(|(_, p)| p.borrow().part_opened_on_moved_rec.is_some())
            .cloned()
            .collect();
        let stepping = when == Reread::BeforeHostRead && self.moved_rec_steps_measured(host, &moved);
        // Only a move whose target the host's view holds goes on to read again: a GoToRecord of a row it does not hold
        // reads as main reads it (probe PR 2146 `OpenEdit_HostGoToRecordMissingRow_ThenClose`: three reads, then No).
        let lands = when == Reread::BeforeHostRead
            && parts.iter().any(|(_, p)| p.borrow().moved_reread_pending)
            && self.moved_rec_host_move_lands(host)?;
        for (idx, part) in parts {
            let linked = !page_of(&self.engine(), host).controls[idx].part_unlinked();
            let list_part = self.engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart";
            // A linked part leaves the last ask of the move to main's refresh; the one ListPart of a ListPlus host the
            // test's OpenEdit opened reads before the next read of the move (probe PR 2164
            // `OpenEdit_ListPart_UpdateFalse_HostGoToRecord_ThenClose`, probe PR 2173
            // `OpenEdit_UpdateFalse_HostGoToKeyC_ThenClose`: `U(G);P2;...;P1;` after each ask); any other part reads
            // once the move ended.
            let due = match when {
                Reread::BeforeHostRead => lands && (linked || stepping || (one_list_part_on_list_plus && list_part)),
                Reread::EndOfMove => !linked,
            };
            if due && std::mem::take(&mut part.borrow_mut().moved_reread_pending) {
                self.reread_moved_rec_part(&part)?;
                if linked {
                    part.borrow_mut().host_refill = HostRefill::None;
                }
            }
        }
        Ok(())
    }

    /// The GoToRecord or GoToKey of the test that runs on `host` goes to a row its view holds
    /// (`PageState::go_to_want`): its reads are of the rows on the way to it (the cells of 2164
    /// `OpenEdit_ListPart_UpdateFalse_HostGoToRecord_ThenClose` and 2173 `OpenEdit_UpdateFalse_HostGoToKeyC_ThenClose`;
    /// a target the view lacks is none of them, so it keeps the old path).
    fn moved_rec_host_move_lands(&mut self, host: &St) -> Result<bool, Signal> {
        let Some(want) = host.borrow().go_to_want.clone() else {
            return Ok(false);
        };
        let rec = self.page_rec(host);
        let table = self.table(&rec)?;
        let rows = self.view_rows(&rec, super::state::row_block::load_size() + 1)?;
        Ok(rows.iter().any(|r| Self::same_key(&table.primary_key(r), &want)))
    }

    /// The host asked its own `Update(false)` in the OnAfterGetRecord that asked the part's (probe PR 2071
    /// `OpenEdit_HostOwnUpdateAfterPart` and `OpenEdit_HostOwnUpdateBeforePart` `open`, after the open read:
    /// `R30;F(=)=Y:30;R30;H;U(G);F(=>)=Y:30;R30;N(1)=1:31;...`): the part reads the row it stands on, asks
    /// `OnFindRecord('=')` and reads the row found; the host's OnAfterGetRecord runs again (its once-flag asks no Update of its
    /// own the second time); then the part reads a second time from `OnFindRecord('=>')` without reading its row first. The
    /// close then reads the row it stands on (`close` `R30;`).
    fn refill_part_after_host_own_update(&mut self, host: &St, part: &St) -> Result<(), Signal> {
        self.page_trigger(part, "onaftergetrecord", vec![])?;
        if !self.nav_find(part, "=")? {
            return unsupported(
                "the host's own CurrPage.Update at its open when its part's OnFindRecord('=') finds no row (not pinned)",
            );
        }
        self.page_trigger(part, "onaftergetrecord", vec![])?;
        self.page_trigger(host, "onaftergetrecord", vec![])?;
        self.refill_part_from_find(part, RefillFrom::Open)
    }

    /// Whether the test's calls on `host` and its part since the host opened, but for value reads and a Close of the host
    /// last, are calls the cells made after the second read at the open (review of runner PR 10509, round 2, H5: the refill's
    /// state granted the close read and the host's Next after any call; round 3: measure the calls instead of refusing them;
    /// third pass, round 2, HIGH 1: counted as they happen, for any number of calls, `state/calls_after_open.rs`).
    /// `from`: the refill the part stands after (`RefillFrom`).
    /// - Any First, Last, Next or Previous of the part that moved it, on every cell: the part's own code runs them as main
    ///   does, and they read as the cells did (probe PR 2050 `OpenEdit_PartNext_ReadsNothing`,
    ///   `OpenEdit_PartPrevious_ReadsNothing`, `OpenEdit_PartFirst_ReadsBackToDayOne`, `OpenEdit_PartLast_ReadsOnToDaySixty`;
    ///   probe PR 2118 `OpenEdit_PartNextTwice_ThenClose`, `OpenEdit_PartPreviousTwice_ThenClose`,
    ///   `OpenEdit_PartNextThenPrevious_ThenClose`, `OpenEdit_PartFirstThenNext_ThenClose`; on each other cell probe PR 2126,
    ///   the same on each supported major: `<cell>_PartNext_ThenClose` `Yes|31|` and `close` `R31;`, `_PartNextTwice_ThenClose`
    ///   `Yes|32|` and `R32;`, `_PartPrevious_ThenClose` `Yes|29|` and `R29;`, `_PartFirst_ThenClose` and `_PartLast_ThenClose`
    ///   whose own reads end on the row they land on and an empty `close`, for the cells `OpenView_ListPlus`, `OpenEdit_UpdateTrue`,
    ///   `OpenEdit_TwoUpdates`, `OpenEdit_CardHost`, `OpenView_CardHost` (pages/parts/PartOpenReadsTwiceShapes.al),
    ///   `OpenEdit_EmptyPart`, `OpenEdit_HostOwnUpdateAfterPart`, `OpenEdit_HostOwnUpdateBeforePart`
    ///   (PartOpenReadsTwiceOpenPage.al) and `OpenEdit_Open` (PartRefillFromHostVariable.al); review of runner PR 10509, third
    ///   pass, round 2, HIGH 3).
    /// - On the cell whose host's moves were measured, the part's Next, Previous and First after a host Next or GoToRecord to
    ///   the second row whose read asked no `Update`, with the part's rows emptied or kept: they read as before the host move,
    ///   on each supported major, whether that read refilled the part or read nothing of it (probe PR 2158
    ///   pages/parts/PartOpenReadsTwiceAfterCalls.al `OpenEdit_HostNext_AsksNoUpdate_ThenPartNext_ThenClose` `Lines.Next`
    ///   `1|31|`, `close` `R31;`; `.._ThenPartPrevious_..` `1|29|`, `R29;`; `.._ThenPartFirst_..`
    ///   `1|1|R30;R10;N(-1)=-1:9;R9;...;N(-1)=0:1;`, an empty `close`; `.._ThenPartNext19Times_..` `19|49|R48;R49;...`,
    ///   `R49;`; `.._ThenPartPrevious21Times_..` `20|10|N(-1)=-1:9;...`, `R10;`; their `_KeepsRows_` twins and the same for
    ///   `OpenEdit_HostGoToRecordSecondRow_AsksNoUpdate_`; review of runner PR 10509, third pass, round 4, HIGH 2). The
    ///   part's Last there is main's refusal (`held_above.rs`), as on every cell.
    /// - The part's GoToKey that landed, on the cell whose host's moves were measured (`OpenEdit_PartGoToKey_ThenClose`): no
    ///   other cell measured it.
    /// - On the cell whose host's moves were measured (`RefillFrom::OpenHostMoves`), anywhere: the host's First, Last, Next,
    ///   Previous and GoToRecord that did not fail, landed or answered No (`OpenEdit_HostNextTwice_ThenClose`,
    ///   `OpenEdit_HostNextThenGoToRecord_ThenClose`, `OpenEdit_HostGoToRecordThenNext_ThenClose`,
    ///   `OpenEdit_HostNextThenPartNext_ThenClose`, `OpenEdit_PartNextThenHostNext_ThenClose`, `OpenEdit_HostFirst_ThenClose`,
    ///   `OpenEdit_HostLast_ThenClose`, `OpenEdit_HostNextThenFirst_ThenClose`, `OpenEdit_HostNextThenLast_ThenClose`,
    ///   `OpenEdit_HostNextThenPrevious_ThenClose`; No: `OpenEdit_HostPrevious_ThenClose`, `OpenEdit_HostNextOnLastRow_ThenClose`,
    ///   `OpenEdit_HostNextPastLastRow_ThenClose`, `OpenEdit_HostGoToRecordMissingRow_ThenClose`), and its GoToKey that landed
    ///   (`OpenEdit_HostGoToKey_ThenClose`).
    ///
    /// - After the open on the row the part's OnOpenPage left Rec on (`RefillFrom::MovedRec`), read again or not: the
    ///   part's First, Last, Next and Previous that landed, and the host's moves that answered No. The part's moves are
    ///   its own code, and the close reads the row it stands on when it read another row last, as on the cells above
    ///   (probe PR 2150 pages/parts/PartOpenOnMovedRecLimits.al, the same on each supported major:
    ///   `OpenEdit_ListPlus_NoAsk_PartFirst_ThenClose` `first` `Yes|1|`, `close` empty; `..._NoAsk_PartNext_ThenClose`
    ///   `Yes|3|`, `close` `P3;`; `..._UpdateFalse_PartNext_ThenClose` the same; `..._NoAsk_HostNextNo_ThenClose` and
    ///   `..._UpdateFalse_HostNextNo_ThenClose` `No|2|`, `close` `P2;`; `OpenView_Card_CurrRecord_PartFirst_ThenClose`
    ///   `Yes|1|P1;P1;C1;`, `close` empty; `..._CurrRecord_HostNextNo_ThenClose` `No|2|`, `close` empty; review of
    ///   runner PR 10543, round 3, HIGH 7); and the host's Next and GoToRecord that landed (their reads of the part,
    ///   `moved_rec_part_after_host_read`), the part's moves that answered No, a value typed into a host field and the
    ///   host's OK action in place of Close (probe PR 2164 pages/parts/PartOpenOnMovedRecCloses.al, the same on each
    ///   supported major: `OpenEdit_ListPart_NoAsk_HostNext_ThenClose` `Yes|2|`, `close` `P2;`;
    ///   `OpenEdit_ListPart_NoAsk_PartLastThenNext_ThenClose` `next` `No|30|`, `close` empty;
    ///   `OpenEdit_ListPart_NoAsk_PartFirstThenPrevious_ThenClose` `previous` `No|1|`, `close` empty;
    ///   `OpenEdit_ListPart_NoAsk_HostSetValue_ThenClose` `X|2|`, `close` `P2;`; `OpenEdit_ListPart_NoAsk_HostOK` `ok`
    ///   `P2;`; the same for the asking host and the CardPart; review of runner PR 10543, round 4, HIGH 1); every other
    ///   host move that lands on the hosts `moved_rec_part_after_host_read` serves, the part's GoToKey that lands, the
    ///   host's GoToKey that answers No and a value typed into the part (probe PR 2173
    ///   pages/parts/PartOpenOnMovedRecCalls.al, the same on each supported major:
    ///   `OpenEdit_NoAsk_PartGoToKey4_ThenClose` `Yes|4|`, `close` `P4;`; `OpenEdit_NoAsk_HostGoToKeyMissing_ThenClose`
    ///   `No|A|2|`, `close` `P2;`; `OpenEdit_NoAsk_PartSetValue_ThenClose` `2|`, `close` `P2;`; review of runner PR
    ///   10543, round 5, HIGH 2 and 7).
    ///
    /// The close then reads the row the part stands on when its OnAfterGetRecord ran for another row last
    /// (`part_refill_from_host.rs` `read_refilled_parts_on_close`): every cell's `close`. Not measured, so refused: any
    /// other write or action, a move that failed, a part's GoToKey that answered No; on the cells above but the
    /// moved-Rec part, a part move or a GoToKey of the host that answered No, a value typed into the host or a part and
    /// its OK. A `=>` cell (`RefillFrom::OpenForward`) goes on as the cell whose host's moves were measured, and also with
    /// the value a host field holds typed into it again, the host's OK and a host GoToRecord or GoToKey that answered No,
    /// but not after another value typed or a part's GoToKey (probe PRs 2747, 2768 and 2790).
    pub(super) fn after_open_calls_measured(host: &St, from: RefillFrom) -> bool {
        if from == RefillFrom::OpenCloseMoveRunning {
            return !host.borrow().close_calls.unmeasured;
        }
        let Some(moves) = host.borrow().calls_after_open.moves() else {
            return false;
        };
        match from {
            RefillFrom::OpenHostMoves | RefillFrom::HostMoveRunning => moves.without_no_writes_or_ok(),
            RefillFrom::Open => moves.host == 0 && moves.part_keys == 0 && moves.without_no_writes_or_ok(),
            // Probe PR 2768, each cell's host with its one row: the host's First, GoToRecord and GoToKey refill the part
            // (`*_HostFirst_Close`), its Previous and Next that answer No read nothing (`*_HostPrevious_Close`,
            // `*_HostNextTwice_Close`), and so do a typed value (`*_HostTypeCode_Close`), the OK after a part move
            // (`*_PartNextThenOK`) and host moves mixed with part moves (`*_PartNextThenHostNext_Close`,
            // `*_HostNextThenPartNext_Close`), and the host's First after the part's Next refills the part from the row it left
            // it on (probe PR 2790 `*_PartNextThenHostFirst_RefillsFromRow31`). Another value typed into the host is left
            // refused: BC ignores it there (`*_HostTypeOtherCode_KeepsTheRow`), which the runner does not serve. A
            // GoToRecord or GoToKey that answers No reads the host's one row and the part once (`*Missing_ReadsPartOnce`).
            RefillFrom::OpenForward | RefillFrom::ForwardMoveRunning => {
                let measured = Moves {
                    host_ok: false,
                    host_writes: 0,
                    host_key_no: 0,
                    ..moves
                };
                moves.part_keys == 0 && moves.host_value_changes == 0 && measured.without_no_writes_or_ok()
            }
            // The part's moves and the host's OK (probe PR 2838; its First and Last as probe PR 2747 `*_PartFirst_Close`,
            // `*_PartLast_Close`); after a host move, write or other call the close reads nothing, without a refusal.
            RefillFrom::OpenPartMoves => {
                let measured = Moves {
                    host_ok: false,
                    ..moves
                };
                moves.host == 0 && moves.part_keys == 0 && measured.without_no_writes_or_ok()
            }
            RefillFrom::MovedRec | RefillFrom::MovedRecHostMove => true,
            RefillFrom::Validate | RefillFrom::OpenClose | RefillFrom::OpenCloseMoveRunning => false,
        }
    }

    /// A value typed into control `idx` of page `page` (a host or its part) runs no code but the write: the page is the
    /// page alone (no page extension, no event subscriber) and declares no OnModifyRecord, which runs when the row is
    /// left (`draft.rs`); the control declares no OnValidate and is bound to a field of Rec; the page's table runs no
    /// trigger of its own (no table or field trigger, no table extension, no subscriber: `table_runs_no_trigger`, so no
    /// OnModify and no OnValidate of the field); and no part of the page is linked on that field, so the write changes
    /// no part's filter (review of runner PR 10543, round 6, HIGH 2). The cells' host field `Note` (probe PR 2164
    /// `OpenEdit_ListPart_NoAsk_HostSetValue_ThenClose`) and the part's field (probe PR 2173
    /// `OpenEdit_NoAsk_PartSetValue_ThenClose` `setvalue` `2|`, nothing read, `close` `P2;`). An OnValidate can move
    /// the part's Rec, ask its Update or the host's: probe PR 2173
    /// `OpenEdit_NoAsk_HostValidate{MovesPart,AsksPart,UpdatesHost}_ThenClose` measured those, and the runner's own
    /// reads in them do not give BC's yet: such a write is no plain write, and the part takes main's path after it
    /// (`after_open_calls_measured`; review of runner PR 10543, round 5, HIGH 6). An OnValidate without statements on a
    /// host's control is none: nothing is read and the close reads the row (probe PR 2186
    /// `PartOpenMovedRecCodeCalls.al` `OpenEdit_HostFieldEmptyOnValidate_ThenClose` `setvalue` `A|2|`, `close` `P2;`);
    /// on a part's control it reads the part's row at once (`write_code`, `moved_rec_actions.rs`).
    pub(super) fn runs_only_the_write(&self, page: &St, idx: usize) -> bool {
        match self.write_code(page, idx) {
            Some(WriteCode::None) => true,
            Some(WriteCode::Empty) => page.borrow().host.is_none() && self.moved_rec_served_part(page).is_some(),
            _ => false,
        }
    }

    /// What the OnValidate of control `idx` of `page` holds when a value typed into it runs nothing else
    /// (`runs_only_the_write`): `None` when the write is no such write.
    pub(super) fn write_code(&self, page: &St, idx: usize) -> Option<WriteCode> {
        let engine = self.engine();
        let controls = &page_of(&engine, page).controls;
        let c = &controls[idx];
        let object = page.borrow().object as usize;
        // A page without a source table has no Rec to bind a field of, and a page that did not open has no Rec yet.
        let ir::Binding::Field(pos) = c.binding else {
            return None;
        };
        if !c.ext_triggers.is_empty()
            || engine.program.objects[object].rec_slot.is_none()
            || page.borrow().instance.is_none()
        {
            return None;
        }
        let code = match c.trigger("onvalidate") {
            None => WriteCode::None,
            Some(r) => match Self::validate_body(engine.program.objects[object].routines.get(r)?) {
                Some(code) => code,
                None => self
                    .validate_part_call_code(page, r)
                    .or_else(|| self.validate_log_code(page, r))?,
            },
        };
        // The page's own parts linked on this field read the new value: no plain write. A sibling that names this part
        // its Provider and links on the field reads again as main reads it, and the close reads the part's row all the
        // same (probe PR 2186 `PartOpenMovedRecProvider.al` `OpenEdit_DepLinkedOnNote_PartSetValue_ThenClose`
        // `setvalue` `A|2|D3;D4;D3;`, `close` `P2;`, with the sibling hidden by `Visible = false` or by a Visible
        // expression too; linked on another field `OpenEdit_DepLinkedOnNo_PartSetValue_ThenClose` and with no sibling
        // `OpenEdit_NoDependent_PartSetValue_ThenClose` read nothing, `close` `P2;`).
        let own_parts = controls
            .iter()
            .any(|p| (p.part_link.as_ref()).is_some_and(|l| l.entries.iter().any(|e| e.host_field() == Some(pos))));
        let table = self.page_rec(page).borrow().table as usize;
        (self.unextended_unsubscribed(page)
            && !self.declares(page, "onmodifyrecord")
            && self.table_runs_no_trigger(table)
            && !own_parts)
            .then_some(code)
    }

    /// The statements of an OnValidate the cells measured: none, or `CurrPage.Update(false)` or `(true)` alone.
    fn validate_body(r: &ir::Routine) -> Option<WriteCode> {
        let body: Vec<&ir::Stmt> = r
            .body
            .stmts()
            .iter()
            .filter(|s| !matches!(s, ir::Stmt::Pos(_)))
            .collect();
        match body.as_slice() {
            [] => Some(WriteCode::Empty),
            [ir::Stmt::Expr(ir::Expr::Builtin { id, args, .. })] if Some(*id) == ir::BuiltinId::of("Page.Update#1") => {
                match args.as_slice() {
                    [ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(false)))] => Some(WriteCode::UpdateFalse),
                    [ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(true)))] => Some(WriteCode::UpdateTrue),
                    _ => None,
                }
            }
            _ => None,
        }
    }

    /// The test's `call`, on a part of the page when `part`, on `control` of the page it was made on when it names one
    /// (a built-in action names none), as `after_open_calls_measured` counts it (`state/calls_after_open.rs`, kept by
    /// `pinned_shape.rs` as the calls happen): value reads read nothing (probe PR 2118: each step reads the host's and
    /// the part's field, and the logs show no read for them). A value typed into the page counts as `HostWrite` (on the
    /// page) or `PartWrite` (on a part) when it runs no code but the write (`runs_only_the_write`), as any other call
    /// otherwise.
    pub(super) fn after_open_call(
        part: bool,
        call: TestCall,
        control: Option<usize>,
        plain_write: bool,
        served: Served,
    ) -> AfterOpenCall {
        use PageMethod::{Close, First, GoToKey, GoToRecord, Invoke, Last, Next, OK, Previous};
        match (part, call) {
            (_, TestCall::Read) => AfterOpenCall::Read,
            (_, TestCall::Other(m)) if Self::field_read(m) => AfterOpenCall::Read,
            (true, TestCall::Page(First | Last)) => AfterOpenCall::PartMove,
            (true, TestCall::Page(Next | Previous)) => AfterOpenCall::PartStep,
            (true, TestCall::Page(GoToKey)) => AfterOpenCall::PartGoToKey,
            (false, TestCall::Page(First | Last | GoToRecord)) => AfterOpenCall::HostMove,
            (false, TestCall::Page(Next)) => AfterOpenCall::HostNext,
            (false, TestCall::Page(Previous)) => AfterOpenCall::HostPrevious,
            (false, TestCall::Page(GoToKey)) => AfterOpenCall::HostGoToKey,
            (false, TestCall::Page(Close)) => AfterOpenCall::Close,
            (false, TestCall::Page(OK)) => AfterOpenCall::HostOkAction,
            // A built-in action names no control of the page (`pinned_shape.rs` `note_test_call`).
            (false, TestCall::Other(Invoke)) if control.is_none() => AfterOpenCall::BuiltInInvoke,
            // A custom action `moved_rec_actions.rs` serves.
            (false, TestCall::Other(Invoke)) if served == Served::Action => AfterOpenCall::HostAction,
            (true, TestCall::Other(Invoke)) if served == Served::Action => AfterOpenCall::PartAction,
            // The Cancel a page without that action raises for, reading and changing nothing.
            (false, TestCall::Page(PageMethod::Cancel)) if served == Served::NoOp => AfterOpenCall::Read,
            (false, TestCall::Write(_)) if served == Served::PartCall => AfterOpenCall::HostPartCall,
            (false, TestCall::Write(_)) if plain_write => AfterOpenCall::HostWrite,
            (true, TestCall::Write(_)) if plain_write => AfterOpenCall::PartWrite,
            _ => AfterOpenCall::Other,
        }
    }
}

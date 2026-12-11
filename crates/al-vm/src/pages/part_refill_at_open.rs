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
//! cell probe PR 2118 measured the moves of, the host's read of a move refills the part, only after the calls the cells made
//! (`after_open_calls_measured`); a close after any other call is refused. Every other shape keeps main's path (one read). A find part whose OnOpenPage ends with FindFirst
//! or Get is no cell: BC's first read asks `=>` there, main's `=><`.
//!
//! A part that opened on the row its OnOpenPage left Rec on (`open/part_rec_row.rs` `open_part_on_moved_rec`, al-runner issue
//! 10534) reads again from that row after one ask of its host's read, measured by probe PRs 2071 and 2119 on any host and
//! part that rule opens (`moved_rec_part_asked_at_open`); no cell is needed there.
//!
//! Entry points: `note_part_update_in_host_open_read` (by `pageops.rs` `ask_update_refresh`), `refill_part_asked_at_open`
//! (by `fn_controls.rs` `refresh_parts_then_fn_tail`).

use super::code_close_veto::TriggerKind;
use super::part_open_pins::OpenRead;
use super::part_refill_from_host::{HostRefill, RefillFrom};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Part `st` asked for `CurrPage.Update(save)`. When its host is a top-level page reading its first row at the open and
    /// the innermost page trigger running is that host's OnAfterGetRecord, the host notes the ask; any other ask of one of its
    /// parts after such an ask, before the open ends, is noted as other code (`state/open_read_asks.rs`).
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
        let from_host_read = {
            let h = host.borrow();
            h.host.is_none()
                && h.before_first_open_row
                && self.pages.trigger_kinds.last().is_some_and(|t| {
                    t.page == Rc::as_ptr(&host) && t.kind == TriggerKind::AfterGetRecord && t.open_id == h.open_id
                })
        };
        let mut h = host.borrow_mut();
        if from_host_read {
            h.open_read_asks.host_read_asked(idx, save);
        } else {
            h.open_read_asks.other_asked();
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
        let part_idx = asks[0].0;
        let saves: Vec<bool> = asks.iter().map(|(_, save)| *save).collect();
        // One part, the host's only one (a second part is not measured at the open).
        let part = {
            let h = st.borrow();
            match (&h.parts[..], h.hidden_parts.is_empty()) {
                ([(i, p)], true) if *i == part_idx && asks.iter().all(|(a, _)| *a == part_idx) => p.clone(),
                _ => return Ok(()),
            }
        };
        if !waiting.is_empty() || !part.borrow().refresh.asked() {
            return Ok(());
        }
        let Some(read) = self.open_cell(st, &part, &saves, host_own)? else {
            return Ok(());
        };
        assume(Assumption::OpenEditPartSecondRead);
        match read {
            // The refill leaves the part as after a host control's refill: the host's close reads the row it stands on and
            // its Next refills it (probe PR 2050 `OpenEdit_Open_PartReadsTwice` `close` `R30;`, `OpenEdit_PartNext_ReadsNothing`
            // `R31;`, `OpenEdit_TwoHostRows_HostNextRefillsThePart` `U(G);R30;F(=>)=Y:30;...`).
            OpenRead::Second => self.refill_part(&part, RefillFrom::Open),
            OpenRead::SecondHostMoves => self.refill_part(&part, RefillFrom::OpenHostMoves),
            // A part without OnFindRecord reads again as it opened, from its first row
            // (`OpenEdit_PlainPart_ReadsAgainFromFirstRow` `U(G);P1;...;P20;P1;P1;...;P20;P1;`, the close reads nothing).
            OpenRead::Plain => {
                part.borrow_mut().refresh.cancel();
                self.sync_part(st, part_idx, &part)
            }
            OpenRead::HostOwn => self.refill_part_after_host_own_update(st, &part),
        }
    }

    /// At the end of the open of `host`, when its part opened on the row its OnOpenPage left Rec on (`open/part_rec_row.rs`
    /// `open_part_on_moved_rec`): with no `Update` asked, the part keeps its open read (probe PR 2119
    /// `OpenEdit_ListPlus_NoAsk_PlainPartGetDay2`). One `Update(false)` or `Update(true)` its host's first OnAfterGetRecord asked,
    /// with the part still on that row over the rows it opened with, makes it read again from the row (`reread_moved_rec_part`;
    /// probe PR 2071 `OpenEdit_ListPlus_PlainPartGetDay2`, probe PR 2119 `OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2` and the
    /// other asking cells). Any other ask is not measured: refused. True when the host has such a part.
    fn moved_rec_part_asked_at_open(&mut self, host: &St, waiting: &[(usize, St)]) -> Result<bool, Signal> {
        let parts = host.borrow().parts.clone();
        let Some((idx, part)) = parts
            .into_iter()
            .find(|(_, p)| p.borrow().part_opened_on_moved_rec.is_some())
        else {
            return Ok(false);
        };
        let asks = host.borrow_mut().open_read_asks.take_from_host_read();
        let asked = part.borrow().refresh.asked();
        if asks.is_none() && !asked && waiting.is_empty() {
            return Ok(true);
        }
        let one_ask = matches!(&asks, Some((a, false)) if matches!(a[..], [(i, _)] if i == idx));
        let opened_on = part.borrow().part_opened_on_moved_rec.clone();
        let kept = {
            let p = part.borrow();
            p.open && p.cursor == Cursor::Row && !p.draft && !p.dirty
        } && match opened_on {
            Some((key, rows)) => {
                let rec = self.page_rec(&part);
                let filters = rec.borrow().filters.clone();
                Self::same_key(&key, &self.row_key(&rec)?) && self.stored_rows_passing(&rec, filters)? == rows
            }
            None => false,
        };
        if !one_ask || !asked || !waiting.is_empty() || !kept {
            return unsupported(
                "an Update of a part that opened on the row its OnOpenPage left Rec on, other than one asked by its host's OnAfterGetRecord at the open with the part's rows and row kept (not pinned)",
            );
        }
        assume(Assumption::OpenEditPartSecondRead);
        self.reread_moved_rec_part(&part)?;
        Ok(true)
    }

    /// The part that opened on the row its OnOpenPage left Rec on reads again: the row it stands on, when it read another row
    /// last (the read its open left for later), then as it opened (`open_part_on_moved_row`). Its host's close reads the row
    /// the same way (probe PR 2071 `OpenEdit_ListPlus_PlainPartGetDay2` `open` `2|O2;U(G);P2;...;P21;P2;P1;P2;P2;...;P21;P2;P1;`,
    /// `close` `P2;`; probe PR 2119 `OpenEdit_ListPlus_CardPartGetDay2` `2|O2;U(G);P2;P2;`, `close` empty).
    fn reread_moved_rec_part(&mut self, part: &St) -> Result<(), Signal> {
        assume(Assumption::PlainPartGetLaterRow);
        {
            let mut p = part.borrow_mut();
            p.refresh.cancel();
            p.window.clear();
            p.host_refill = HostRefill::None;
        }
        let stands_on = self.row_key(&self.page_rec(part))?;
        let read_last = part.borrow().agr_row.clone();
        if read_last.is_some_and(|k| !Self::same_key(&k, &stands_on)) {
            self.page_trigger(part, "onaftergetrecord", vec![])?;
        }
        self.open_part_on_moved_row(part)?;
        part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::MovedRec);
        Ok(())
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
    /// state granted the close read and the host's Next after any call; round 3: measure the calls instead of refusing them).
    /// `from`: the refill the part stands after (`RefillFrom`).
    /// - Any First, Last, Next, Previous or GoToKey of the part that moved it: the part's own code runs them as main does,
    ///   and they read as the cells did (probe PR 2050 `OpenEdit_PartNext_ReadsNothing`, `OpenEdit_PartPrevious_ReadsNothing`,
    ///   `OpenEdit_PartFirst_ReadsBackToDayOne`, `OpenEdit_PartLast_ReadsOnToDaySixty`; probe PR 2118
    ///   `OpenEdit_PartNextTwice_ThenClose`, `OpenEdit_PartPreviousTwice_ThenClose`, `OpenEdit_PartNextThenPrevious_ThenClose`,
    ///   `OpenEdit_PartFirstThenNext_ThenClose`, `OpenEdit_PartGoToKey_ThenClose`).
    /// - On the cell whose host's moves were measured (`RefillFrom::OpenHostMoves`): the host's Next and GoToRecord that
    ///   landed on a row, anywhere (`OpenEdit_HostNextTwice_ThenClose`, `OpenEdit_HostNextThenGoToRecord_ThenClose`,
    ///   `OpenEdit_HostGoToRecordThenNext_ThenClose`, `OpenEdit_HostNextThenPartNext_ThenClose`,
    ///   `OpenEdit_PartNextThenHostNext_ThenClose`); its First and Last that landed, and its Previous that answered No on the
    ///   first row, before any other move of the host (`OpenEdit_HostFirst_ThenClose`, `OpenEdit_HostLast_ThenClose`,
    ///   `OpenEdit_HostPrevious_ThenClose`).
    ///
    /// - After the open on the row the part's OnOpenPage left Rec on (`RefillFrom::MovedRec`), read again or not: no call but
    ///   the Close (`OpenEdit_ListPlus_PlainPartGetDay2`, `OpenEdit_ListPlus_NoAsk_PlainPartGetDay2` `close` `P2;`).
    ///
    /// The close then reads the row the part stands on when its OnAfterGetRecord ran for another row last
    /// (`part_refill_from_host.rs` `read_refilled_parts_on_close`): every cell's `close`. Not measured, so refused: a
    /// write, an action, the host's GoToKey, a move that answered No or failed (but the host's Previous above), the host's
    /// Next on its last row and GoToRecord to a row it does not show (review of probe PR 2118, round 1).
    pub(super) fn after_open_calls_measured(host: &St, from: RefillFrom) -> bool {
        use PageMethod::{Close, First, GoToKey, GoToRecord, Last, Next, Previous};
        let h = host.borrow();
        if !super::pinned_shape::tree_calls_all_kept(&h) || h.tree_calls_unknown {
            return false;
        }
        let host_moves = matches!(from, RefillFrom::OpenHostMoves | RefillFrom::HostMoveRunning);
        let part_moves = from != RefillFrom::MovedRec;
        let calls: Vec<_> = (h.tree_calls.iter())
            .filter(|c| {
                !matches!(c.call, TestCall::Read) && !matches!(c.call, TestCall::Other(m) if Self::field_read(m))
            })
            .collect();
        let mut host_moved = false;
        for (i, c) in calls.iter().enumerate() {
            let landed = !c.no && !c.failed;
            let ok = match (c.part.is_some(), c.call) {
                (false, TestCall::Page(Close)) => i + 1 == calls.len() && !c.failed,
                (true, TestCall::Page(First | Last | Next | Previous | GoToKey)) if part_moves => landed,
                (false, TestCall::Page(Next | GoToRecord)) if host_moves => landed,
                (false, TestCall::Page(First | Last)) if host_moves && !host_moved => landed,
                (false, TestCall::Page(Previous)) if host_moves && !host_moved => c.no && !c.failed,
                _ => false,
            };
            if !ok {
                return false;
            }
            host_moved |= c.part.is_none();
        }
        true
    }
}

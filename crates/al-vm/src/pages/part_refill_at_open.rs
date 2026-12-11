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
//! part that rule opens (`moved_rec_part_asked_at_open`); no cell is needed there. A move of its host that lands reads it
//! again the same way when the host's read asks it once, and leaves it alone otherwise (`moved_rec_part_after_host_read`,
//! by `part_refill_from_host.rs` `refill_part_after_host_read`). An action of a control or a value whose code runs refuses
//! when the test's call starts (`refuse_code_call_on_moved_rec_tree`, probe PR 2173).
//!
//! Entry points: `note_part_update_in_host_open_read` (by `pageops.rs` `ask_update_refresh`), `refill_part_asked_at_open`
//! (by `fn_controls.rs` `refresh_parts_then_fn_tail`), `refuse_code_call_on_moved_rec_tree` (by `dirty_step.rs`
//! `test_control_op_held`).

use super::code_close_veto::TriggerKind;
use super::part_open_pins::OpenRead;
use super::part_refill_from_host::{HostRefill, RefillFrom};
use super::pinned_shape::TestCall;
use super::state::AfterOpenCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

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

    /// At the end of the open of `host`, when its parts opened on the row their OnOpenPage left Rec on (`open/part_rec_row.rs`
    /// `open_part_on_moved_rec`): with no `Update` asked, each keeps its open read (probe PR 2119
    /// `OpenEdit_ListPlus_NoAsk_PlainPartGetDay2`). One `Update(false)` or `Update(true)` of each such part its host's first
    /// OnAfterGetRecord asked, with the part still on that row over the rows it opened with, makes each read again from the
    /// row, in the order of the parts (`reread_moved_rec_part`; probe PR 2071 `OpenEdit_ListPlus_PlainPartGetDay2`, probe PR
    /// 2119 `OpenEdit_ListPlus_UpdateTrue_PlainPartGetDay2` and the other asking cells; two such parts: probe PR 2173
    /// `OpenEdit_TwoParts_UpdateFalse_HostNext_ThenClose` `open` `2|O2;R2;U(G);U(G);P2;...;P2;P1;Q2;...;Q2;Q1;P2;P2;...;P2;P1;Q2;Q2;...;Q2;Q1;`),
    /// under assumption `plain-part-get-later-row` alone: `openedit-part-second-read` describes the cells `open_cell` gates,
    /// which this read does not go through (review of runner PR 10543, round 3, HIGH 5). Any other ask is not measured:
    /// refused. True when the host has such a part.
    fn moved_rec_part_asked_at_open(&mut self, host: &St, waiting: &[(usize, St)]) -> Result<bool, Signal> {
        let moved: Vec<(usize, St)> = (host.borrow().parts.iter())
            .filter(|(_, p)| p.borrow().part_opened_on_moved_rec.is_some())
            .cloned()
            .collect();
        if moved.is_empty() {
            return Ok(false);
        }
        let asks = host.borrow_mut().open_read_asks.take_from_host_read();
        let asked = moved.iter().filter(|(_, p)| p.borrow().refresh.asked()).count();
        if asks.is_none() && asked == 0 && waiting.is_empty() {
            return Ok(true);
        }
        let one_each = matches!(&asks, Some((a, false))
            if a.len() == moved.len() && moved.iter().all(|(i, _)| a.iter().filter(|(j, _)| j == i).count() == 1));
        let mut kept = true;
        for (_, part) in &moved {
            kept = kept && self.moved_rec_part_kept(part)?;
        }
        if !one_each || asked != moved.len() || !waiting.is_empty() || !kept {
            return unsupported(
                "an Update of a part that opened on the row its OnOpenPage left Rec on, other than one asked by its host's OnAfterGetRecord at the open with the part's rows and row kept (not pinned)",
            );
        }
        for (_, part) in &moved {
            self.reread_moved_rec_part(part)?;
        }
        Ok(true)
    }

    /// Part `part`, opened on the row its OnOpenPage left Rec on, still stands there: open, on a row it has not changed, in the
    /// view it opened with, with no write to its table since (review of runner PR 10543, round 3, HIGH 4: a count let a second
    /// read run over other rows; round 4, MED 1: told without reading a row).
    pub(in crate::pages) fn moved_rec_part_kept(&mut self, part: &St) -> Result<bool, Signal> {
        let opened_on = part.borrow().part_opened_on_moved_rec.clone();
        let open = {
            let p = part.borrow();
            p.open && p.cursor == Cursor::Row && !p.draft && !p.dirty
        };
        let Some(opened) = opened_on.filter(|_| open) else {
            return Ok(false);
        };
        let rec = self.page_rec(part);
        // Only the part's own table: a stored source shares its store with every other table, and a write to another one
        // (a log table a trigger writes) leaves the part's rows as they were (review of runner PR 10543, round 4b, HIGH 2).
        let table = rec.borrow().table;
        let written = match self.store_for(&rec) {
            Ok(store) => store.tables_changed_since(opened.changes).contains(&table),
            Err(_) => true,
        };
        Ok(Self::same_key(&opened.key, &self.row_key(&rec)?)
            && !written
            && Self::same_view(&rec.borrow(), &opened.view))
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
        let rec = self.page_rec(part);
        let stands_on = self.row_key(&rec)?;
        let read_last = part.borrow().agr_row.clone();
        // In a second key the open read reads that row first anyway, and that read is the one: the second block equals the
        // first (probe PR 2164 `OpenEdit_ListPart_UpdateFalse_SecondKeyAsc_GetRow5`
        // `5|O5;U(G);P5;P5;P6;P7;P5;P4;P3;P2;P1;P5;P5;P6;P7;P5;P4;P3;P2;P1;`).
        let reads_row_first = rec.borrow().temporary && rec.borrow().key != 0;
        if !reads_row_first && read_last.is_some_and(|k| !Self::same_key(&k, &stands_on)) {
            self.page_trigger(part, "onaftergetrecord", vec![])?;
        }
        self.open_part_on_moved_row(part)?;
        part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::MovedRec);
        Ok(())
    }

    /// The host `host` read the row a move of the test landed on, its OnAfterGetRecord asking `asked` (`(part, save)`): each
    /// part that opened on the row its OnOpenPage left Rec on, without a link over a temporary source and still on that row
    /// over the rows it opened with, reads again as at the open's second read when the read asked its `Update(false)` once,
    /// and is left alone when it asked nothing. The move's own reads of its parts leave it alone either way
    /// (`RefillFrom::MovedRecHostMove`). Measured for every move of the host that lands, on a ListPlus host the test's
    /// OpenEdit or OpenView opened and on a Card, Document or Worksheet host its OpenEdit opened, with one or two such parts
    /// (probe PR 2164 pages/parts/PartOpenOnMovedRecCloses.al `OpenEdit_ListPart_UpdateFalse_HostNext_ThenClose` `hostnext`
    /// `Yes|2|U(G);P2;P2;...;P21;P2;P1;`, `OpenEdit_ListPart_NoAsk_HostGoToRecord_ThenClose` `Yes|2|`; probe PR 2173
    /// pages/parts/PartOpenOnMovedRecCalls.al, the same on each supported major: `OpenEdit_{NoAsk,UpdateFalse}_HostLast_ThenClose`,
    /// `..._HostNextThenFirst_ThenClose`, `..._HostNextThenPrevious_ThenClose`, `OpenEdit_NoAsk_HostGoToKeyC_ThenClose`
    /// `Yes|C|2|`; `OpenEdit_{CardHost,DocHost}_{NoAsk,UpdateFalse}_HostNext_ThenClose`, `OpenView_ListPlus_..._HostNext_ThenClose`
    /// `Yes|B|2|` and `Yes|B|2|U(G);P2;P2;...;P21;P2;P1;`; `OpenEdit_TwoParts_NoAsk_HostNext_ThenClose`; `close` `P2;`).
    ///
    /// A part with a link reads for the host's new row, as main does (probe PR 2173 `OpenEdit_Linked_NoAsk_HostNext_ThenClose`
    /// `Yes|B|21|P21;...;P25;P21;`, `close` empty). Any other host type or route, any other ask (the GoToKey whose read asks
    /// three times, probe PR 2173 `OpenEdit_UpdateFalse_HostGoToKeyC_ThenClose`, reads the part after each ask, which the
    /// runner's one refill after the host's read does not do), or a part no longer as it opened takes main's path from here:
    /// the move's own reads of its parts read it as on main, and its host's close reads it as on main (`HostRefill::None`).
    /// A linked part whose host's read asks its Update refuses: the host's GoToRecord asks it and reads it again on the
    /// row its OnOpenPage left Rec on, then asks it and reads it for the new row, which the runner does not give (probe PR
    /// 2173 `OpenEdit_Linked_UpdateFalse_HostGoToRecordB_ThenClose` `gotorecord`
    /// `Yes|B|21|U(G);P12;P12;...;P15;P12;P11;U(G);P21;...;P25;P21;`, the runner `Yes|B|21|U(G);U(G);P21;...`).
    pub(super) fn moved_rec_part_after_host_read(&mut self, host: &St, asked: &[(usize, bool)]) -> Result<(), Signal> {
        let moved: Vec<(usize, St)> = (host.borrow().parts.iter())
            .filter(|(_, p)| {
                matches!(
                    p.borrow().host_refill,
                    HostRefill::Done(RefillFrom::MovedRec | RefillFrom::MovedRecHostMove)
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
            route && h.calls_after_open.last_is_host_move()
        };
        for (idx, part) in &moved {
            let asks: Vec<bool> = (asked.iter())
                .filter(|(p, _)| p == idx)
                .map(|(_, save)| *save)
                .collect();
            let asked_once = asks == [false] && part.borrow().refresh.asked();
            let unlinked = (page_of(&self.engine(), host).controls[*idx].part_link.as_ref())
                .is_none_or(|l| l.entries.is_empty() && l.view.is_none() && l.provider.is_none());
            if !asks.is_empty() && !unlinked {
                return unsupported(
                    "a host move whose read asks the Update of a linked part that opened on the row its OnOpenPage left Rec on (its reads of the row the host left are not served)",
                );
            }
            let served = measured_host
                && unlinked
                && self.page_rec(part).borrow().temporary
                && (asks.is_empty() || asked_once)
                && self.moved_rec_part_kept(part)?;
            if !served {
                part.borrow_mut().host_refill = HostRefill::None;
                continue;
            }
            if asked_once {
                self.reread_moved_rec_part(part)?;
            }
            part.borrow_mut().host_refill = HostRefill::Done(RefillFrom::MovedRecHostMove);
        }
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
    /// - After the open on the row the part's OnOpenPage left Rec on (`RefillFrom::MovedRec`), read again or not: the part's
    ///   First, Last, Next and Previous that landed, and the host's moves that answered No. The part's moves are its own code,
    ///   and the close reads the row it stands on when it read another row last, as on the cells above (probe PR 2150
    ///   pages/parts/PartOpenOnMovedRecLimits.al, the same on each supported major: `OpenEdit_ListPlus_NoAsk_PartFirst_ThenClose`
    ///   `first` `Yes|1|`, `close` empty; `..._NoAsk_PartNext_ThenClose` `Yes|3|`, `close` `P3;`;
    ///   `..._UpdateFalse_PartNext_ThenClose` the same; `..._NoAsk_HostNextNo_ThenClose` and `..._UpdateFalse_HostNextNo_ThenClose`
    ///   `No|2|`, `close` `P2;`; `OpenView_Card_CurrRecord_PartFirst_ThenClose` `Yes|1|P1;P1;C1;`, `close` empty;
    ///   `..._CurrRecord_HostNextNo_ThenClose` `No|2|`, `close` empty; review of runner PR 10543, round 3, HIGH 7); and the
    ///   host's Next and GoToRecord that landed (their reads of the part, `moved_rec_part_after_host_read`), the part's moves
    ///   that answered No, a value typed into a host field and the host's OK action in place of Close (probe PR 2164
    ///   pages/parts/PartOpenOnMovedRecCloses.al, the same on each supported major: `OpenEdit_ListPart_NoAsk_HostNext_ThenClose`
    ///   `Yes|2|`, `close` `P2;`; `OpenEdit_ListPart_NoAsk_PartLastThenNext_ThenClose` `next` `No|30|`, `close` empty;
    ///   `OpenEdit_ListPart_NoAsk_PartFirstThenPrevious_ThenClose` `previous` `No|1|`, `close` empty;
    ///   `OpenEdit_ListPart_NoAsk_HostSetValue_ThenClose` `X|2|`, `close` `P2;`; `OpenEdit_ListPart_NoAsk_HostOK` `ok` `P2;`;
    ///   the same for the asking host and the CardPart; review of runner PR 10543, round 4, HIGH 1); every other host move
    ///   that lands on the hosts `moved_rec_part_after_host_read` serves, the part's GoToKey that lands, the host's GoToKey
    ///   that answers No and a value typed into the part (probe PR 2173 pages/parts/PartOpenOnMovedRecCalls.al, the same on
    ///   each supported major: `OpenEdit_NoAsk_PartGoToKey4_ThenClose` `Yes|4|`, `close` `P4;`;
    ///   `OpenEdit_NoAsk_HostGoToKeyMissing_ThenClose` `No|A|2|`, `close` `P2;`; `OpenEdit_NoAsk_PartSetValue_ThenClose` `2|`,
    ///   `close` `P2;`; review of runner PR 10543, round 5, HIGH 2 and 7).
    ///
    /// The close then reads the row the part stands on when its OnAfterGetRecord ran for another row last
    /// (`part_refill_from_host.rs` `read_refilled_parts_on_close`): every cell's `close`. Not measured, so refused: any other
    /// write or action, a move that failed, a part's GoToKey that answered No; on the cells above but the moved-Rec part, a
    /// part move or a GoToKey of the host that answered No, a value typed into the host or a part and its OK.
    pub(super) fn after_open_calls_measured(host: &St, from: RefillFrom) -> bool {
        let Some(moves) = host.borrow().calls_after_open.moves() else {
            return false;
        };
        match from {
            RefillFrom::OpenHostMoves | RefillFrom::HostMoveRunning => moves.without_no_writes_or_ok(),
            RefillFrom::Open => moves.host == 0 && moves.part_keys == 0 && moves.without_no_writes_or_ok(),
            RefillFrom::MovedRec | RefillFrom::MovedRecHostMove => true,
            RefillFrom::Validate => false,
        }
    }

    /// A value typed into control `idx` of page `page` (a host or its part) runs no code but the write: the page is the page
    /// alone (no page extension, no event subscriber), the control declares no OnValidate and is bound to a field of Rec that
    /// declares none (nor do table extensions), and nothing subscribes to the page's table. The cells' host field `Note`
    /// (probe PR 2164 `OpenEdit_ListPart_NoAsk_HostSetValue_ThenClose`) and the part's field (probe PR 2173
    /// `OpenEdit_NoAsk_PartSetValue_ThenClose` `setvalue` `2|`, nothing read, `close` `P2;`). An OnValidate can move the
    /// part's Rec, ask its Update or the host's: probe PR 2173 `OpenEdit_NoAsk_HostValidate{MovesPart,AsksPart,UpdatesHost}_ThenClose`
    /// measured those, and the runner's own reads in them do not give BC's yet: such a call refuses when it starts
    /// (`refuse_code_call_on_moved_rec_tree`; review of runner PR 10543, round 5, HIGH 6).
    pub(super) fn plain_write(&self, page: &St, idx: usize) -> bool {
        let engine = self.engine();
        let c = &page_of(&engine, page).controls[idx];
        let object = page.borrow().object as usize;
        // A page without a source table has no Rec to bind a field of, and a page that did not open has no Rec yet.
        if c.trigger("onvalidate").is_some()
            || !c.ext_triggers.is_empty()
            || !matches!(c.binding, ir::Binding::Field(_))
            || engine.program.objects[object].rec_slot.is_none()
            || page.borrow().instance.is_none()
        {
            return false;
        }
        let table = self.page_rec(page).borrow().table as usize;
        self.unextended_unsubscribed(page)
            && !self.engine.events.any_subscriber_of(table)
            && self.control_field(page, idx).is_some_and(|f| {
                f.on_validate.is_none() && f.ext_before_validate.is_empty() && f.ext_after_validate.is_empty()
            })
    }

    /// The test's `call` on page `st` (a host, or one of its parts) runs code of the page tree after a part opened on the row
    /// its OnOpenPage left Rec on (`HostRefill::Done(RefillFrom::MovedRec)`): an action of a control, or a value typed into a
    /// control that runs more than the write (`plain_write`). BC reads such a part again during these calls, and the runner
    /// does not give its reads (probe PR 2173 pages/parts/PartOpenOnMovedRecCalls.al, the same on each supported major:
    /// `OpenEdit_NoAsk_HostAction_ThenClose` `action` `2|P2;A;P2;...;P21;P2;P1;`, the runner `1|A;P1;...`;
    /// `OpenEdit_NoAsk_HostValidateUpdatesHost_ThenClose` `setvalue` `2|P2;P2;...;P21;P2;P1;`, the runner `1|P1;...`;
    /// `OpenEdit_NoAsk_HostValidateAsksPart_ThenClose` `2|U(V);P2;P2;...;P21;P2;P1;`, the runner `2|U(V);`;
    /// `OpenEdit_NoAsk_HostValidateMovesPart_ThenClose` `2|G4;`, the runner `4|G4;`), so the call refuses before it runs
    /// (review of runner PR 10543, round 5, HIGH 6 and 7). A built-in action runs no code of the page here: its close refuses
    /// (`after_open_calls_measured`).
    pub(super) fn refuse_code_call_on_moved_rec_tree(
        &self,
        st: &St,
        call: Option<TestCall>,
        control: Option<usize>,
    ) -> Result<(), Signal> {
        let runs_code = match call {
            Some(TestCall::Write(i)) => !self.plain_write(st, i),
            Some(TestCall::Other(PageMethod::Invoke)) => control.is_some(),
            _ => false,
        };
        let (root, _) = Self::tree_root(st);
        let moved = (root.borrow().parts.iter()).any(|(_, p)| {
            matches!(
                p.borrow().host_refill,
                HostRefill::Done(RefillFrom::MovedRec | RefillFrom::MovedRecHostMove)
            )
        });
        if runs_code && moved {
            return unsupported(
                "an action or a validated value on a page whose part opened on the row its OnOpenPage left Rec on (the part's reads then are not served)",
            );
        }
        Ok(())
    }

    /// The test's `call`, on a part of the page when `part`, on `control` of the page it was made on when it names one (a
    /// built-in action names none), as `after_open_calls_measured` counts it
    /// (`state/calls_after_open.rs`, kept by `pinned_shape.rs` as the calls happen): value reads read nothing (probe PR 2118:
    /// each step reads the host's and the part's field, and the logs show no read for them). A value typed into the page
    /// counts as `HostWrite` (on the page) or `PartWrite` (on a part) when it runs no code but the write (`plain_write`), as
    /// any other call otherwise.
    pub(super) fn after_open_call(
        part: bool,
        call: TestCall,
        control: Option<usize>,
        plain_write: bool,
    ) -> AfterOpenCall {
        use PageMethod::{Close, First, GoToKey, GoToRecord, Invoke, Last, Next, OK, Previous};
        match (part, call) {
            (_, TestCall::Read) => AfterOpenCall::Read,
            (_, TestCall::Other(m)) if Self::field_read(m) => AfterOpenCall::Read,
            (true, TestCall::Page(First | Last | Next | Previous)) => AfterOpenCall::PartMove,
            (true, TestCall::Page(GoToKey)) => AfterOpenCall::PartGoToKey,
            (false, TestCall::Page(First | Last | Next | Previous | GoToRecord)) => AfterOpenCall::HostMove,
            (false, TestCall::Page(GoToKey)) => AfterOpenCall::HostGoToKey,
            (false, TestCall::Page(Close)) => AfterOpenCall::Close,
            (false, TestCall::Page(OK)) => AfterOpenCall::HostOkAction,
            // A built-in action names no control of the page (`pinned_shape.rs` `note_test_call`).
            (false, TestCall::Other(Invoke)) if control.is_none() => AfterOpenCall::BuiltInInvoke,
            (false, TestCall::Write(_)) if plain_write => AfterOpenCall::HostWrite,
            (true, TestCall::Write(_)) if plain_write => AfterOpenCall::PartWrite,
            _ => AfterOpenCall::Other,
        }
    }
}

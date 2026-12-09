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
//! Served for those shapes only, under assumption `openedit-part-second-read` until the probes are pinned: the test's own
//! OpenEdit or OpenView of a top-level ListPlus or Card page with no extension or subscriber, whose only page trigger is
//! OnAfterGetRecord and whose only part is that ListPart, open on a stored row; the part's `Update` asked from the host's
//! first OnAfterGetRecord of the open read, nothing else asking a part's Update before the open ends, the host asking no
//! Update of its own and none waiting before the read. A part of `refill_part_shape` (OnFindRecord, OnNextRecord and
//! OnAfterGetRecord over a temporary table), with or without an OnOpenPage of its own (probe PR 2071), with one
//! `Update(false)`, one `Update(true)` or two `Update(false)` (`asks_measured`); a plain part whose OnOpenPage ends with
//! `Rec.FindFirst()`, on a ListPlus host, with one `Update(false)`. With the host's own `Update`, BC reads the find part
//! again, then the host, then the part a second time (probe PR 2071): refused. Every other shape keeps main's path (one
//! read).
//!
//! Entry points: `note_part_update_in_host_open_read` (by `pageops.rs` `ask_update_refresh`), `refill_part_asked_at_open`
//! (by `fn_controls.rs` `refresh_parts_then_fn_tail`).

use super::code_close_veto::TriggerKind;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::ids;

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
            // The page has no host: its own `Update` (review of runner PR 10509, H2: no cell measures a host that asks its own
            // Update at the open).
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
    /// the part whose `Update` the host's OnAfterGetRecord asked at the open read reads its rows a second time when the host,
    /// the asks and the part are a measured shape (see the module); `waiting`: the parts whose refresh was asked before the
    /// open read. Any other shape keeps main's path.
    pub(super) fn refill_part_asked_at_open(&mut self, st: &St, waiting: &[(usize, St)]) -> Result<(), Signal> {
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
        if !waiting.is_empty() || !part.borrow().refresh.asked() || !self.open_host_measured(st) {
            return Ok(());
        }
        // A find part reads the same second time with an OnOpenPage of its own, empty or leaving Rec on a row (probe PR 2071
        // `OpenEdit_ListPlus_PartEmptyOnOpenPage`, `OpenEdit_ListPlus_PartFindFirst`, `OpenView_CardHost_PartGetDay29`
        // `R30;F(=>)=Y:30;...`); which Which its first read asks is `open/first_row_which.rs`'s (runner PR 10506).
        let find_part = Self::asks_measured(&saves) && self.refill_part_shape(st, part_idx, &part);
        if host_own {
            if find_part {
                // The host's own Update (probe PR 2071 `OpenEdit_HostOwnUpdateAfterPart`, `..BeforePart`): BC reads the
                // part's row again with `OnFindRecord('=')`, runs the host's OnAfterGetRecord again and then reads the part
                // the second time without OnAfterGetRecord first. The runner does not serve that sequence.
                return unsupported(
                    "TestPage open of a host whose OnAfterGetRecord asks its own CurrPage.Update and its part's (BC reads the part again, then the host, then the part a second time; not served)",
                );
            }
            return Ok(());
        }
        if find_part {
            assume(Assumption::OpenEditPartSecondRead);
            // The refill leaves the part as after a host control's refill: the host's close reads the row it stands on and
            // its Next refills it (probe PR 2050 `OpenEdit_Open_PartReadsTwice` `close` `R30;`, `OpenEdit_PartNext_ReadsNothing`
            // `R31;`, `OpenEdit_TwoHostRows_HostNextRefillsThePart` `U(G);R30;F(=>)=Y:30;...`).
            return self.refill_part(&part);
        }
        if saves == [false] && self.plain_part_measured(st, part_idx, &part) {
            assume(Assumption::OpenEditPartSecondRead);
            // A part without OnFindRecord reads again as it opened, from its first row
            // (`OpenEdit_PlainPart_ReadsAgainFromFirstRow` `U(G);P1;...;P20;P1;P1;...;P20;P1;`, the close reads nothing).
            part.borrow_mut().refresh.cancel();
            return self.sync_part(st, part_idx, &part);
        }
        Ok(())
    }

    /// The plain part of probe PR 2050 (`PAG OR Plain Part`) on a ListPlus host: an unlinked ListPart over a temporary table
    /// (`unlinked_temp_list_part`) with OnAfterGetRecord and without OnFindRecord, OnNextRecord or OnAfterGetCurrRecord.
    fn plain_part_measured(&self, host: &St, part_idx: usize, part: &St) -> bool {
        let object = host.borrow().object as usize;
        self.engine().object_facts[object].page_type == Some(ir::PageType::ListPlus)
            && self.declares(part, "onaftergetrecord")
            && ["onfindrecord", "onnextrecord", "onaftergetcurrrecord"]
                .iter()
                .all(|t| !self.declares(part, t))
            && self.open_page_ends_on_find_first(part)
            && self.unlinked_temp_list_part(host, part_idx, part)
    }

    /// The part's OnOpenPage ends with `Rec.FindFirst();`, so it leaves Rec on the first row of its view, as `PAG OR Plain
    /// Part`'s does (review of runner PR 10509, H1). On another row the open read differs already: BC reads from it (probe PR
    /// 2071 `OpenEdit_ListPlus_PlainPartGetDay2` `O2;U(G);P2;...;P21;P2;P1;`), main from the first row.
    fn open_page_ends_on_find_first(&self, part: &St) -> bool {
        let engine = self.engine();
        let program = &engine.program;
        let object = part.borrow().object as usize;
        let o = &program.objects[object];
        let (Some(rec), Some(page)) = (o.rec_slot, o.page.as_ref()) else {
            return false;
        };
        let on_rec = |a: &ir::Arg| matches!(a, ir::Arg::Value(ir::Expr::Load(ir::Place::Global(g))) | ir::Arg::Ref(ir::Place::Global(g)) if *g == rec);
        let find_first = |s: &ir::Stmt| {
            matches!(s, ir::Stmt::Expr(ir::Expr::Builtin { id, receiver: Some(r), args, .. })
                if *id == ids::RECORD_FINDFIRST_1 && args.is_empty() && on_rec(r))
        };
        page.triggers.iter().any(|(name, r)| {
            name == "onopenpage"
                && super::pinned_shape::code_stmts(program, object, *r)
                    .last()
                    .is_some_and(|s| find_first(s))
        })
    }

    /// The hosts of the cells: opened by the test's own OpenEdit or OpenView and still as opened, a ListPlus or Card page with
    /// no extension or subscriber whose only page trigger is OnAfterGetRecord, on a stored row it holds no edit of; one host
    /// row or two (`OpenEdit_TwoHostRows_HostNextRefillsThePart`).
    fn open_host_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let h = st.borrow();
        matches!(
            engine.object_facts[object].page_type,
            Some(ir::PageType::ListPlus | ir::PageType::Card)
        ) && page.triggers.iter().all(|(name, _)| name == "onaftergetrecord")
            && self.declares(st, "onaftergetrecord")
            && self.unextended_unsubscribed(st)
            && page.ext_triggers.is_empty()
            && (h.test_open_edit() || h.test_open_view())
            && h.still_as_opened()
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.dirty
    }
}

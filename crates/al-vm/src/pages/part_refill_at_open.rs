//! A ListPart's `CurrPage.Update(false)` that its host's OnAfterGetRecord asked for while the host read its row at the open
//! of `TestPage.OpenEdit`: after the part's open read, the part reads its rows a second time, as after a host control's
//! OnValidate asked the same (`part_refill_from_host.rs` `refill_part`). Al-runner issue 10489: the runner read the part
//! once.
//!
//! Measured by corpus PR 2007 (pages/parts/PartRefillFromHostVariable.al, codeunit 69434 "PAG RH Refill Tests", the same
//! on BC 27.5, 28.5 and 29.0): `OpenEdit_Open_PartReadsTwice` logs the host's call (`U(G/0):0`), the part's open read
//! (`F(=><)=Y:30;R30;N(1)=1:31;...;R49;R30;N(-1)=-1:29;...;R10;`), then the row it stands on, `OnFindRecord('=>')` and the
//! same window again (`R30;F(=>)=Y:30;R30;...;R49;R30;...;R10;`). The controls read once, as main does:
//! `Page.RunModal(Id, Rec)` of the same host (`RunModal_LengthTenOnDayThirty_PartShowsNextStart` `open`), OpenEdit of a host
//! that also declares OnAfterGetCurrRecord (`OpenEdit_CurrHost_Open_PartReadsOnce` `U(G/0):0;HC;F(=><)=Y:30;...;R10;`) and a
//! host without OnAfterGetRecord (`RunModal_PlainHost_LengthTenOnDayThirty`); the file header notes that `TestPage.Trap`
//! with `Page.Run` reads once too.
//!
//! Served for the measured shape only, under assumption `openedit-part-second-read` until the probe is pinned: the test's own
//! OpenEdit of a top-level ListPlus page with no extension or subscriber, whose only page trigger is OnAfterGetRecord and
//! whose only part is that ListPart, open on the only row of its view; one `CurrPage.Update(false)` of the part, asked from the host's
//! first OnAfterGetRecord of the open read, nothing else asking a part's Update before the open ends and none waiting before
//! the read; the part of `refill_part_shape` (an unlinked ListPart over a temporary table with OnFindRecord, OnNextRecord
//! and OnAfterGetRecord, no OnAfterGetCurrRecord). Every other shape keeps main's path (one read). The second read leaves
//! the part as main's open read does: the host's close and its Next read as they do after an open read.
//!
//! Entry points: `note_part_update_in_host_open_read` (by `pageops.rs` `ask_update_refresh`), `refill_part_asked_at_open`
//! (by `fn_controls.rs` `refresh_parts_then_fn_tail`).

use super::code_close_veto::TriggerKind;
use super::part_refill_from_host::HostRefill;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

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
    /// the ask and the part are the measured shape (see the module); `waiting`: the parts whose refresh was asked before the
    /// open read. Any other shape keeps main's path.
    pub(super) fn refill_part_asked_at_open(&mut self, st: &St, waiting: &[(usize, St)]) -> Result<(), Signal> {
        let Some(asks) = st.borrow_mut().open_read_asks.take_from_host_read() else {
            return Ok(());
        };
        // One Update(false) (`OpenEdit_Open_PartReadsTwice`); Update(true) and more than one are not measured at the open.
        let [(part_idx, false)] = asks[..] else {
            return Ok(());
        };
        let part = {
            let h = st.borrow();
            match (&h.parts[..], h.hidden_parts.is_empty()) {
                ([(i, p)], true) if *i == part_idx => p.clone(),
                _ => return Ok(()),
            }
        };
        if !waiting.is_empty()
            || !part.borrow().refresh.asked()
            || !self.open_host_measured(st)?
            || !self.refill_part_shape(st, part_idx, &part)
        {
            return Ok(());
        }
        assume(Assumption::OpenEditPartSecondRead);
        self.refill_part(&part)?;
        // The cell measures the open only: the host's close and its Next read as after main's open read, not as after a
        // refill a host control asked (`read_refilled_parts_on_close`, `refill_part_after_host_next`).
        part.borrow_mut().host_refill = HostRefill::None;
        Ok(())
    }

    /// The host of `OpenEdit_Open_PartReadsTwice` (page 69432 "PAG RH Period Host"): opened by the test's own OpenEdit and
    /// still as opened, a ListPlus page with no extension or subscriber whose only page trigger is OnAfterGetRecord, on a
    /// stored row it holds no edit of, the only row of its view (one host row, `A`).
    fn open_host_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let shape = {
            let engine = self.engine();
            let object = st.borrow().object as usize;
            let page = page_of(&engine, st);
            let h = st.borrow();
            engine.object_facts[object].page_type == Some(ir::PageType::ListPlus)
                && page.triggers.iter().all(|(name, _)| name == "onaftergetrecord")
                && self.declares(st, "onaftergetrecord")
                && self.unextended_unsubscribed(st)
                && page.ext_triggers.is_empty()
                && h.test_open_edit()
                && h.still_as_opened()
                && h.cursor == Cursor::Row
                && !h.draft
                && !h.dirty
        };
        Ok(shape && self.view_row_count(st)? == 1)
    }
}

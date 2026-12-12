//! A stored ListPart linked by fields that opened on the row its OnOpenPage left Rec on (`open/part_rec_row.rs`
//! `open_part_on_moved_rec`, al-runner issue 10534), on a ListPlus host whose OnAfterGetRecord asks the part's `Update(false)`,
//! when the host's `Next` and then its `Previous` or `First` come back to the row the part opened on. Probe PR 2186
//! (pages/parts/PartOpenMovedRecCodeCalls.al, codeunit 97619 "LT PE Call Tests", the same on 27.5, 28.5 and 29.0)
//! measured it: the part reads the rows of that row's link from the last to the first and stands on the last
//! (`OpenEdit_LinkedAsk_HostNextThenPrevious_ThenClose` `hostprevious` `Yes|A|15|U(G);P15;P14;P13;P12;P11;`,
//! `OpenEdit_LinkedAsk_HostNextThenFirst_ThenClose` `hostfirst` the same), and the host's close reads that row (`close` `P15;`).
//! The Next before reads as main reads it (`hostnext` `Yes|B|21|U(G);P21;...;P25;P21;`), and so does a Last
//! (`OpenEdit_LinkedAsk_HostLast_ThenClose` `Yes|C||U(G);`, `close` empty). Under assumption `plain-part-get-later-row`; any other
//! host, part or call takes main's path.

use super::part_refill_from_host::{HostRefill, RefillFrom};
use super::pinned_shape::{self, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The move of `host` that comes back to the row the part opened on reads the part this way (see the module text): the
    /// part the host's read asked is the host's only one, stored, linked by fields alone, a ListPart without OnAfterGetCurrRecord
    /// that opened on a later row, and the test's calls so far are the host's `Next` and this `Previous` or `First`.
    pub(super) fn moved_rec_linked_return(&self, host: &St, control: usize, part: &St) -> bool {
        let engine = self.engine();
        let linked_by_fields = page_of(&engine, host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| {
                l.view.is_none()
                    && l.provider.is_none()
                    && !l.entries.is_empty()
                    && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
            });
        let list_part = matches!(
            &engine.object_facts[part.borrow().object as usize].page_type,
            Some(al_ir::PageType::Other(t)) if t == "listpart"
        );
        let h = host.borrow();
        // Value reads between the moves are no calls that change what the part reads.
        let moves: Vec<&pinned_shape::TreeCall> = h.tree_calls.iter().filter(|c| c.call != TestCall::Read).collect();
        let calls_measured = matches!(
            moves.as_slice(),
            [a, b] if a.part.is_none()
                && a.call == TestCall::Page(PageMethod::Next)
                && !a.no
                && b.part.is_none()
                && matches!(b.call, TestCall::Page(PageMethod::Previous | PageMethod::First))
                && !b.no
        ) && h.calls_after_open.moves().is_some_and(|m| m.only_host_moves(2));
        let p = part.borrow();
        linked_by_fields
            && list_part
            && calls_measured
            && h.host.is_none()
            && h.test_open_edit()
            && self.engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::ListPlus)
            && h.parts.len() == 1
            && h.hidden_parts.is_empty()
            && !p.draft
            && p.part_opened_on_moved_rec.is_some()
            && p.refresh.asked()
            && !self.page_rec(part).borrow().temporary
            && !self.declares_or_ext_declares(part, "onaftergetcurrrecord")
    }

    /// The part reads the rows of its link from the last to the first and stands on the last, unread again; its host's close
    /// reads that row (`moved_rec_linked_return`).
    pub(super) fn load_moved_rec_linked_return(&mut self, part: &St) -> Result<(), Signal> {
        assume(Assumption::PlainPartGetLaterRow);
        let rec = self.page_rec(part);
        let rows = self.view_rows(&rec, Self::WINDOW + 1)?;
        let Some(last) = rows.last().filter(|_| rows.len() <= Self::WINDOW) else {
            return unsupported("a part that comes back to its row of more rows than a window (not pinned)");
        };
        let mut held = Vec::new();
        for r in rows.iter().rev() {
            held.push(self.read_refilled_row(part, &rec, r)?);
        }
        held.reverse();
        rec.borrow_mut().fields = last.clone().into();
        let mut s = part.borrow_mut();
        s.window = held;
        s.window_from_start = true;
        s.window_eof = true;
        s.window_whole = true;
        s.cursor = Cursor::Row;
        s.host_refill = HostRefill::Done(RefillFrom::MovedRec);
        Ok(())
    }
}

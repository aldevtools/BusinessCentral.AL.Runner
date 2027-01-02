//! A stored ListPart linked by fields that opened on the row its OnOpenPage left Rec on (`open/part_rec_row.rs`
//! `open_part_on_moved_rec`, al-runner issue 10534), on a ListPlus host whose OnAfterGetRecord asks the part's
//! `Update(false)`, when the host's `Next` and then its `Previous` or `First` come back to the row the part opened on.
//! Probe PR 2186 (pages/parts/PartOpenMovedRecCodeCalls.al, codeunit 97619 "LT PE Call Tests", the same on 27.5, 28.5
//! and 29.0) measured it: the part reads the rows of that row's link from the last to the first and stands on the last
//! (`OpenEdit_LinkedAsk_HostNextThenPrevious_ThenClose` `hostprevious` `Yes|A|15|U(G);P15;P14;P13;P12;P11;`,
//! `OpenEdit_LinkedAsk_HostNextThenFirst_ThenClose` `hostfirst` the same), and the host's close reads that row (`close`
//! `P15;`). The Next before reads as main reads it (`hostnext` `Yes|B|21|U(G);P21;...;P25;P21;`), and so does a Last
//! (`OpenEdit_LinkedAsk_HostLast_ThenClose` `Yes|C||U(G);`, `close` empty). The same with 3 or 8 lines of each host row
//! and the part on the second or the seventh line (probe PR 2239 pages/parts/PartOpenMovedRecPositions.al
//! `OpenEdit_LinkedAsk_Lines3_Part2_NextThenPrevious` `hostprevious` `Yes|A|13|U(G);P13;P12;P11;`, `close` `P13;`;
//! `..._Lines8_Part2_...` and `..._Lines8_Part7_...` `Yes|A|18|U(G);P18;...;P11;`, `close` `P18;`): the rule does not
//! depend on the count or the line, only on the part holding all the lines of its link (nothing unread beyond its
//! edges). Under assumption `plain-part-get-later-row`; any other host, part or call takes main's path.

use super::part_refill_from_host::{AsksInHostCall, HostRefill, RefillFrom};
use super::pinned_shape::{self, TestCall};
use super::state::row_block::{exceeds_a_load, load_size};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The move of `host` that comes back to the row the part opened on reads the part this way (see the module text),
    /// when the cell's facts all hold, told before the part reads: the rows of its link, `Some(rows)`. The part the
    /// host's read asked is the host's only one, stored, linked by fields alone, a ListPart without
    /// OnAfterGetCurrRecord that opened on a later row; the test's calls so far are the host's `Next` and this
    /// `Previous` or `First`; the link is the one it opened with, on the host's first row (the host is back on the row
    /// the part opened on, which the cells made its first); the rows of that link are all held in a window (at most
    /// `WINDOW`) and the part opened on one of them other than the first; the Next before landed on a row with as many
    /// lines (the part still holds them). Probe PR 2186 `PartOpenMovedRecCodeCalls.al` cell E8: lines 11 to 15 of A,
    /// the part opened on line 12, lines 21 to 25 of B; probe PR 2239 `PartOpenMovedRecPositions.al`: 3 and 8 lines,
    /// the part on the second or the seventh. A link of more lines than a window, or a part that opened on the first
    /// line, takes main's path.
    pub(super) fn moved_rec_linked_return(
        &mut self,
        host: &St,
        control: usize,
        part: &St,
    ) -> Result<Option<Vec<Vec<Value>>>, Signal> {
        let engine = self.engine();
        let linked_by_fields = self.linked_by_fields(host, control);
        let list_part = engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart";
        let shape = {
            let h = host.borrow();
            // Value reads between the moves are no calls that change what the part reads.
            let moves: Vec<&pinned_shape::TreeCall> =
                h.tree_calls.iter().filter(|c| c.call != TestCall::Read).collect();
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
                && p.refresh.asked()
                && !self.page_rec(part).borrow().temporary
                && !self.declares_or_ext_declares(part, "onaftergetcurrrecord")
        };
        let Some(opened) = part.borrow().part_opened_on_moved_rec.clone().filter(|_| shape) else {
            return Ok(None);
        };
        let rec = self.page_rec(part);
        let host_rec = self.page_rec(host);
        if !Self::same_view(&rec.borrow(), &opened.view) || !self.on_first_row_of_view(&host_rec)? {
            return Ok(None);
        }
        let rows = self.view_rows(&rec, load_size() + 1)?;
        let table = self.table(&rec)?;
        let at = rows
            .iter()
            .position(|r| Self::same_key(&table.primary_key(r), &opened.key));
        let held = part.borrow().window.len();
        Ok((rows.len() == held && !exceeds_a_load(rows.len()) && at.is_some_and(|at| at > 0)).then_some(rows))
    }

    /// The part control `control` of `host` is linked by fields alone: no view, no provider, every entry a field of the
    /// host.
    fn linked_by_fields(&self, host: &St, control: usize) -> bool {
        page_of(&self.engine(), host).controls[control]
            .part_link
            .as_ref()
            .is_some_and(|l| {
                l.view.is_none()
                    && l.provider.is_none()
                    && !l.entries.is_empty()
                    && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
            })
    }

    /// The host's read of a GoToRecord asked the part's `Update(false)` once (`asks`), and the part reads again on the
    /// row its OnOpenPage left Rec on before the host's next read of that move, as at the open; the host's last read of
    /// the move leaves it to main's refresh for the new row. Probe PR 2173 `PartOpenOnMovedRecCalls.al`, the same on
    /// each supported major: `OpenEdit_Linked_UpdateFalse_HostGoToRecordB_ThenClose` `gotorecord`
    /// `Yes|B|21|U(G);P12;P12;P13;P14;P15;P12;P11;U(G);P21;P22;P23;P24;P25;P21;`, `close` empty. The cell: a Document
    /// host the test's OpenEdit opened, whose only part is a stored ListPart linked by fields alone, in the primary key
    /// ascending without OnAfterGetCurrRecord, on the second of the 5 lines of the link it opened with (the window it
    /// holds), the GoToRecord the only call since the open but value reads. Any other host, part, ask or call takes
    /// main's path.
    pub(super) fn moved_rec_linked_asks_between_reads(
        &self,
        host: &St,
        control: usize,
        part: &St,
        asks: &[bool],
    ) -> bool {
        let (document, one_part) = {
            let h = host.borrow();
            (
                h.host.is_none()
                    && h.test_open_edit()
                    && self.engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::Document),
                h.parts.len() == 1 && h.hidden_parts.is_empty(),
            )
        };
        let list_part = self.engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart";
        let second_of_five = {
            let p = part.borrow();
            let on = (p.part_opened_on_moved_rec.as_ref())
                .and_then(|o| p.window.iter().position(|w| Self::same_key(&w.key, &o.key)));
            p.window.len() == 5 && on == Some(1)
        };
        asks == [false]
            && document
            && one_part
            && list_part
            && self.linked_by_fields(host, control)
            && Self::moved_rec_one_host_move(host, PageMethod::GoToRecord)
            && !self.page_rec(part).borrow().temporary
            && Self::in_primary_key_ascending(&self.page_rec(part).borrow())
            && !self.declares_or_ext_declares(part, "onaftergetcurrrecord")
            && second_of_five
    }

    /// The part reads the rows of its link `rows` from the last to the first and stands on the last, unread again; its
    /// host's close reads that row (`moved_rec_linked_return`).
    pub(super) fn load_moved_rec_linked_return(&mut self, part: &St, rows: Vec<Vec<Value>>) -> Result<(), Signal> {
        assume(Assumption::PlainPartGetLaterRow);
        let rec = self.page_rec(part);
        let mut held = Vec::new();
        for r in rows.iter().rev() {
            held.push(self.read_refilled_row(part, &rec, r)?);
        }
        held.reverse();
        if let Some(last) = rows.last() {
            rec.borrow_mut().fields = last.clone().into();
        }
        let mut s = part.borrow_mut();
        s.window.set_rows(held);
        s.window.from_start = true;
        s.window.eof = true;
        s.window.whole = true;
        s.cursor = Cursor::Row;
        s.host_refill = HostRefill::Done(RefillFrom::MovedRec, AsksInHostCall::default());
        Ok(())
    }
}

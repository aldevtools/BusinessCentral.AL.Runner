//! The row the server-side Rec of a list page stands on while the test client moves over rows it already holds.
//!
//! A `Next` of a list or list part whose only read trigger is OnAfterGetRecord runs no trigger, and a `Page` variable that holds the
//! page keeps answering for the row the page last read: the held sender of a page extension's event still reads `First` after
//! two `Next` on a list and `Line A` after `Next` on a list part (corpus:"LT PES Page Extension Sender"/List_SenderPerRow
//! List_SenderPerRow `held base after next`, corpus:"LT PES Page Extension Sender"/Document_HeaderAndLinesSenders `held lines after next`). A trigger the page
//! runs afterwards reads the row again (`page_call` clears the lag), and so do the rows a refresh loads. The runtime keeps its own
//! Rec on the moved row; only a procedure called through a `Page` variable sees the row the server still has. Other moves and
//! other reads of the held page are not pinned and are not lagged.
//!
//! The row a list page's server-side Rec keeps while the test client moves with `Next` over rows it
//! holds and no read trigger runs (al-runner issue 6924; corpus:"LT PES Page Extension Sender" List_SenderPerRow,
//! Document_HeaderAndLinesSenders): a procedure called through a held `Page` variable reads that row.
//! Entry points: `page_move_noting_server_row` (called by the move), `enter_server_row` (by
//! `call_site`); `page_call` clears the lag.

use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// `page_move_inner`, noting the row the server keeps when a `Next` ran no trigger, and the row such a `Next` moved onto
    /// (`note_next_held_row`; a `Next` that stayed where it was, or that wrote to the database since `writes`, the write mark
    /// `page_move` took before it left the row, notes none).
    pub(super) fn page_move_noting_server_row(
        &mut self,
        st: &St,
        how: PageMethod,
        writes: (i64, u64),
    ) -> Result<bool, Signal> {
        st.borrow_mut().next_held_row = None;
        let lagging = how == PageMethod::Next
            && st.borrow().server_lag.is_none()
            && st.borrow().instance.is_some()
            && self.has_source(st)
            && self.is_list(st)
            && self.only_after_get_record(st);
        if lagging {
            let before = self.page_rec(st).borrow().fields.clone();
            st.borrow_mut().server_lag = Some(before.into_vec());
        }
        // A trigger that runs during the move clears the lag (`page_call`).
        let moved = self.page_move_inner(st, how)?;
        // Last passes the new line before it settles on the last row, on a part too, where the line itself is not landed on.
        if moved && how == PageMethod::Last && st.borrow().new_line {
            st.borrow_mut().agr_row_left = true;
        }
        if lagging && moved && self.write_mark() == writes {
            self.note_next_held_row(st)?;
        }
        Ok(moved)
    }

    /// Whether OnAfterGetRecord, in the page or an extension, is the only read trigger the page and its extensions declare.
    fn only_after_get_record(&self, st: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let names = page
            .triggers
            .iter()
            .map(|(n, _)| n.as_str())
            .chain(page.ext_triggers.iter().map(|(n, _, _)| n.as_str()));
        let (mut agr, mut other) = (false, false);
        for n in names {
            match n {
                "onaftergetrecord" => agr = true,
                "onaftergetcurrrecord" | "onfindrecord" | "onnextrecord" => other = true,
                _ => {}
            }
        }
        agr && !other
    }

    /// A procedure is called through a `Page` variable: puts the server's row into the page's Rec for the call. Returns the Rec
    /// and the fields to put back afterwards.
    pub(crate) fn enter_server_row(&mut self, st: &St) -> Option<(Rec, Vec<Value>)> {
        // A call through a `Page` variable ends the shape `next_held_row_read` reads in.
        st.borrow_mut().next_held_row = None;
        let lag = st.borrow().server_lag.clone()?;
        st.borrow().instance.as_ref()?;
        let object = st.borrow().object as usize;
        self.engine.program.objects[object].rec_slot?;
        let rec = self.page_rec(st);
        let now = std::mem::replace(&mut rec.borrow_mut().fields, lag.into());
        Some((rec, now.into_vec()))
    }
}

//! The fill of a page that stands on a row it opened on or a filter took it to (`FilterLine::opened`): it counts the rows
//! around that row, asks `read_rule.rs` which rows BC reads, and reads those. Entry points: `opened_filter_reads` (by
//! `long_view_filtered_again`), `opened_action_reads` (by `long_view_read_again`) and `opened_fill` (by both).

use super::read_rule::{count_above_at_action, Reads, Refresh};
use super::*;

impl FilterLine {
    /// Its fills follow `read_rule.rs`.
    pub(super) fn fills_by_read_rule(&self) -> bool {
        self.opened && self.on_row() && !self.back_from_line
    }
}

impl Session {
    /// What a filter reads around the row it leaves the page on, `view.at`. `before`: the filters of the view the page left,
    /// where Rec still holds the row it stood on. `None`: no cell.
    pub(super) fn opened_filter_reads(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        before: &[FieldFilter],
        view: &ClientView,
    ) -> Result<Option<Reads>, Signal> {
        let mut left = self.page_rec(st).borrow().clone();
        left.filters = before.to_vec().into();
        let left = Rc::new(RefCell::new(left));
        // A view that was left empty held no row to count from. No cell then for more than one load from the row on; up to
        // one load the rule holds (corpus PR 3115, "LT ORB Tests": `F5_8_NoGet`).
        if view.rows.len() - view.at > load_size() && self.view_rows(&left, 1)?.is_empty() {
            return Ok(None);
        }
        // What the page read before this fill: the rows of its open, of each GoToKey and of earlier fills. A page on a row
        // that fewer rows than a load follow has read them, also where `eof` does not say so (a short view).
        line.held_end |= st.borrow().window.has_read_end()
            || self.rows_from(&left, 1, load_size() + 1)?.len() <= load_size();
        // The count holds the row itself.
        let above_before = self.rows_from(&left, -1, load_size() + 1)?.len().saturating_sub(1);
        line.above_before = Some(above_before);
        Ok(Some(self.reads_around(st, view, above_before, line.held_end)))
    }

    /// The same for the refresh after an action, which repeats the count above of the filter before it
    /// (`count_above_at_action`). `deleted`: the action deleted the row the page stood on; no cell has more than one load above
    /// or below then.
    pub(super) fn opened_action_reads(
        &self,
        st: &St,
        line: &mut FilterLine,
        view: &ClientView,
        deleted: bool,
    ) -> Reads {
        line.held_end |= st.borrow().window.has_read_end();
        let above_before = count_above_at_action(line.above_before, load_size());
        self.reads_around(st, view, above_before, line.held_end && !deleted)
    }

    fn reads_around(&self, st: &St, view: &ClientView, above_before: usize, held: bool) -> Reads {
        // `view` holds enough rows on both sides for every answer of the rule.
        Refresh {
            above: view.at,
            after: view.rows.len() - view.at - 1,
            above_before,
            held,
            can_insert: !self.page_property_is(st, "InsertAllowed", "false"),
            load: load_size(),
        }
        .reads()
    }

    /// A List a GoToKey moved to a row with a full load above it, whose filter drops that row (`!kept`) after the page held
    /// its view to the end: BC reads more after the filter than the rule names, so the page keeps main's refusal. No pin
    /// serves it. With less than a load above, the rule holds (corpus PR 3115, "LT ORS Tests": on the opened row).
    pub(super) fn left_row_keeps_main(&self, st: &St, line: &FilterLine, kept: bool) -> bool {
        !kept
            && line.held_end
            && line.above_before.is_some_and(|n| n >= load_size())
            && self.page_property_is(st, "PageType", "List")
            && st.borrow().tree_calls.iter().any(|c| c.call == TestCall::Page(PageMethod::GoToKey))
    }

    /// The page reads those rows, in that order, and holds them.
    pub(super) fn opened_fill(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        view: &mut ClientView,
        reads: &Reads,
    ) -> Result<(), Signal> {
        let at = view.at;
        let (mut top, mut last) = (at, at);
        for i in reads.rows.iter().filter_map(|&place| at.checked_add_signed(place)) {
            view.held[i] = Some(self.client_read(st, line, &view.rows[i])?);
            (top, last) = (top.min(i), last.max(i));
        }
        if reads.ends_on_one_row {
            line.server = Some(view.keys[at].clone());
        }
        line.load_above = false;
        // `view` holds at most two loads from the row on.
        let to_end = last + 1 == view.rows.len() && last + 1 - at < 2 * load_size();
        line.held_end |= to_end;
        Self::client_holds(st, line, view, (top, last), to_end);
        Ok(())
    }
}

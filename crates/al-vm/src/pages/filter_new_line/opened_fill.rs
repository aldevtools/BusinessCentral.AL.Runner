//! The fill of a page that stands on a row it opened on or a filter took it to (`FilterLine::opened`): it counts the rows
//! around that row, asks `read_rule.rs` which rows BC reads, and reads those. Entry points: `opened_filter_reads` (by
//! `long_view_filtered_again`), `opened_action_reads` (by `long_view_read_again`) and `opened_fill` (by both).

use super::read_rule::{Reads, Refresh};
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
        // Both counts hold the row itself.
        let after = self.rows_from(&left, 1, load_size() + 1)?.len();
        line.held_end |= after <= load_size();
        line.above_before = self.rows_from(&left, -1, load_size() + 1)?.len().saturating_sub(1);
        Ok(self.reads_around(st, line, view, line.held_end))
    }

    /// The same for the refresh after an action, which repeats the count above of the filter before it. `deleted`: the action
    /// deleted the row the page stood on; no cell has more than one load above or below then.
    pub(super) fn opened_action_reads(
        &self,
        st: &St,
        line: &mut FilterLine,
        view: &ClientView,
        deleted: bool,
    ) -> Option<Reads> {
        line.held_end |= view.rows.len() - view.at <= load_size();
        if line.above_before == 0 {
            line.above_before = load_size();
        }
        self.reads_around(st, line, view, line.held_end && !deleted)
    }

    fn reads_around(&self, st: &St, line: &FilterLine, view: &ClientView, held: bool) -> Option<Reads> {
        // `view` holds enough rows on both sides for every answer of the rule.
        let rule = Refresh {
            above: view.at,
            after: view.rows.len() - view.at - 1,
            above_before: line.above_before,
            held,
            can_insert: !self.page_property_is(st, "InsertAllowed", "false"),
            load: load_size(),
        };
        if !Self::went_to_two_keys(st) {
            return rule.reads();
        }
        // The rule is not measured after two GoToKey calls. One cell is served there: the modal Worksheet with all three
        // triggers that held more than one load, to the end of its view, loads to that end again (corpus PR 3115,
        // "LT ORB Tests": `F3_W_G30_G1`).
        let held_to_end = {
            let s = st.borrow();
            s.window.eof && s.window.holds_over_a_load()
        };
        (held_to_end && rule.after + 1 < 2 * load_size() && self.is_sheet_with_line(st))
            .then(|| Refresh { held: true, ..rule }.reads())
            .flatten()
    }

    /// Without a cell only a page of `value_changes` has an answer for every view: two loads above (corpus PR 3099). Not
    /// after two GoToKey calls, where the page keeps main's answer.
    pub(super) fn two_loads_without_cell(st: &St, line: &FilterLine) -> bool {
        line.value_changes && !Self::went_to_two_keys(st)
    }

    /// The test called GoToKey more than once on the page.
    fn went_to_two_keys(st: &St) -> bool {
        Self::keys_gone_to(st) > 1
    }

    fn keys_gone_to(st: &St) -> usize {
        let s = st.borrow();
        let goes = s.tree_calls.iter().map(|c| c.call);
        goes.filter(|c| *c == TestCall::Page(PageMethod::GoToKey)).count()
    }

    /// A List a GoToKey moved to a row with a full load above it, whose filter drops that row (`!kept`) after the page held
    /// its view to the end: BC reads more after the filter than the rule names, so the page keeps main's refusal. No pin
    /// serves it. With less than a load above, the rule holds (corpus PR 3115, "LT ORS Tests": on the opened row).
    pub(super) fn left_row_keeps_main(&self, st: &St, line: &FilterLine, kept: bool) -> bool {
        !kept
            && line.held_end
            && line.above_before >= load_size()
            && self.page_property_is(st, "PageType", "List")
            && Self::keys_gone_to(st) > 0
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
        Self::client_holds(st, line, view, (top, last), to_end);
        Ok(())
    }
}

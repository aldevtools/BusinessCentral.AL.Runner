//! The fill of a page that stands on a row it opened on or a filter took it to (`FilterLine::opened`): it counts the rows
//! around that row, asks `read_rule.rs` which rows BC reads, and reads those. Entry points: `opened_filter_reads` (by
//! `long_view_filtered_again`), `opened_action_reads` (by `long_view_read_again`) and `opened_fill` (by both).

use super::read_rule::{Reads, Refresh, count_above_at_action};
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
        // The count holds the row itself.
        let above_before = self.rows_from(&left, -1, load_size() + 1)?.len().saturating_sub(1);
        let Some(shown) = self.end_was_shown(st, &left)? else {
            return Ok(None);
        };
        line.held_end |= shown;
        line.above_before = Some(above_before);
        Ok(Some(self.reads_around(st, view, above_before, line.held_end)))
    }

    /// Whether a read of the page has shown it the end of the view `left`, which it leaves (`Refresh::held`). A load that
    /// ends short shows it. A full load shows it only in a fill (cell `Rn.U.P.21.19.FA`), not in a GoToKey, also when its
    /// last row is the last of the view. The fill settles that when it ends (`note_end_at_full_open`). `None`: a row
    /// follows its last one now and did not then, or the other way round, after a write between the fill and the filter.
    /// No cell has that with a row before the filter, so the page keeps the answer without these rules.
    fn end_was_shown(&mut self, st: &St, left: &Rec) -> Result<Option<bool>, Signal> {
        let last = st.borrow().window.last_of_a_full_fill().map(|w| w.stored.clone());
        let Some(last) = last else {
            return Ok(Some(st.borrow().window.end_was_shown()));
        };
        let probe = Rc::new(RefCell::new(left.borrow().clone()));
        probe.borrow_mut().fields = last.into();
        let followed = self.rows_from(&probe, 1, 2)?.len() == 2;
        let settled = st.borrow().window.followed_at_fill();
        Ok(settled.is_none_or(|s| s == followed).then_some(!followed))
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
        line.held_end |= st.borrow().window.end_was_shown();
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

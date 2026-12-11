//! Host moves on a top-level host whose page code and parts are the measured ones (al-runner issue 10448; probe
//! testpage/parts/FirstStayParts.al, corpus pull request 2005, merged, not pinned yet; through the assumption
//! `host-move-unlinked-parts-keep`). Four rules, each gated to its cells, and the predicates `open_new_parts.rs` shares:
//! - the host's GoToKey and Filter.SetFilter on a List or Card host opened with OpenView: a part without a link keeps its
//!   row and runs nothing, a part linked by field terms reads as after a Next or a Previous, a GoToKey that stays reads no
//!   part (cells 10-13);
//! - a part's own GoToKey or GoToRecord onto its second row reads it as its Last does (cells 84, 85, 89, 90);
//! - the wide hosts' moves: a const-linked part reads nothing, a part sorted descending by its own view reads in the other
//!   order, a one-row part reads twice on the move back (cells 28-29);
//! - a Worksheet opened with OpenView gets its new line for the two calls the cells measure with it, and the Next onto it
//!   reads every part (`lend_view_line`; cells 32, 35);
//! - and the shared predicates: the cells' part controls (`measured_part_controls`, also used by `open_new_parts.rs`), host code
//!   (`cells_host_code`), link kind (`link_kind`) and sort (`sorted_by_primary_key`).
//!
//! Every other shape runs as main did. Entry points: `quiet_parts` (from `test_page_op`), `quiet_parts_key_before_filter`
//! and `quiet_parts_after_set_filter` (from `filter.rs`), `part_go_to_key_held` (from `rows.rs`), `const_link_part_keeps` and
//! `part_reads_reversed` (from `parts.rs`), `one_row_read_twice` (from `read_backwards.rs`), `lend_view_line` and `end_view_line_step` (from
//! `dirty_step.rs`) and `worksheet_view_next_reads_every_part` (from `list_factbox_new_line.rs`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use al_ir::PageType;

/// How the parts of a measured host read after its GoToKey or SetFilter.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum QuietParts {
    /// No part reads: a GoToKey onto the row the host stands on (FSP_List_GoToKeyFirst `gotokey1 log` empty; on the Card host
    /// only the host reads, FSP_Card_GoToKeyFirst `gotokey1 log` `H.AGR1;H.AGCR1;`).
    None,
    /// Only the parts linked by field terms read, from their first row (`backward` false) or their last (`backward` true).
    Linked { backward: bool },
}

impl Session {
    /// After the host's GoToKey from the row `before` (`waiting`: the parts whose refresh waited before it): in a measured shape
    /// the parts read as measured and this returns true; otherwise it reads nothing and returns false (main's way).
    pub(super) fn quiet_parts(
        &mut self,
        st: &St,
        before: Option<&super::first_last_stays::RowBefore>,
        waiting: &[(usize, St)],
    ) -> Result<bool, Signal> {
        let Some(before) = before else {
            return Ok(false);
        };
        if !waiting.is_empty() {
            return Ok(false);
        }
        let name = PageMethod::GoToKey;
        match self.quiet_parts_after_go_to_key(st, &before.key)? {
            None => Ok(false),
            Some(QuietParts::None) => Ok(true),
            Some(QuietParts::Linked { backward }) => {
                self.during_host_move(HostMove::moved(name), |s| s.sync_parts_after_move(st, backward))?;
                Ok(true)
            }
        }
    }

    /// The host's key before a `Filter.SetFilter` that `quiet_parts_after_set_filter` may serve, or `None`.
    pub(super) fn quiet_parts_key_before_filter(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let candidate = {
            let s = st.borrow();
            s.host.is_none() && !s.parts.is_empty() && s.open && s.cursor == Cursor::Row && !s.draft
        };
        if !candidate || !self.has_source(st) {
            return Ok(None);
        }
        Ok(Some(self.row_key(&self.page_rec(st))?))
    }

    /// The parts' reads after the host's GoToKey from the row `before` (its key) when the shape is measured, else `None` (main's
    /// way). The GoToKey is the host's first call and stays on its row, or follows one GoToKey and one First and moves to a
    /// later row (FSP_*_GoToKeyFirst `gotokey1 log`, `gotokey2 log`).
    pub(super) fn quiet_parts_after_go_to_key(
        &mut self,
        st: &St,
        before: &[Value],
    ) -> Result<Option<QuietParts>, Signal> {
        let calls = Self::calls_before(st, PageMethod::GoToKey);
        let first_call = matches!(&calls, Some(c) if c.is_empty());
        // The GoToKey before the First was served (the cells' first GoToKey stays on the row).
        let after_go_to_key_first = matches!(
            &calls,
            Some(c) if c[..] == [TestCall::Page(PageMethod::GoToKey), TestCall::Page(PageMethod::First)]
        ) && st.borrow().quiet_moves_served == 1;
        if !(first_call || after_go_to_key_first) || !self.quiet_parts_shape(st)? {
            return Ok(None);
        }
        let now = self.row_key(&self.page_rec(st))?;
        let answer = if Self::same_key(&now, before) {
            // FSP_List_GoToKeyFirst, FSP_Card_GoToKeyFirst `gotokey1 log`: the host's first call, from its first row.
            first_call.then_some(QuietParts::None)
        } else {
            // `gotokey2 log`: after GoToKey and First, from row 1 to row 2, the first two rows of the view,
            // `L.AGR21;L.AGR22;L.AGR21;L.AGR21;L.AGCR21;`, the order of a Next. A first-call GoToKey onto another row, and one
            // onto a row further on, are not measured.
            (after_go_to_key_first && self.first_two_rows_are(st, false, before, &now)?)
                .then_some(QuietParts::Linked { backward: false })
        };
        if answer.is_some() {
            self.quiet_move_served(st);
        }
        Ok(answer)
    }

    /// The parts' reads after the host's `Filter.SetFilter` from the row `before` when the shape is measured, else `None`. The
    /// SetFilter is the host's first call and leaves one row, after the old one, which leaves the view (FSP_*_FilterFirst
    /// `filter log`: to row 2, the order of a Next), or follows one SetFilter and one First and clears every filter, which lands
    /// on a row before the old one (`clear log`: back to row 1, the order of a Previous).
    pub(super) fn quiet_parts_after_set_filter(
        &mut self,
        st: &St,
        before: &[Value],
    ) -> Result<Option<QuietParts>, Signal> {
        let set_filter = TestCall::Other(PageMethod::SetFilter);
        let backward = match Self::calls_before(st, PageMethod::SetFilter) {
            Some(c) if c.is_empty() => false,
            Some(c)
                if c[..] == [set_filter, TestCall::Page(PageMethod::First)] && st.borrow().quiet_moves_served == 1 =>
            {
                true
            }
            _ => return Ok(None),
        };
        if !self.quiet_parts_shape(st)? {
            return Ok(None);
        }
        let now = self.row_key(&self.page_rec(st))?;
        // The cells' rows: from row 1 to row 2 and back, the first two rows of the view without its filters.
        let measured = match backward {
            false => {
                !self.gate_read(|s| s.view_holds(st, before))?
                    && self.gate_read(|s| s.view_row_count(st))? == 1
                    && self.first_two_rows_are(st, true, before, &now)?
            }
            true => {
                let cleared = {
                    let rec = self.page_rec(st);
                    let r = rec.borrow();
                    r.filters.is_empty() && !r.marked_only
                };
                cleared && self.first_two_rows_are(st, false, &now, before)?
            }
        };
        if !measured {
            return Ok(None);
        }
        self.quiet_move_served(st);
        Ok(Some(QuietParts::Linked { backward }))
    }

    /// The host's GoToKey or SetFilter was served as the cells measure it: `first_last_stays.rs` measures the First after it
    /// only when each such call before it was (`PageState::quiet_moves_served`).
    fn quiet_move_served(&mut self, st: &St) {
        assume(Assumption::HostMoveUnlinkedPartsKeep);
        let mut s = st.borrow_mut();
        s.quiet_moves_served = s.quiet_moves_served.saturating_add(1);
    }

    /// A GoToKey or GoToRecord (`want`) of part `st` of a measured host (`quiet_parts_shape`) from the first of its two rows onto
    /// the second: it reads that row as its Last does, OnAfterGetRecord twice and OnAfterGetCurrRecord there (FSP_List_PartGoToKeyFirst,
    /// FSP_List_PartGoToRecFirst, FSP_Card_PartGoToKeyFirst, FSP_Card_PartGoToRecFirst `move log` `L.AGR12;L.AGR12;L.AGCR12;
    /// U.AGR2;U.AGR2;U.AGCR2;`, as FSP_List_PartLastFirst), and answers Yes. `None` for any other shape (main's scan).
    pub(super) fn part_go_to_key_held(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(None);
        };
        let part_shape = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.stale && s.window_from_start && s.window.len() == 2
        };
        if !part_shape
            || host.borrow().host.is_some()
            || !self.declares(st, "onaftergetrecord")
            || !self.declares(st, "onaftergetcurrrecord")
            || !self.is_list(st)
        {
            return Ok(None);
        }
        let now = self.row_key(&self.page_rec(st))?;
        let (on_first, second_wanted) = {
            let s = st.borrow();
            (
                Self::same_key(&s.window[0].key, &now),
                Self::same_key(&s.window[1].key, want),
            )
        };
        // Each cell moves the test's first part call on it; a part the test called before is not measured.
        let first_call = matches!(
            super::pinned_shape::test_calls_but_reads(&st.borrow()).as_deref(),
            Some([TestCall::Page(PageMethod::GoToKey | PageMethod::GoToRecord)])
        );
        if !on_first || !second_wanted || !first_call || !self.quiet_parts_shape_but(&host, st)? {
            return Ok(None);
        }
        self.read_client_row(st, 1)?;
        st.borrow_mut().cursor = Cursor::Row;
        assume(Assumption::HostMoveUnlinkedPartsKeep);
        Ok(Some(true))
    }

    /// Part `child` at control `i` of host `st` is a ListPart linked by `const` terms only, without a Visible property, with the
    /// cells' part page code (`cells_part_page`) and untouched by the test but for reads, on a measured move of the host (`measured_wide_move`): the part reads nothing and keeps its rows (FSP_ListWide_LastStays
    /// `last log`, FSP_CardWide_NextFirst `next log`, `first log`: no `C.` entry, cells 28-29). Any other such move keeps main's
    /// refusal.
    pub(super) fn const_link_part_keeps(&mut self, st: &St, i: usize, child: &St) -> bool {
        let engine = self.engine();
        let part = child.borrow().object as usize;
        let control = &page_of(&engine, st).controls[i];
        let untouched = super::pinned_shape::test_calls_only_reads(&child.borrow());
        let measured = self.measured_wide_move(st).is_some()
            && link_kind(control.part_link.as_ref()) == LinkKind::Consts
            && control.prop("visible").is_none()
            && engine.object_facts[part].page_type_lower() == "listpart"
            && cells_part_page(&engine.program.objects[part], &[])
            && untouched;
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
    }

    /// The move of top-level `host` the cells measure with their wide hosts, and whether it goes back: the List host's Last as
    /// its first call (FSP_ListWide_LastStays `last log`), the Card host's Next as its first call (FSP_CardWide_NextFirst
    /// `next log`) and its First after it (`first log`, back). The host is opened with OpenView and sorted by its primary key.
    fn measured_wide_move(&self, host: &St) -> Option<bool> {
        let h = host.borrow();
        let open = h.host.is_none() && h.test_open_view() && !h.lookup && !h.mode_switched_since_open;
        let calls = super::pinned_shape::test_moves(&h)?;
        let page_type = self.engine.object_facts[h.object as usize].page_type.clone();
        let sorted = self.has_source(host)
            && sorted_by_primary_key(&self.page_rec(host).borrow())
            && !h.editable_off
            && h.editable_set_later.is_none();
        use PageMethod::{First, Last, Next};
        use TestCall::Page;
        let backward = match (page_type, &calls[..]) {
            (Some(PageType::List), [Page(Last)]) | (Some(PageType::Card), [Page(Next)]) => false,
            (Some(PageType::Card), [Page(Next), Page(First)]) => true,
            _ => return None,
        };
        drop(h);
        (open && sorted && self.cells_host_code(host, true)).then_some(backward)
    }

    /// The measured move of `host` (`measured_wide_move`) reaches part `child`, a ListPart linked by field terms only, without a
    /// Visible property, with the cells' part page code (`cells_part_page`, a SourceTableView allowed) and untouched by the test
    /// but for reads: whether the move goes back.
    fn measured_wide_move_part(&self, host: &St, child: &St) -> Option<bool> {
        let engine = self.engine();
        let control = child.borrow().host.as_ref().map(|(_, i)| *i)?;
        let part = child.borrow().object as usize;
        let c = &page_of(&engine, host).controls[control];
        let linked = link_kind(c.part_link.as_ref()) == LinkKind::Fields && c.prop("visible").is_none();
        let untouched = super::pinned_shape::test_calls_only_reads(&child.borrow());
        let kind = engine.object_facts[part].page_type_lower() == "listpart"
            && cells_part_page(&engine.program.objects[part], &["sourcetableview"])
            && untouched;
        if !(linked && kind) {
            return None;
        }
        self.measured_wide_move(host)
    }

    /// Part `child` of `host`, on a measured move (`measured_wide_move_part`), shows its rows by its own SourceTableView in its
    /// primary key descending (no OnOpenPage changes it) and so reads in the other order: first to last on a move back, last to
    /// first on a move forward (FSP_ListWide_LastStays `last log` `O.AGR31;O.AGR32;O.AGR31;O.AGR31;O.AGCR31;`,
    /// FSP_CardWide_NextFirst `first log` `O.AGR12;O.AGR11;...`).
    pub(super) fn part_reads_reversed(&mut self, host: &St, child: &St) -> bool {
        let part = child.borrow().object as usize;
        let own_view = {
            let engine = self.engine();
            let object = &engine.program.objects[part];
            object
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case("sourcetableview"))
                && object
                    .page
                    .as_ref()
                    .is_some_and(|pg| pg.triggers.iter().all(|(n, _)| n != "onopenpage"))
        };
        let descending = {
            let rec = self.page_rec(child);
            let r = rec.borrow();
            r.key == 0 && !r.ascending && r.adhoc.is_none() && r.field_descending == 0
        };
        let reversed = own_view && descending && self.measured_wide_move_part(host, child).is_some();
        if reversed {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        reversed
    }

    /// Part `st`, which held no row before (`held_no_row`; K on row 2 shows `K.AGCR0`) and now reads one row, with
    /// OnAfterGetRecord and OnAfterGetCurrRecord, reads that row once more before OnAfterGetCurrRecord on the measured move back
    /// of its host (FSP_CardWide_NextFirst `next log` `K.AGCR0`, `first log` `K.AGR91;K.AGR91;K.AGCR91;`).
    pub(super) fn one_row_read_twice(&self, st: &St, held_no_row: bool) -> bool {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return false;
        };
        let measured = held_no_row
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && self.measured_wide_move_part(&host, st) == Some(true);
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        measured
    }

    /// A Worksheet over a stored table that the test opened with OpenView, top-level, with the cells' host code and part
    /// controls (`measured_part_controls`): the page `lend_view_line` lends its new line to for the calls cells 32 and 35
    /// measure, and the Next onto it reads every part (`worksheet_view_next_reads_every_part`).
    pub(super) fn worksheet_view_new_line(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let opened = {
            let s = st.borrow();
            s.host.is_none() && s.opened_by_test && !s.modal && !s.lookup && s.mode == PageMode::View
        };
        opened
            && self.engine.object_facts[object].page_type == Some(PageType::Worksheet)
            && self.has_source(st)
            && !self.page_rec(st).borrow().temporary
            && self.cells_host_code(st, false)
            && self.measured_part_controls(object)
    }

    /// The test's Next on the measured Worksheet opened with OpenView (`worksheet_view_new_line`) goes from its only row onto
    /// its new line after one First and one Last, and every part reads (FSP_Wks_SingleRow `next log` `H.AGCR0;S.AGCR;S.Sub;
    /// L.AGCR0;U.AGR1;U.AGR2;U.AGR1;U.AGR1;U.AGCR1;`, cell 35); `lend_view_line` lends the line to that Next only.
    pub(super) fn worksheet_view_next_reads_every_part(&mut self, st: &St) -> Result<bool, Signal> {
        let calls = Self::calls_before(st, PageMethod::Next);
        let measured = matches!(
            calls.as_deref(),
            Some([TestCall::Page(PageMethod::First), TestCall::Page(PageMethod::Last)])
        ) && self.worksheet_view_new_line(st)
            && self.gate_read(|s| s.view_row_count(st))? == 1;
        if measured {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
        }
        Ok(measured)
    }

    /// Before the test's call `call` on `st`: the measured Worksheet opened with OpenView (`worksheet_view_new_line`) gets its
    /// new line for the calls the cells measure with it, and only for them, as BC offers it there: a Last as the first call
    /// on a view of three rows passes through it (FSP_Wks_LastStays `last log` `H.AGCR0;H.AGR3;...`, cell 32), and the Next from its only row after one First and one Last goes onto it (FSP_Wks_SingleRow `next ok` Yes, cell
    /// 35). Every other call runs as on main, without the line. Returns whether the line was lent (`end_view_line_step`).
    pub(super) fn lend_view_line(&mut self, st: &St, call: Option<TestCall>) -> Result<bool, Signal> {
        if call.is_none() || st.borrow().new_line || !self.worksheet_view_new_line(st) {
            return Ok(false);
        }
        use PageMethod::{First, Last, Next};
        use TestCall::Page;
        let moves = super::pinned_shape::test_moves(&st.borrow());
        let measured_calls = matches!(
            moves.as_deref(),
            Some([Page(Last)] | [Page(First), Page(Last), Page(Next)])
        );
        // The line main would offer the page in edit mode: a repeater that may show it, not a tree (`offers_new_line`).
        if !measured_calls
            || !self.has_repeater(st)
            || self.tree_indentation(st).is_some()
            || self.repeater_line(st)? != super::open::RepeaterLine::Free
        {
            return Ok(false);
        }
        let rows = self.gate_read(|s| s.view_row_count(st))? as usize;
        // Three rows (cell 32) and one row (cell 35); other row counts are not measured.
        let lend = match moves.as_deref() {
            Some([Page(Last)]) => rows == 3,
            _ => rows == 1,
        };
        if lend {
            assume(Assumption::HostMoveUnlinkedPartsKeep);
            st.borrow_mut().new_line = true;
        }
        Ok(lend)
    }

    /// After a call `lend_view_line` lent the line to: a page that passed through it gives it back; one that stands on it
    /// keeps it (FSP_Wks_SingleRow after its Next).
    pub(super) fn end_view_line_step(st: &St, lent: bool) {
        if lent && st.borrow().cursor != Cursor::NewLine {
            st.borrow_mut().new_line = false;
        }
    }

    /// The page code of host `st` is the cells' hosts' (FirstStayPartsPages.al): no trigger but OnAfterGetRecord and
    /// OnAfterGetCurrRecord, only the plain page properties, no event subscriber, no control trigger but an action's OnAction,
    /// and no page extension (with `extended`, page extensions that add controls only, as "TP FSP List Wide Ext" does).
    pub(super) fn cells_host_code(&self, st: &St, extended: bool) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        page.triggers.iter().all(|(n, _)| CELL_TRIGGERS.contains(&n.as_str()))
            && (extended || page.extensions.is_empty())
            && page.ext_triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && engine.program.objects[object]
                .properties
                .iter()
                .all(|(k, _)| super::pinned_shape::PLAIN_PROPERTIES.contains(&k.to_ascii_lowercase().as_str()))
            && page.controls.iter().all(|c| {
                c.ext_triggers.is_empty()
                    && c.triggers
                        .iter()
                        .all(|(n, _)| c.kind == ir::ControlKind::Action && n == "onaction")
            })
    }

    /// The test's calls on `st` before the running one, reads left out, when the running one is `running` (a SetFilter is noted
    /// as another method of the filter, `TestCall::Other`); `None` when they were too many to keep.
    fn calls_before(st: &St, running: PageMethod) -> Option<Vec<TestCall>> {
        let mut calls = super::pinned_shape::test_moves(&st.borrow())?;
        match calls.pop()? {
            TestCall::Page(m) | TestCall::Other(m) if m == running => Some(calls),
            _ => None,
        }
    }

    /// The host `st` and its parts are the cells' (FirstStayPartsPages.al "TP FSP List Host" and "TP FSP Card Host"): a List or
    /// Card host the test opened with OpenView, that it did not make read-only, sorted by its primary key ascending, with no part
    /// hidden, with the measured part controls (`measured_part_controls`), each open, not changed, not waiting for a refresh,
    /// holding no part of its own and not called by the test.
    fn quiet_parts_shape(&mut self, st: &St) -> Result<bool, Signal> {
        self.quiet_parts_shape_except(st, None)
    }

    /// `quiet_parts_shape` of `host` while its part `moving` makes the test's call: each part may have made one GoToKey or
    /// GoToRecord, as in the cells.
    fn quiet_parts_shape_but(&mut self, host: &St, moving: &St) -> Result<bool, Signal> {
        self.quiet_parts_shape_except(host, Some(moving))
    }

    fn quiet_parts_shape_except(&mut self, st: &St, moving: Option<&St>) -> Result<bool, Signal> {
        // Where the parts were not called, a host's own call is measured; where a part is moving, the host made none.
        {
            let s = st.borrow();
            if !s.test_open_view()
                || s.lookup
                || s.mode_switched_since_open
                || s.editable_off
                || s.editable_set_later.is_some()
                || !s.hidden_parts.is_empty()
            {
                return Ok(false);
            }
        }
        // Where a part is moving, the host made no call since it opened (FSP_*_PartGoToKeyFirst, FSP_*_PartGoToRecFirst).
        if moving.is_some() && !matches!(super::pinned_shape::test_moves(&st.borrow()).as_deref(), Some([])) {
            return Ok(false);
        }
        let object = st.borrow().object as usize;
        if !matches!(
            self.engine.object_facts[object].page_type,
            Some(PageType::List | PageType::Card)
        ) || !self.has_source(st)
            || !sorted_by_primary_key(&self.page_rec(st).borrow())
            || !self.cells_host_code(st, false)
            || !self.measured_part_controls(object)
            || !self.parts_waiting_refresh(st).is_empty()
        {
            return Ok(false);
        }
        let parts = st.borrow().parts.clone();
        if parts.len()
            != page_of(&self.engine(), st)
                .controls
                .iter()
                .filter(|c| c.part_page.is_some())
                .count()
        {
            return Ok(false);
        }
        Ok(parts.iter().all(|(_, child)| {
            let c = child.borrow();
            c.open
                && !c.dirty
                && c.parts.is_empty()
                && c.part_kept_view.kept().is_none()
                && match moving {
                    // The cells move both parts, each with one GoToKey or GoToRecord.
                    Some(_) => matches!(
                        super::pinned_shape::test_calls_but_reads(&c).as_deref(),
                        Some([] | [TestCall::Page(PageMethod::GoToKey | PageMethod::GoToRecord)])
                    ),
                    None => super::pinned_shape::test_calls_only_reads(&c),
                }
        }))
    }

    /// The part controls of page `object` are the cells' (FirstStayPartsPages.al: "TP FSP Info Part", "TP FSP Linked Part",
    /// "TP FSP Free Part"): at least one, none with a Visible property, each a CardPart without a SourceTable or link, or a
    /// ListPart with a SourceTable, without a link or linked by field terms only (no Provider, no SubPageView), each with the
    /// cells' part page code (`cells_part_page`: Editable = false, OnAfterGetRecord and OnAfterGetCurrRecord only, no
    /// SourceTableTemporary, no SourceTableView).
    pub(super) fn measured_part_controls(&self, object: usize) -> bool {
        let engine = self.engine();
        let Some(page) = engine.program.objects[object].page.as_ref() else {
            return false;
        };
        let mut parts = page
            .controls
            .iter()
            .filter_map(|c| c.part_page.map(|p| (c, p)))
            .peekable();
        parts.peek().is_some()
            && parts.all(|(c, p)| {
                let has_source = engine.program.objects[p].rec_slot.is_some();
                let kind = match (
                    engine.object_facts[p].page_type_lower(),
                    link_kind(c.part_link.as_ref()),
                ) {
                    ("cardpart", LinkKind::None) => !has_source,
                    ("listpart", LinkKind::None | LinkKind::Fields) => has_source,
                    _ => false,
                };
                kind && cells_part_page(&engine.program.objects[p], &[]) && c.prop("visible").is_none()
            })
    }

    /// Runs `f`, a read one of this module's gates makes (a count or a Get), and gives `ret_used` back as the call being
    /// served had it, so the gate does not change whether that call's result is used (as `new_host_on_part_access` does).
    pub(super) fn gate_read<T>(&mut self, f: impl FnOnce(&mut Self) -> Result<T, Signal>) -> Result<T, Signal> {
        let used = self.ret_used;
        let r = f(self);
        self.ret_used = used;
        r
    }

    /// The first two rows of the view `st` shows (`unfiltered`: without its filters) are `first` and `second` (their keys).
    /// The cells move between rows 1 and 2.
    fn first_two_rows_are(
        &mut self,
        st: &St,
        unfiltered: bool,
        first: &[Value],
        second: &[Value],
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        if unfiltered {
            probe.borrow_mut().filters.clear();
        }
        let positions = self.table(&rec)?.keys[0].clone();
        let rows = self.gate_read(|s| s.view_rows(&probe, 2))?;
        let key = |r: &Vec<Value>| positions.iter().map(|&p| r[p].clone()).collect::<Vec<Value>>();
        Ok(matches!(rows.as_slice(), [a, b] if Self::same_key(&key(a), first) && Self::same_key(&key(b), second)))
    }

    /// The stored row `key` passes the filters of the view `st` shows now.
    fn view_holds(&mut self, st: &St, key: &[Value]) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        probe.borrow_mut().filters.clear();
        let mut pk = key.to_vec();
        self.ret_used = true;
        if !matches!(self.record_op(RecordOp::Get, &probe, &mut pk)?, Value::Boolean(true)) {
            return Ok(false);
        }
        let row = probe.borrow().fields.to_vec();
        let filters = rec.borrow().filters.clone();
        al_builtins::filter::row_passes(&row, &filters)
    }
}

/// How a part control is tied to its host's row.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum LinkKind {
    /// No SubPageLink, Provider or SubPageView.
    None,
    /// SubPageLink of `field(...)` terms only, no Provider, no SubPageView.
    Fields,
    /// SubPageLink of `const(...)` terms only, no Provider, no SubPageView.
    Consts,
    /// Anything else.
    Other,
}

pub(super) fn link_kind(link: Option<&ir::PartLink>) -> LinkKind {
    let Some(l) = link.filter(|l| !l.entries.is_empty() || l.provider.is_some() || l.view.is_some()) else {
        return LinkKind::None;
    };
    if l.provider.is_some() || l.view.is_some() {
        LinkKind::Other
    } else if l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..))) {
        LinkKind::Fields
    } else if (0..l.entries.len()).all(|k| l.consts.contains(&k)) {
        LinkKind::Consts
    } else {
        LinkKind::Other
    }
}

/// The triggers the cells' hosts and parts declare (FirstStayPartsPages.al).
const CELL_TRIGGERS: [&str; 2] = ["onaftergetrecord", "onaftergetcurrrecord"];

/// The part page is as the cells' parts are: no trigger but OnAfterGetRecord and OnAfterGetCurrRecord (so no OnFindRecord,
/// OnNextRecord or OnOpenPage), no page extension, Editable = false, and no other property but the plain ones and `also`
/// (lower case; no SourceTableTemporary).
fn cells_part_page(object: &ir::Object, also: &[&str]) -> bool {
    let read_only = object
        .properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("editable") && v.trim().eq_ignore_ascii_case("false"));
    read_only
        && object.page.as_ref().is_some_and(|pg| {
            pg.triggers.iter().all(|(n, _)| CELL_TRIGGERS.contains(&n.as_str()))
                && pg.extensions.is_empty()
                && pg.ext_triggers.is_empty()
        })
        && object.properties.iter().all(|(k, _)| {
            let k = k.to_ascii_lowercase();
            super::pinned_shape::PLAIN_PROPERTIES.contains(&k.as_str()) || k == "editable" || also.contains(&k.as_str())
        })
}

/// The record's view is sorted by its primary key, ascending, with no ad hoc sort (as the cells' hosts are).
pub(super) fn sorted_by_primary_key(r: &al_builtins::value::RecordState) -> bool {
    r.key == 0 && r.ascending && r.adhoc.is_none() && r.field_descending == 0
}

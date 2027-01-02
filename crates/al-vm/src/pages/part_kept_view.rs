//! A part's view set back as its host, which declares OnAfterGetCurrRecord, opens or moves, and its link applied again after a
//! refill from a host field: the view the part opened with, or the one it kept from its own `CurrPage.Update` that a
//! control's OnValidate or an action of its top-level host asked for (al-runner issues 10255, 10260 and 10328; corpus PR 1924
//! and corpus PR 1953, pages/parts/PartRefillCurrRec.al, codeunit 91152 "PG PRC Tests", measured on BC 27.5, 28.5 and 29.0).
//!
//! On BC the part takes the filters its Rec holds when such an Update runs as its view. When the host moves, the host's
//! OnAfterGetRecord and OnAfterGetCurrRecord run (they may set the part's filters again), and then the part's filters
//! outside the link are those of the kept view, under the link of the new row: a refill that filtered the part on the old
//! row's item hides the new row's lines (`GoToRecord_CurrRecCard_RefillOnI1_PartFindsNoRow`, the logging card's
//! `RF(I2)[g4=I1,g0=I1]`), after `Update(true)` as after `Update(false)` (`GoToRecord_SaveCard_RefillOnI1_PartFindsNoRow`),
//! and on a host Previous (`Previous_CurrRecCard_RefillOnI2_PartFindsNoRow`). A part whose refill ran no Update keeps nothing
//! (`GoToRecord_QuietLinesCard_RefillOnI1_PartFindsI2`), a refill whose view names no row
//! (`GoToRecord_OpenLinesCard_RefillOnI1_PartFindsI2`) shows the new row, and a host without OnAfterGetCurrRecord shows the
//! new row (`GoToRecord_PlainCard_RefillOnI1_PartFindsI2`), as main does.
//!
//! The logging cards show the same mechanism where nothing was kept: after the open, the part's filters outside the link are
//! the view it opened with, though the host's OnAfterGetRecord refilled it (`GoToRecord_LogCard_RefillOnI1_LogsKeptView`
//! `set:VAL(I1);RF(I1)[g4=I1,g0=]`, also opened by OpenEdit: `OpenEdit_LogCard_SetOnI1_LogsOpenView`), and so they are after a
//! GoToRecord (`GoToRecord_LogCard_NoRefillOnI1_ThenSetOnI2_LogsOpenView` `RF(I2)[g4=I2,g0=]`); the card without
//! OnAfterGetCurrRecord keeps the refill's filters (`GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill` `set:...[g4=I1,g0=I1]`).
//! And the host's refresh after a field's OnValidate applies the host row's link to the part again, which the part's refill in
//! that OnValidate cleared with its Reset (`SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill`
//! `set2:VAL(I1);RF(I1)[g4=I1,g0=I1]`); a refill without the part's `CurrPage.Update` reads it too
//! (`SetTwice_QuietLogPlainCard_RefillOnI1_LogsSecondRefill`).
//!
//! A part whose refill runs no `CurrPage.Update` keeps no view, so the host's open and its refresh after the field's OnValidate
//! set its filters outside the link back to the view it opened with, on either logging card: both quiet cells log
//! `set:VAL(I1);RF(I1)[g4=I1,g0=]` and `set2:VAL(I1);RF(I1)[g4=I1,g0=]` (`SetTwice_QuietLogPlainCard_RefillOnI1_LogsSecondRefill`,
//! `SetTwice_QuietLogCard_RefillOnI1_LogsSecondRefill`, pages 91162-91164), where the card without OnAfterGetCurrRecord over
//! the part with the Update keeps the refill's `g0=I1` at both.
//!
//! The runner kept the filters the open's or the move's own refill set, and left the link cleared until the next host move.
//! Now:
//! - the part notes the view it opened with (`note_part_opened_view`, by `parts.rs` `open_parts`);
//! - the part keeps its view at such an Update, asked from a host control's OnValidate or a host action (`keep_part_view`,
//!   by `pageops.rs` `ask_update_refresh`);
//! - after a host field's OnValidate, the host's refresh applies the link to its parts again
//!   (`part_reads_again.rs` `relink_parts_after_validate`), on the logging cards' pages and route;
//! - a test call that types into the part, filters it or runs its action marks what it holds as touched, since the last keep
//!   and since the open; the part's own moves and reads leave it untouched (`note_kept_view_touch`, by `dirty_step.rs`). A
//!   value typed into the part before its first keep changes nothing on the logging cards, in either of its controls: its
//!   `Line No.` (`SetTwice_LogPlainCard_PartWriteFirst_LogsSecondRefill`,
//!   `GoToRecord_LogCard_PartWriteFirst_RefillOnI1_LogsKeptView`) or its link field set to the host row's key
//!   (`SetTwice_LogPlainCard_PartLinkValueFirst_LogsSecondRefill`, `GoToRecord_LogCard_PartLinkValueFirst_RefillOnI1_LogsKeptView`;
//!   another key renames the part row, whose save refuses as on main), so the link again and the logging card's kept view ask
//!   "untouched since the open but for such writes";
//! - at the open of a host that declares OnAfterGetCurrRecord, or of either logging card over the part without the Update, the
//!   part gets the view it opened with back (`opened_view_at_host_open`; the latter, and the same view at the refresh after
//!   the field's OnValidate, on the trapped route only, the part untouched
//!   since the open at the refresh), and at a move it gets the kept view back, or the opened one where nothing was kept
//!   (`kept_view_at_host_move`), before it follows the link (by `parts.rs` `sync_parts_with`). The kept view comes back
//!   only for an untouched part, on the probe's pages and tables line for line
//!   (`part_kept_view_pins.rs`), on a measured route and move. A GoToRecord onto the row the host stands on, in such a cell,
//!   is served in the history the probe made (`goto_walk_reads_parts`) and refused otherwise: BC shows no row there. The opened view comes back on the logging card's pages only: at the open on either measured route, at a move by
//!   GoToRecord on the trapped route with the part untouched since the open. On the logging card the kept view comes back
//!   only at a GoToRecord on the trapped route. Every other such part keeps main's path. What runs after the move runs as on main.
//!
//! A part whose view still equals the one to set back, and every part on a host without OnAfterGetCurrRecord but for the
//! quiet logging card's, keeps main's path. A part without a source table has no view and keeps nothing; whether BC's
//! answer for its Update is measured is `no_source_part_own_update`'s rule, which serves the measured shapes and refuses
//! the others (al-runner issue 10340).

use super::part_kept_view_pins::PartCells;
use super::parts::LINK_GROUP;
use super::pinned_shape::{PartStep, TestCall};
use super::state::KeptPartView;
use super::walk_parts::WalkParts;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;

/// The refusal of a GoToRecord onto the row the host stands on, in a measured cell: BC shows no row
/// (`GoToRecord_CurrRecCard_RefillOnI1_ThenGoToRecordAgain_PartFindsNoRow`). On the logging card that move reruns the host's
/// row triggers, `again:AGR(I1);RF(I1)[g4=I2,g0=I1];...;AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];...;AGCR(I2)`
/// (`GoToRecord_LogCard_RefillOnI1_ThenGoToRecordAgain_LogsRowTriggersAgain`), and here a Card host runs none of them on such a move.
const REFUSAL: &str = "a GoToRecord onto the row a host with OnAfterGetCurrRecord stands on, while its part's view differs \
     from the one the part kept from its own CurrPage.Update (BC sets the kept view back after it reruns the host's row \
     triggers, which this runner does not run on such a move)";

/// What a host move does to a part whose kept view differs (`kept_view_in_cell`).
enum CellMove {
    /// A measured cell: the kept view comes back.
    Served,
    /// The stayed GoToRecord of a measured cell (`REFUSAL`).
    Refused,
    /// Not measured: main's path.
    Unmeasured,
}

impl Session {
    /// Part `st` asked for `CurrPage.Update`: inside a control's OnValidate or an action of its top-level host, and
    /// outside a host move and the open, the part keeps the view its Rec holds now (see the module). A part without a source
    /// table has no Rec and keeps nothing; whether BC's answer for it is known is `no_source_part_own_update`'s rule
    /// (al-runner issue 10340).
    pub(super) fn keep_part_view(&mut self, st: &St, save: bool) -> Result<(), Signal> {
        if self.host_move_running.is_some() || self.part_open_running {
            return Ok(());
        }
        let (host, _) = Self::tree_root(st);
        if Rc::ptr_eq(&host, st) || host.borrow().host.is_some() {
            return Ok(());
        }
        let asked_by_host = {
            let h = host.borrow();
            h.open && (h.control_onvalidate.is_some() || h.running_action.is_some())
        };
        if !asked_by_host {
            return Ok(());
        }
        if !self.has_source(st) {
            return self.no_source_part_own_update(st, &host, save);
        }
        let view = Self::view_outside_link(&self.page_rec(st).borrow());
        st.borrow_mut().part_kept_view.keep(view);
        Ok(())
    }

    /// The refresh of top-level `host` after a SetValue whose control's own OnValidate ran: each part applies the link of the
    /// host's row again, which the part's refill in that OnValidate cleared with its Reset. The next refill reads it
    /// (`GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill` `RF(I2)[g4=I1,...]`,
    /// `SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill` `set2:VAL(I1);RF(I1)[g4=I1,g0=I1]`). It is the host's refresh,
    /// not the part's Update: a refill without `CurrPage.Update(false)` reads the link again too
    /// (`SetTwice_QuietLogPlainCard_RefillOnI1_LogsSecondRefill` `set2:VAL(I1);RF(I1)[g4=I1,g0=]`), and there the refresh
    /// also sets the part's filters outside the link back to the view it opened with (`link_again`). Served only on the
    /// logging cards' pages and route, the host standing on the row it opened on, the part untouched since it opened but
    /// for values typed into it before its first keep (`SetTwice_LogPlainCard_PartWriteFirst_LogsSecondRefill`,
    /// `SetTwice_LogPlainCard_PartLinkValueFirst_LogsSecondRefill`; over the part without the Update no such write is
    /// measured); elsewhere main's path, where the link stays cleared until the host moves.
    ///
    /// Part `child` (control `idx` of `host`) applies the link of the host's row again, on the logging cards' pages and route.
    /// Over the part whose refill runs no `CurrPage.Update`, which kept no view, the part's filters outside the link go back
    /// to the view it opened with first (`SetTwice_QuietLogCard_RefillOnI1_LogsSecondRefill`
    /// `set2:VAL(I1);RF(I1)[g4=I1,g0=]`, against `SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill` `[g4=I1,g0=I1]` with it).
    pub(super) fn link_again(&mut self, host: &St, idx: usize, child: &St) -> Result<(), Signal> {
        let (cells, quiet_cells) = self.log_cells(host);
        if !Self::trapped_route(host) {
            return Ok(());
        }
        let quiet =
            child.borrow().part_kept_view.untouched_since_open() && self.part_cell_pages(host, idx, child, quiet_cells);
        if !(quiet || self.part_cell_pages(host, idx, child, cells)) {
            return Ok(());
        }
        let engine = self.engine();
        let Some(link) = page_of(&engine, host).controls[idx].part_link.as_ref() else {
            return Ok(());
        };
        let (fresh, fields) = self.link_filters(host, idx, child, link)?;
        if let Some(opened) = quiet.then(|| self.opened_view_if_changed(child)).flatten() {
            self.set_part_view(child, opened);
        }
        self.replace_link_filters(child, &fields, fresh);
        self.kept_view_link_first(child);
        Ok(())
    }

    /// Part `child` opened inside its host: the view its Rec holds now, outside the link, is the view it opened with.
    pub(super) fn note_part_opened_view(&self, child: &St) {
        if !child.borrow().open || !self.has_source(child) {
            return;
        }
        let view = Self::view_outside_link(&self.page_rec(child).borrow());
        child.borrow_mut().part_kept_view.open(view);
    }

    /// A move of `host` makes part `child` (control `idx`) follow the link; the part notes that its host moved. When `host`
    /// declares OnAfterGetCurrRecord and the part's view outside the link differs from the one it kept, or where it kept none
    /// from the one it opened with, that view comes back, in the measured cells only; elsewhere the move keeps main's path.
    /// Whether it came back: the caller then puts the link first (`kept_view_link_first`).
    pub(super) fn kept_view_at_host_move(&mut self, host: &St, idx: usize, child: &St) -> Result<bool, Signal> {
        child.borrow_mut().part_kept_view.note_host_move();
        if !child.borrow().part_kept_view.holds_a_view() || !self.declares(host, "onaftergetcurrrecord") {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let (view, opened) = {
            let c = child.borrow();
            let kept = &c.part_kept_view;
            let (view, opened) = match (kept.kept(), kept.opened()) {
                (Some(view), _) => (view, false),
                (None, Some(view)) => (view, true),
                (None, None) => return Ok(false),
            };
            if Self::same_view_outside_link(&Self::view_outside_link(&rec.borrow()), view) {
                return Ok(false);
            }
            (view.filters.clone(), opened)
        };
        let cell = if opened {
            self.opened_view_in_cell(host, idx, child)
        } else {
            self.kept_view_in_cell(host, idx, child)
        };
        match cell {
            CellMove::Served => {}
            CellMove::Refused => return unsupported(REFUSAL),
            CellMove::Unmeasured => return Ok(false),
        }
        Self::set_view_outside_link(&mut rec.borrow_mut(), view);
        Ok(true)
    }

    /// The open of `host` makes part `child` (control `idx`) follow the link, after the host's OnAfterGetRecord and
    /// OnAfterGetCurrRecord. When the part's view outside the link differs from the one it opened with, that view comes back
    /// (the refill the host's OnAfterGetRecord ran keeps none of its filters) where `host` declares OnAfterGetCurrRecord
    /// (`GoToRecord_LogCard_RefillOnI1_LogsKeptView` `set:VAL(I1);RF(I1)[g4=I1,g0=]`), or where the part's refill runs no
    /// `CurrPage.Update`, with or without it (`SetTwice_QuietLogPlainCard_RefillOnI1_LogsSecondRefill` and
    /// `SetTwice_QuietLogCard_RefillOnI1_LogsSecondRefill` `set:VAL(I1);RF(I1)[g4=I1,g0=]`; the card without
    /// OnAfterGetCurrRecord over the part with the Update keeps `g0=I1`), in the measured cells only; elsewhere main's path.
    /// Whether it came back: the caller then puts the link first.
    pub(super) fn opened_view_at_host_open(&mut self, host: &St, idx: usize, child: &St) -> Result<bool, Signal> {
        // The view is compared before the page gates, which render the pages line for line.
        let Some(opened) = self.opened_view_if_changed(child) else {
            return Ok(false);
        };
        let (_, quiet_cells) = self.log_cells(host);
        let measured = (self.declares(host, "onaftergetcurrrecord")
            && Self::measured_route(host)
            && self.part_cell_pages(host, idx, child, PartCells::LogCard))
            || (Self::trapped_route(host) && self.part_cell_pages(host, idx, child, quiet_cells));
        if !measured {
            return Ok(false);
        }
        self.set_part_view(child, opened);
        Ok(true)
    }

    /// The logging cells of `host`'s kind: the card with OnAfterGetCurrRecord or the one without, each over the part whose
    /// refill ends with `CurrPage.Update(false)` and over the one whose refill runs no Update.
    fn log_cells(&self, host: &St) -> (PartCells, PartCells) {
        if self.declares(host, "onaftergetcurrrecord") {
            (PartCells::LogCard, PartCells::QuietLogCard)
        } else {
            (PartCells::LogPlainCard, PartCells::QuietLogPlainCard)
        }
    }

    /// The filters of the view part `child` opened with, when its view outside the link now differs from it.
    fn opened_view_if_changed(&self, child: &St) -> Option<Vec<FieldFilter>> {
        let c = child.borrow();
        let opened = c.part_kept_view.opened()?;
        let now = Self::view_outside_link(&self.page_rec(child).borrow());
        (!Self::same_view_outside_link(&now, opened)).then(|| opened.filters.clone())
    }

    /// The test filtered part `st` (`set_filter`) or sorted it: the client's view follows
    /// (corpus-pr2705:"LT PRV Part Reads Cells Tests"/H1_LfT_4RowsShown_X_f_H_V, H1_LfT_4RowsHidden_f_c_V).
    pub(super) fn client_view_follows_test(&self, st: &St, set_filter: bool) {
        if st.borrow().host.is_none() || !self.has_source(st) {
            return;
        }
        let named = st.borrow().test_filter_named;
        let Some(pos) = named.filter(|_| set_filter) else {
            st.borrow_mut().part_kept_view.forget_client_view();
            return;
        };
        let rec = self.page_rec(st);
        let now = rec
            .borrow()
            .filters
            .iter()
            .find(|f| f.group == 0 && f.field == pos)
            .cloned();
        st.borrow_mut().part_kept_view.test_filtered(pos, now);
    }

    /// Part `child` (control `control` of `host`) takes the filters, the key and the direction of `held`, the view its client
    /// reads with, and the link of the host's row; MarkedOnly stays as code set it (`part_reads_again.rs`
    /// `read_parts_turned_visible`).
    pub(super) fn part_view_as_held(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        held: KeptPartView,
    ) -> Result<(), Signal> {
        {
            let rec = self.page_rec(child);
            let mut r = rec.borrow_mut();
            r.key = held.key;
            r.ascending = held.ascending;
        }
        self.set_part_view(child, held.filters);
        let engine = self.engine();
        if let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() {
            let (fresh, fields) = self.link_filters(host, control, child, link)?;
            self.replace_link_filters(child, &fields, fresh);
        }
        self.kept_view_link_first(child);
        Ok(())
    }

    /// Part `child`'s link filters on `fields` become `fresh`.
    pub(super) fn replace_link_filters(&self, child: &St, fields: &[usize], fresh: Vec<FieldFilter>) {
        let rec = self.page_rec(child);
        let mut r = rec.borrow_mut();
        r.filters
            .retain(|f| !(f.group == LINK_GROUP && fields.contains(&f.field)));
        r.filters.extend(fresh);
    }

    /// Whether part `st` is filtered by its link alone, on fields of `key` only. A `field()` entry that passed no filter (the
    /// host has none on its FlowFilter) counts as the entry outside the key it is: no cell of these gates has such a link.
    pub(super) fn filtered_by_link_on(&self, st: &St, key: &[usize]) -> bool {
        !st.borrow().link_flow_unfiltered
            && self
                .page_rec(st)
                .borrow()
                .filters
                .iter()
                .all(|f| f.group == LINK_GROUP && key.contains(&f.field))
    }

    /// Part `child`'s filters outside the link become `filters`.
    fn set_part_view(&self, child: &St, filters: Vec<FieldFilter>) {
        Self::set_view_outside_link(&mut self.page_rec(child).borrow_mut(), filters);
    }

    /// `rec` keeps its link filters and takes `filters` for every other filter group.
    fn set_view_outside_link(rec: &mut al_builtins::value::RecordState, filters: Vec<FieldFilter>) {
        rec.filters.retain(|f| f.group == LINK_GROUP);
        rec.filters.extend(filters);
    }

    /// After the part follows the new link, its link filters come before the kept ones: the part's `Filter.GetFilter` on the
    /// link field reads the new row's value (`GoToRecord_CurrRecCard_RefillOnI1_PartFilterIsI2`).
    pub(super) fn kept_view_link_first(&self, child: &St) {
        let rec = self.page_rec(child);
        let mut r = rec.borrow_mut();
        let (mut link, rest): (Vec<FieldFilter>, Vec<FieldFilter>) = std::mem::take(&mut r.filters)
            .into_iter()
            .partition(|f| f.group == LINK_GROUP);
        link.extend(rest);
        r.filters = link.into();
    }

    /// A test call `call` on page `st`: a call that types into a part, filters it or runs one of its actions ends what the
    /// part kept being untouched (only moves and reads keep it).
    pub(super) fn note_kept_view_touch(st: &St, call: Option<TestCall>) {
        let Some(call) = call else {
            return;
        };
        if st.borrow().host.is_none() || !st.borrow().part_kept_view.holds_a_view() {
            return;
        }
        let keeps = match call {
            TestCall::Read => true,
            TestCall::Page(m) => matches!(
                m,
                PageMethod::First
                    | PageMethod::Last
                    | PageMethod::Next
                    | PageMethod::Previous
                    | PageMethod::GoToKey
                    | PageMethod::GoToRecord
                    | PageMethod::Filter
            ),
            TestCall::Other(m) => m == PageMethod::GetFilter || Self::field_read(m),
            TestCall::Write(_) => false,
        };
        if matches!(call, TestCall::Page(m) if m != PageMethod::Filter) || !keeps {
            // The client lands on a row, or the test acts on the row it stands on.
            st.borrow_mut().part_kept_view.take_client_row();
        }
        if !keeps {
            let write = matches!(call, TestCall::Write(_));
            st.borrow_mut().part_kept_view.note_touched(write);
        }
    }

    /// Whether the move is one the probe's cells measure: the host opened on a measured route and still shows that view, the
    /// move is a measured one, the part is untouched since it kept its view, and the host and the part are the probe's pages
    /// and tables line for line; on the logging card, a GoToRecord on the trapped route with the part untouched since it
    /// opened. A stayed move onto the row the host stands on, in either cell, is refused (`REFUSAL`).
    fn kept_view_in_cell(&self, host: &St, idx: usize, child: &St) -> CellMove {
        let route = Self::measured_route(host);
        // GoToRecord_CurrRecCard_RefillOnI1_PartFindsNoRow, Next_ and GoToKey_CurrRecCard_RefillOnI1_PartFindsNoRow and
        // Previous_CurrRecCard_RefillOnI2_PartFindsNoRow. Those three are measured on the trapped route; on OpenEdit they are
        // a chain: that open is measured with a GoToRecord (GoToRecord_CurrRecCard_OpenEdit_RefillOnI1_PartFindsNoRow), and
        // the move after it on the trapped route.
        let move_measured = matches!(
            self.host_move_running,
            Some(m) if m == HostMove::moved(PageMethod::GoToRecord)
                || m == HostMove::moved(PageMethod::GoToKey)
                || m == HostMove::moved(PageMethod::Next)
                || m == HostMove::moved(PageMethod::Previous)
        );
        let stayed = self.host_move_running == Some(HostMove::stayed(PageMethod::GoToRecord));
        let cell = || {
            route
                && child.borrow().part_kept_view.untouched()
                && self.part_cell_pages(host, idx, child, PartCells::KeptView)
        };
        // GoToRecord_LogCard_RefillOnI1_LogsKeptView `first=no row`: the logging card measures GoToRecord on the trapped route
        // only, with the part untouched since it opened (its link came back after the field's refill, above), or typed into
        // before the field's first refill (GoToRecord_LogCard_PartWriteFirst_RefillOnI1_LogsKeptView and
        // GoToRecord_LogCard_PartLinkValueFirst_RefillOnI1_LogsKeptView, the same log).
        let goto = self.host_move_running == Some(HostMove::moved(PageMethod::GoToRecord));
        let log_cell = || {
            Self::trapped_route(host)
                && child.borrow().part_kept_view.untouched_since_open_but_early_writes()
                && self.part_cell_pages(host, idx, child, PartCells::LogCard)
        };
        match (move_measured, stayed) {
            (true, _) if cell() => CellMove::Served,
            _ if goto && log_cell() => CellMove::Served,
            (_, true) if cell() || log_cell() => CellMove::Refused,
            _ => CellMove::Unmeasured,
        }
    }

    /// The walk of a GoToRecord of `host` from the row `stood_on` to `want` in which the part follows each passed row, on
    /// the trapped route, over the card or the logging card with OnAfterGetCurrRecord and its temporary part, line for line,
    /// after the part kept a view, the host's field and no other call: the first GoToRecord from the first row to a later
    /// one, and a second one onto that row, at which BC reads the first row's OnAfterGetRecord once more
    /// (`GoToRecord_LogCard_RefillOnI1_ThenGoToRecordAgain_LogsRowTriggersAgain`
    /// `again:AGR(I1);RF(I1)[g4=I2,...];AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=I1];...`,
    /// `GoToRecord_CurrRecCard_RefillOnI1_ThenGoToRecordAgain_PartFindsNoRow`). A view of other than two rows is assumed
    /// (`part-view-kept-at-host-move`). Every other move keeps main's path.
    pub(super) fn goto_walk_reads_parts(
        &mut self,
        host: &St,
        stood_on: &[Value],
        want: &[Value],
    ) -> Result<Option<WalkParts>, Signal> {
        let child = {
            let h = host.borrow();
            match h.parts.as_slice() {
                [(idx, child)] if h.goto_record_moving && h.hidden_parts.is_empty() => Some((*idx, child.clone())),
                _ => None,
            }
        };
        let Some((idx, child)) = child else {
            return Ok(None);
        };
        if !(Self::trapped_route(host) && self.declares(host, "onaftergetcurrrecord")) {
            return Ok(None);
        }
        // Both cells made these calls and no other: the host's field, a GoToRecord onto a later row, and this one.
        let goto = PartStep::Host(TestCall::Page(PageMethod::GoToRecord));
        let mut steps = Self::part_steps(&child).unwrap_or_default();
        steps.retain(|s| *s != PartStep::Host(TestCall::Read));
        let walk = match steps.as_slice() {
            [PartStep::Host(TestCall::Write(_)), a] if *a == goto && !Self::same_key(stood_on, want) => {
                WalkParts::GoToRecordForward
            }
            [PartStep::Host(TestCall::Write(_)), a, b]
                if *a == goto && *b == goto && Self::same_key(stood_on, want) =>
            {
                WalkParts::GoToRecordAgain
            }
            _ => return Ok(None),
        };
        let cell = {
            let kept = &child.borrow().part_kept_view;
            (walk == WalkParts::GoToRecordForward || kept.arrived_by_goto())
                && kept.kept().is_some()
                && ((kept.untouched() && self.part_cell_pages(host, idx, &child, PartCells::CurrRecCard))
                    || (kept.untouched_since_open_but_early_writes()
                        && self.part_cell_pages(host, idx, &child, PartCells::LogCard)))
        };
        if !cell {
            return Ok(None);
        }
        let rec = self.page_rec(host);
        // Every cell's host view was in the primary key, ascending, not MarkedOnly.
        let plain = {
            let r = rec.borrow();
            r.key == 0 && r.ascending && !r.marked_only
        };
        if !plain {
            return Ok(None);
        }
        let table = self.table(&rec)?;
        let used = self.ret_used;
        let rows = self.view_rows(&rec, usize::MAX);
        self.ret_used = used;
        let rows = rows?;
        let is = |row: &[Value], key: &[Value]| Self::same_key(&table.primary_key(row), key);
        let Some(first) = rows.first() else {
            return Ok(None);
        };
        // A GoToRecord that finds no row is no cell; the probe's card stood on the first row before the first one.
        if is(first, want)
            || !rows.iter().any(|row| is(row, want))
            || (walk == WalkParts::GoToRecordForward && !is(first, stood_on))
        {
            return Ok(None);
        }
        if walk == WalkParts::GoToRecordForward {
            child.borrow_mut().part_kept_view.note_arrived_by_goto();
        }
        if !matches!(rows.as_slice(), [_, second] if is(second, want)) {
            assume(Assumption::PartViewKeptAtHostMove);
        }
        Ok(Some(walk))
    }

    /// Whether the move of a host whose part kept no view, only the one it opened with, is one the logging cells measure:
    /// GoToRecord onto another row of the logging card with OnAfterGetCurrRecord, on the trapped route, the part untouched
    /// since it opened (`GoToRecord_LogCard_NoRefillOnI1_ThenSetOnI2_LogsOpenView` `set:VAL(I2);RF(I2)[g4=I2,g0=]`). Every other such
    /// move keeps main's path.
    fn opened_view_in_cell(&self, host: &St, idx: usize, child: &St) -> CellMove {
        if self.host_move_running == Some(HostMove::moved(PageMethod::GoToRecord))
            && Self::trapped_route(host)
            && child.borrow().part_kept_view.untouched_since_open()
            && self.part_cell_pages(host, idx, child, PartCells::LogCard)
        {
            CellMove::Served
        } else {
            CellMove::Unmeasured
        }
    }

    /// The host opened on a measured route and still shows that view, standing on a stored row: OpenEdit, or Run of a
    /// trapped variable after SetTableView and SetRecord.
    fn measured_route(host: &St) -> bool {
        let h = host.borrow();
        h.host.is_none()
            && h.still_as_opened()
            && h.cursor == Cursor::Row
            && !h.draft
            && (h.test_open_edit() || h.trapped_run_after_view_and_record())
    }

    /// `measured_route` by Run of a trapped variable after SetTableView and SetRecord only: the route of the logging cells.
    pub(super) fn trapped_route(host: &St) -> bool {
        Self::measured_route(host) && host.borrow().trapped_run_after_view_and_record()
    }

    /// The view of `rec` outside the link's filter group.
    fn view_outside_link(rec: &al_builtins::value::RecordState) -> KeptPartView {
        KeptPartView {
            filters: rec.filters.iter().filter(|f| f.group != LINK_GROUP).cloned().collect(),
            key: rec.key,
            ascending: rec.ascending,
            marked_only: rec.marked_only,
        }
    }

    fn same_view_outside_link(a: &KeptPartView, b: &KeptPartView) -> bool {
        crate::records::same_filters(&a.filters, &b.filters)
            && a.key == b.key
            && a.ascending == b.ascending
            && a.marked_only == b.marked_only
    }
}

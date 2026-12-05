//! A part's view kept from its own `CurrPage.Update` that a control's OnValidate or an action of its top-level host asked
//! for, set back when the host, which declares OnAfterGetCurrRecord, moves (al-runner issue 10255; corpus PR 1924,
//! pages/parts/PartRefillCurrRec.al, open, measured on BC 27.5, 28.5 and 29.0).
//!
//! On BC the part takes the filters its Rec holds when such an Update runs as its view. When the host moves, the host's
//! OnAfterGetRecord and OnAfterGetCurrRecord run (they may set the part's filters again), and then the part's filters
//! outside the link are those of the kept view, under the link of the new row: a refill that filtered the part on the old
//! row's item hides the new row's lines (`GoToRecord_CurrRecCard_RefillOnI1_PartFindsNoRow`, the logging card's
//! `RF(I2)[g4=I1,g0=I1]`), after `Update(true)` as after `Update(false)` (`GoToRecord_SaveCard_RefillOnI1_PartFindsNoRow`),
//! and on a host Previous (`Previous_CurrRecCard_RefillOnI2_PartFindsNoRow`). A part whose refill ran no Update keeps nothing (`GoToRecord_QuietLinesCard_RefillOnI1_PartFindsI2`),
//! a refill whose view names no row (`GoToRecord_OpenLinesCard_RefillOnI1_PartFindsI2`) shows the new row, and a host without
//! OnAfterGetCurrRecord shows the new row (`GoToRecord_PlainCard_RefillOnI1_PartFindsI2`), as main does.
//!
//! The runner kept the filters the move's own refill set, so it showed the new row's lines. Now:
//! - the part keeps its view at such an Update, asked from a host control's OnValidate or a host action (`keep_part_view`, by
//!   `pageops.rs` `ask_update_refresh`);
//! - a test call that types into the part, filters it or runs its action marks what it kept as touched; the part's own moves
//!   and reads leave it untouched (`note_kept_view_touch`, by `dirty_step.rs`);
//! - at a move of a host that declares OnAfterGetCurrRecord, a linked part whose view outside the link differs from the kept one
//!   gets the kept one back before it follows the link (`kept_view_at_host_move`, by `parts.rs` `sync_parts_with`), under
//!   assumption `part-view-kept-at-host-move`: only an untouched part, on the probe's pages and tables line for line
//!   (`part_kept_view_pins.rs`), on a measured route and move. A GoToRecord onto the row the host stands on, in such a cell,
//!   is refused: BC shows no row there, which main's path does not. Every other such part keeps main's path. What runs
//!   after the move runs as on main.
//!
//! A part whose view still equals the kept one at the move, and every part on a host without OnAfterGetCurrRecord, keeps
//! main's path. A part without a source table has no view and keeps nothing; whether BC's answer for its Update is measured
//! is `no_source_part_own_update`'s rule, which serves the measured shapes and refuses the others (al-runner issue 10340).

use super::parts::LINK_GROUP;
use super::pinned_shape::TestCall;
use super::state::KeptPartView;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;

const ENTRY: Assumption = Assumption::PartViewKeptAtHostMove;

/// The refusal of a GoToRecord onto the row the host stands on, in a measured cell: BC shows no row
/// (`GoToRecord_CurrRecCard_RefillOnI1_ThenGoToRecordAgain_PartFindsNoRow`), but which triggers that move runs on the host
/// and whether the part reads the link again are not measured, and here a Card host's part reads nothing then.
const REFUSAL: &str = "a GoToRecord onto the row a host with OnAfterGetCurrRecord stands on, while its part's view differs \
     from the one the part kept from its own CurrPage.Update (BC sets the kept view back; the triggers of this move are not \
     measured)";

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
    pub(super) fn keep_part_view(&mut self, st: &St) -> Result<(), Signal> {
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
            return self.no_source_part_own_update(st, &host);
        }
        let view = Self::view_outside_link(&self.page_rec(st).borrow());
        st.borrow_mut().part_kept_view.keep(view);
        Ok(())
    }

    /// A move of `host` makes part `child` (control `idx`) follow the link. When `host` declares OnAfterGetCurrRecord and the
    /// part's view outside the link differs from the one it kept, the kept view comes back, in the measured cells only;
    /// elsewhere the move keeps main's path. Whether it came back: the caller then puts the link first
    /// (`kept_view_link_first`).
    pub(super) fn kept_view_at_host_move(&mut self, host: &St, idx: usize, child: &St) -> Result<bool, Signal> {
        if child.borrow().part_kept_view.kept().is_none() || !self.declares(host, "onaftergetcurrrecord") {
            return Ok(false);
        }
        let rec = self.page_rec(child);
        let kept = {
            let c = child.borrow();
            let Some(kept) = c.part_kept_view.kept() else {
                return Ok(false);
            };
            if Self::same_view_outside_link(&Self::view_outside_link(&rec.borrow()), kept) {
                return Ok(false);
            }
            kept.filters.clone()
        };
        match self.kept_view_in_cell(host, idx, child) {
            CellMove::Served => {}
            CellMove::Refused => return unsupported(REFUSAL),
            CellMove::Unmeasured => return Ok(false),
        }
        assume(ENTRY);
        {
            let mut r = rec.borrow_mut();
            r.filters.retain(|f| f.group == LINK_GROUP);
            r.filters.extend(kept);
        }
        Ok(true)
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
        r.filters = link;
    }

    /// A test call `call` on page `st`: a call that types into a part, filters it or runs one of its actions ends what the
    /// part kept being untouched (only moves and reads keep it).
    pub(super) fn note_kept_view_touch(st: &St, call: Option<TestCall>) {
        let Some(call) = call else {
            return;
        };
        if st.borrow().host.is_none() || st.borrow().part_kept_view.kept().is_none() {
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
        if !keeps {
            st.borrow_mut().part_kept_view.note_touched();
        }
    }

    /// Whether the move is one the probe's cells measure: the host opened on a measured route and still shows that view, the
    /// move is a measured one, the part is untouched since it kept its view, and the host and the part are the probe's pages
    /// and tables line for line.
    fn kept_view_in_cell(&self, host: &St, idx: usize, child: &St) -> CellMove {
        let route = {
            let h = host.borrow();
            h.still_as_opened()
                && h.cursor == Cursor::Row
                && !h.draft
                && (h.test_open_edit() || h.trapped_run_after_view_and_record())
        };
        // GoToRecord_CurrRecCard_RefillOnI1_PartFindsNoRow, Next_ and GoToKey_CurrRecCard_RefillOnI1_PartFindsNoRow and
        // Previous_CurrRecCard_RefillOnI2_PartFindsNoRow.
        let move_measured = matches!(
            self.host_move_running,
            Some(m) if m == HostMove::moved(PageMethod::GoToRecord)
                || m == HostMove::moved(PageMethod::GoToKey)
                || m == HostMove::moved(PageMethod::Next)
                || m == HostMove::moved(PageMethod::Previous)
        );
        let stayed = self.host_move_running == Some(HostMove::stayed(PageMethod::GoToRecord));
        let cell = || route && child.borrow().part_kept_view.untouched() && self.kept_view_pages(host, idx, child);
        match (move_measured, stayed) {
            (true, _) if cell() => CellMove::Served,
            (_, true) if cell() => CellMove::Refused,
            _ => CellMove::Unmeasured,
        }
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

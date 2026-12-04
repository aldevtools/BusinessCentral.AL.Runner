//! A part's view kept from its own `CurrPage.Update(false)` that a control's OnValidate of its top-level host asked for, set
//! back when the host, which declares OnAfterGetCurrRecord, moves (al-runner issue 10255; corpus PR <PROBE_PR>,
//! pages/parts/PartRefillCurrRec.al, open, measured on BC 27.5, 28.5 and 29.0).
//!
//! On BC the part takes the filters its Rec holds when such an Update runs as its view. When the host moves, the host's
//! OnAfterGetRecord and OnAfterGetCurrRecord run (they may set the part's filters again), and then the part's filters
//! outside the link are those of the kept view, under the link of the new row: a refill that filtered the part on the old
//! row's item hides the new row's lines (`GoToRecord_CurrRecCard_RefillOnI1_PartFindsNoRow`, the logging card's
//! `RF(I2)[g4=I1,g0=I1]`). A part whose refill ran no Update keeps nothing (`GoToRecord_QuietLinesCard_RefillOnI1_PartFinds`),
//! a refill whose view names no row (`GoToRecord_OpenLinesCard_RefillOnI1_PartFinds`) shows the new row, and a host without
//! OnAfterGetCurrRecord shows the new row (`GoToRecord_PlainCard_RefillOnI1_PartFindsI2`), as main does.
//!
//! The runner kept the filters the move's own refill set, so it showed the new row's lines. Now:
//! - the part keeps its view at such an Update (`keep_part_view`, by `pageops.rs` `ask_update_refresh`);
//! - at a move of a host that declares OnAfterGetCurrRecord, a linked part whose view outside the link differs from the kept one
//!   gets the kept one back before it follows the link (`kept_view_at_host_move`, by `parts.rs` `sync_parts_with`), under
//!   assumption `part-view-kept-at-host-move`, only on the probe's pages line for line (`part_kept_view_pins.rs`), on the
//!   routes, steps and moves its cells take; every other such part is refused there;
//! - after that, only the test calls the cells make go on (`refuse_after_kept_view`, by `dirty_step.rs`).
//!
//! A part whose view still equals the kept one at the move, and every part on a host without OnAfterGetCurrRecord, keeps
//! main's path.

use super::page_run_close::PageRunCall;
use super::parts::LINK_GROUP;
use super::pinned_shape::{PartStep, TestCall};
use super::state::KeptPartView;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;

const ENTRY: Assumption = Assumption::PartViewKeptAtHostMove;

/// The refusal at a host move whose part kept another view outside the measured cells.
const REFUSAL: &str = "a host with OnAfterGetCurrRecord moved while its part's view differs from the one the part kept from \
     its own CurrPage.Update in a host control's OnValidate or action (BC sets the kept view back; measured only on the \
     probe's pages)";

/// The refusal of a later call the cells do not make.
const AFTER_REFUSAL: &str = "a test call after a host move set a part's kept view back that the probe's cells do not make \
     (not pinned)";

impl Session {
    /// Part `st` asked for `CurrPage.Update(save)`: inside a control's OnValidate or an action of its top-level host, and
    /// outside a host move and the open, the part keeps the view its Rec holds now (see the module).
    pub(super) fn keep_part_view(&mut self, st: &St, save: bool) {
        let (host, _) = Self::tree_root(st);
        if Rc::ptr_eq(&host, st) || host.borrow().host.is_some() {
            return;
        }
        let asked_by_host = {
            let h = host.borrow();
            h.open && (h.control_onvalidate.is_some() || h.in_action)
        };
        if !asked_by_host || self.host_move_running.is_some() || self.part_open_running {
            return;
        }
        let view = Self::view_outside_link(&self.page_rec(st).borrow(), !save);
        st.borrow_mut().kept_view.keep(view);
    }

    /// A move of `host` makes part `child` (control `idx`) follow the link. When `host` declares OnAfterGetCurrRecord and the
    /// part's view outside the link differs from the one it kept, the kept view comes back, in the measured cells only;
    /// elsewhere the move is refused.
    pub(super) fn kept_view_at_host_move(&mut self, host: &St, idx: usize, child: &St) -> Result<(), Signal> {
        let Some(kept) = child.borrow().kept_view.kept().cloned() else {
            return Ok(());
        };
        if !self.declares(host, "onaftergetcurrrecord") {
            return Ok(());
        }
        let rec = self.page_rec(child);
        if Self::same_view_outside_link(&Self::view_outside_link(&rec.borrow(), kept.update_false), &kept) {
            return Ok(());
        }
        if !self.kept_view_in_cell(host, idx, child, &kept)? {
            return unsupported(REFUSAL);
        }
        assume(ENTRY);
        {
            let mut r = rec.borrow_mut();
            r.filters.retain(|f| f.group == LINK_GROUP);
            r.filters.extend(kept.filters.iter().cloned());
        }
        child.borrow_mut().kept_view.note_restored();
        Ok(())
    }

    /// After the part follows the new link, its link filters come before the kept ones: the part's `Filter.GetFilter` on the
    /// link field reads the new row's value (`GoToRecord_CurrRecCard_RefillOnI1_FilterText_IsI2`).
    pub(super) fn kept_view_link_first(&self, child: &St) {
        if !child.borrow_mut().kept_view.take_order_pending() {
            return;
        }
        let rec = self.page_rec(child);
        let mut r = rec.borrow_mut();
        let (mut link, rest): (Vec<FieldFilter>, Vec<FieldFilter>) = std::mem::take(&mut r.filters)
            .into_iter()
            .partition(|f| f.group == LINK_GROUP);
        link.extend(rest);
        r.filters = link;
    }

    /// After a host move set a part's kept view back, the test calls the probe's cells make on the host and that part go on;
    /// every other call is refused.
    pub(super) fn refuse_after_kept_view(&self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let Some(call) = call else {
            return Ok(());
        };
        let (root, part) = Self::tree_root(st);
        let restored = {
            let r = root.borrow();
            r.parts.iter().any(|(_, c)| c.borrow().kept_view.restored())
        };
        if !restored {
            return Ok(());
        }
        let let_through = match (part, call) {
            (_, TestCall::Read) => true,
            (None, TestCall::Write(_)) => true,
            (
                None,
                TestCall::Page(
                    PageMethod::GoToRecord
                    | PageMethod::GoToKey
                    | PageMethod::Next
                    | PageMethod::Previous
                    | PageMethod::Close,
                ),
            ) => true,
            (
                Some(_),
                TestCall::Page(PageMethod::First | PageMethod::Last | PageMethod::GoToKey | PageMethod::Filter),
            ) => true,
            (Some(_), TestCall::Other(m)) => m == PageMethod::GetFilter || Self::field_read(m),
            _ => false,
        };
        if let_through {
            Ok(())
        } else {
            unsupported(AFTER_REFUSAL)
        }
    }

    /// Whether the move is one the probe's cells measure: the host and the part are the probe's pages line for line, the host
    /// opened on a measured route, and the test's calls since the open, the move last, are those of a cell.
    fn kept_view_in_cell(&mut self, host: &St, idx: usize, child: &St, kept: &KeptPartView) -> Result<bool, Signal> {
        if !kept.update_false || !self.kept_view_pages(host, idx, child) {
            return Ok(false);
        }
        let route = {
            let h = host.borrow();
            h.still_as_opened()
                && h.cursor == Cursor::Row
                && !h.draft
                && (h.test_open_edit()
                    || (h.caught_by_trap
                        && !h.modal
                        && h.trapped_run == Some(PageRunCall::VariableAfterSetTableViewAndSetRecord)))
        };
        let move_measured = matches!(
            self.host_move_running,
            Some(m) if m == HostMove::moved(PageMethod::GoToRecord)
                || m == HostMove::moved(PageMethod::GoToKey)
                || m == HostMove::moved(PageMethod::Next)
        );
        Ok(route && move_measured && Self::part_steps(child).is_some_and(|s| steps_measured(&s)))
    }

    /// The view of `rec` outside the link's filter group.
    fn view_outside_link(rec: &al_builtins::value::RecordState, update_false: bool) -> KeptPartView {
        KeptPartView {
            filters: rec.filters.iter().filter(|f| f.group != LINK_GROUP).cloned().collect(),
            key: rec.key,
            ascending: rec.ascending,
            marked_only: rec.marked_only,
            update_false,
        }
    }

    fn same_view_outside_link(a: &KeptPartView, b: &KeptPartView) -> bool {
        crate::records::same_filters(&a.filters, &b.filters)
            && a.key == b.key
            && a.ascending == b.ascending
            && a.marked_only == b.marked_only
    }
}

/// The test's calls on the host and the part since the open, the running move last, as the cells make them (the host's value
/// reads left out): the field's SetValue on the first row, then GoToRecord (`GoToRecord_CurrRecCard_RefillOnI1_PartFindsNoRow`
/// and every cell that starts so), Next (`Next_CurrRecCard_RefillOnI1_PartFinds`) or GoToKey
/// (`GoToKey_CurrRecCard_RefillOnI1_PartFinds`); with the part's First between them
/// (`GoToRecord_CurrRecCard_RefillOnI1_PartReadBeforeMove_PartFinds`); and a second GoToRecord to a third row
/// (`GoToRecord_CurrRecCard_RefillOnI1_ThenThirdItem_PartFinds`).
fn steps_measured(steps: &[PartStep]) -> bool {
    use PartStep::{Host, Own};
    let steps: Vec<PartStep> = steps.iter().copied().filter(|s| *s != Host(TestCall::Read)).collect();
    let goto = Host(TestCall::Page(PageMethod::GoToRecord));
    match steps.as_slice() {
        [Host(TestCall::Write(_)), m] => {
            *m == goto
                || *m == Host(TestCall::Page(PageMethod::Next))
                || *m == Host(TestCall::Page(PageMethod::GoToKey))
        }
        [Host(TestCall::Write(_)), first, m] => {
            (*first == Own(TestCall::Page(PageMethod::First)) || *first == goto) && *m == goto
        }
        _ => false,
    }
}

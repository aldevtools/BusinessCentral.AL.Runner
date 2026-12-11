//! Whether the test moved a page off the routes of the hand-on cells of assumption `by-value-validate-hand-on` (corpus PR 2060 at
//! 65a023b96e, record/filters/ByValueHandOnView.al, open): `A_Validate_HopPage_*` :3897-4374 open a card or a list by OpenEdit,
//! OpenView or OpenNew, move a list by GoToKey, Next or Last, type the key of a new card, invoke the action that validates and
//! close; `A_Validate_Proc_PageAction_*` :2421-2466 and `A_Validate_Proc_TempPageAction_*` :3805-3868 do the same with GoToKey,
//! Invoke and Close. Every other call of the test on the page (a First, Previous, GoToRecord, New, a filter, a write of
//! another field, a lookup) sets `PageState::off_hand_on_cells`, which the route predicates of the hand-on read
//! (`PageState::opened_by_a_stored_hand_on_cell_route`, `_temporary_`). Set by `Session::note_hand_on_route_call`, from
//! `pageops.rs` `page_op_inner` for a TestPage and for a control of it; cleared when the page opens (`page_open.rs`).

use super::*;
use al_builtins::page_op::PageMethod;
use al_ir::Binding;

impl Session {
    /// A TestPage call `method` is about to run on `page`, on the control `target` when it names one: sets
    /// `PageState::off_hand_on_cells` unless a cell has the call (see the file header).
    pub(super) fn note_hand_on_route_call(&self, page: &St, method: PageMethod, target: Option<&ControlTarget>) {
        let in_cells = matches!(
            method,
            PageMethod::GoToKey
                | PageMethod::Next
                | PageMethod::Last
                | PageMethod::Invoke
                | PageMethod::Close
                | PageMethod::Trap
                | PageMethod::OpenEdit
                | PageMethod::OpenView
                | PageMethod::OpenNew
        ) || Self::field_read(method)
            || (method == PageMethod::SetValue && self.types_key_of_new_row(page, target));
        if !in_cells {
            page.borrow_mut().off_hand_on_cells = true;
        }
    }

    /// Whether a SetValue on `target` of `page` types the first field of the primary key of the card the test's own OpenNew
    /// opened of a page with no SourceTableView (`A_Validate_HopPage_Card_OpenNewIdTyped` :4030).
    fn types_key_of_new_row(&self, page: &St, target: Option<&ControlTarget>) -> bool {
        let Some(&ControlTarget::Control(control)) = target else {
            return false;
        };
        let engine = self.engine();
        // With a SourceTableView BC counts the typed row (`_CardSourceTableView_OpenNewIdTyped` :3963: the page's Rec n=3, the
        // copy n=5), which the runtime does not yet: that route keeps main.
        let has_view = engine.object_facts[page.borrow().object as usize].has_source_table_view;
        if has_view || !(page.borrow().opened_new_by_test() && self.has_source(page)) {
            return false;
        }
        let Binding::Field(field) = page_of(&engine, page).controls[control].binding else {
            return false;
        };
        let table = self.page_rec(page).borrow().table as usize;
        let first_key_field = engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.keys.first())
            .and_then(|k| k.first());
        first_key_field == Some(&field)
    }
}

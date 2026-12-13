//! What the FactBoxes area says about `Editable()` of a field of a part and `TestPart.Editable()` of the part (al-runner issue
//! 10797). Entry: `part_field_editable`, which `TestField.Editable()` (`controls.rs`) asks for every field, and
//! `factbox_part_editable`, which `TestPart.Editable()` (`open/repeater_new_line.rs` `test_page_editable`) asks first.
//!
//! BC's rule, the same on every major the probes run on (assumption factbox-part-not-editable, until the corpus pins the probes): a
//! CardPart or a ListPart with a source table that its host declares in the FactBoxes area is not editable.
//! - A field bound to the part's record reads `Editable()` No, and `TestPart.Editable()` reads No, in every cell: on a row
//!   or not; whatever the field's own Editable (none, true, false, a true expression) and type (Decimal, Code, Boolean);
//!   linked by `field(...)`, unlinked or through Provider; a part of the page or of a page extension; behind a part control
//!   that says nothing, `Editable = true` or `Editable = false`; with part-page triggers; on a Card, a List, a Document and
//!   a ListPlus, with a source table or (a Card) without, a Card that says `Editable = false`; opened by every route of the
//!   cells (FactBoxPartEditable.al, corpus PR 2211; FactBoxPartNeighbours.al, corpus PR 2229; CardPartNoRowNeighbours.al
//!   `FactBox`, corpus PR 2206).
//! - A field bound to a page variable of the part follows the mode the host OPENED in, not its mode now: No when the host
//!   opened for edit (OpenEdit, Page.Run, RunModal, also after the View action: FactBoxPartNeighbours.al
//!   `Card_OpenEdit_ViewAction`); its own answer on a CardPart that opened for view or new (OpenView, OpenNew, also after
//!   the Edit action: `Card_OpenView_EditAction` `..Y.`), whatever its own Editable (`FbCardFields`); No on a ListPart
//!   (`FbList`, `FbListFields`: `..N.` after OpenView and OpenNew), which is the FactBoxes area's doing (the content ListPart
//!   `MainList` reads `..Y.` there); No behind a part control that says `Editable = false` (`False_OpenView`,
//!   `False_OpenNew`).
//! - `Enabled()` is not changed: it reads Yes in every cell, as the runner's own answer does.
//!
//! Gated on what the cells have (`measured_factbox`); every other shape keeps the earlier answer: a host the cells do not
//! open (another page type, a part, a lookup, a route other than the test's OpenEdit, OpenView and OpenNew, Run of a Page
//! variable after SetRecord caught by `TestPage.Trap`, and the static `Page.RunModal(Id, Rec)` answered by a handler; the
//! Edit or View action only after OpenEdit or OpenView), code that set the Editable of the host or the part, a part page
//! that says `Editable = false` or has no source table, a part control with any property but ApplicationArea, SubPageLink
//! (`field(...)` entries), Provider and a literal Editable, and a field bound to anything but the record or a page
//! variable of the part (an expression, an element of a page array, a field of another record variable, a variable of a
//! base page).

use super::page_run_close::PageRunCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The facts of a measured FactBox part that decide the answer of a page-variable field.
struct FactBox {
    /// A page variable reads No: the host opened for edit, the part is a ListPart, or its part control says
    /// `Editable = false`. Else it keeps its own answer.
    variable_no: bool,
}

impl Session {
    /// `Editable()` of field `read` of a part, where an owner says more than the field: the FactBoxes area first, then the
    /// part control (`part_field_gate`). `None`: the field answers by itself.
    pub(super) fn part_field_editable(&mut self, st: &St, read: usize) -> Result<Option<bool>, Signal> {
        match self.factbox_field_editable(st, read) {
            Some(b) => Ok(Some(b)),
            None => self.part_field_gate(st, read, true),
        }
    }

    /// What the FactBoxes area says about `Editable()` of control `read` of part `st`: `Some(false)` where the module header's
    /// rule answers No, `None` where the control answers by itself.
    fn factbox_field_editable(&mut self, st: &St, read: usize) -> Option<bool> {
        let fb = self.measured_factbox(st)?;
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[read];
        // No cell has a control bound to an element of a page array or to a field of another record variable.
        let other_source =
            control.array_element.is_some() || control.var_field.is_some() || control.array_element_field.is_some();
        if control.kind != ir::ControlKind::Field || other_source {
            return None;
        }
        let no = match control.binding {
            // Quantity, Ref, Flag, "No.", QtyTrue, QtyExpr: `N` in every cell.
            ir::Binding::Field(_) => true,
            // NoteField (see the module header).
            ir::Binding::Var(_) => fb.variable_no,
            _ => return None,
        };
        assume(Assumption::FactboxPartNotEditable);
        no.then_some(false)
    }

    /// What the FactBoxes area says about `TestPart.Editable()` of part `st`: `Some(false)` on a measured FactBox part (the
    /// last letter of every FactBox read of the cells).
    pub(in crate::pages) fn factbox_part_editable(&mut self, st: &St) -> Option<bool> {
        self.measured_factbox(st)?;
        assume(Assumption::FactboxPartNotEditable);
        Some(false)
    }

    /// The facts of part `st` when it is a FactBox part of a shape the cells have (see the module header), else `None`.
    fn measured_factbox(&self, st: &St) -> Option<FactBox> {
        let (host, idx) = st.borrow().host.clone()?;
        let host = host.upgrade()?;
        let opened_for_edit = {
            let h = host.borrow();
            if !opened_on_a_cell_route(&h) || !code_left_editable_alone(&h) {
                return None;
            }
            h.opened_in() == PageMode::Edit
        };
        if !code_left_editable_alone(&st.borrow()) || st.borrow().lookup {
            return None;
        }
        let engine = self.engine();
        let control = &page_of(&engine, &host).controls[idx];
        if !control.factbox || !field_link_or_none(control.part_link.as_ref()) {
            return None;
        }
        let mut says_read_only = false;
        for (name, value) in &control.props {
            match (name.as_str(), value) {
                ("applicationarea" | "subpagelink" | "provider", _) => {}
                ("editable", ir::PropVal::Lit(v)) => says_read_only = !is_true(v),
                _ => return None,
            }
        }
        let host_type = engine.object_facts[host.borrow().object as usize].page_type_lower();
        let list_part = match engine.object_facts[st.borrow().object as usize].page_type_lower() {
            "listpart" => true,
            "cardpart" => false,
            _ => return None,
        };
        if !matches!(host_type, "card" | "list" | "document" | "listplus") || self.says_editable_false(st) {
            return None;
        }
        drop(engine);
        self.has_source(st).then_some(FactBox {
            variable_no: opened_for_edit || list_part || says_read_only,
        })
    }
}

/// Whether page `h` is a top page opened on a route of the cells and not in lookup mode: the test's OpenEdit, OpenView or
/// OpenNew, Run of a Page variable after SetRecord caught by `TestPage.Trap`, or the static `Page.RunModal(Id, Rec)`
/// answered by a ModalPageHandler, as it opened; or, after OpenEdit or OpenView, the Edit or View action since
/// (FactBoxPartNeighbours.al `Card_OpenView_EditAction`, `Card_OpenEdit_ViewAction`).
fn opened_on_a_cell_route(h: &PageState) -> bool {
    if h.host.is_some() || !h.open || h.lookup || h.lookup_kind != LookupKind::None || h.lookup_page_from_table {
        return false;
    }
    if h.mode_switched_since_open {
        return h.opened_by_test && !h.modal && h.opened_in() != PageMode::New;
    }
    h.test_open_edit()
        || h.test_open_view()
        || h.test_open_new()
        || (h.caught_by_trap && !h.modal && h.trapped_run == Some(PageRunCall::VariableAfterSetRecord))
        || h.static_run_modal_with_record()
}

/// Whether no code set the page's Editable: no `CurrPage.Editable(..)` while it opened or after, no preset of a Page variable.
fn code_left_editable_alone(s: &PageState) -> bool {
    s.open_editable == OpenEditable::Unset
        && !s.editable_set_after_open
        && !s.editable_off
        && s.editable_preset.is_none()
}

/// Whether `link` is no link, or `SubPageLink` with `field(...)` entries only and no SubPageView (Provider or not).
fn field_link_or_none(link: Option<&ir::PartLink>) -> bool {
    link.is_none_or(|l| l.view.is_none() && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..))))
}

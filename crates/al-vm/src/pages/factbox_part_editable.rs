//! What the FactBoxes area says about `Editable()` of a field of a part and `TestPart.Editable()` of the part (al-runner issue
//! 10797). Entry: `part_field_editable`, which `TestField.Editable()` (`controls.rs`) asks for every field, and
//! `factbox_part_editable`, which `TestPart.Editable()` (`open/repeater_new_line.rs` `test_page_editable`) asks first.
//!
//! BC's rule, the same on every major the probes run on (assumption factbox-part-not-editable, until the corpus pins the probes): a
//! CardPart or a ListPart with a source table that its host declares in the FactBoxes area is not editable.
//! - A field bound to the part's record reads `Editable()` No, and `TestPart.Editable()` reads No, in every cell: on a row
//!   or (on a Card opened with OpenEdit or OpenNew) not; whatever the field's own Editable (none, true, false, a true expression) and type (Decimal, Code, Boolean);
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
//!   `MainList` reads `..Y.` there).
//! - A field behind a part control that says the literal `Editable = false` reads No in every cell (`False_OpenView`,
//!   `False_OpenNew`). That read is not this module's: `part_field_gate` answers it on its pin
//!   (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`) before every other fact, clean, so
//!   `factbox_field_editable` leaves it to the gate. `TestPart.Editable()` behind that control is read here (the last letter of those cells).
//! - `Enabled()` is not changed: it reads Yes in every cell, as the runner's own answer does.
//!
//! A FactBox of the row a Create action started reads No too, on its own rule (`new_row_links.rs`
//! `started_factbox_read_only`, assumption run-object-create-onto-view).
//!
//! Gated on what the cells have (`measured_factbox`), every fact by equality; every other shape keeps the earlier answer:
//! - the host and its route as a pair a cell has (`pair_measured`): a top Card, List, Document or ListPlus opened by the
//!   test's OpenEdit or OpenView; a Card also by the test's OpenNew, by Run of a Page variable after SetRecord caught by
//!   `TestPage.Trap` (`Card_PageRun`), by the static `Page.RunModal(Id, Rec)` answered by a ModalPageHandler
//!   (`Card_RunModal`), by OpenView then the Edit action (`Card_OpenView_EditAction`) and by OpenEdit then the View action
//!   (`Card_OpenEdit_ViewAction`); never a lookup, a part or a modal page;
//! - the row states the cells have: a host with a source table on a row (OpenNew: its new row); a Card without a source
//!   table (`NoSrc_*`) only with OpenEdit or OpenView; a part on no row only on a Card opened with OpenEdit
//!   (`Card_OpenEdit_NoLines`) or OpenNew (`Card_OpenNew`), and on OpenNew only on no row; a host that says
//!   `Editable = false` only as in `CardRO_OpenEdit`: a Card with a source table opened with OpenEdit, the host and the
//!   part on a row; a part control's literal `Editable = true` only on a Card with a source table opened with OpenEdit,
//!   OpenView, OpenNew or Run behind Trap (`FbCardTrue`), its `Editable = false` only on a Card with a source table opened
//!   with OpenEdit or OpenView, the part on a row, or OpenNew (`FbCardFalse`);
//! - no code that set the Editable of the host or the part; a host and a part page without SourceTableTemporary or
//!   SourceTableView; a part page with a source table that does not say `Editable = false` and that no page extension
//!   extends; a part control with no property but ApplicationArea, SubPageLink (`field(...)` entries), Provider and a
//!   literal Editable;
//! - a field bound to the part's record or to a page variable of the part page (not an expression, an element of a page
//!   array or a field of another record variable).
//!
//! The assumption is marked where the answer is No; where a page-variable field keeps its own answer, the runner answers as
//! before and marks nothing.

use super::page_run_close::PageRunCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The facts of a measured FactBox part that decide the answer of a page-variable field.
struct FactBox {
    /// A page variable reads No: the host opened for edit or the part is a ListPart. Else it keeps its own answer.
    variable_no: bool,
    /// The part control's literal `Editable`, if it says one.
    control_editable: Option<bool>,
}

impl Session {
    /// `Editable()` of field `read` of a part, where an owner says more than the field: the FactBoxes area first, then a
    /// host Card that says `Editable = false` (`read_only_host_part`), then the part control (`part_field_gate`). `None`:
    /// the field answers by itself.
    pub(super) fn part_field_editable(&mut self, st: &St, read: usize) -> Result<Option<bool>, Signal> {
        // The cells read fields bound to the part's record.
        let bound = matches!(
            page_of(&self.engine(), st).controls[read].binding,
            ir::Binding::Field(_)
        );
        if bound && self.started_factbox_read_only(st) {
            return Ok(Some(false));
        }
        self.refuse_other_part_editable(st, bound)?;
        if let Some(b) = self.factbox_field_editable(st, read) {
            return Ok(Some(b));
        }
        if self.read_only_host_part_field(st, read)? {
            return Ok(Some(false));
        }
        self.part_field_gate(st, read, true)
    }

    /// What the FactBoxes area says about `Editable()` of control `read` of part `st`: `Some(false)` where the module header's
    /// rule answers No, `None` where the control answers by itself.
    fn factbox_field_editable(&mut self, st: &St, read: usize) -> Option<bool> {
        let fb = self.measured_factbox(st)?;
        // A part control that says the literal `Editable = false` is `part_field_gate`'s: it answers No for any field behind
        // it, on its pin (corpus:"LT PnG Part Rows"/ReadOnlyPartSetValue `ro-descr-editable`), and the pass stays clean.
        if fb.control_editable == Some(false) {
            return None;
        }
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
        if !no {
            return None;
        }
        assume(Assumption::FactboxPartNotEditable);
        Some(false)
    }

    /// What the FactBoxes area says about `TestPart.Editable()` of part `st`: `Some(false)` on a measured FactBox part (the
    /// last letter of every FactBox read of the cells) and on a FactBox of the row a Create action started.
    pub(in crate::pages) fn factbox_part_editable(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        if self.started_factbox_read_only(st) {
            return Ok(Some(false));
        }
        self.refuse_other_part_editable(st, true)?;
        if self.measured_factbox(st).is_none() {
            return Ok(None);
        }
        assume(Assumption::FactboxPartNotEditable);
        Ok(Some(false))
    }

    /// The facts of part `st` when it is a FactBox part of a shape the cells have (see the module header), else `None`.
    fn measured_factbox(&self, st: &St) -> Option<FactBox> {
        let (host, idx) = st.borrow().host.clone()?;
        let host = host.upgrade()?;
        let (route, host_on_row) = {
            let h = host.borrow();
            if !code_left_editable_alone(&h) {
                return None;
            }
            (cell_route(&h)?, h.cursor == Cursor::Row)
        };
        if !code_left_editable_alone(&st.borrow()) || st.borrow().lookup {
            return None;
        }
        let part_on_row = st.borrow().cursor == Cursor::Row;
        let engine = self.engine();
        let control = &page_of(&engine, &host).controls[idx];
        if !control.factbox || !field_link_or_none(control.part_link.as_ref()) {
            return None;
        }
        let mut control_editable = None;
        for (name, value) in &control.props {
            match (name.as_str(), value) {
                ("applicationarea" | "subpagelink" | "provider", _) => {}
                ("editable", ir::PropVal::Lit(v)) => control_editable = Some(is_true(v)),
                _ => return None,
            }
        }
        let (host_object, part_object) = (host.borrow().object as usize, st.borrow().object as usize);
        let list_part = match engine.object_facts[part_object].page_type_lower() {
            "listpart" => true,
            "cardpart" => false,
            _ => return None,
        };
        let card = match engine.object_facts[host_object].page_type_lower() {
            "card" => true,
            "list" | "document" | "listplus" => false,
            _ => return None,
        };
        let plain = |o: usize| {
            !engine.program.objects[o].properties.iter().any(|(k, _)| {
                k.eq_ignore_ascii_case("SourceTableTemporary") || k.eq_ignore_ascii_case("SourceTableView")
            })
        };
        if !plain(host_object) || !plain(part_object) || !page_of(&engine, st).extensions.is_empty() {
            return None;
        }
        drop(engine);
        let state = HostState {
            card,
            says_read_only: self.says_editable_false(&host),
            control_editable,
            has_source: self.has_source(&host),
            on_row: host_on_row,
            part_on_row,
        };
        if !pair_measured(route, &state) || self.says_editable_false(st) || !self.has_source(st) {
            return None;
        }
        Some(FactBox {
            variable_no: matches!(
                route,
                CellRoute::OpenEdit | CellRoute::RunTrapped | CellRoute::RunModal | CellRoute::ViewAfterEdit
            ) || list_part,
            control_editable,
        })
    }
}

/// How the cells open the host (`cell_route`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum CellRoute {
    /// The test's OpenEdit.
    OpenEdit,
    /// The test's OpenView.
    OpenView,
    /// The test's OpenNew.
    OpenNew,
    /// Run of a Page variable after SetRecord, caught by `TestPage.Trap`.
    RunTrapped,
    /// The static `Page.RunModal(Id, Rec)` answered by a ModalPageHandler.
    RunModal,
    /// The test's OpenView, then the Edit action.
    EditAfterView,
    /// The test's OpenEdit, then the View action.
    ViewAfterEdit,
}

/// The facts of the host and the part's row that `pair_measured` asks.
struct HostState {
    /// The host is a Card (else a List, a Document or a ListPlus).
    card: bool,
    /// The host's own property says `Editable = false`.
    says_read_only: bool,
    /// The part control's literal `Editable`, if it says one.
    control_editable: Option<bool>,
    has_source: bool,
    /// The host is on a row (OpenNew: its new row).
    on_row: bool,
    /// The part is on a row.
    part_on_row: bool,
}

/// The route of a top page `h` that a cell opens so, not in lookup mode; `None` for any other.
fn cell_route(h: &PageState) -> Option<CellRoute> {
    if h.host.is_some() || !h.open || h.lookup || h.lookup_kind != LookupKind::None || h.lookup_page_from_table {
        return None;
    }
    if h.mode_switched_since_open {
        if !h.opened_by_test || h.modal {
            return None;
        }
        return match (h.opened_in(), h.mode) {
            (PageMode::View, PageMode::Edit) => Some(CellRoute::EditAfterView),
            (PageMode::Edit, PageMode::View) => Some(CellRoute::ViewAfterEdit),
            _ => None,
        };
    }
    if h.test_open_edit() {
        Some(CellRoute::OpenEdit)
    } else if h.test_open_view() {
        Some(CellRoute::OpenView)
    } else if h.test_open_new() {
        Some(CellRoute::OpenNew)
    } else if h.caught_by_trap && !h.modal && h.trapped_run == Some(PageRunCall::VariableAfterSetRecord) {
        Some(CellRoute::RunTrapped)
    } else if h.static_run_modal_with_record() {
        Some(CellRoute::RunModal)
    } else {
        None
    }
}

/// Whether a cell has the host type, route and row state `s` together (see the module header).
fn pair_measured(route: CellRoute, s: &HostState) -> bool {
    let open_edit_or_view = matches!(route, CellRoute::OpenEdit | CellRoute::OpenView);
    if !(s.card || open_edit_or_view) {
        return false;
    }
    // A part control with a literal Editable: only where the cells read one (review round 3), on a Card with a source table
    // that does not say `Editable = false`. `Editable = true`: FactBoxPartEditable.al `FbCardTrue`, opened with OpenEdit
    // (also on no row), OpenView, OpenNew and Run behind Trap. `Editable = false`: FactBoxPartNeighbours.al `FbCardFalse`,
    // opened with OpenEdit or OpenView on a row, and with OpenNew.
    if let Some(literal) = s.control_editable {
        let route_measured = if literal {
            matches!(
                route,
                CellRoute::OpenEdit | CellRoute::OpenView | CellRoute::OpenNew | CellRoute::RunTrapped
            )
        } else {
            match route {
                CellRoute::OpenEdit | CellRoute::OpenView => s.part_on_row,
                CellRoute::OpenNew => true,
                _ => false,
            }
        };
        if !(s.card && s.has_source && !s.says_read_only && route_measured) {
            return false;
        }
    }
    // A host that says `Editable = false`: only the state of `CardRO_OpenEdit`, a Card with a source table opened with
    // OpenEdit, on a row, its parts on a row (review round 2).
    if s.says_read_only {
        return s.card && route == CellRoute::OpenEdit && s.has_source && s.on_row && s.part_on_row;
    }
    if !s.has_source {
        return s.card && open_edit_or_view && s.part_on_row;
    }
    if !s.on_row {
        return false;
    }
    match route {
        CellRoute::OpenNew => !s.part_on_row,
        CellRoute::OpenEdit if s.card => true,
        _ => s.part_on_row,
    }
}

/// Whether no code set the page's Editable: no `CurrPage.Editable(..)` while it opened or after, no preset of a Page variable.
fn code_left_editable_alone(s: &PageState) -> bool {
    s.open_editable == OpenEditable::Unset
        && !s.editable_set_after_open
        && !s.editable_off
        && s.editable_preset.is_none()
}

/// Whether `link` is no link, or `SubPageLink` with `field(...)` entries only and no SubPageView (Provider or not).
pub(super) fn field_link_or_none(link: Option<&ir::PartLink>) -> bool {
    link.is_none_or(|l| l.view.is_none() && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..))))
}

//! Editable() of a field of a part whose host page says `Editable = false`: it reads No, whatever binds it (al-runner issue
//! 10726). Entry: `read_only_host_part_field`, asked by `TestField.Editable()` (`controls.rs`) before `part_field_gate`.
//!
//! Probe corpus PR 2204, tests/al-language/pages/parts/ReadOnlyHostPartCells.al, codeunit 80792 "LT RHP Tests" (assumption
//! `read-only-host-controls` until it is in the pin), and corpus PR 2144 `OpenEdit_ReadOnlyCardHost_PartCells`,
//! `OpenView_ReadOnlyCardHost_PartCells`. Every major of the corpus CI agrees in every cell. The deciding fact is the host page's
//! own `Editable = false`. Every field of each part reads No under it, and the cells show that no other fact changes that:
//! - the binding: a field of Rec, a page variable, a page variable whose control says `Editable = true`, an element of a
//!   page array (`Qty`, `Plain`, `PlainOwnOn`, `Cell1` in every `*Ro*` test; an element of the types PR 2144 measured);
//! - the host: a Card without a source table (`*_RoHost*`), a Card over a table (`*_RoSrcHost`), a Document
//!   (`*_RoDocHost`), a ListPlus (`*_RoPlusHost`);
//! - the route: OpenEdit, OpenView (`OpenEdit_RoHost`, `OpenView_RoHost`), OpenNew (`OpenNew_RoSrcHost`), TestPage.Trap
//!   with Page.Run (`PageRun_RoHost`), Page.RunModal with a handler (`RunModal_RoHost`);
//! - the part: a ListPart, a CardPart, a ListPart that says `Editable = true` (`Cells`, `CardCells`, `EdCells`); the part
//!   control: no property, `Editable = true`, inside a group of the host, in `area(FactBoxes)`, linked by SubPageLink
//!   (`CellsEdOn`, `GrpCells`, `FbCells`, `Linked`);
//! - the rows: one row, an empty table (`*_RoHost_Empty`), the part's second row after Next() (`OpenEdit_RoHost_PartNext`);
//! - the part control's properties (`*_RoPropHost`): ApplicationArea, Caption, UpdatePropagation, Visible, Enabled and
//!   Editable from a variable that is true, `Enabled = false`, `Editable = false` (`AaCells`, `CapCells`, `UpdCells`,
//!   `VisCells`, `EnVarCells`, `EdVarCells`, `EnOffCells`, `EdOffCells`), where the same controls read Yes under a host
//!   that does not say `Editable = false` (`*_PropHost`; `EdOffCells` No);
//! - the part page: one that says `Editable = false` (`RoCells`), one whose OnOpenPage calls `CurrPage.Editable(true)`
//!   (`CodeCells`);
//! - the field control's properties (`Props`): `Enabled = false`, Editable, Enabled and Visible from a variable, ToolTip,
//!   Caption, ApplicationArea;
//! - the host's code: OnOpenPage's `CurrPage.Editable(true)` on a host that says `Editable = false` (`*_RoCodeHost`).
//!
//! A host made read-only another way is not this rule: OnOpenPage's `CurrPage.Editable(false)` leaves the part's page
//! variables Yes (`OpenEdit_LockedHost`), and so does the test's OpenView (`OpenView_Host`, `OpenView_SrcHost`). Those
//! answer as before.
//!
//! Every other shape answers as before: a part of a part, a host of another page type or in lookup mode, a part that is no
//! ListPart or CardPart, a page extension of the host or the part, a control a page extension adds, and a control bound to
//! another expression.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether control `idx` of part `st` reads Editable() No because the part's host page says `Editable = false` (see the
    /// module header).
    pub(super) fn read_only_host_part_field(&self, st: &St, idx: usize) -> bool {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return false;
        };
        if !self.says_editable_false(&host) || !self.read_only_host_part_shape(&host, st, idx) {
            return false;
        }
        // A field of Rec or a page variable, or an element of a page array of a type probe corpus PR 2144 measured as its
        // plain-variable twin (`array_element_of_measured_type`; `Cell1` here is an element of an array of Decimal).
        let plain = matches!(
            page_of(&self.engine(), st).controls[idx].binding,
            ir::Binding::Field(_) | ir::Binding::Var(_)
        );
        if !plain && self.array_element_of_measured_type(st, idx) != Some(true) {
            return false;
        }
        assume(Assumption::ReadOnlyHostControls);
        true
    }

    /// The host, part and control facts the cells hold fixed: a field control of a ListPart or a CardPart, shown by a Card, a
    /// Document or a ListPlus that is no part and not in lookup mode; no page extension of either (so no control one adds).
    fn read_only_host_part_shape(&self, host: &St, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let facts = &engine.object_facts;
        let (h, s) = (host.borrow(), st.borrow());
        control.kind == ir::ControlKind::Field
            && h.host.is_none()
            && !h.lookup
            && matches!(
                facts[h.object as usize].page_type_lower(),
                "card" | "document" | "listplus"
            )
            && matches!(facts[s.object as usize].page_type_lower(), "listpart" | "cardpart")
            && !self.page_extended(h.object as usize)
            && !self.page_extended(s.object as usize)
    }
}

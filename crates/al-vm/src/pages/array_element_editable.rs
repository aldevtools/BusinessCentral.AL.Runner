//! Editable() of a page's own control bound to an element of a one-dimensional page array (`field(Cell1; CellData[1])`,
//! `ir::Control::array_element`): it answers as a control bound to a plain page variable does in the same state (al-runner
//! issue 10710). Entry: `array_element_editable`, asked by `control_editable` (format.rs).
//!
//! Probe corpus PR 2144, tests/al-language/pages/array-element-fields/ArrayElementCellEditable.al, codeunit 78883 "LT ACE
//! Tests" (assumption `array-element-control-editable` until it is in the pin). It reads every array-element cell next to a
//! plain-variable twin, and the two answer alike in every state, on every major of the corpus CI. Served are only the facts
//! it measured, each by equality:
//! - the element's type: Decimal, Integer, Text, Code, Boolean, Date or Option (`OpenEdit_CardHost_ListPartCells`,
//!   `OpenView_CardHost_ListPartCells`);
//! - the page, by OpenEdit and by OpenView: a ListPart or a CardPart shown by a Card that is no part and does not say
//!   `Editable = false` (`*_CardHost_ListPartCells`, `*_CardHost_ListPartSecondRow`, `*_CardHost_CardPartCells`,
//!   `*_CardHost_PartControlEditableFalse`, `*_CardHost_PartControlEditableVariableTrue`, `*_CardHost_ReadOnlyRepeaterCells`),
//!   or a Card or a List that is no part (`*_CardOwnCells`, `*_SourceCardOwnCells`, `*_ReadOnlyCardHost_OwnCells`,
//!   `*_ListPageCells`, `*_ReadOnlyListPageCells`);
//! - the row: a stored row, none (an empty table: `*_CardHost_ListPartEmpty`, `*_CardHost_CardPartEmpty`, `*_ListPageEmpty`,
//!   `*_SourceCardEmpty`, `*_InsertListEmpty`, `*_CardHost_InsertListPartEmpty`, `*_InsertCardEmpty`), or a row not stored
//!   yet: the new line of a List and of a ListPart after New() by OpenEdit (`OpenEdit_InsertList_NewLine`,
//!   `OpenEdit_CardHost_InsertListPartNewLine`), a Card's new record after New() by OpenEdit and by OpenNew
//!   (`OpenEdit_InsertCard_New`, `OpenNew_InsertCard`);
//! - the route: the test's own OpenEdit or OpenView of that Card or List, or its OpenNew of a Card, its mode not switched
//!   since, not in lookup mode;
//! - the part control: no Visible or an expression for it, false or true (`*_PartControlHiddenVar`, `*_PartControlShownVar`;
//!   `Visible = false` hides the part from the TestPage, `*_PartControlHiddenLit`); its Enabled is `part_field_gate`'s
//!   (`*_PartControlEnabledLit`, `*_PartControlEnabledVar`);
//! - page code: no `CurrPage.Editable` assignment, except `CurrPage.Editable(false)` in OnOpenPage of a Card that is no part
//!   (`*_CurrPageEditableFalseCard`); no page extension of the page or its host.
//!
//! Measured and refused: a part of a Card that says `Editable = false` reads No for both cells
//! (`*_ReadOnlyCardHost_PartCells`), where the plain-variable path answers Yes (al-runner issue 10726); the element refuses
//! rather than copy that answer. A part control that says `Enabled = false` leaves both cells Yes (`*_PartControlEnabledOff`);
//! `part_field_gate` refuses it for every field. A two-dimensional element (`GridData[1, 2]`, Yes, `*_GridAndSumCells`) has no
//! `array_element` and stays refused with any other expression. Every other page type, route, element type, a request page,
//! a part of a part, a CardPart's new record and a new row by OpenView refuse.

use super::*;

/// What `control_editable` does with a control.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum ArrayElementEditable {
    /// Not a control bound to an element of a page array.
    NotElement,
    /// An element in a measured state: it answers as a plain page variable does.
    AsVariable,
    /// An element in a state the probe did not measure: refused.
    Unmeasured,
}

impl Session {
    /// How control `idx` of page `st` answers Editable() as an element of a page array (see the module header).
    pub(super) fn array_element_editable(&self, st: &St, idx: usize) -> ArrayElementEditable {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let Some((slot, _)) = page.controls[idx].array_element else {
            return ArrayElementEditable::NotElement;
        };
        let object = st.borrow().object as usize;
        let measured_type = matches!(
            engine.program.objects[object].globals.get(slot).map(|g| &g.ty),
            Some(RtType::Array(_, el)) if matches!(
                **el,
                RtType::Decimal
                    | RtType::Integer
                    | RtType::Text(_)
                    | RtType::Code(_)
                    | RtType::Boolean
                    | RtType::Date
                    | RtType::Option(_)
            )
        );
        drop(engine);
        if measured_type && self.array_element_state_measured(st) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ArrayElementControlEditable);
            ArrayElementEditable::AsVariable
        } else {
            ArrayElementEditable::Unmeasured
        }
    }

    /// The page, row and route facts of the module header: a ListPart or CardPart shown by a Card the test opened, neither of
    /// them read-only by its own property or page code, or a Card or List the test opened; no page extension on either page.
    fn array_element_state_measured(&self, st: &St) -> bool {
        let facts = &self.engine.object_facts;
        let page_type = facts[st.borrow().object as usize].page_type_lower();
        let host = st.borrow().host.as_ref().map(|(h, part)| (h.upgrade(), *part));
        if self.page_extended(st.borrow().object as usize) {
            return false;
        }
        let draft = st.borrow().draft;
        match host {
            Some((Some(host), part)) => {
                let host_type = facts[host.borrow().object as usize].page_type_lower();
                matches!(page_type, "listpart" | "cardpart")
                    && host_type == "card"
                    && Self::opened_by_test_for_edit_or_view(&host.borrow())
                    && (!draft || (page_type == "listpart" && host.borrow().test_open_edit()))
                    && Self::editable_code_measured(&st.borrow(), false)
                    && !st.borrow().lookup
                    && Self::editable_code_measured(&host.borrow(), false)
                    && !self.says_editable_false(&host)
                    && !self.page_extended(host.borrow().object as usize)
                    && self.part_visible_measured(&host, part)
            }
            Some((None, _)) => false,
            None => {
                let s = st.borrow();
                let card = page_type == "card";
                matches!(page_type, "card" | "list")
                    && (Self::opened_by_test_for_edit_or_view(&s) || (card && Self::opened_by_test_for_new(&s)))
                    && (!draft || s.mode != PageMode::View)
                    && Self::editable_code_measured(&s, card)
                    && !self.is_request_page(st)
            }
        }
    }

    /// Page code assigned `CurrPage.Editable` only as the probe measured: never, or (`open_page_false`, a Card that is no part)
    /// once, to false, in OnOpenPage (`*_CurrPageEditableFalseCard`). An assignment in OnInit, after the open or to true is
    /// not measured.
    fn editable_code_measured(s: &PageState, open_page_false: bool) -> bool {
        !s.editable_set_after_open
            && (s.open_editable == OpenEditable::Unset
                || (open_page_false && s.open_editable == OpenEditable::InOpenPage(false)))
    }

    /// The host's part control `part` says nothing about Visible or has an expression for it (measured false and true); a
    /// literal is not measured (`Visible = false` hides the part from the TestPage).
    fn part_visible_measured(&self, host: &St, part: usize) -> bool {
        !matches!(
            page_of(&self.engine(), host).controls[part].prop("visible"),
            Some(ir::PropVal::Lit(_))
        )
    }

    /// The test's own OpenEdit or OpenView of a page that is no part, its mode not switched since, not in lookup mode.
    fn opened_by_test_for_edit_or_view(s: &PageState) -> bool {
        (s.test_open_edit() || s.test_open_view()) && !s.mode_switched_since_open && !s.lookup
    }

    /// The test's own OpenNew of a page that is no part, its mode not switched since, not in lookup mode.
    fn opened_by_test_for_new(s: &PageState) -> bool {
        s.opened_by_test
            && s.mode == PageMode::New
            && !s.modal
            && s.host.is_none()
            && !s.mode_switched_since_open
            && !s.lookup
    }
}

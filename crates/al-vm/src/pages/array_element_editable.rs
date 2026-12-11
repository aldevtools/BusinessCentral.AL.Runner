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
//! - the page: a ListPart or a CardPart shown by a Card that is no part, does not say `Editable = false` and did not call
//!   `CurrPage.Editable(false)` (`OpenEdit_CardHost_*`), or a Card or a List that is no part (`*_CardOwnCells`,
//!   `OpenEdit_SourceCardOwnCells`, `OpenEdit_ReadOnlyCardHost_OwnCells`, `*_ListPageCells`, `OpenEdit_ReadOnlyListPageCells`);
//! - the route: the test's own OpenEdit or OpenView of that Card or List, its mode not switched since, not in lookup mode;
//! - `CurrPage.Editable(false)` only on a Card that is no part (`*_CurrPageEditableFalseCard`).
//!
//! Measured and refused: a part of a Card that says `Editable = false` reads No for both cells
//! (`OpenEdit_ReadOnlyCardHost_PartCells`), where the plain-variable path answers Yes (al-runner issue 10726); the element
//! refuses rather than copy that answer. A two-dimensional element (`GridData[1, 2]`, Yes, `*_GridAndSumCells`) has no
//! `array_element` and stays refused with any other expression. Every other page type, route, element type, a request page
//! and a part of a part refuse.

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

    /// The page and route facts of the module header: a ListPart or CardPart shown by a Card the test opened that says nothing
    /// to make it read-only,
    /// or a Card or List the test opened.
    fn array_element_state_measured(&self, st: &St) -> bool {
        let facts = &self.engine.object_facts;
        let page_type = facts[st.borrow().object as usize].page_type_lower();
        let host = st.borrow().host.as_ref().map(|(h, _)| h.upgrade());
        match host {
            Some(Some(host)) => {
                let host_type = facts[host.borrow().object as usize].page_type_lower();
                matches!(page_type, "listpart" | "cardpart")
                    && host_type == "card"
                    && Self::opened_by_test_for_edit_or_view(&host.borrow())
                    && !st.borrow().editable_off
                    && !st.borrow().lookup
                    && !host.borrow().editable_off
                    && !self.says_editable_false(&host)
            }
            Some(None) => false,
            None => {
                matches!(page_type, "card" | "list")
                    && Self::opened_by_test_for_edit_or_view(&st.borrow())
                    && !(st.borrow().editable_off && page_type != "card")
                    && !self.is_request_page(st)
            }
        }
    }

    /// Whether page `st`'s own property says `Editable = false`.
    pub(super) fn says_editable_false(&self, st: &St) -> bool {
        self.engine.program.objects[st.borrow().object as usize]
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Editable") && v.trim().eq_ignore_ascii_case("false"))
    }

    /// The test's own OpenEdit or OpenView of a page that is no part, its mode not switched since, not in lookup mode.
    fn opened_by_test_for_edit_or_view(s: &PageState) -> bool {
        (s.test_open_edit() || s.test_open_view()) && !s.mode_switched_since_open && !s.lookup
    }
}

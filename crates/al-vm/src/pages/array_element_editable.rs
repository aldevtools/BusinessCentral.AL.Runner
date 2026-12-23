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
//! - the page, by OpenEdit and by OpenView: a ListPart or a CardPart shown by a Card that is no part, has no source table and
//!   does not say `Editable = false` (`*_CardHost_ListPartCells`, `*_CardHost_ListPartSecondRow`, `*_CardHost_CardPartCells`,
//!   `*_CardHost_PartControlEditableFalse`, `*_CardHost_PartControlEditableVariableTrue`, `*_CardHost_ReadOnlyRepeaterCells`),
//!   or a Card or a List that is no part (`*_CardOwnCells`, `*_SourceCardOwnCells`, `*_ReadOnlyCardHost_OwnCells`,
//!   `*_ListPageCells`, `*_ReadOnlyListPageCells`);
//! - the row: a stored row, none (an empty table: `*_CardHost_ListPartEmpty`, `*_CardHost_CardPartEmpty`, `*_ListPageEmpty`,
//!   `*_SourceCardEmpty`, `*_InsertListEmpty`, `*_CardHost_InsertListPartEmpty`, `*_InsertCardEmpty`), or a row not stored
//!   yet: the line a New() call started on a List and on a ListPart by OpenEdit (`OpenEdit_InsertList_NewLine`,
//!   `OpenEdit_CardHost_InsertListPartNewLine`), a Card's new record after New() by OpenEdit (`OpenEdit_InsertCard_New`) and
//!   the unsaved record of OpenNew of a Card over a table (`OpenNew_InsertCard`); the empty-table cells read the new line the
//!   open itself landed on, the table still empty (`NewLineEntry::OpenOverEmptyTable`). Not a new line reached later by
//!   `Next()` or left by a filter, also not after an earlier `New()` (`NewLineEntry`), not in a page that says
//!   `Editable = false`;
//! - the route: the test's own OpenEdit or OpenView of that Card or List, or its OpenNew of a Card, its mode not switched
//!   since, not in lookup mode;
//! - the part control: directly in the host's `area(Content)` (no group around it, not in `area(FactBoxes)`), no property
//!   but ApplicationArea, Editable, Enabled (`part_field_gate`'s: `*_PartControlEnabledLit`, `*_PartControlEnabledVar`) and
//!   a Visible expression, false or true (`*_PartControlHiddenVar`, `*_PartControlShownVar`; `Visible = false` hides the
//!   part from the TestPage, `*_PartControlHiddenLit`); no SubPageLink, SubPageView or Provider;
//! - page code: no `CurrPage.Editable` assignment (in OnInit, a part's included, in OnOpenPage, after the open), except
//!   `CurrPage.Editable(false)` in OnOpenPage of a Card that is no part (`*_CurrPageEditableFalseCard`); no page extension of
//!   the page or its host.
//!
//! Not served here: a part of a Card that says `Editable = false` reads No for both cells (`*_ReadOnlyCardHost_PartCells`);
//! `read_only_host_part` answers that before this rule is asked (al-runner issue 10726). A part control that says `Enabled = false` leaves both cells Yes (`*_PartControlEnabledOff`);
//! `part_field_gate` refuses it for every field. A two-dimensional element (`GridData[1, 2]`, Yes, `*_GridAndSumCells`) has no
//! `array_element` and stays refused with any other expression. Every other page type, route, element type, a request page,
//! a part of a part, a CardPart's new record and a new row by OpenView refuse.

use super::*;

/// How a page came onto the line not stored yet it stands on (`PageState::new_line_entry`). Each entry to such a line sets
/// it, so it describes the current line, not an earlier one (`new_by_call` stays set after the page moves off the line).
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub(crate) enum NewLineEntry {
    /// No such line since the page opened.
    #[default]
    None,
    /// `start_draft`: a `New()` call, OpenNew's record, a filter on a page opened by OpenNew.
    Started,
    /// The open of a top-level page landed on it, the page's own or one of its parts', over a source table that held no row
    /// (`note_open_new_line_landings`).
    OpenOverEmptyTable,
    /// `Next()` from the typed row of a ListPart whose link is not applied (`part_host_state/no_row.rs`).
    BelowStoredRow,
    /// Any other landing: a move (`Next()`), a filter, a refresh, the open over a view a filter left empty.
    Moved,
}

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
        let Some(measured_type) = self.array_element_of_measured_type(st, idx) else {
            return ArrayElementEditable::NotElement;
        };
        if measured_type && self.array_element_state_measured(st) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ArrayElementControlEditable);
            ArrayElementEditable::AsVariable
        } else {
            ArrayElementEditable::Unmeasured
        }
    }

    /// Whether control `idx` of page `st`, bound to an element of a page array, is an element of a type the probe measured
    /// (Decimal, Integer, Text, Code, Boolean, Date or Option); `None` for a control that is no such element.
    pub(super) fn array_element_of_measured_type(&self, st: &St, idx: usize) -> Option<bool> {
        let engine = self.engine();
        let (slot, _) = page_of(&engine, st).controls[idx].array_element?;
        let object = st.borrow().object as usize;
        Some(matches!(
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
        ))
    }

    /// The page, row and route facts of the module header: a ListPart or CardPart shown by a Card without a source table the
    /// test opened, neither of them read-only by its own property or page code, or a Card or List the test opened; no page
    /// extension on either page.
    fn array_element_state_measured(&self, st: &St) -> bool {
        let facts = &self.engine.object_facts;
        let page_type = facts[st.borrow().object as usize].page_type_lower();
        let host = st.borrow().host.as_ref().map(|(h, part)| (h.upgrade(), *part));
        if self.page_extended(st.borrow().object as usize) {
            return false;
        }
        let draft = st.borrow().draft;
        // A row not stored yet is measured as the line a `New()` call started (`*_NewLine`, `OpenEdit_InsertCard_New`), as the
        // new line the open landed on over an empty table, still empty (`OpenEdit_InsertListEmpty`,
        // `OpenEdit_CardHost_InsertListPartEmpty`), and as OpenNew's record (`OpenNew_InsertCard`). A new line reached later
        // (`Next()`, a filter, also after an earlier `New()` or over an empty table) and a saved OpenNew record are not.
        let entry = st.borrow().new_line_entry;
        let new_line_measured = !draft
            || entry == NewLineEntry::Started
            || (entry == NewLineEntry::OpenOverEmptyTable && self.source_table_empty(st));
        match host {
            Some((Some(host), part)) => {
                let host_type = facts[host.borrow().object as usize].page_type_lower();
                matches!(page_type, "listpart" | "cardpart")
                    && host_type == "card"
                    && self.page_source_table(&host).is_none()
                    && Self::opened_by_test_for_edit_or_view(&host.borrow())
                    && (!draft || (page_type == "listpart" && new_line_measured && host.borrow().test_open_edit()))
                    && Self::editable_code_measured(&st.borrow(), false)
                    && !st.borrow().lookup
                    && Self::editable_code_measured(&host.borrow(), false)
                    && !self.says_editable_false(&host)
                    && !self.page_extended(host.borrow().object as usize)
                    && self.part_control_measured(&host, part)
            }
            Some((None, _)) => false,
            None => {
                let s = st.borrow();
                let card = page_type == "card";
                let open_new = card && Self::opened_by_test_for_new(&s);
                let row = if open_new {
                    draft && s.draft_from_open && self.page_source_table(st).is_some()
                } else {
                    !draft || (new_line_measured && s.mode == PageMode::Edit)
                };
                matches!(page_type, "card" | "list")
                    && (Self::opened_by_test_for_edit_or_view(&s) || open_new)
                    && row
                    && !(draft && self.says_editable_false(st))
                    && Self::editable_code_measured(&s, card)
                    && !self.is_request_page(st)
            }
        }
    }

    /// At the end of the open of top-level page `st` (`open_page`): a landing on the new line during the open, of the page or of
    /// one of its parts (a part lands as its host opens, `sync_parts_at_list_open`), was the open's own. Only one over a source
    /// table that holds no row is measured (`NewLineEntry::OpenOverEmptyTable`).
    pub(super) fn note_open_new_line_landings(&self, st: &St) {
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, part)| part.clone()).collect();
        for page in std::iter::once(st.clone()).chain(parts) {
            if page.borrow().new_line_entry == NewLineEntry::Moved && self.source_table_empty(&page) {
                page.borrow_mut().new_line_entry = NewLineEntry::OpenOverEmptyTable;
            }
        }
    }

    /// The page's source table, not temporary, holds no row at all, whatever the page's filters (the `*Empty` cells empty the
    /// table); a filter that leaves no row of a table that has some is not measured.
    pub(super) fn source_table_empty(&self, st: &St) -> bool {
        self.source_table_holds(st, 0)
    }

    /// The source table of `st`, not temporary, holds exactly `rows` rows.
    pub(super) fn source_table_holds(&self, st: &St, rows: usize) -> bool {
        let rec = self.page_rec(st);
        if rec.borrow().temporary {
            return false;
        }
        let (Ok(t), Some(_)) = (self.table(&rec), self.page_source_table(st)) else {
            return false;
        };
        let Ok(cx) = self.cx_for(&rec, &t) else {
            return false;
        };
        self.store.count(&cx, &t, &[]).ok() == Some(rows as _)
    }

    /// Page code assigned `CurrPage.Editable` only as the probe measured: never, or (`open_page_false`, a Card that is no part)
    /// once, to false, in OnOpenPage (`*_CurrPageEditableFalseCard`). An assignment in OnInit (a part's OnInit runs before the
    /// part opens and leaves `editable_preset`), after the open or to true is not measured.
    fn editable_code_measured(s: &PageState, open_page_false: bool) -> bool {
        s.editable_preset.is_none()
            && !s.editable_set_after_open
            && (s.open_editable == OpenEditable::Unset
                || (open_page_false && s.open_editable == OpenEditable::InOpenPage(false)))
    }

    /// The host's part control `part` is as the cells have it: directly in the host's Content area (a FactBox is not measured),
    /// no group around it, and no property
    /// but ApplicationArea, Editable, Enabled (both `part_field_gate`'s) and a Visible expression (measured false and true,
    /// `*_PartControlHiddenVar`, `*_PartControlShownVar`). A SubPageLink, SubPageView or Provider, a group around the part and a
    /// literal Visible are not measured (`Visible = false` hides the part from the TestPage, `*_PartControlHiddenLit`).
    fn part_control_measured(&self, host: &St, part: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[part];
        control.parent.is_none()
            && !control.factbox
            && control.props.iter().all(|(name, value)| match name.as_str() {
                "applicationarea" | "editable" | "enabled" => true,
                "visible" => !matches!(value, ir::PropVal::Lit(_)),
                _ => false,
            })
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

//! `CurrPage.Update` in a control's OnValidate on a list whose filter, set in that OnValidate, leaves the row the page stands on
//! (al-runner issue 6924): the cell that says which row the page settles on, and what it reads. The row is the next row of the
//! new view, else the one before it (`Session::settled_row`, the one owner of that choice).
//!
//! The cell: a List with only OnAfterGetCurrRecord and DelayedInsert, over a table, opened with OpenEdit or OpenView; the OnValidate
//! of a control bound to a page variable calls `CurrPage.SaveRecord()` then `CurrPage.Update(false)` and sets one single-value
//! filter in filter group 0 or 2, before or after the Update. The page settles after the trigger on a row, with one
//! OnAfterGetCurrRecord (corpus testpage/RzUpdateFromValidate.al, RZG_Edit_G0Before_B_G1_DropsRow `A:start B;A:updated B;A:done B;C:C`,
//! RZG_Edit_G0Before_F_G1_DropsRow the last row settles on the one before it `C:E`, RZG_Edit_G2After_A_G2_DropsRow the first row
//! `C:B`, RZG_View_G0Before_B_G1_DropsRow under OpenView), or on none when the filter leaves no row (`refresh_left_row_empty`).
//! Which of the eight Edit and View cells with the filter before or after the Update, in group 0 or 2, are pinned is
//! `left_row_cell`'s table.
//!
//! Entry points: `left_row_cell` (the predicate), `settles_left_row` (the gate of `run_refresh`), `refresh_left_row_empty` (a
//! filter that leaves no row) and `window_at_settled_row` (the rows the client holds after it).

use super::pinned_shape::PLAIN_PROPERTIES;
use super::*;
use crate::pages::state::{CurrPageSave, LookupKind, OpenEditable, ValidateStart};
use al_builtins::filter::FilterExpr;

/// The cell a page is in, and whether the cell pins the view left without rows.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) struct LeftRow {
    /// The cells that measure the two ends of the view: the filter leaves no row (RZG_Edit_G2After_B_G9_EmptyView,
    /// RZG_View_G0Before_B_G9_EmptyView, RZG_View_G2After_B_G9_EmptyView) and the row settled on is the first of the view
    /// (RZG_Edit_G2After_A_G2_DropsRow, RZG_View_G0Before_A_G2_DropsRow, RZG_View_G2After_A_G2_DropsRow). The same three cells.
    ends_pinned: bool,
}

/// What `settles_left_row` found: the page declares no row trigger (main's refresh), or it is in a left-row cell.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum LeftSettle {
    NoRowTriggers,
    /// `first`: the row settled on is the first of the view, so the client holds that one row (`window_at_settled_row`).
    Cell {
        first: bool,
    },
}

impl Session {
    /// The cell page `st` is in after the OnValidate that started at `start`, every fact by equality with its pin (module
    /// comment); `None` for every other page, so that main's refresh stays:
    /// - the page: PageType List, DelayedInsert true, OnAfterGetCurrRecord and none of OnAfterGetRecord, OnNewRecord, OnFindRecord
    ///   and OnNextRecord; no part; no page extension and no subscriber to an event of the page; no property or control
    ///   property but those of page 88915 and the ones that only show text (`left_row_page_props_only`); no OnInit or OnOpenPage,
    ///   and no run-time `CurrPage.Editable` or `LookupMode` call (`left_row_page_run_time_state`);
    /// - how it opened: over a stored table, by the test, with OpenEdit or OpenView;
    /// - Rec's view: the primary key ascending, no mark, not marked-only, filter group 0 (what every RZG cell reads);
    /// - the OnValidate: only a control bound to a page variable written by the test (`var_control_written_after`), calls
    ///   `[SaveRecord, Update(false)]`, no record call that moved Rec, no field of Rec assigned, nothing of the page's table
    ///   written;
    /// - the filters: none before, after it one single-value filter on a field outside the primary key, set before the Update
    ///   (group 0 or 2) or after it (group 0 or 2) under OpenEdit (RZG_Edit_{G0,G2}{Before,After}_*), and under OpenView
    ///   before it in group 0 or after it in group 2 (RZG_View_G0Before_*, RZG_View_G2After_*).
    ///
    /// Not here, on the cell's own pins: the row settled on being the first of the view and the empty view, which only
    /// `ends_pinned` cells serve (`settles_left_row`, `refresh_left_row_empty`).
    pub(super) fn left_row_cell(
        &mut self,
        st: &St,
        start: &ValidateStart,
        without_curr: bool,
    ) -> Result<Option<LeftRow>, Signal> {
        let Some(onvalidate) = &start.ran else {
            return Ok(None);
        };
        let object = st.borrow().object as usize;
        let list = self.engine().object_facts[object].page_type == Some(al_ir::PageType::List);
        if !list {
            return Ok(None);
        }
        let [curr, get, new, find, next] = [
            "onaftergetcurrrecord",
            "onaftergetrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|t| self.declares(st, t));
        // No page extension and no subscriber (no cell has one), and only the properties and control properties of the cell's page.
        if !self.unextended_unsubscribed(st)
            || !self.left_row_page_props_only(st)
            || !self.left_row_page_run_time_state(st)
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let (open_edit, open_view) = {
            let s = st.borrow();
            let no_parts = s.parts.is_empty() && s.hidden_parts.is_empty();
            let opened = no_parts && !rec.borrow().temporary;
            (opened && s.test_open_edit(), opened && s.test_open_view())
        };
        // Filter group and whether the filter is set before the Update, per pinned cell.
        let pinned: &[(i32, bool)] = if open_edit {
            &[(0, true), (0, false), (2, true), (2, false)]
        } else if open_view {
            &[(0, true), (2, false)]
        } else {
            return Ok(None);
        };
        if !([curr, get, new, find, next] == [true, false, false, false, false]
            && self.page_property_true(st, "DelayedInsert")
            && matches!(
                onvalidate.saves.as_slice(),
                [CurrPageSave::SaveRecord, CurrPageSave::Update(false)]
            )
            && !without_curr
            && onvalidate.positioned.is_none()
            && Self::same_values(&start.fields, &rec.borrow().fields)
            && self.var_control_written_after(st, false, true)
            && start.filters.is_empty())
        {
            return Ok(None);
        }
        let table = self.table(&rec)?;
        // Nothing of the page's table written since the OnValidate began (a write to another table, the log of the corpus pages, does
        // not move the view); a Commit or rollback since then emptied the log: not measured.
        let page_table = table.object;
        if !self
            .tx
            .writes_since(onvalidate.record_writes)
            .is_some_and(|w| w.iter().all(|w| w.table != page_table))
        {
            return Ok(None);
        }
        let r = rec.borrow();
        // The view the cells read: primary key ascending, no marks, filter group 0 (SetGroupFilter puts it back).
        if !(r.marks.is_empty()
            && !r.marked_only
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
            && r.filter_group == 0)
        {
            return Ok(None);
        }
        let [f] = r.filters.as_slice() else {
            return Ok(None);
        };
        let combo = (f.group, onvalidate.update_on_filtered_view == Some(true));
        let single_filter = pinned.contains(&combo)
            && !table.keys[0].contains(&f.field)
            && match &f.expr {
                FilterExpr::Eq(_) => true,
                FilterExpr::Range(Some(a), Some(b)) => {
                    Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b))
                }
                _ => false,
            };
        // The two ends of the view: under OpenView in both of its cells, under OpenEdit only in the cell with the filter set
        // after the Update in filter group 2.
        let ends_pinned = open_view || combo == (2, false);
        Ok(single_filter.then_some(LeftRow { ends_pinned }))
    }

    /// Whether the page declares no property but those of the measured page (page 88915: PageType, SourceTable, ApplicationArea,
    /// UsageCategory, DelayedInsert) and the properties that only show text (`PLAIN_PROPERTIES`), and its controls none but the
    /// ones that only show text. A page with Editable, InsertAllowed, ModifyAllowed, SourceTableView, a control property that
    /// reads an expression or any other property is not measured (the new line and blank-row reads depend on them).
    fn left_row_page_props_only(&self, st: &St) -> bool {
        const SHOWS_TEXT: [&str; 4] = ["applicationarea", "tooltip", "caption", "usagecategory"];
        let engine = self.engine();
        let object = st.borrow().object as usize;
        engine.program.objects[object].properties.iter().all(|(k, _)| {
            let k = k.to_ascii_lowercase();
            PLAIN_PROPERTIES.contains(&k.as_str()) || k == "delayedinsert"
        }) && page_of(&engine, st).controls.iter().all(|c| {
            c.props
                .iter()
                .all(|(k, _)| SHOWS_TEXT.contains(&k.to_ascii_lowercase().as_str()))
        })
    }

    /// Whether page `st` still has the run-time state of page 88915 at the end of the OnValidate: the page declares neither OnInit
    /// nor OnOpenPage (88915 has none; its header lists OnOpenPage as not measured), no `CurrPage.Editable(..)` call ran since the
    /// page opened (in OnOpenPage, the OnValidate or a row trigger; `editable_off`, `open_editable`, `editable_set_after_open`,
    /// `editable_set_later`, `editable_preset`), and lookup mode is off (`CurrPage.LookupMode`). No cell sets any of them.
    /// `left_row_page_props_only` reads what the page declares; this reads what page code did to it. What else page code can set
    /// is read where the cell reads it: Rec's key, order, marks and filters (`left_row_cell`), the caption (display text, like
    /// the declared one), a control's Visible, Enabled or Editable (only through a declared expression, refused above), the
    /// table view (Rec's filters) and the open mode (`test_open_edit`, `test_open_view`).
    fn left_row_page_run_time_state(&self, st: &St) -> bool {
        let s = st.borrow();
        let opens_with_code = ["oninit", "onopenpage"].iter().any(|t| self.declares(st, t));
        !opens_with_code
            && !s.editable_off
            && !s.editable_off_in_open
            && s.open_editable == OpenEditable::Unset
            && !s.editable_set_after_open
            && s.editable_set_later.is_none()
            && s.editable_preset.is_none()
            && !s.lookup
            && s.lookup_kind == LookupKind::None
    }

    /// Whether a list whose filters left the row it stands on settles on a neighbor row at the refresh of `CurrPage.Update`
    /// (the gate of `run_refresh`): a page that declares none of OnFindRecord, OnNextRecord, OnAfterGetRecord and
    /// OnAfterGetCurrRecord (corpus:"LT RZ Update From Validate", the file header: the same row on the Worksheet and the List without
    /// the row triggers), or the cell of this module, and for the cell the row settled on is the first of the view only in the cells
    /// that measure it (`LeftRow::ends_pinned`). Any other page keeps the refusal.
    pub(super) fn settles_left_row(
        &mut self,
        st: &St,
        start: Option<&ValidateStart>,
        without_curr: bool,
        rec: &Rec,
        settled: &[Value],
    ) -> Result<Option<LeftSettle>, Signal> {
        let triggers = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .iter()
        .any(|t| self.declares(st, t));
        if !triggers {
            return Ok(Some(LeftSettle::NoRowTriggers));
        }
        let Some(start) = start else {
            return Ok(None);
        };
        let Some(cell) = self.left_row_cell(st, start, without_curr)? else {
            return Ok(None);
        };
        // The row settled on is the first of the view only in the cells that measure it.
        let at_settled = Rc::new(RefCell::new(rec.borrow().clone()));
        at_settled.borrow_mut().fields = settled.to_vec().into();
        let first = !self.has_row_before(&at_settled)?;
        Ok((!first || cell.ends_pinned).then_some(LeftSettle::Cell { first }))
    }

    /// A list in the cell whose filter leaves no row at all: it shows no row and lists no new line; under OpenEdit it reads
    /// OnAfterGetCurrRecord twice on the blank row, under OpenView never (corpus:"LT RZ Update From Validate"
    /// RZG_Edit_G2After_B_G9_EmptyView `A:done B;C:;C:`, RZG_View_G2After_B_G9_EmptyView and RZG_View_G0Before_B_G9_EmptyView
    /// `A:done B`; then `current` blank, `first` `No||`, `rows` empty). `false` when the page is not in a cell that pins it.
    pub(super) fn refresh_left_row_empty(
        &mut self,
        st: &St,
        start: Option<&ValidateStart>,
        without_curr: bool,
        rec: &Rec,
    ) -> Result<bool, Signal> {
        let Some(start) = start else {
            return Ok(false);
        };
        if !self
            .left_row_cell(st, start, without_curr)?
            .is_some_and(|l| l.ends_pinned)
        {
            return Ok(false);
        }
        self.show_no_row(st, rec);
        if st.borrow().test_open_edit() {
            let r = (|| {
                for _ in 0..2 {
                    self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
                    self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
                }
                Ok(())
            })();
            self.torn_down_on_error(st, r)?;
        }
        st.borrow_mut().refresh.cancel();
        Ok(true)
    }

    /// The rows the client holds after the refresh settled the list on a neighbor row: that row alone when nothing comes before
    /// it in the view (a `First` on it then reads nothing, `plain_list_first_on_first_row`; corpus:"LT RZ Update From Validate"
    /// RZG_Edit_G2After_A_G2_DropsRow `first` `Yes|B|`), else no row (a `First` reads the first row, RZG_Edit_G0Before_B_G1_DropsRow
    /// `Yes|A|C:A`).
    pub(super) fn window_at_settled_row(&mut self, st: &St, rec: &Rec, first: bool) -> Result<(), Signal> {
        let row = if first {
            let fields = rec.borrow().fields.to_vec();
            Some(crate::pages::WindowRow {
                key: self.row_key(rec)?,
                stored: fields.clone(),
                shown: fields,
            })
        } else {
            None
        };
        let mut s = st.borrow_mut();
        s.window_from_start = row.is_some();
        s.window = row.into_iter().collect::<Vec<_>>().into();
        Ok(())
    }
}

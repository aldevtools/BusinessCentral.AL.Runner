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

use super::*;
use crate::pages::state::{CurrPageSave, ValidateStart};
use al_builtins::filter::FilterExpr;

/// The cell a page is in, and whether the cell pins the view left without rows.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) struct LeftRow {
    /// RZG_Edit_G2After_B_G9_EmptyView, RZG_View_G0Before_B_G9_EmptyView and RZG_View_G2After_B_G9_EmptyView: the filter leaves no row.
    empty_view_pinned: bool,
}

impl Session {
    /// The cell page `st` is in after the OnValidate that started at `start`, every fact by equality with its pin (module
    /// comment); `None` for every other page, so that main's refresh stays:
    /// - the page: PageType List, DelayedInsert true, OnAfterGetCurrRecord and none of OnAfterGetRecord, OnNewRecord, OnFindRecord
    ///   and OnNextRecord; no part;
    /// - how it opened: over a stored table, by the test, with OpenEdit or OpenView;
    /// - the OnValidate: only a control bound to a page variable written by the test (`var_control_written_after`), calls
    ///   `[SaveRecord, Update(false)]`, no record call that moved Rec, no field of Rec assigned, nothing of the page's table
    ///   written;
    /// - the filters: none before, after it one single-value filter on a field outside the primary key, set before the Update
    ///   (group 0 or 2) or after it (group 0 or 2) under OpenEdit (RZG_Edit_{G0,G2}{Before,After}_*), and under OpenView
    ///   before it in group 0 or after it in group 2 (RZG_View_G0Before_*, RZG_View_G2After_*).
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
        // The empty view: under OpenView in both of its cells, under OpenEdit only in the cell with the filter set after the
        // Update in filter group 2.
        let empty_view_pinned = open_view || combo == (2, false);
        Ok(single_filter.then_some(LeftRow { empty_view_pinned }))
    }

    /// Whether a list whose filters left the row it stands on settles on a neighbor row at the refresh of `CurrPage.Update`
    /// (the gate of `run_refresh`): a page that declares none of OnFindRecord, OnNextRecord, OnAfterGetRecord and
    /// OnAfterGetCurrRecord (corpus:"LT RZ Update From Validate", the file header: the same row on the Worksheet and the List without
    /// the row triggers), or the cell of this module. Any other page keeps the refusal.
    pub(super) fn settles_left_row(
        &mut self,
        st: &St,
        start: Option<&ValidateStart>,
        without_curr: bool,
    ) -> Result<bool, Signal> {
        let triggers = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ]
        .iter()
        .any(|t| self.declares(st, t));
        if !triggers {
            return Ok(true);
        }
        let Some(start) = start else {
            return Ok(false);
        };
        Ok(self.left_row_cell(st, start, without_curr)?.is_some())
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
            .is_some_and(|l| l.empty_view_pinned)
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
    pub(super) fn window_at_settled_row(&mut self, st: &St, rec: &Rec) -> Result<(), Signal> {
        let first = !self.has_row_before(rec)?;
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
        s.window = row.into_iter().collect();
        Ok(())
    }
}

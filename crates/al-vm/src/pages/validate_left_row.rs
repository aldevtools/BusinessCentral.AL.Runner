//! `CurrPage.Update` in a control's OnValidate on a list whose filter, set in that OnValidate, leaves the row the page stands on
//! (al-runner issue 6924): the cells that say which row the page settles on, and what it reads, for the pages that declare
//! exactly one of the row triggers. The row is the next row of the new view, else the one before it (`Session::settled_row`,
//! the one owner of that choice).
//!
//! - `LeftRowCell::CurrOnly`: a List with only OnAfterGetCurrRecord, over a table, opened with OpenEdit or OpenView; the
//!   OnValidate calls `CurrPage.SaveRecord()` then `CurrPage.Update(false)` and sets one single-value filter in filter group 0 or
//!   2, before or after the Update. The page settles after the trigger on the row, with one OnAfterGetCurrRecord (corpus
//!   pages/lt-rz-outside-page-moves/RzUpdateFromValidate.al, RZG_Edit_G0Before_B_G1_DropsRow `A:start B;A:updated B;A:done B;C:C`,
//!   RZG_Edit_G0Before_F_G1_DropsRow the last row settles on the one before it `C:E`, RZG_Edit_G2After_A_G2_DropsRow the first row
//!   `C:B`, RZG_View_G0Before_B_G1_DropsRow under OpenView). Served by the gate in `Session::run_refresh` (`settles_left_row`).
//! - `LeftRowCell::GetRecordOnly`: a Worksheet with only OnAfterGetRecord, over a table opened with OpenEdit, or over a temporary
//!   table whose rows the caller handed over before a lookup RunModal; the OnValidate sets one single-value filter in filter group
//!   0 and calls `CurrPage.Update(false)` or `CurrPage.Update(true)`. The page reads the view from the row (`reread_view_from_row`),
//!   as a page with both row triggers does, and stands on the row it settles on: assumption `update-left-row-get-record-only`
//!   (corpus pull request 2408, RTU_DbGetRec_B_G1, RTU_DbGetRec_F_G1, RTU_DbGetRec_A_G2, RTU_DbGetRec_C_G1, RTU_DbGetRec_B_G1_Save,
//!   RTU_TempGetRec_B_G1, RTU_TempGetRec_F_G1, RTU_TempGetRec_A_G2, RTU_TempGetRec_C_G1, RTU_TempGetRec_B_G1_Save). A filter that
//!   leaves no row keeps main's refresh.
//!
//! Entry points: `left_row_cell` (the predicate), `settles_left_row` (the gate of `run_refresh`), `refresh_left_row_get_record`
//! (by `refresh_after_validate_filter`).

use super::*;
use crate::pages::state::{CurrPageSave, ValidateStart};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;

/// A pinned shape of this module (module comment).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum LeftRowCell {
    /// A List with only OnAfterGetCurrRecord (RZG).
    CurrOnly,
    /// A Worksheet with only OnAfterGetRecord (RTU).
    GetRecordOnly,
}

impl Session {
    /// The cell page `st` is in after the OnValidate that started at `start`, every fact by equality with its pin (module
    /// comment); `None` for every other page, so that main's refresh stays:
    /// - the page: DelayedInsert true (CurrOnly) or PageType Worksheet (GetRecordOnly); exactly one of OnAfterGetCurrRecord
    ///   (CurrOnly) and OnAfterGetRecord (GetRecordOnly), and none of OnNewRecord, OnFindRecord and OnNextRecord; no part;
    /// - how it opened: a table page opened by the test with OpenEdit (CurrOnly also OpenView); or a temporary one in a lookup
    ///   RunModal whose rows the caller handed over (`onopenpage_kept_rec`, GetRecordOnly);
    /// - the OnValidate: only a control bound to a page variable written by the test, calls `[SaveRecord, Update(false)]`
    ///   (CurrOnly) or `[Update(false)]` and `[Update(true)]` (GetRecordOnly), no record call that moved Rec, no field of Rec
    ///   assigned, nothing written to the store;
    /// - the filters: none before, after it one single-value filter on a field outside the primary key, in group 0 or 2
    ///   (CurrOnly) or group 0 (GetRecordOnly).
    pub(super) fn left_row_cell(
        &mut self,
        st: &St,
        start: &ValidateStart,
        without_curr: bool,
    ) -> Result<Option<LeftRowCell>, Signal> {
        let Some(onvalidate) = &start.ran else {
            return Ok(None);
        };
        let object = st.borrow().object as usize;
        let page_type = self.engine().object_facts[object].page_type;
        let [curr, get, new, find, next] = [
            "onaftergetcurrrecord",
            "onaftergetrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|t| self.declares(st, t));
        let rec = self.page_rec(st);
        let (cell, groups, saves_ok, opened) = {
            let s = st.borrow();
            let no_parts = s.parts.is_empty() && s.hidden_parts.is_empty();
            let temp = rec.borrow().temporary;
            let saves = onvalidate.saves.as_slice();
            if [curr, get, new, find, next] == [true, false, false, false, false] {
                (
                    LeftRowCell::CurrOnly,
                    [0, 2].as_slice(),
                    matches!(saves, [CurrPageSave::SaveRecord, CurrPageSave::Update(false)]),
                    page_type == Some(al_ir::PageType::List)
                        && no_parts
                        && !temp
                        && (s.test_open_edit() || s.test_open_view()),
                )
            } else if [curr, get, new, find, next] == [false, true, false, false, false] {
                (
                    LeftRowCell::GetRecordOnly,
                    [0].as_slice(),
                    matches!(saves, [CurrPageSave::Update(_)]),
                    page_type == Some(al_ir::PageType::Worksheet)
                        && no_parts
                        && if temp {
                            s.lookup && s.modal && s.host.is_none() && s.onopenpage_kept_rec
                        } else {
                            s.test_open_edit()
                        },
                )
            } else {
                return Ok(None);
            }
        };
        let list_page = match cell {
            LeftRowCell::CurrOnly => self.page_property_true(st, "DelayedInsert"),
            LeftRowCell::GetRecordOnly => true,
        };
        if !(list_page
            && opened
            && saves_ok
            && !without_curr
            && onvalidate.positioned.is_none()
            && Self::same_values(&start.fields, &rec.borrow().fields)
            && self.store.change_counter() == onvalidate.changes
            && self.only_var_control_written(st, false)
            && start.filters.is_empty())
        {
            return Ok(None);
        }
        let table = self.table(&rec)?;
        let r = rec.borrow();
        let single_filter = match r.filters.as_slice() {
            [f] => {
                groups.contains(&f.group)
                    && !table.keys[0].contains(&f.field)
                    && match &f.expr {
                        FilterExpr::Eq(_) => true,
                        FilterExpr::Range(Some(a), Some(b)) => Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
                        _ => false,
                    }
            }
            _ => false,
        };
        Ok(single_filter.then_some(cell))
    }

    /// Whether a list whose filters left the row it stands on settles on a neighbor row at the refresh of `CurrPage.Update`
    /// (the gate of `run_refresh`): a page that declares none of OnFindRecord, OnNextRecord, OnAfterGetRecord and
    /// OnAfterGetCurrRecord (corpus:"LT RZ Update From Validate", the file header: the same row on the Worksheet and the List without
    /// the row triggers), or the `CurrOnly` cell. Any other page keeps the refusal.
    pub(super) fn settles_left_row(
        &mut self,
        st: &St,
        start: Option<&ValidateStart>,
        without_curr: bool,
    ) -> Result<bool, Signal> {
        let triggers = ["onfindrecord", "onnextrecord", "onaftergetrecord", "onaftergetcurrrecord"]
            .iter()
            .any(|t| self.declares(st, t));
        if !triggers {
            return Ok(true);
        }
        let Some(start) = start else {
            return Ok(false);
        };
        Ok(self.left_row_cell(st, start, without_curr)? == Some(LeftRowCell::CurrOnly))
    }

    /// The refresh of the `GetRecordOnly` cell: the page reads the view from the row it settles on (`reread_view_from_row`, without
    /// the row read again, as the page declares no OnAfterGetCurrRecord). `false` when the page is not in the cell, stands on no
    /// stored row, or the view holds no row: main's refresh goes on.
    pub(super) fn refresh_left_row_get_record(
        &mut self,
        st: &St,
        start: &ValidateStart,
        without_curr: bool,
        without_parts: bool,
    ) -> Result<bool, Signal> {
        if self.left_row_cell(st, start, without_curr)? != Some(LeftRowCell::GetRecordOnly) {
            return Ok(false);
        }
        if self.validate_refresh_start(st, without_curr)? != Some(true) || self.view_row_count(st)? == 0 {
            return Ok(false);
        }
        assume(Assumption::UpdateLeftRowGetRecordOnly);
        self.reread_view_from_row(st, without_curr, without_parts, false)?;
        Ok(true)
    }
}

//! The two cells of corpus PR 1873 (EmptyLookupValidate.al, codeunit 76582 "ELK Empty Lookup Tests") that run over a table
//! with a row: the page shows the row, and Cancel reads it again. Both are pinned by the corpus at 600cb7324e, no assumption.
//! - `temp_list_shows_stored_row`: a List with `Editable = false` and `SourceTableTemporary = true` that `Page.RunModal(Id, Rec)`
//!   runs with its return value used, handed a stored record filtered by one `SetRange` value on a key field, over a table
//!   whose one row that view shows, shows that stored row, as a Card does (`record_refusals.rs`): :851
//!   `RunModalTemp_RecNormalWithRow_PkFg0` `M.AGR(Order/ORD-001/GRP-A);M.AGR(..);M.AGCR(..);H(Order/ORD-001/GRP-A,first=Yes)`. Any
//!   other stored record handed to such a page keeps main's blank page.
//! - `static_lookup_list_cancel_reads`: Cancel of such a List that `Page.RunModal(0 or Id, Rec)` runs, standing on the one row of
//!   its view, reads the row again and runs OnAfterGetCurrRecord before the page closes: :400 `RunModal0_NonEmpty_PkFg0_FailFlag`,
//!   :420 `RunModal0_NonEmpty_NoFilter`, :851 (Temp page), :889 `RunModal0_TempRec_WithRow_PkFg0`, :935
//!   `RunModalTemp_TempRec_WithRow` `...;H(Order/ORD-001/GRP-A,first=Yes);L.AGR(..);L.AGCR(..);L.Close`; OK reads nothing (:1142
//!   `Stmt_RunModal0_NonEmpty_PkFg0` ends `H(..,first=Yes);L.Close`). A list with OnFindRecord keeps `cancel_refinds_static_lookup_row`.

use super::empty_view_open::Opener;
use super::*;
use al_builtins::filter::FilterExpr;

impl Session {
    /// Whether `st` is a page of the probe's List shape (`Editable = false`, no InsertAllowed, `SourceTableTemporary` as
    /// `temp_source`) that the static `Page.RunModal` opened in lookup mode (`openers`: the kinds of that call).
    fn lookup_list_cell(&mut self, st: &St, openers: &[Opener], temp_source: bool) -> bool {
        let object = st.borrow().object as usize;
        let is_list = self.engine.object_facts[object].page_type == Some(al_ir::PageType::List);
        let eq = |name: &str, value: &str| {
            self.object_property(object, name)
                .is_some_and(|v| v.eq_ignore_ascii_case(value))
        };
        let temp_ok = if temp_source {
            eq("SourceTableTemporary", "true")
        } else {
            self.object_property(object, "SourceTableTemporary").is_none()
        };
        is_list
            && eq("Editable", "false")
            && self.object_property(object, "InsertAllowed").is_none()
            && temp_ok
            && self.empty_view_opener(st).is_some_and(|o| openers.contains(&o))
            && self.empty_view_page_measured(st)
    }

    /// Whether the table of `rec` holds exactly one row and the view of `rec` (its filters, no marks) shows it.
    fn one_row_in_view(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let (filters, marks) = {
            let r = rec.borrow();
            (r.filters.clone(), r.marked_only || !r.marks.is_empty())
        };
        Ok(!marks && self.stored_rows_passing(rec, Vec::new())? == 1 && self.stored_rows_passing(rec, filters)? == 1)
    }

    /// Whether the page `st` over a temporary source, handed the stored record `r`, shows the stored row (see the module header).
    /// Called before the page takes the record's view.
    pub(super) fn temp_list_shows_stored_row(&mut self, st: &St, r: &Rec) -> Result<bool, Signal> {
        if !self.lookup_list_cell(st, &[Opener::StaticIdLookup], true) {
            return Ok(false);
        }
        let table = self.table(r)?;
        let one_filter = match &r.borrow().filters[..] {
            [f] => {
                f.group == 0
                    && table.keys[0].contains(&f.field)
                    && match &f.expr {
                        FilterExpr::Eq(_) => true,
                        FilterExpr::Range(Some(a), Some(b)) => a.identical(b),
                        _ => false,
                    }
            }
            _ => false,
        };
        Ok(one_filter && self.one_row_in_view(r)?)
    }

    /// Cancel of the lookup List `st` reads its one row again (see the module header).
    pub(in crate::pages) fn static_lookup_list_cancel_reads(&mut self, st: &St) -> Result<(), Signal> {
        let standing = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        if !standing || st.borrow().host.is_some() {
            return Ok(());
        }
        // The property decides which pin is meant: the temporary page of :851 and :935, or the stored one of :400 and :889.
        let source_temporary = self
            .object_property(st.borrow().object as usize, "SourceTableTemporary")
            .is_some();
        let openers = [Opener::StaticZeroLookup, Opener::StaticIdLookup];
        if !self.lookup_list_cell(st, &openers, source_temporary) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if self.one_row_in_view(&rec)? {
            self.populate_current(st)?;
            self.curr_record_trigger(st)?;
        }
        Ok(())
    }
}

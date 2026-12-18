//! Two rules of the statically opened lookup List over a table with a row (corpus 600cb7324e, EmptyLookupValidate.al, codeunit
//! 76582 "ELK Empty Lookup Tests"). Pinned by the corpus, no assumption. Each is stated as a rule of source, transfer and state.
//!
//! 1. `static_lookup_list_cancel_reads` (filters: none or one key filter). Source: a List (`Editable = false`, no InsertAllowed,
//!    any `SourceTableTemporary`) that `Page.RunModal(0 or Id, Rec)` opens in lookup mode, over a stored or a temporary record.
//!    Boundary: Cancel. State: the cursor stands on the one row of the table and the view shows it, the record's filters being
//!    none or one single-value filter on the second key field (`pinned_key_filters`; the record gate of `lookup_record_measured`: Option/Code key, no validate subscriber; a non-key filter alone, a real range or two filters
//!    are measured by no pin and keep main's result). Result: the page reads the row again and runs OnAfterGetCurrRecord before it closes.
//!    Pins: :400 `RunModal0_NonEmpty_PkFg0_FailFlag` (stored, SetRange), :420 `RunModal0_NonEmpty_NoFilter` (stored, no filter),
//!    :851 `RunModalTemp_RecNormalWithRow_PkFg0` (page over a temporary table), :889 `RunModal0_TempRec_WithRow_PkFg0` and :935
//!    `RunModalTemp_TempRec_WithRow` (temporary record), each `...;H(Order/ORD-001/GRP-A,first=Yes);L.AGR(..);L.AGCR(..);L.Close`.
//!    OK reads nothing (:1142 `Stmt_RunModal0_NonEmpty_PkFg0` ends `H(..,first=Yes);L.Close`). Not measured with two rows (which
//!    row the cursor stands on), so a table with more than one row keeps main's result. A list with OnFindRecord keeps
//!    `cancel_refinds_static_lookup_row`.
//! 2. `temp_list_shows_stored_row` (narrow, on purpose). Source: a stored record handed to `Page.RunModal(Id, Rec)` (return value
//!    used) of a List over a temporary source table. Transfer: the page's Rec stops being temporary and shows the stored view, as
//!    a Card's does for any filter (`record_refusals.rs`, Y61StoredRecToTempCard.al). The only List pin is :851
//!    `RunModalTemp_RecNormalWithRow_PkFg0` `M.AGR(Order/ORD-001/GRP-A);M.AGR(..);M.AGCR(..);H(Order/ORD-001/GRP-A,first=Yes)`: one
//!    row, one single-value filter on a key field. The empty-table cells (:814, :833, :1251) agree with either reading. No pin tells
//!    what a List shows for an unfiltered view of a row, a filter off the key, two filters or a table of several rows, so those
//!    keep main's blank page until a probe measures them: the predicate is the state of the pin, not a patch per test.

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

    /// Whether the filters of `rec` are a shape the pins measure: none, or one single-value filter (`SetRange(f, v)`) on a key
    /// field. A filter on a non-key field alone, a real range or two filters is measured by no pin.
    fn pinned_key_filters(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        // The pins filter the second key field ("No." of Doc Type, No., Group); the other positions are measured by none.
        Ok(match &rec.borrow().filters[..] {
            [] => true,
            [f] => {
                f.group == 0
                    && table.keys[0].get(1) == Some(&f.field)
                    && match &f.expr {
                        FilterExpr::Eq(_) => true,
                        FilterExpr::Range(Some(a), Some(b)) => a.identical(b),
                        _ => false,
                    }
            }
            _ => false,
        })
    }

    /// Whether the filters of `rec` are a pinned shape, the table holds exactly one row and the view of `rec` (no marks) shows it.
    fn one_row_in_view(&mut self, st: &St, rec: &Rec) -> Result<bool, Signal> {
        let (filters, marks) = {
            let r = rec.borrow();
            (r.filters.clone(), r.marked_only || !r.marks.is_empty())
        };
        Ok(!marks
            && self.lookup_record_measured(st, rec)?
            && self.pinned_key_filters(rec)?
            && self.stored_rows_passing(rec, Vec::new())? == 1
            && self.stored_rows_passing(rec, filters)? == 1)
    }

    /// Whether the page `st` over a temporary source, handed the stored record `r`, shows the stored row (see the module header).
    /// Called before the page takes the record's view.
    pub(super) fn temp_list_shows_stored_row(&mut self, st: &St, r: &Rec) -> Result<bool, Signal> {
        if !self.lookup_list_cell(st, &[Opener::StaticIdLookup], true) {
            return Ok(false);
        }
        Ok(r.borrow().filters.len() == 1 && self.pinned_key_filters(r)? && self.one_row_in_view(st, r)?)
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
        if self.one_row_in_view(st, &rec)? {
            self.populate_current(st)?;
            self.curr_record_trigger(st)?;
        }
        Ok(())
    }
}

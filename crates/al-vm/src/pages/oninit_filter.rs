//! The filter a page's OnInit sets on Rec in filter group 0: BC has dropped it when OnOpenPage starts (al-runner issue 11270),
//! so OnOpenPage reads none, what OnOpenPage then writes counts (also the identical filter), and a filter of group 2 stays.
//! Served for the measured shapes only, assumption `testpage-oninit-filter-dropped`; every other shape keeps the filter.
//! Entry points: `Session::note_oninit_filter` (after OnInit) and `Session::drop_oninit_filter` (before OnOpenPage).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};

impl Session {
    /// Whether `expr` is one value, as `SetRange(Field, Value)` writes it.
    fn single_value(expr: &FilterExpr) -> bool {
        matches!(expr, FilterExpr::Range(Some(a), Some(b)) if Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b)))
    }

    /// After OnInit: notes the filter OnInit set, when Rec had none before and now holds that one alone, a single value
    /// (`SetRange(Field, Value)`) in group 0.
    pub(super) fn note_oninit_filter(&self, st: &St, none_before: bool) {
        let filter = (none_before && self.has_source(st))
            .then(|| self.page_rec(st))
            .and_then(|rec| match &rec.borrow().filters[..] {
                [f] if f.group == 0 && Self::single_value(&f.expr) => Some(f.clone()),
                _ => None,
            });
        st.borrow_mut().oninit_filter = filter;
    }

    /// Before OnOpenPage: takes the noted filter off Rec. Measured (corpus pull request 2568, SqfCells.al and SqgCells.al): a
    /// List or Card without parts that the test opened with OpenEdit or OpenView, over a stored table in primary key order, the
    /// filter on a Code field outside the primary key.
    pub(super) fn drop_oninit_filter(&mut self, st: &St) -> Result<(), Signal> {
        let Some(filter) = st.borrow_mut().oninit_filter.take() else {
            return Ok(());
        };
        let object = st.borrow().object as usize;
        let measured_type = matches!(
            self.engine().object_facts[object].page_type,
            Some(al_ir::PageType::List | al_ir::PageType::Card)
        );
        let opened = {
            let s = st.borrow();
            (s.test_open_edit() || s.test_open_view()) && s.parts.is_empty() && s.hidden_parts.is_empty()
        };
        if !opened || !measured_type {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let mut r = rec.borrow_mut();
        let measured = !r.temporary
            && r.filter_group == 0
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.marks.is_empty()
            && !r.marked_only
            && !table.keys[0].contains(&filter.field)
            && matches!(table.fields[filter.field].ty, RtType::Code(_))
            && crate::records::same_filters(&r.filters, std::slice::from_ref::<FieldFilter>(&filter));
        if measured {
            r.filters.clear();
            assume(Assumption::TestpageOninitFilterDropped);
        }
        Ok(())
    }
}

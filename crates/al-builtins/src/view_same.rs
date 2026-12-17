//! Whether two record views are the same: filters, filter group, marks, key and sort (the part of a record besides its field
//! values that a reader can tell apart). Used by the xRec routes of al-vm (`records/running_call_xrec.rs`, `insert_delete_xrec.rs`)
//! and by [`crate::xrec_alias`], which compares the view of a shared xRec with the view it had when code reached it by name.

use crate::filter::{FieldFilter, FilterExpr};
use crate::ops;
use crate::value::{RecordState, Value};

/// Whether two filter lists are the same filters, in any order.
pub fn same_filters(a: &[FieldFilter], b: &[FieldFilter]) -> bool {
    a.len() == b.len()
        && a.iter().all(|f| {
            b.iter()
                .any(|g| f.group == g.group && f.field == g.field && same_expr(&f.expr, &g.expr))
        })
        && b.iter().all(|g| {
            a.iter()
                .any(|f| f.group == g.group && f.field == g.field && same_expr(&f.expr, &g.expr))
        })
}

/// Whether two filter expressions are the same filter.
pub fn same_expr(a: &FilterExpr, b: &FilterExpr) -> bool {
    let v = |x: &Value, y: &Value| ops::compare(x, y).is_ok_and(|o| o.is_eq());
    let ov = |x: &Option<Value>, y: &Option<Value>| match (x, y) {
        (None, None) => true,
        (Some(x), Some(y)) => v(x, y),
        _ => false,
    };
    match (a, b) {
        (FilterExpr::Range(a1, a2), FilterExpr::Range(b1, b2)) => ov(a1, b1) && ov(a2, b2),
        (FilterExpr::Eq(x), FilterExpr::Eq(y))
        | (FilterExpr::RangeSame(x), FilterExpr::RangeSame(y))
        | (FilterExpr::Ne(x), FilterExpr::Ne(y))
        | (FilterExpr::Lt(x), FilterExpr::Lt(y))
        | (FilterExpr::Le(x), FilterExpr::Le(y))
        | (FilterExpr::Gt(x), FilterExpr::Gt(y))
        | (FilterExpr::Ge(x), FilterExpr::Ge(y)) => v(x, y),
        (FilterExpr::Or(x), FilterExpr::Or(y)) | (FilterExpr::And(x), FilterExpr::And(y)) => {
            x.len() == y.len() && x.iter().zip(y).all(|(x, y)| same_expr(x, y))
        }
        (FilterExpr::Like(x, i), FilterExpr::Like(y, j)) | (FilterExpr::NotLike(x, i), FilterExpr::NotLike(y, j)) => {
            x == y && i == j
        }
        _ => false,
    }
}

/// What a reader can tell apart on an xRec besides its field values: filters, filter group, marks, MarkedOnly, key and sort.
/// Under a nested Validate the two xRecs this runner keeps must agree on all of it at the call, and the shared one must keep
/// it to the end of the call (`interp.rs`, `ProcXrec::SharedReadOnly`).
#[derive(Clone, Debug)]
pub struct XrecView {
    filters: Vec<FieldFilter>,
    filter_group: i32,
    marks: usize,
    marked_only: bool,
    key: usize,
    adhoc: bool,
    ascending: bool,
    field_descending: u32,
}

impl XrecView {
    pub fn of(r: &RecordState) -> Self {
        XrecView {
            filters: r.filters.clone(),
            filter_group: r.filter_group,
            marks: r.marks.len(),
            marked_only: r.marked_only,
            key: r.key,
            adhoc: r.adhoc.is_some(),
            ascending: r.ascending,
            field_descending: r.field_descending,
        }
    }

    /// The view of a record no filter, mark, key or sort was set on: what the buffer `AfterInsert` has.
    pub fn untouched(&self) -> bool {
        self.filters.is_empty()
            && (
                self.filter_group,
                self.marks,
                self.marked_only,
                self.key,
                self.adhoc,
                self.ascending,
                self.field_descending,
            ) == (0, 0, false, 0, false, true, 0)
    }

    pub fn same(&self, o: &Self) -> bool {
        same_filters(&self.filters, &o.filters) && self.same_beside_filters(o)
    }

    /// [`Self::same`] apart from the filters, which an xRec of `write_call_xrec.rs` takes from Rec.
    pub fn same_beside_filters(&self, o: &Self) -> bool {
        (
            self.filter_group,
            self.marks,
            self.marked_only,
            self.key,
            self.adhoc,
            self.ascending,
            self.field_descending,
        ) == (
            o.filter_group,
            o.marks,
            o.marked_only,
            o.key,
            o.adhoc,
            o.ascending,
            o.field_descending,
        )
    }
}

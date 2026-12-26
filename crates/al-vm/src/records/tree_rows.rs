//! The keys that narrow the rows of a record beyond its filters: its marks under MarkedOnly, and the rows of a tree page's
//! cut where no single primary key field tells the rows the tree shows from the ones it hides (line numbers that repeat
//! across documents). The pages decide which rows a tree shows (`pages/open/tree.rs`); a read only honors it here.

use super::*;
use crate::pages::TREE_GROUP;

/// The rows of the tree's cut in force on `r`: only beside the cut's filter.
fn tree_rows(r: &RecordState) -> Option<&Vec<Vec<Value>>> {
    let rows = r.tree_rows.as_deref()?;
    r.filters.iter().any(|f| f.group == TREE_GROUP).then_some(rows)
}

impl Session {
    /// Whether a tree's cut by rows is in force on `r`.
    pub(crate) fn holds_tree_rows(r: &RecordState) -> bool {
        tree_rows(r).is_some()
    }

    /// Whether a read of `r` has rows its filters do not leave out to skip.
    pub(super) fn narrowed_by_keys(r: &RecordState) -> bool {
        r.marked_only || tree_rows(r).is_some()
    }

    /// Whether `row` is left by the key lists of `rec`: MarkedOnly narrows the set to the marked rows
    /// (corpus:"Test Record Find"/Record_MarkedOnly_True_ShowsOnlyMarked, Record_MarkedOnly_False_ShowsAll,
    /// Record_ClearMarks_AfterMark_ClearsAllMarks), a tree's cut to the rows it shows.
    pub(super) fn in_key_lists(rec: &Rec, t: &TableDef, row: &[Value]) -> Result<bool, Signal> {
        if rec.borrow().marked_only && !Self::is_marked(rec, t, row)? {
            return Ok(false);
        }
        let r = rec.borrow();
        let Some(rows) = tree_rows(&r) else {
            return Ok(true);
        };
        let pk = t.primary_key(row);
        for key in rows {
            if ops::compare_keys(key, &pk)? {
                return Ok(true);
            }
        }
        Ok(false)
    }
}

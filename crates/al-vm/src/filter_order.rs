//! The order in which the filters of a filter group are listed: `GetFilters`, `GetView` and the text of a Find error. Entry
//! point: [`listed`]. Stored fields come first, then FlowFilters, then FlowFields, each class in declaration order (the field
//! position; a table extension's fields after the table's). SystemId is last on the 27 and 28 series and right after the stored
//! fields on the 29 series (assumption `filter-list-class-order`, `al_version::system_id_filter_after_stored_fields`). No cell
//! measures the other system fields: they stay behind everything, where their positions put them.

use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_ir as ir;

use crate::hostvalues::SYSTEM_ID;
use al_builtins::filter::FieldFilter;

fn rank(f: &ir::Field, system_id_after_stored: impl FnOnce() -> bool) -> u8 {
    match f.id {
        SYSTEM_ID if system_id_after_stored() => 1,
        SYSTEM_ID => 4,
        id if id > SYSTEM_ID => 5,
        _ if f.flow_filter => 2,
        _ if f.calc.is_some() || f.calc_refusal.is_some() => 3,
        _ => 0,
    }
}

/// `filters`, which stand in field position order, in the order BC lists them. `bc_major` answers for SystemId's place.
pub(crate) fn listed(
    mut filters: Vec<FieldFilter>,
    fields: &[ir::Field],
    target: Option<&al_version::Target>,
) -> Vec<FieldFilter> {
    let after_stored = || {
        let major = target.map_or(29, |t| t.bc.major);
        inherited_in(target, al_version::system_id_filter_after_stored_fields(major))
    };
    filters.sort_by_cached_key(|f| rank(&fields[f.field], after_stored));
    filters
}

/// Marks the pass when a listing has no cell in the pinned corpus.
pub(crate) fn mark() {
    assume(Assumption::FilterListClassOrder);
}

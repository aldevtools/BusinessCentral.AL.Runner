//! The order in which the filters of a filter group are listed: `GetFilters`, `GetView` and the text of a Find error. Entry
//! point: [`listed`], and [`shown_row_version`] for the name the listing gives SystemRowVersion. SystemRowVersion comes first,
//! then the stored fields, then FlowFilters, then FlowFields, each class in declaration order (the field position; a table
//! extension's fields after the table's). SystemId, SystemCreatedAt/By and SystemModifiedAt/By are behind the FlowFields on
//! the 27 and 28 series and right after the stored fields on the 29 series (assumption `filter-list-class-order`,
//! `al_version::system_id_filter_after_stored_fields`). The user-name system FlowFields, which only the 29 series has, stand
//! with them.

use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_ir as ir;

use crate::hostvalues::{SYSTEM_ID, SYSTEM_MODIFIED_BY, SYSTEM_ROW_VERSION};
use al_builtins::filter::FieldFilter;

fn rank(f: &ir::Field, system_fields_after_stored: impl FnOnce() -> bool) -> u8 {
    match f.id {
        SYSTEM_ROW_VERSION => 0,
        SYSTEM_ID..=SYSTEM_MODIFIED_BY if system_fields_after_stored() => 2,
        SYSTEM_ID..=SYSTEM_MODIFIED_BY => 5,
        // The four user-name FlowFields, which only the 29 series has: with the system fields, in number order
        // (corpus PR 3097).
        id if ir::user_name_field_no(id).is_some() => 2,
        _ if f.flow_filter => 3,
        _ if !f.stored => 4,
        _ => 1,
    }
}

/// `filters`, which stand in field position order, in the order BC lists them.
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

/// Whether a filter is on a FlowField that declares no CalcFormula. BC raises another error for a Find with such a filter
/// and shows no filter list, so a Find error keeps field order there, without the assumption.
pub(crate) fn formula_less_flowfield(filters: &[FieldFilter], fields: &[ir::Field]) -> bool {
    filters.iter().map(|f| &fields[f.field]).any(|f| {
        !f.stored
            && !f.flow_filter
            && f.calc.is_none()
            && f.calc_refusal.is_none()
            && ir::user_name_field_no(f.id).is_none()
    })
}

/// The name and field number a listing writes for the field `id` in place of its own: SystemRowVersion is `timestamp`,
/// field number 0. `None` for every other field. Marks the pass.
pub(crate) fn shown_row_version(id: u32) -> Option<(&'static str, u32)> {
    (id == SYSTEM_ROW_VERSION).then(|| {
        mark();
        ("timestamp", 0)
    })
}

/// Whether the name in a view condition is `timestamp` or `Field0`, the names [`shown_row_version`] writes. Marks the pass.
pub(crate) fn row_version_of_view_name(name: &str) -> Option<()> {
    let name = name.trim_matches('"');
    (name.eq_ignore_ascii_case("timestamp") || name.eq_ignore_ascii_case("Field0")).then(mark)
}

/// Marks the pass when a listing has no cell in the pinned corpus.
pub(crate) fn mark() {
    assume(Assumption::FilterListClassOrder);
}

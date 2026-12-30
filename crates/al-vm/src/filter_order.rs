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
use crate::platform::mat::single_value;
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::record_op::RecordOp;

fn rank(f: &ir::Field, system_fields_after_stored: impl FnOnce() -> bool) -> u8 {
    match f.id {
        SYSTEM_ROW_VERSION => 0,
        SYSTEM_ID..=SYSTEM_MODIFIED_BY if system_fields_after_stored() => 2,
        SYSTEM_ID..=SYSTEM_MODIFIED_BY => 5,
        // The four user-name FlowFields, which only the 29 series has: with the system fields, in number order
        // (corpus PR 3097, "GFS System Field Order Tests").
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

/// A FlowField that declares no CalcFormula.
fn formula_less(f: &ir::Field) -> bool {
    !f.stored
        && !f.flow_filter
        && f.calc.is_none()
        && f.calc_refusal.is_none()
        && ir::user_name_field_no(f.id).is_none()
}

/// Whether a filter is on a FlowField that declares no CalcFormula.
pub(crate) fn formula_less_flowfield(filters: &[FieldFilter], fields: &[ir::Field]) -> bool {
    filters.iter().any(|f| formula_less(&fields[f.field]))
}

/// BC's error for a Find that meets no row, with a filter on a FlowField without a CalcFormula.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum BareFind {
    /// AL:MetadataNotFound for the Table object with the ID 0, whatever rows the table holds.
    IdZero,
    /// DB:RecordNotFound, the record's key.
    KeyText,
    /// DB:RecordNotFound, the search string and the record's key.
    DirectionText,
    /// DB:NothingInsideFilter, the filters listed by class.
    ClassList,
}

/// Whether the filters fix a single record: one value on every field of the primary key `key`, or on SystemId. A filter
/// on another field decides nothing. `None` where a filter on a key field or SystemId is of a kind no cell holds: a cell
/// holds `SetRange(F, A)` on both, a range and `<>` on a primary key field, and `<>` on SystemId (corpus PR 3097,
/// "GFS Bare Find Form Tests"/BareFind_ObjectZero_OtherFilters and BareFind_SingleRecordFilter).
fn fixes_one_record(filters: &[FieldFilter], fields: &[ir::Field], key: &[usize]) -> Option<bool> {
    let (mut key_values, mut system_id) = (0, false);
    for f in filters {
        let primary = key.contains(&f.field);
        let id = fields[f.field].id == SYSTEM_ID;
        if !primary && !id {
            continue;
        }
        match &f.expr {
            FilterExpr::Range(Some(_), Some(_)) if f.equal_ends.is_none() && single_value(&f.expr) => {
                key_values += usize::from(primary);
                system_id |= id;
            }
            FilterExpr::Range(Some(_), Some(_)) if f.equal_ends.is_none() && primary => {}
            FilterExpr::Ne(_) if primary || id => {}
            _ => return None,
        }
    }
    Some(system_id || key_values == key.len())
}

/// The one rule for such a Find: its form, and whether the record is MarkedOnly or its filters fix a single record
/// ([`fixes_one_record`]). `None` where no cell holds the form or a filter. Corpus PR 3097, "GFS Bare Find Form Tests":
/// BareFind_ObjectZero, BareFind_ObjectZero_OtherFilters, BareFind_SingleRecordFilter, BareFind_MarkedOnly,
/// ExtendedTable_BareFlowField; FindLast and FindSet with "GFS Bare FlowField Tests"/BareFlowField_FindMethods_Plain.
pub(crate) fn bare_find(
    method: RecordOp,
    which: &str,
    filters: &[FieldFilter],
    fields: &[ir::Field],
    key: &[usize],
    marked_only: bool,
) -> Option<BareFind> {
    if !formula_less_flowfield(filters, fields) {
        return None;
    }
    let one = fixes_one_record(filters, fields, key)? || marked_only;
    let unless_one = |answer| if one { answer } else { BareFind::IdZero };
    match (method, which) {
        (RecordOp::FindFirst | RecordOp::FindLast | RecordOp::FindSet, _) | (RecordOp::Find, "-" | "+") => {
            Some(unless_one(BareFind::ClassList))
        }
        (RecordOp::Find, "=") => Some(BareFind::KeyText),
        (RecordOp::Find, ">=" | "<=") => Some(unless_one(BareFind::KeyText)),
        (RecordOp::Find, ">" | "<" | "=>" | "=<" | "=><") => Some(unless_one(BareFind::DirectionText)),
        _ => None,
    }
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

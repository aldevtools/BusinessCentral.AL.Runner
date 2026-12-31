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
use crate::platform::mat::{single_value, single_value_of};
use al_builtins::filter::{FieldFilter, FilterExpr, key_cmp};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType};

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
pub(crate) fn formula_less(f: &ir::Field) -> bool {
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

/// The types of a primary key field or SystemId the cells filter (corpus PR 3097, "GFS Key Find Form Tests").
fn key_type_measured(f: &ir::Field) -> bool {
    matches!(f.ty, RtType::Integer | RtType::Code(_) | RtType::Guid)
}

/// `@V` on a Code field, with no wildcard.
fn at_sign_value(f: &ir::Field, e: &FilterExpr) -> bool {
    matches!(f.ty, RtType::Code(_)) && matches!(e, FilterExpr::Like(p, true) if !p.contains(['*', '?']))
}

/// Whether the alternatives `parts` fix a value. Each part is one value or a range with two equal ends, at least one of
/// them one value: all equal they fix it, any count; plain values that differ do not. `None` for every other kind. Corpus
/// PR 3097: "GFS Key Find Form Tests" OneValue_IntegerKey, OneValue_CodeKey, OneValue_SystemId; "GFS Key Find Shape Tests"
/// EqualAlternatives_GuidKey, EqualAlternatives_CompositeKey, TwoValues_RowMatchesTheSecond.
fn alternatives(parts: &[FilterExpr]) -> Option<bool> {
    let values: Vec<_> = parts.iter().map(single_value_of).collect::<Option<_>>()?;
    let plain = parts.iter().filter(|p| matches!(p, FilterExpr::Eq(_))).count();
    let same = values.windows(2).all(|w| key_cmp(&w[..1], &w[1..]).is_eq());
    match same {
        true if plain > 0 => Some(true),
        false if plain == parts.len() => Some(false),
        _ => None,
    }
}

/// Whether the filters fix a single record: one value on every field of the primary key `key`, or on SystemId, whatever
/// the current key and direction. A filter on another field decides nothing. One value is `SetRange(F, A)`,
/// `SetRange(F, A, A)`, `=A`, `A`, `%1` or equal alternatives ([`alternatives`]); `A..A` and `@A` fix nothing. `None` where
/// a filter on a key field or SystemId is on a type or of a kind no cell serves. Corpus PR 3097: "GFS Key Find Form Tests"
/// CompositeKey_AllFields, CompositeKey_NotAllFields, SecondaryKeysAndSystemFields, CurrentKeyAndDirection,
/// OneValue_IntegerKey, OneValue_CodeKey, OneValue_SystemId, OneValue_AtSignRefusedBySetFilter; "GFS Bare Find Form Tests"
/// BareFind_ObjectZero_OtherFilters (a range and `<>`).
fn fixes_one_record(filters: &[FieldFilter], fields: &[ir::Field], key: &[usize]) -> Option<bool> {
    let (mut key_values, mut system_id) = (0, false);
    for f in filters {
        let primary = key.contains(&f.field);
        let id = fields[f.field].id == SYSTEM_ID;
        if !primary && !id {
            continue;
        }
        if !key_type_measured(&fields[f.field]) {
            return None;
        }
        let one = match &f.expr {
            FilterExpr::Range(Some(_), Some(_)) if f.equal_ends.is_none() && single_value(&f.expr) => true,
            FilterExpr::Range(Some(_), Some(_)) if f.equal_ends.is_none() && primary => false,
            FilterExpr::Range(Some(_), Some(_)) if single_value(&f.expr) => false,
            FilterExpr::RangeSame(_) => false,
            FilterExpr::Eq(_) => true,
            FilterExpr::Ne(_) => false,
            e if at_sign_value(&fields[f.field], e) => false,
            FilterExpr::Or(parts) => alternatives(parts)?,
            _ => return None,
        };
        if one {
            key_values += usize::from(primary);
            system_id |= id;
        }
    }
    Some(system_id || key_values == key.len())
}

/// The one rule for such a Find: its form, whether its filters fix a single record ([`fixes_one_record`]), and what the
/// stored rows say. `marked` is `None` without MarkedOnly, else whether the record holds any mark. `row_meets` tells
/// whether a row (under MarkedOnly: a marked one) meets every filter but those on the formula-less FlowFields.
///
/// `=` never raises the error for the ID 0. The other forms raise it unless one record is fixed; MarkedOnly fixes one
/// while it has no mark. A marked row that meets the filters undoes that. `None`, the answer the runner gave before,
/// where no cell holds the form, a filter or the state: among them a mark on a row the filters leave out, and `=` under
/// MarkedOnly with any mark. `None` also where BC raises a .NET error that AL cannot catch: a fixed record with a row
/// that meets the filters (but `=` without MarkedOnly), and `=` under MarkedOnly with a marked such row. Corpus PR 3097:
/// "GFS Key Find Form Tests" MarkedOnly_MatchingRow, NotFixed_MatchingRow, FindSet_EmptyTable;
/// "GFS Bare Find Form Tests" BareFind_ObjectZero, BareFind_MarkedOnly, ExtendedTable_BareFlowField; FindLast and
/// FindSet with "GFS Bare FlowField Tests"/BareFlowField_FindMethods_Plain.
pub(crate) fn bare_find<E>(
    method: RecordOp,
    which: &str,
    filters: &[FieldFilter],
    fields: &[ir::Field],
    key: &[usize],
    marked: Option<bool>,
    row_meets: impl FnOnce() -> Result<bool, E>,
) -> Result<Option<BareFind>, E> {
    if !formula_less_flowfield(filters, fields) {
        return Ok(None);
    }
    let Some(one) = fixes_one_record(filters, fields, key) else {
        return Ok(None);
    };
    let answer = match (method, which) {
        (RecordOp::FindFirst | RecordOp::FindLast | RecordOp::FindSet, _) | (RecordOp::Find, "-" | "+") => {
            BareFind::ClassList
        }
        (RecordOp::Find, "=") => {
            // With `@V` on the key, BC's answer to `=` depends on what ran before.
            let at_sign = filters.iter().any(|f| {
                (key.contains(&f.field) || fields[f.field].id == SYSTEM_ID) && at_sign_value(&fields[f.field], &f.expr)
            });
            // Under MarkedOnly with a mark, a row that meets the filters raises the .NET error; one they leave out was
            // not measured.
            return Ok((!at_sign && marked != Some(true)).then_some(BareFind::KeyText));
        }
        (RecordOp::Find, ">=" | "<=") => BareFind::KeyText,
        (RecordOp::Find, ">" | "<" | "=>" | "=<" | "=><") => BareFind::DirectionText,
        _ => return Ok(None),
    };
    let fixed = match marked {
        None => {
            if one && row_meets()? {
                return Ok(None);
            }
            one
        }
        Some(any_mark) => match row_meets()? {
            true if one => return Ok(None),
            true => false,
            // A mark on a row the filters leave out was not measured.
            false if any_mark => return Ok(None),
            false => true,
        },
    };
    Ok(Some(if fixed { answer } else { BareFind::IdZero }))
}

/// The fields the record sorts by: those `SetCurrentKey` named where no declared key starts with them (`adhoc`), else the
/// current key, which is the first declared key that starts with the named fields (the primary key counts as first).
pub(crate) fn sort_fields<'a>(keys: &'a [Vec<usize>], rec: &'a RecordState) -> &'a [usize] {
    match &rec.adhoc {
        Some((index, fields)) if *index == rec.key => fields,
        _ => keys.get(rec.key).unwrap_or(&keys[0]),
    }
}

/// The key text ([`BareFind::KeyText`]) is served only for a current key that `SetCurrentKey` or `SetView` selects: the
/// first declared key that starts with its own fields, or sort fields no key starts with (corpus PR 3097, "GFS Key Find
/// Shape Tests"/CurrentKey_TwoKeysWithTheSameStart, CurrentKey_LongerKeyDeclaredBeforeExactKey). `RecordRef`'s
/// `CurrentKeyIndex` can select another key; no cell holds that, so it gets no answer here. Other answers pass.
pub(crate) fn answer_for_current_key(
    answer: Option<BareFind>,
    keys: &[Vec<usize>],
    rec: &RecordState,
) -> Option<BareFind> {
    let selected = || {
        let sort = sort_fields(keys, rec);
        rec.adhoc.as_ref().is_some_and(|(index, _)| *index == rec.key)
            || keys.iter().position(|k| k.starts_with(sort)) == Some(rec.key)
    };
    answer.filter(|a| *a != BareFind::KeyText || selected())
}

/// The sorts the cells hold: stored fields that are no system field, each once (corpus PR 3097, "GFS Key Find Shape
/// Tests").
pub(crate) fn sort_measured(sort: &[usize], fields: &[ir::Field]) -> bool {
    sort.iter().enumerate().all(|(i, &f)| {
        fields[f].stored && !(SYSTEM_ID..=SYSTEM_ROW_VERSION).contains(&fields[f].id) && !sort[..i].contains(&f)
    })
}

/// The fields the key text of such a Find names: the sort fields ([`sort_fields`]), then the primary key fields not among
/// them. Corpus PR 3097: "GFS Key Find Form Tests"/CurrentKeyAndDirection; "GFS Key Find Shape Tests"
/// CurrentKey_TwoFieldKey, CurrentKey_ThreeFieldKey, CurrentKey_SharesPrimaryKeyFieldAtEnd,
/// CurrentKey_SharesPrimaryKeyFieldAtStart, CurrentKey_TwoKeysWithTheSameStart, CurrentKey_LongerKeyDeclaredBeforeExactKey.
pub(crate) fn key_text_fields(sort: &[usize], primary: &[usize]) -> Vec<usize> {
    let rest = primary.iter().filter(|f| !sort.contains(f));
    sort.iter().chain(rest).copied().collect()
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

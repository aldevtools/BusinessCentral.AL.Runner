//! The gate of `relation-columns-filter-branch`: a TableRelation of one `if` branch without an else that the runtime does not
//! apply.

use al_builtins::value::RtType;
use al_ir::{MetaRelationArm, ObjectHead as Object};

/// Whether every condition of the one branch `m` is of a kind the cells of `relation-columns-filter-branch` have:
/// - a `filter(...)` (corpus PR 2287, FilterOneBranch and FilterFilterOneBranch);
/// - a `const(...)` the runtime does not apply, on a blank Option member that is not the first or on a DateTime (corpus PR 2324,
///   ConstBranch);
/// - beside a filter, a `const(...)` on an Option, an Enum, a Code, a Text, a Boolean or an Integer field, blank or not (corpus PR
///   2287, ConstFilterOneBranch; corpus PR 2370, FieldTable_ConstFilter; corpus PR 2453, FieldRelationConstBesideFilter.al).
///
/// A Decimal, a Date and a Guid `const(...)` beside a filter are measured only with the empty value (corpus PR 2453), which `m`
/// does not tell: they are not served.
///
/// The number of conditions does not matter: the cells have one, two and three (corpus PR 2370, FieldTable_Conditions).
pub(super) fn measured(table: &Object, m: &MetaRelationArm) -> bool {
    let Some(schema) = table.table.as_ref() else {
        return false;
    };
    let any_filter = m.filters.iter().any(|f| *f);
    m.conditions.iter().enumerate().all(|(i, &pos)| {
        if m.filters.get(i).copied().unwrap_or(false) {
            return true;
        }
        // `const(" ")` on the blank member of an Option: only a member that is not the first one has a cell without a filter.
        if let Some(member) = m.blank_member.get(i).copied().flatten() {
            return member > 0 || any_filter;
        }
        match schema.fields.get(pos).map(|f| &f.ty) {
            Some(RtType::DateTime) => true,
            // A name that is no member of the Option has no cell.
            Some(RtType::Option(_)) => any_filter && m.values.get(i).is_some_and(Option::is_some),
            Some(RtType::Code(_) | RtType::Enum(_) | RtType::Text(_) | RtType::Boolean | RtType::Integer) => any_filter,
            _ => false,
        }
    })
}

//! The gate of `relation-columns-filter-branch`: a TableRelation of one `if` branch without an else that the runtime does not
//! apply.

use al_builtins::value::RtType;
use al_ir::{MetaRelationArm, ObjectHead as Object};

/// Whether every condition of the one branch `m` is of a kind the cells of `relation-columns-filter-branch` have:
/// - a `filter(...)` (corpus PR 2287, FilterOneBranch and FilterFilterOneBranch);
/// - a `const(...)` the runtime does not apply, on a blank Option member that is not the first or on a DateTime (corpus PR 2324,
///   ConstBranch);
/// - beside a filter, an Option `const(...)` of a named member (corpus PR 2287, ConstFilterOneBranch) and a `const(...)` on a Code
///   or an Enum field (corpus PR 2370, FieldTable_ConstFilter).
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
        // `const(" ")` on a blank member that is not the first: lowering decides it (al-sema `blank_member_not_first`).
        if m.blank_not_first.get(i).copied().unwrap_or(false) {
            return true;
        }
        let member = m.values.get(i).cloned().flatten().and_then(|v| v.parse::<usize>().ok());
        match schema.fields.get(pos).map(|f| &f.ty) {
            Some(RtType::DateTime) => true,
            Some(RtType::Option(members)) => match member.and_then(|o| members.get(o).map(|name| (o, name))) {
                Some((_, name)) if name.trim().is_empty() => false,
                Some(_) => any_filter,
                None => false,
            },
            Some(RtType::Code(_) | RtType::Enum(_)) => any_filter,
            _ => false,
        }
    })
}

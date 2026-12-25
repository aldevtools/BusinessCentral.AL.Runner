//! The whole group key of an aggregated query, compared at the scan of the one dataitem that holds it (assumption
//! `query-text-trailing-blanks`, al-runner issue 11650). A group key that spans dataitems or holds a FlowField is known
//! only after the scan: there the scan drops rows by their filtered columns alone (`Session::admit_passing_values`).

use std::collections::HashSet;

use al_builtins::collation::without_trailing_blanks;
use al_builtins::value::{RtType, Value};
use al_ir as ir;

/// The group columns of `def`: positions in `def.columns`.
pub(crate) fn group_columns(def: &ir::Query) -> Vec<usize> {
    def.columns
        .iter()
        .enumerate()
        .filter(|(_, c)| c.method.is_none() && !c.filter_element)
        .map(|(i, _)| i)
        .collect()
}

/// The group keys that the query's filters on group columns let through, as rows of dataitem `item` hold them.
pub(crate) struct ScanKeys {
    item: usize,
    fields: Vec<usize>,
    passing: HashSet<Vec<String>>,
}

impl ScanKeys {
    /// The keys of `rows` (joined rows that pass the filters), when every group column is a stored field of dataitem
    /// `item` of a type whose equality [`key_part`] keeps. `None` for every other query.
    pub(crate) fn of<'a>(
        def: &ir::Query,
        item: usize,
        types: impl Fn(usize) -> Option<&'a RtType>,
        rows: &[Vec<Vec<Value>>],
    ) -> Option<Self> {
        let fields = group_columns(def)
            .into_iter()
            .map(|c| {
                let column = &def.columns[c];
                let field = column.field.filter(|_| column.item == item)?;
                types(field).is_some_and(compared_by_key_part).then_some(field)
            })
            .collect::<Option<Vec<_>>>()?;
        let passing = rows
            .iter()
            .filter(|j| !j[item].is_empty())
            .map(|j| fields.iter().map(|&f| key_part(&j[item][f])).collect())
            .collect();
        Some(ScanKeys { item, fields, passing })
    }

    /// Whether the scan of dataitem `item` keeps `row`. A value a platform row leaves unknown is kept, for the column
    /// to refuse.
    pub(crate) fn admits(&self, item: usize, row: &[Value]) -> bool {
        item != self.item
            || self.fields.iter().any(|&f| row[f].unknown().is_some())
            || self.passing.contains(&self.fields.iter().map(|&f| key_part(&row[f])).collect::<Vec<_>>())
    }
}

/// The types for which equal [`key_part`]s are the values one group holds.
fn compared_by_key_part(ty: &RtType) -> bool {
    matches!(
        ty,
        RtType::Boolean
            | RtType::Integer
            | RtType::BigInteger
            | RtType::Decimal
            | RtType::Text(_)
            | RtType::Code(_)
            | RtType::Date
            | RtType::Time
            | RtType::DateTime
            | RtType::Duration
            | RtType::Guid
            | RtType::Option(_)
            | RtType::Enum(_)
    )
}

/// A group column's value as a key compares it: a Text without its trailing blanks, a Decimal without its scale.
fn key_part(v: &Value) -> String {
    match v {
        Value::Text(s) | Value::Code(s) => without_trailing_blanks(s).to_string(),
        Value::Decimal(d) => d.normalize().to_string(),
        other => format!("{other:?}"),
    }
}

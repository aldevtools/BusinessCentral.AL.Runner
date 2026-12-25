//! The whole group key of an aggregated query, compared at the scan of the one dataitem that holds it (assumption
//! `query-text-trailing-blanks`, al-runner issue 11650). A group key that spans dataitems is known only after the scan:
//! there the scan drops rows by their filtered columns alone (`Session::admit_passing_values`). A FlowField is not
//! stored, so every scanned row holds its default there and the stored group columns decide.

use std::collections::HashMap;

use al_builtins::collation::without_trailing_blanks;
use al_builtins::filter::key_cmp;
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
    /// By the Text and Code parts, without their trailing blanks: the other parts, in key order.
    passing: HashMap<Vec<String>, Vec<Vec<Value>>>,
}

impl ScanKeys {
    /// The keys of `rows` (joined rows that pass the filters), when every group column is a field of dataitem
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
                types(field).is_some_and(compared_at_the_scan).then_some(field)
            })
            .collect::<Option<Vec<_>>>()?;
        let mut passing: HashMap<_, Vec<Vec<Value>>> = HashMap::new();
        for j in rows.iter().filter(|j| !j[item].is_empty()) {
            let (texts, others) = split(&fields, &j[item]);
            let held = passing.entry(texts).or_default();
            if let Err(at) = held.binary_search_by(|k| key_cmp(k, &others)) {
                held.insert(at, others);
            }
        }
        Some(ScanKeys { item, fields, passing })
    }

    /// Whether the scan of dataitem `item` keeps `row`. A value a platform row leaves unknown is kept, for the column
    /// to refuse.
    pub(crate) fn admits(&self, item: usize, row: &[Value]) -> bool {
        if item != self.item || self.fields.iter().any(|&f| row[f].unknown().is_some()) {
            return true;
        }
        let (texts, others) = split(&self.fields, row);
        self.passing
            .get(&texts)
            .is_some_and(|held| held.binary_search_by(|k| key_cmp(k, &others)).is_ok())
    }
}

/// The group column types the scan compares: a Text or Code as text, every other by its key order.
fn compared_at_the_scan(ty: &RtType) -> bool {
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

/// The key of `row`: its Text and Code values without their trailing blanks, and its other values.
fn split(fields: &[usize], row: &[Value]) -> (Vec<String>, Vec<Value>) {
    let (mut texts, mut others) = (Vec::new(), Vec::new());
    for &f in fields {
        match &row[f] {
            Value::Text(s) | Value::Code(s) => texts.push(without_trailing_blanks(s).to_string()),
            other => others.push(other.clone()),
        }
    }
    (texts, others)
}

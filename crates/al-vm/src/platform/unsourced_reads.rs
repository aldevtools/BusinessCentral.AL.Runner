//! Reads of the virtual tables that list objects or their parts, in a run with a dependency package without AL source
//! (ADR-013, amendment 2026-12-26): BC has that app installed and lists its objects, and the run knows only their type,
//! name and id. A read whose filters name one of them is refused; every other read is answered from the rows of the
//! loaded apps.
//!
//! Entry points: `Providers::refuse_unsourced`, `Providers::refuse_unsourced_key`.

use super::{Providers, column, mat, objects, option};
use al_builtins::filter::{FieldFilter, FilterExpr, OR_GROUP};
use al_builtins::platform::Virtual;
use al_builtins::value::Value;
use al_data::{StoreError, TableDef};
use al_ir::{ObjKind, UnsourcedObject};

/// The columns of a table that say which object a row is of, by field id.
struct Columns {
    /// The kind of every row; `None` when a column says it (`object_type`).
    kind: Option<ObjKind>,
    object_type: Option<u32>,
    id: u32,
    names: &'static [u32],
}

fn columns(table: Virtual) -> Option<Columns> {
    let of = |kind, names| {
        Some(Columns {
            kind: Some(kind),
            object_type: None,
            id: 1,
            names,
        })
    };
    let typed = |object_type, id, names| {
        Some(Columns {
            kind: None,
            object_type: Some(object_type),
            id,
            names,
        })
    };
    match table {
        // Object Name, and the Name column a later build declares.
        Virtual::AllObj | Virtual::AllObjWithCaption => typed(1, 3, &[4, 5]),
        Virtual::ApplicationObjectMetadata => typed(3, 4, &[]),
        Virtual::CodeunitMetadata => of(ObjKind::Codeunit, &[2]),
        Virtual::TableMetadata => of(ObjKind::Table, &[2]),
        Virtual::PageMetadata => of(ObjKind::Page, &[2]),
        Virtual::ReportMetadata => of(ObjKind::Report, &[2]),
        Virtual::XmlPortMetadata => of(ObjKind::XmlPort, &[2]),
        Virtual::QueryMetadata => of(ObjKind::Query, &[2]),
        // Parts of an object: TableName next to TableNo.
        Virtual::Field | Virtual::Key => of(ObjKind::Table, &[3]),
        Virtual::TableRelations => of(ObjKind::Table, &[]),
        Virtual::PageControlField | Virtual::PageAction => of(ObjKind::Page, &[]),
        Virtual::ReportDataItems | Virtual::ReportLayoutList => of(ObjKind::Report, &[]),
        _ => None,
    }
}

/// Whether `e` asks for `v` itself, not for a range or a pattern that `v` happens to fall in.
fn names_value(e: &FilterExpr, v: &Value) -> bool {
    let exact = match e {
        FilterExpr::Or(alternatives) => return alternatives.iter().any(|a| names_value(a, v)),
        FilterExpr::And(parts) => {
            return parts.iter().all(|p| p.matches_checked(v)) && parts.iter().any(|p| names_value(p, v));
        }
        FilterExpr::Eq(_) | FilterExpr::RangeSame(_) => true,
        FilterExpr::Range(..) => mat::single_value(e),
        FilterExpr::Like(pattern, _) => !pattern.contains(['*', '?']),
        _ => false,
    };
    exact && e.matches_checked(v)
}

/// Whether the filters `(column position, expression)` name `o`: they ask for its id or its name, and none of its other
/// known values is left out.
fn names_object(t: &TableDef, c: &Columns, o: &UnsourcedObject, filters: &[(usize, &FilterExpr)]) -> bool {
    let types: Vec<Value> = c.object_type.map_or_else(Vec::new, |field| {
        // A table has a TableData row (ordinal 0) next to its Table row.
        let data = (o.kind == ObjKind::Table).then_some(0);
        data.into_iter()
            .chain(objects::object_type(o.kind))
            .map(|ty| option(t, field, ty))
            .collect()
    });
    let mut named = false;
    for &(position, e) in filters {
        if Some(position) == c.object_type.and_then(|f| column(t, f)) {
            if !types.iter().any(|v| e.matches_checked(v)) {
                return false;
            }
            continue;
        }
        let value = if Some(position) == column(t, c.id) {
            Value::Integer(o.id)
        } else if c.names.iter().any(|&f| column(t, f) == Some(position)) {
            Value::Text(o.name.as_str().into())
        } else {
            continue;
        };
        if !e.matches_checked(&value) {
            return false;
        }
        named |= names_value(e, &value);
    }
    named
}

impl Providers {
    /// Refuses a read of `t` through `filters` that names an object of a package without source.
    pub(super) fn refuse_unsourced(&self, t: &TableDef, filters: &[FieldFilter]) -> Result<(), StoreError> {
        let filters = filters.iter().filter(|f| f.group != OR_GROUP);
        self.refuse_named(t, || filters.map(|f| (f.field, &f.expr)).collect())
    }

    /// The same for a `Get` by the primary key `pk`.
    pub(super) fn refuse_unsourced_key(&self, t: &TableDef, pk: &[Value]) -> Result<(), StoreError> {
        if self.engine().unsourced_objects.is_empty() {
            return Ok(());
        }
        let key: Vec<FilterExpr> = pk.iter().map(|v| FilterExpr::Eq(v.clone())).collect();
        self.refuse_named(t, || t.keys[0].iter().copied().zip(&key).collect())
    }

    fn refuse_named<'f>(
        &self,
        t: &TableDef,
        filters: impl FnOnce() -> Vec<(usize, &'f FilterExpr)>,
    ) -> Result<(), StoreError> {
        let engine = self.engine();
        if engine.unsourced_objects.is_empty() {
            return Ok(());
        }
        let Some(c) = columns(self.kind(t)) else {
            return Ok(());
        };
        let filters = filters();
        for package in &engine.unsourced_objects.packages {
            let named = package
                .objects
                .iter()
                .find(|o| c.kind.is_none_or(|k| k == o.kind) && names_object(t, &c, o, &filters));
            if let Some(o) = named {
                let by = format!("`{}` by {}", package.name, package.publisher);
                let why = al_ir::skipped_declares(o.kind.label(), i64::from(o.id), &by);
                return Err(StoreError::Refused(format!("{}: {why}", t.name)));
            }
        }
        Ok(())
    }
}

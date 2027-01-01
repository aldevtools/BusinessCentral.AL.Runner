//! Reads of the virtual tables that list objects or their parts, in a run with a dependency package without AL source
//! (ADR-013, amendment 2026-12-26): BC has that app installed and lists its objects, and the run knows only their type,
//! name and id. A read whose filters name one of them is refused; every other read is answered from the rows of the
//! loaded apps.
//!
//! Entry points: `Providers::refuse_unsourced`, `Providers::refuse_unsourced_key`.

use super::{Providers, column, mat, objects, option};
use al_builtins::filter::{FieldFilter, FilterExpr, OR_GROUP, row_passes_checked};
use al_builtins::platform::Virtual;
use al_builtins::value::Value;
use al_data::{StoreError, TableDef};
use al_ir::{ObjKind, UnsourcedObject, UnsourcedPackage};
use std::borrow::Cow;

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

/// Whether a row of `o` can pass `filters` and one of them names it: it asks for its id or its name. The groups combine as
/// on the rows of the loaded apps ([`row_passes_checked`]), over the columns known of `o`; a filter in FILTERGROUP(-1) on
/// any other column may match, so it leaves the whole group open.
fn names_object(t: &TableDef, c: &Columns, o: &UnsourcedObject, filters: &[FieldFilter]) -> bool {
    let type_at = c.object_type.and_then(|f| column(t, f));
    let id = (column(t, c.id), Value::Integer(o.id));
    let names = (c.names.iter()).map(|&f| (column(t, f), Value::Text(o.name.as_str().into())));
    let mut row = vec![Value::Integer(0); t.fields.len()];
    let mut known = Vec::from_iter(type_at);
    let mut naming = Vec::new();
    for (at, value) in std::iter::once(id).chain(names) {
        if let Some(at) = at {
            row[at] = value;
            known.push(at);
            naming.push(at);
        }
    }
    if !(filters.iter()).any(|f| naming.contains(&f.field) && names_value(&f.expr, &row[f.field])) {
        return false;
    }
    let group_open = (filters.iter()).any(|f| f.group == OR_GROUP && !known.contains(&f.field));
    let decided: Vec<FieldFilter> = (filters.iter())
        .filter(|f| known.contains(&f.field) && !(group_open && f.group == OR_GROUP))
        .cloned()
        .collect();
    let Some(type_at) = type_at else {
        return row_passes_checked(&row, &decided);
    };
    // A table has a TableData row (ordinal 0) next to its Table row.
    let data = (o.kind == ObjKind::Table).then_some(0);
    data.into_iter().chain(objects::object_type(o.kind)).any(|ty| {
        row[type_at] = option(t, c.object_type.unwrap_or_default(), ty);
        row_passes_checked(&row, &decided)
    })
}

impl Providers {
    /// Refuses a read of `t` through `filters` that names an object of a package without source.
    pub(super) fn refuse_unsourced(&self, t: &TableDef, filters: &[FieldFilter]) -> Result<(), StoreError> {
        self.refuse_named(t, || filters.into())
    }

    /// The same for a `Get` by the primary key `pk`.
    pub(super) fn refuse_unsourced_key(&self, t: &TableDef, pk: &[Value]) -> Result<(), StoreError> {
        if self.engine().unsourced_objects.is_empty() {
            return Ok(());
        }
        self.refuse_named(t, || {
            let key =
                (t.keys[0].iter().zip(pk)).map(|(&field, v)| FieldFilter::new(field, FilterExpr::Eq(v.clone()), 0));
            Cow::Owned(key.collect())
        })
    }

    fn refuse_named<'f>(
        &self,
        t: &TableDef,
        filters: impl FnOnce() -> Cow<'f, [FieldFilter]>,
    ) -> Result<(), StoreError> {
        let engine = self.engine();
        if engine.unsourced_objects.is_empty() {
            return Ok(());
        }
        let Some(c) = columns(self.kind(t)) else {
            return Ok(());
        };
        let filters = filters();
        // Only a filter on the id or a name column can name an object: other reads do not walk the packages.
        let ids_or_names = || std::iter::once(&c.id).chain(c.names);
        if !(filters.iter()).any(|f| ids_or_names().any(|&field| column(t, field) == Some(f.field))) {
            return Ok(());
        }
        for package in &engine.unsourced_objects.packages {
            let named = package
                .objects
                .iter()
                .find(|o| c.kind.is_none_or(|k| k == o.kind) && names_object(t, &c, o, &filters));
            if let Some(o) = named {
                return Err(StoreError::Refused(format!("{}: {}", t.name, declared_in(package, o))));
            }
        }
        Ok(())
    }
}

/// The reason that names object `o` of the package without source `package`.
pub(super) fn declared_in(package: &UnsourcedPackage, o: &UnsourcedObject) -> String {
    let by = format!("`{}` by {}", package.name, package.publisher);
    al_ir::skipped_declares(o.kind.label(), i64::from(o.id), &o.name, &by)
}

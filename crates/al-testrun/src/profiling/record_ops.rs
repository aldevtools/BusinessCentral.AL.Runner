//! The `alRunner.recordOperations` list of a profile file (al-runner issue 10781): each record operation of a profiled
//! run with the statement that made the call, its table and its shape (filters, key, loaded fields, lock, rows), as
//! structured data beside the call tree, which keeps its shape. Tooling output, not BC behavior (ADR-009): there is no
//! SQL text, the database is in memory. [`resolve`] puts `al_vm::OpStat`s against the program (file, 0-based line and
//! column of the statement, routine, object); [`set_absolute`] lets the front end name the files; `entries` is the
//! list. Entry points: `resolve`, `set_absolute`, `entries`.

use super::{AppRef, CodeunitProfile, Collected, Interner};
use al_ir::Program;
use serde_json::{Value, json};
use std::sync::Arc;

/// One entry of the list: an [`al_vm::OpStat`] with the place of its statement.
#[derive(Clone, Debug)]
pub struct RecordOperation {
    pub app: Arc<AppRef>,
    /// The file as the app names it (relative to the app), and its absolute form once [`set_absolute`] ran.
    pub file: Option<Arc<str>>,
    pub absolute: Option<String>,
    /// The statement, 0-based; the routine's entry when the statement has no position.
    pub line: u32,
    pub column: u32,
    pub routine: Arc<str>,
    pub object_type: &'static str,
    pub object_id: u32,
    pub table_id: u32,
    pub stat: al_vm::OpStat,
}

/// The entries of one session's tree, in the order their statements first ran.
pub(crate) fn resolve(tree: &al_vm::ProfileTree, program: &Program, interner: &mut Interner) -> Vec<RecordOperation> {
    let mut routines = std::collections::HashMap::new();
    let mut label = |f: al_vm::ProfFrame, interner: &mut Interner| {
        routines
            .entry((f.object, f.routine))
            .or_insert_with(|| super::routine(program, f, interner))
            .clone()
    };
    tree.ops
        .iter()
        .map(|s| {
            let r = label(s.frame, interner);
            let at = program.pos(s.pos);
            let (file, line, column) = match at {
                Some(p) => (
                    program.sources.get(p.file as usize).map(|f| interner.text(&f.path)),
                    p.line.saturating_sub(1),
                    p.col.saturating_sub(1),
                ),
                None => (r.file.clone(), r.line, r.column),
            };
            RecordOperation {
                app: r.app,
                file,
                absolute: None,
                line,
                column,
                routine: r.function,
                object_type: r.object_type,
                object_id: r.object_id,
                table_id: program
                    .objects
                    .get(s.table_object as usize)
                    .and_then(|o| o.id)
                    .unwrap_or(0),
                stat: s.clone(),
            }
        })
        .collect()
}

/// Names the files of the entries with `absolute(app, file)`.
pub fn set_absolute(c: &mut Collected, absolute: &dyn Fn(&AppRef, &str) -> Option<String>) {
    for p in &mut c.codeunits {
        for o in &mut p.ops {
            o.absolute = o.file.as_deref().and_then(|f| absolute(&o.app, f));
        }
    }
}

fn field(f: &al_vm::FieldName) -> Value {
    json!({"id": f.id, "name": f.name})
}

/// `filter` is there only when filter values were asked for.
fn filter(f: &al_vm::OpFilter) -> Value {
    let mut v = json!({"field": field(&f.field), "group": f.group});
    if let Some(text) = &f.text {
        v["filter"] = json!(text);
    }
    v
}

fn entry(codeunit: u32, o: &RecordOperation) -> Value {
    let s = &o.stat;
    json!({
        "file": o.absolute,
        "line": o.line,
        "column": o.column,
        "routine": &*o.routine,
        "objectType": o.object_type,
        "objectId": o.object_id,
        "test": s.test.as_deref(),
        "testCodeunit": codeunit,
        "operation": s.op.name(),
        "declaringApplication": super::alcpuprofile::application(&o.app),
        "tableId": o.table_id,
        "tableName": s.table,
        "temporary": s.temporary,
        "count": s.count,
        "totalUs": s.ns / 1000,
        "rows": s.rows,
        "filters": s.filters.iter().map(filter).collect::<Vec<_>>(),
        "key": s.key.iter().map(field).collect::<Vec<_>>(),
        "ascending": s.ascending,
        "loadFields": s.load_fields.as_ref().map(|l| l.iter().map(field).collect::<Vec<_>>()),
        "calcFields": s.calc_fields.iter().map(field).collect::<Vec<_>>(),
        "forUpdate": s.for_update,
        "readIsolation": s.read_isolation,
        "runTrigger": s.run_trigger,
        "modifyAllField": s.modify_all_field.as_ref().map(field),
    })
}

/// The entries of the `recordOperations` list of the codeunits `ps`, each built when it is asked for: the list of a
/// large run is many times the size of its entries, so the file writer holds one at a time (`stream.rs`).
pub(super) fn entries(ps: &[CodeunitProfile]) -> impl Iterator<Item = Value> {
    ps.iter().flat_map(|p| p.ops.iter().map(|o| entry(p.codeunit, o)))
}

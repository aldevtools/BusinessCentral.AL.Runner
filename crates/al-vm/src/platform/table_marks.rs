//! The marks of assumed tables on the rows of the platform's lists: a row that names a table of
//! `ir::Program::assumed_tables` rests on the table's assumption, so every read that returns or counts it marks it
//! (`Entry::assuming`). The lists are built from the object heads, which marks nothing. Entry point: `tag`.

use super::mat::Entry;
use al_builtins::value::Value;
use al_data::TableDef;

/// The columns of the platform's lists that hold the number of a table.
const TABLE_NUMBERS: &[&str] = &[
    "TableNo",
    "RelationTableNo",
    "Table ID",
    "Related Table ID",
    "SourceTable",
    "RunSourceTable",
    "FirstDataItemTableID",
];

/// Marks each row of `rows`, a list of platform table `t`, that names an assumed table.
pub(super) fn tag(engine: &crate::Engine, t: &TableDef, rows: &mut Vec<Entry>) {
    let assumed = engine.tables.assumed();
    if assumed.is_empty() {
        return;
    }
    let heads = engine.program.objects.heads();
    let mut numbers: Vec<_> = (assumed.iter())
        .filter_map(|&(i, a)| Some((heads[i as usize].id? as i32, a)))
        .collect();
    numbers.sort_unstable();
    // The two tables of a pair have one number.
    numbers.dedup();
    let at = |name: &str| t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name));
    let mut columns: Vec<usize> = TABLE_NUMBERS.iter().filter_map(|n| at(n)).collect();
    if t.name.eq_ignore_ascii_case("Table Metadata") {
        columns.extend(at("ID"));
    }
    // An object list names objects of every type: TableData (0) and Table (1) are the table.
    let object = at("Object Type").zip(at("Object ID"));
    let names = |e: &Entry, number: i32| {
        let holds = |c: usize| matches!(e.row[c], Value::Integer(n) if n == number);
        columns.iter().any(|&c| holds(c))
            || object.is_some_and(|(ty, id)| holds(id) && matches!(e.row[ty], Value::Option(0 | 1, _)))
    };
    *rows = std::mem::take(rows)
        .into_iter()
        .map(|e| {
            let marks: Vec<_> = (numbers.iter())
                .filter(|&&(n, _)| names(&e, n))
                .map(|&(_, a)| a)
                .collect();
            marks.into_iter().fold(e, Entry::assuming)
        })
        .collect();
}

//! The marks of assumed tables on the rows of the platform's lists: a row that holds the number of a table of
//! `ir::Program::assumed_tables` rests on the table's assumption, so every read that returns or counts it marks it
//! (`Entry::assuming`). The lists are built from the object heads, which marks nothing. Any Integer column counts, whatever
//! the list calls it (a field with the same number is marked too), but for a number the row itself gives to an object of
//! another kind (`names_no_table`). Entry point: `Providers::mat`.

use super::Providers;
use super::mat::{Entry, Mat};
use al_builtins::platform::Virtual;
use al_builtins::value::Value;
use al_data::{Row, TableDef};

impl Providers {
    /// The list of platform table `t` with the rows `rows`; every list that is not of the host alone is made here.
    pub(super) fn mat(&self, t: &TableDef, rows: Vec<Entry>) -> Mat {
        Mat::new(t, tagged(&self.engine(), t, rows))
    }
}

/// The columns of a list that hold the number of an object, with what tells its kind.
struct Numbers {
    /// (The column with the object type, the column with the number.)
    typed: Vec<(usize, usize)>,
    /// The number of the listed object, in a list of codeunits, pages, reports, queries or xmlports.
    other: Option<usize>,
}

impl Numbers {
    fn of(engine: &crate::Engine, t: &TableDef) -> Numbers {
        let column = |name| t.fields.iter().position(|f| f.name == name);
        let typed = [
            ("Object Type", "Object ID"),
            ("Publisher Object Type", "Publisher Object ID"),
        ];
        let id = engine.program.objects.heads()[t.object as usize].id;
        let other = matches!(
            id.and_then(al_builtins::platform::virtual_table),
            Some(
                Virtual::CodeunitMetadata
                    | Virtual::PageMetadata
                    | Virtual::ReportMetadata
                    | Virtual::QueryMetadata
                    | Virtual::XmlPortMetadata
            )
        );
        Numbers {
            typed: (typed.into_iter())
                .filter_map(|(kind, number)| Some((column(kind)?, column(number)?)))
                .collect(),
            other: other.then(|| super::pos(t, 1)),
        }
    }

    /// Whether column `i` of `row` is the number of an object that is no table: the type of its row is neither TableData
    /// (0) nor Table (1) (`objects::object_type`), or the list holds objects of another kind.
    fn names_no_table(&self, row: &Row, i: usize) -> bool {
        self.other == Some(i)
            || (self.typed.iter())
                .any(|&(kind, number)| number == i && matches!(&row[kind], Value::Option(n, _) if *n > 1))
    }
}

/// `rows` of list `t`, each one that holds the number of an assumed table marked.
fn tagged(engine: &crate::Engine, t: &TableDef, rows: Vec<Entry>) -> Vec<Entry> {
    let assumed = engine.tables.assumed();
    if assumed.is_empty() {
        return rows;
    }
    let heads = engine.program.objects.heads();
    let mut numbers: Vec<_> = (assumed.iter())
        .filter_map(|&(i, a)| Some((heads[i as usize].id? as i32, a)))
        .collect();
    numbers.sort_unstable();
    // The two tables of a pair have one number.
    numbers.dedup();
    let columns = Numbers::of(engine, t);
    rows.into_iter()
        .map(|e| {
            let marks: Vec<_> = (e.row.iter().enumerate())
                .filter_map(|(i, v)| match v {
                    Value::Integer(n) if !columns.names_no_table(&e.row, i) => Some(*n),
                    _ => None,
                })
                .flat_map(|n| numbers.iter().filter(move |&&(number, _)| number == n))
                .map(|&(_, a)| a)
                .collect::<std::collections::BTreeSet<_>>()
                .into_iter()
                .collect();
            marks.into_iter().fold(e, Entry::assuming)
        })
        .collect()
}

//! The marks of assumed tables on the rows of the platform's lists: a row that holds the number of a table of
//! `ir::Program::assumed_tables` rests on the table's assumption, so every read that returns or counts it marks it
//! (`Entry::assuming`). The lists are built from the object heads, which marks nothing. Any Integer column counts, whatever
//! the list calls it: an object or a field with the same number is marked too. Entry point: `Providers::mat`.

use super::Providers;
use super::mat::{Entry, Mat};
use al_builtins::value::Value;
use al_data::TableDef;

impl Providers {
    /// The list of platform table `t` with the rows `rows`; every list that is not of the host alone is made here.
    pub(super) fn mat(&self, t: &TableDef, rows: Vec<Entry>) -> Mat {
        Mat::new(t, tagged(&self.engine(), rows))
    }
}

/// `rows`, each one that holds the number of an assumed table marked.
fn tagged(engine: &crate::Engine, rows: Vec<Entry>) -> Vec<Entry> {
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
    rows.into_iter()
        .map(|e| {
            let marks: Vec<_> = (e.row.iter())
                .filter_map(|v| match v {
                    Value::Integer(n) => Some(*n),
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

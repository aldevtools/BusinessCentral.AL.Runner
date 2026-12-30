//! What an `Open` leaves on a query variable until `Close`: the rows, the position in them, and where the session stood at
//! the `Open`. Entry point: `QueryRun::opened`.

use crate::value::{Value, WriteLogMark};

/// An open query: its rows, the position in them, and what a second `Open` needs to know.
#[derive(Debug, Clone)]
pub struct QueryRun {
    /// Whether the query has run. `Open` does not run it: the first `Read` does, so a row written
    /// in between is read (corpus:"Probe Query Outer Desc SaveAs").
    pub started: bool,
    /// The rows still to read, in the query's order.
    pub rows: Vec<QueryRow>,
    pub next: usize,
    /// The column values of the row `Read` returned last (`None` before the first and after the last).
    pub current: Option<Vec<Value>>,
    /// Sort key of the last row returned: after a write the result is read again from there.
    pub last_key: Option<Vec<Value>>,
    /// Rows returned since `Open`, against `TopNumberOfRows`.
    pub returned: usize,
    /// Version of each table the query reads (table object, stamp) when `rows` were read.
    pub stamps: Vec<(u32, u64)>,
    /// The filters the first `Read` found rest on assumption `query-column-filter-removal`: each row and column value read
    /// marks it.
    pub removal_assumed: bool,
    /// The first of `rows`, or their end, that rests on assumption `query-outer-join-column-filter` (al-vm `query_join`): that
    /// row and each later one read marks it.
    pub differs_from: Option<usize>,
    /// What al-vm `query_reopen` keeps of the `Open`.
    pub opened_at: QueryOpenedAt,
    /// The store's change counter at the last `Read` that returned a row (al-vm `query_reopen`).
    pub read_at: u64,
    /// `SaveAsXml`, `SaveAsJson` or `SaveAsCsv` ran on the variable since `Open` (al-vm `query_reopen`).
    pub saved_as: bool,
    /// A save of the open query left no rows: `Read` returns false until `Open` runs the query again.
    pub ended_by_save: bool,
    /// A `Read` that raised the metadata-changed error took the row away (assumption `query-change-outlives-close`).
    pub row_ended_by_change: bool,
    /// An `Open` starts the query over while rows are left, and its trigger OnBeforeOpen runs (al-vm `query_reopen`).
    pub reopening: bool,
}

impl QueryRun {
    /// What `Open` leaves: opened, not run yet. `opened_at`: see the field.
    pub fn opened(opened_at: QueryOpenedAt) -> QueryRun {
        QueryRun {
            started: false,
            rows: Vec::new(),
            next: 0,
            current: None,
            last_key: None,
            returned: 0,
            stamps: Vec::new(),
            removal_assumed: false,
            differs_from: None,
            opened_at,
            read_at: 0,
            saved_as: false,
            ended_by_save: false,
            row_ended_by_change: false,
            reopening: false,
        }
    }
}

/// Where the session stood at a query's `Open` (al-vm `query_reopen`).
#[derive(Debug, Clone, Copy)]
pub struct QueryOpenedAt {
    /// The open transaction and its write log.
    pub log: WriteLogMark,
    /// The number of the test method that ran `Open`.
    pub test_method: u32,
    /// The store's change counter.
    pub changes: u64,
    /// How many errors AL code had caught.
    pub caught_errors: u64,
}

/// One row of an open query.
#[derive(Debug, Clone)]
pub struct QueryRow {
    /// One value per query column (`Null` for filter elements).
    pub columns: Vec<Value>,
    /// The sort key: the `OrderBy` columns, then the primary key of each dataitem.
    pub key: Vec<Value>,
}

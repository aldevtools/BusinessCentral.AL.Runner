//! What a record remembers of the row it read in the order of a `lookup` FlowField of a Decimal: the place `Next` goes on
//! from (al-vm `records/flowfield_place.rs`, the only writer and reader). Entry: [`FlowKeyRead`].

use crate::value::{RecordState, Value};

/// The key and sort order of a record: `RecordState`'s `key`, `adhoc`, `ascending` and `field_descending`.
#[derive(Debug, Clone, PartialEq)]
pub struct KeyOrder(usize, Option<(usize, Vec<usize>)>, bool, u32);

impl KeyOrder {
    pub fn of(r: &RecordState) -> KeyOrder {
        KeyOrder(r.key, r.adhoc.clone(), r.ascending, r.field_descending)
    }
}

/// The read of one row in the order of a FlowField.
#[derive(Debug, Clone)]
pub struct FlowKeyRead {
    /// The FlowField's position in the table's fields.
    pub field: usize,
    /// The key values the row was read with: the FlowField's (with the sign for a `-lookup`), the rest of the key, the
    /// primary key.
    pub place: Vec<Value>,
    /// The direction of the read in key order.
    pub forward: bool,
    /// The AL record variable of a real table read the row itself: the reader whose loops are measured.
    pub by_variable: bool,
    /// `FindSet` or `Next` read the row: BC then holds a set of rows open.
    pub in_set: bool,
    /// What `CalcFields` put into the FlowField of the buffer since the read.
    pub shown: Option<Value>,
    /// `RecordState::filter_generation` at the read.
    pub filters: u32,
    /// The key and the sort order of the read.
    pub order: KeyOrder,
    /// The store's `moment` of the read (al-data `MemStore::moment`).
    pub moment: u64,
    /// How often the session had called `SelectLatestVersion` at the read, without and with a table.
    pub selects: (u64, u64),
    /// How many rollbacks the session had at the read.
    pub rollbacks: u64,
}

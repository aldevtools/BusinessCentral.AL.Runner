//! A query over a virtual table: `Query.Open` raises, no row is read.
//!
//! Which tables are virtual is a fact of the platform table registry (`al_builtins::platform::computed_by_bc`). The error
//! comes after the trigger OnBeforeOpen ran. The Field table is pinned by
//! corpus:"RFR Relation Readers Tests"/Query_OverFieldTable_OpenAndRead (one data item, no trigger); the other tables and
//! shapes run under the assumption `query-over-virtual-table`.
//!
//! a query over a virtual table. Entry points: `refuse_open_over_virtual_table`.

use crate::Session;
use crate::platform::relation_field_no_readers::FIELD_TABLE;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_ir as ir;

impl Session {
    /// The error of `Query.Open` of query object `object`, when a data item of its definition `def` is a virtual table.
    pub(crate) fn refuse_open_over_virtual_table(&self, def: &ir::Query, object: usize) -> Result<(), Signal> {
        let objects = &self.engine.program.objects;
        let virtual_item = |i: &ir::QueryItem| {
            objects[i.table]
                .id
                .is_some_and(al_builtins::platform::computed_by_bc)
        };
        if !def.items.iter().any(virtual_item) {
            return Ok(());
        }
        let pinned = matches!(def.items.as_slice(), [item] if objects[item.table].id == Some(FIELD_TABLE))
            && !objects[object].routines.iter().any(|r| r.is_trigger);
        if !pinned {
            assume(Assumption::QueryOverVirtualTable);
        }
        Err(crate::transactions::al_error_code(
            "A query cannot be based on a virtual table. Please contact your system administrator.",
            "DB:Ok",
        ))
    }
}

//! A value of a record that is read by its field's position, not by a name in AL code: the one place every such reader
//! asks before it hands the value on. A platform column that awaits its corpus pin (`al_builtins::platform::AWAITING_COLUMNS`)
//! marks its assumption here; the Field table's RelationFieldNo is decided by `relation_field_no_readers`. A read that AL code
//! names marks where it is lowered (al-sema `readable_field_pos`).
//!
//! The readers: FieldRef.Value (`refs.rs`), TestField, FieldError and Format (`recmeta.rs`), a page control bound to a field
//! (`pages/format.rs`), an XMLport field element (`xmlports/export_xml.rs`), a query column (`queries.rs`), TransferFields into
//! another table (`recmeta.rs`) and a FlowField's CalcFormula (`flowfields.rs`).

use super::assumed_value::assumed_value_database_read;
use super::relation_field_no_readers::Reader;
use crate::{Engine, Session, Signal};
use al_builtins::assumptions::assume;
use al_builtins::value::{RecordState, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The platform's Key table, whose rows tell which of their values carry a mark (`fields::key_row_mark`).
pub(crate) const KEY_TABLE: u32 = 2_000_000_063;

impl Session {
    /// `reader` reads the field at `pos` of the row of `rec`, or every field of it (`None`).
    pub(crate) fn row_value_read(
        &self,
        rec: &Rc<RefCell<RecordState>>,
        pos: Option<usize>,
        reader: Reader,
    ) -> Result<(), Signal> {
        let object = rec.borrow().table as usize;
        match pos {
            Some(p) => column_read(&self.engine, object, p),
            None => (0..rec.borrow().fields.len()).for_each(|p| column_read(&self.engine, object, p)),
        }
        self.relation_field_no_row_read(rec, pos, reader)
    }
}

/// The value at `at` of `row`, a row of the table of program object `object` as the database holds it, is read.
pub(crate) fn database_row_value_read(engine: &Engine, object: usize, row: &[Value], at: usize) {
    column_read(engine, object, at);
    assumed_value_database_read(engine, object, row, at);
    if let (true, Some(t)) = (engine.table_facts[object].key_table, &engine.tables[object])
        && let Some(m) = super::fields::key_row_mark(engine, t, row).filter(|m| m.covers(at))
    {
        assume(m.assumption);
    }
}

/// The value of the field at position `at` of the table of program object `object` is read: marks the assumption its column
/// awaits a pin for.
pub(crate) fn column_read(engine: &Engine, object: usize, at: usize) {
    let awaited = &engine.table_facts[object].awaiting_columns;
    if let Some((_, a)) = awaited.iter().find(|(p, _)| *p == at) {
        assume(*a);
    }
}

//! What `Query.Open` and the saves of a query do before the rows: the trigger OnBeforeOpen, and BC's error over a virtual
//! table.
//!
//! Which tables are virtual is a fact of the platform table registry (`al_builtins::platform::computed_by_bc`). The error
//! comes after the trigger OnBeforeOpen ran. `Query.Open` of the Field table with one data item and no trigger is pinned by
//! corpus:"RFR Relation Readers Tests"/Query_OverFieldTable_OpenAndRead; the other tables and shapes run under the
//! assumption `query-over-virtual-table`.
//!
//! Every save (`SaveAsXml`, `SaveAsCsv`, `SaveAsJson` on a variable, and the static forms) runs the trigger too, and the
//! trigger's filters apply to the file and its error ends the save (assumption `query-save-runs-before-open`). A save over a virtual table writes the
//! file of a query without rows, then ends with the error: No when the result is used, else the error.
//!
//! opening or saving a query. Entry points: `refuse_open_over_virtual_table`, `query_save_read`, `query_save_answer`,
//! `static_save_variable`.

use crate::Session;
use crate::platform::relation_field_no_readers::FIELD_TABLE;
use crate::queries::{Qs, QueryReader};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::{QueryRow, QueryState, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

/// What a save writes: the rows, the row cap, and the error the save ends with when BC raises on it.
pub(crate) struct SaveRead {
    pub(crate) rows: Vec<QueryRow>,
    pub(crate) top: i32,
    pub(crate) failed: Option<Signal>,
}

impl Session {
    /// The error of `Query.Open` of query object `object`, when a data item of its definition `def` is a virtual table.
    pub(crate) fn refuse_open_over_virtual_table(&self, def: &ir::Query, object: usize) -> Result<(), Signal> {
        let objects = &self.engine.program.objects;
        let virtual_item = |i: &ir::QueryItem| objects[i.table].id.is_some_and(al_builtins::platform::computed_by_bc);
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

    /// The query variable a static save of query object `object` reads: a new one, with no filters.
    pub(crate) fn static_save_variable(object: usize) -> Qs {
        Rc::new(RefCell::new(QueryState::new(object as u32)))
    }

    /// Runs the trigger OnBeforeOpen on `qs` and reads the rows its filters leave.
    pub(crate) fn query_save_read(&mut self, run: QueryReader, def: &ir::Query, qs: &Qs) -> Result<SaveRead, Signal> {
        let object = qs.borrow().object as usize;
        // An error of the trigger ends the save as the virtual-table error does: the start of the file, then No or the error.
        let trigger = match self.query_before_open(object, qs) {
            Ok(ran) => {
                if ran {
                    assume(Assumption::QuerySaveRunsBeforeOpen);
                }
                Ok(())
            }
            Err(e @ Signal::Error(_)) => {
                assume(Assumption::QuerySaveRunsBeforeOpen);
                Err(e)
            }
            Err(other) => return Err(other),
        };
        let top = qs.borrow().top.unwrap_or(def.top);
        let failed = trigger.and_then(|()| {
            self.refuse_open_over_virtual_table(def, object)
                .inspect_err(|_| assume(Assumption::QueryOverVirtualTable))
        });
        if let Err(e) = failed {
            return Ok(SaveRead {
                rows: Vec::new(),
                top,
                failed: Some(e),
            });
        }
        let filters = qs.borrow().filters.clone();
        let (rows, _) = self.query_rows(run, def, &filters)?;
        // Only an open query has rows to lose; a static save reads a variable of its own.
        if let Some(open) = qs.borrow_mut().run.as_mut() {
            open.ended_by_save = true;
            open.current = None;
            open.rows.clear();
            open.next = 0;
        }
        Ok(SaveRead {
            rows,
            top,
            failed: None,
        })
    }

    /// The answer of a save after its file is written: Yes; or, for a save BC raises on, No when the result is used and
    /// the error when it is not.
    pub(crate) fn query_save_answer(&mut self, failed: Option<Signal>) -> Result<Value, Signal> {
        match failed {
            None => Ok(Value::Boolean(true)),
            Some(Signal::Error(e)) if self.ret_used => {
                self.set_last_error_of_builtin(*e);
                Ok(Value::Boolean(false))
            }
            Some(e) => Err(e),
        }
    }
}

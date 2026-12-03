//! xRec in the insert and delete triggers of a table extension (`OnBeforeInsert`, `OnInsert`, `OnAfterInsert`,
//! `OnBeforeDelete`, `OnDelete`, `OnAfterDelete`) when an `Insert` that code of one of Microsoft's apps calls runs them
//! (`records/xrec.rs` `insert_ext_xrec`, hook `serves_base_app_insert`): every read of it refuses, as on main.
//!
//! The trigger gets a blank xRec marked [`XREC_OF_EXT_INSERT_DELETE_TRIGGER`] (`RecordState::unpinned_buffer`). Neither its
//! buffer nor its view (filters, key, temporary table) is measured for that caller, so a field read, `Format`, a copy, a field
//! write and every record method on it refuse (`records.rs` `buffer_read_refused`, `copy_refused_mark`,
//! `held_part_field_write`, `Session::unpinned_buffer_op`). A procedure of the table or of a table extension called on Rec
//! while the trigger runs gets a blank xRec with the same mark (`running_call_xrec.rs`). The methods that read neither its
//! buffer nor its view (`TableName`, `TableCaption`, `FieldNo`, `FieldCaption`) run (`Session::unpinned_buffer_op`).
//!
//! Entry points: `Session::run_ext_trigger_unmeasured_xrec`, `Session::ext_trigger_xrec_running`.

use crate::Session;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_data::TableDef;

/// The `RecordState::unpinned_buffer` reason of xRec in a table extension's insert or delete trigger.
pub(crate) const XREC_OF_EXT_INSERT_DELETE_TRIGGER: &str = "xRec in a table extension's insert or delete trigger (OnBeforeInsert, OnInsert, OnAfterInsert, OnBeforeDelete, OnDelete, OnAfterDelete): the corpus does not measure what it holds";

/// Whether `why` is the mark of this module.
pub(crate) fn unmeasured_trigger_xrec(why: &str) -> bool {
    why == XREC_OF_EXT_INSERT_DELETE_TRIGGER
}

impl Session {
    fn table_extended(&self, t: &TableDef) -> bool {
        self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .is_some_and(|s| !s.extensions.is_empty())
    }

    /// Runs the table extension trigger `name` (an insert or delete trigger) of every extension of `t` with an xRec whose reads
    /// refuse (see the module comment).
    pub(crate) fn run_ext_trigger_unmeasured_xrec(
        &mut self,
        t: &TableDef,
        name: &str,
        rec: &Rec,
    ) -> Result<(), Signal> {
        if !self.table_extended(t) {
            return Ok(());
        }
        let x = Self::xrec_handle(rec, self.initial_fields(t.object as usize).to_vec());
        x.borrow_mut().unpinned_buffer = Some(XREC_OF_EXT_INSERT_DELETE_TRIGGER);
        self.ext_xrec_triggers += 1;
        let r = self.run_ext_trigger(t, name, rec, Some(&x));
        self.ext_xrec_triggers -= 1;
        r
    }

    /// Whether a table extension's insert or delete trigger runs on `rc` (a record of table `table`): its xRec carries
    /// [`XREC_OF_EXT_INSERT_DELETE_TRIGGER`], and so does the xRec of a procedure called on `rc` (`running_call_xrec.rs`).
    /// A counter (`Session::ext_xrec_triggers`) keeps the scan off the calls made while no such trigger runs.
    pub(super) fn ext_trigger_xrec_running(&self, table: usize, rc: &Rec) -> bool {
        self.ext_xrec_triggers > 0
            && self
                .running_xrecs(table, rc)
                .iter()
                .any(|(_, x)| x.borrow().unpinned_buffer == Some(XREC_OF_EXT_INSERT_DELETE_TRIGGER))
    }
}

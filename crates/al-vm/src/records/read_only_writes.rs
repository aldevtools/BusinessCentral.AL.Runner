//! The writes of a platform table that is read-only: the error a write raises (`read_only_tables::raises`), and the refusal
//! of the writes of Api Web Service that nobody measured.
//!
//! Entry points: `Session::read_only_platform_table`, `Session::api_web_service_unmeasured_write`.

use super::*;
use crate::read_only_tables::API_WEB_SERVICE;

impl Session {
    /// The error of a write `method` that a read-only platform table raises.
    pub(super) fn read_only_platform_table(&self, t: &TableDef, rec: &Rec, method: RecordOp) -> Option<AlError> {
        let id = self.engine.program.objects[t.object as usize].id?;
        // Install code keeps the store's refusal for Api Web Service (`platform::api_web_service::as_served`).
        let install_web_service = id == API_WEB_SERVICE && self.install_scope;
        if rec.borrow().temporary || install_web_service || !crate::read_only_tables::raises(id, method) {
            return None;
        }
        if id == API_WEB_SERVICE {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ApiWebServiceRows);
        }
        Some(AlError {
            message: format!("The {} table is read-only.", t.name),
            code: "DB:Ok".into(),
            call_stack: String::new(),
            ..Default::default()
        })
    }

    /// Refuses a write of Api Web Service of a shape no cell measured. Measured (assumption `api-web-service-rows`, corpus PR
    /// 2965), all without triggers: Insert of a row that is not listed, Modify, Delete and Rename of a listed row, ModifyAll
    /// and DeleteAll over a listed row. A Modify or Delete of a missing row is refused where the row is read (`op_inner.rs`).
    pub(super) fn api_web_service_unmeasured_write(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
    ) -> Result<(), Signal> {
        let id = self.engine.program.objects[t.object as usize].id;
        if rec.borrow().temporary || self.install_scope || id != Some(API_WEB_SERVICE) {
            return Ok(());
        }
        let trigger_at = match method {
            RecordOp::Insert | RecordOp::Modify | RecordOp::Delete | RecordOp::DeleteAll => Some(0),
            RecordOp::ModifyAll => Some(2),
            _ => None,
        };
        let trigger = match trigger_at {
            Some(at) => arg_bool(args, at)?,
            None => false,
        };
        let row = rec.borrow().fields.clone();
        let shape = if trigger {
            "with RunTrigger = true"
        } else {
            match method {
                RecordOp::Insert if self.row_stored(rec, t, cx, &row)? => "of a row that is listed",
                RecordOp::Rename if !self.row_stored(rec, t, cx, &row)? => "of a row that does not exist",
                RecordOp::ModifyAll | RecordOp::DeleteAll if self.scan(rec, t, true, None)?.is_none() => {
                    "that finds no row"
                }
                RecordOp::Truncate => "of the rows",
                _ => return Ok(()),
            }
        };
        unsupported(format!(
            "{} {shape} of {}: what BC does is not measured",
            method.name(),
            t.name
        ))
    }
}

//! The caller's record after a failed guarded `Codeunit.Run(Id, Rec)`.

use al_builtins::value::RecordState;
use al_builtins::value::Value;
use std::cell::RefCell;
use std::rc::Rc;

/// The caller's record and what it held before the run.
pub(crate) struct CallerRecord(Rc<RefCell<RecordState>>, RecordState);

impl CallerRecord {
    /// Takes the record's state (fields, keys, filters of every group, marks, position, calculated fields).
    pub(crate) fn take(rec: &Rc<RefCell<RecordState>>) -> CallerRecord {
        let b = rec.borrow();
        let mut state = b.working_copy();
        state.is_dirty_base = b.is_dirty_base.copy();
        CallerRecord(rec.clone(), state)
    }

    /// A failed run that returned false leaves the caller's record exactly as before the call, whatever OnRun did to Rec
    /// (corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_RecordByForm, corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_FieldChanges, corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_KeyChanges, corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_FilterChanges, corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_KindOfFailure, corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_CodeunitVariableState, corpus:"LT RFR Run Failed Record"/TempRows, corpus:"LT RFR Run Failed Record"/TempCase, corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_TemporaryRecord, every `fails` cell: the result-used static and variable forms, `if not`,
    /// field, key, filter and mark changes, a failure raised directly, in a nested procedure, in a subscriber).
    /// The statement form under asserterror keeps the changes (corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_RecordByForm) and does not call this.
    /// The rows of a temporary table are not part of the state: the run's row changes stay (corpus:"LT RFR Run Failed Record"/CodeunitRun_FailedRun_TemporaryRecord).
    /// The record methods the variable ran are the runner's own fact, not the record's content (`state_render::compared`
    /// leaves them out too): the live ones stay.
    fn restore(self) -> Rc<RefCell<RecordState>> {
        let CallerRecord(rec, mut state) = self;
        state.methods = rec.borrow().methods;
        *rec.borrow_mut() = state;
        rec
    }
}

impl crate::Session {
    /// After a failed guarded run: [`CallerRecord::restore`], which parts a temporary record from its row (`temp_blob_share.rs`).
    pub(crate) fn restore_caller(&self, caller: CallerRecord) {
        let rec = caller.restore();
        self.cut_temp_blobs(&mut rec.borrow_mut());
    }
}

pub(crate) fn caller_record(arg: Option<&Value>) -> Option<CallerRecord> {
    match arg {
        Some(Value::Record(rc)) => Some(CallerRecord::take(rc)),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::record_op::RecordOp;
    use al_builtins::value::RtType;
    use al_testkit::Built;

    const SRC: &str = r#"
table 50100 T { fields { field(1; Id; Integer) { } } }
codeunit 50100 C { procedure Run() begin end; }
"#;

    // A failed guarded run puts back the record's content, not the record methods the variable ran (al-vm
    // `consistent_marks/set_site.rs` reads them): a method OnRun ran on it still counts after the restore.
    #[test]
    fn a_restore_keeps_the_methods_the_variable_ran() {
        let mut b = Built::from_source(SRC);
        let table = (b.session.engine.program.objects.iter())
            .position(|o| o.name.eq_ignore_ascii_case("T"))
            .unwrap() as u32;
        let Value::Record(rec) = b.session.default_value(&RtType::Record(table, false)) else {
            panic!("a record variable holds a record");
        };
        rec.borrow_mut().methods.note(RecordOp::LockTable);
        let taken = CallerRecord::take(&rec);
        rec.borrow_mut().methods.note(RecordOp::Insert);
        taken.restore();
        let r = rec.borrow();
        let m = &r.methods;
        assert!(m.calls == 2 && m.others_are(&[RecordOp::LockTable, RecordOp::Insert]));
    }
}

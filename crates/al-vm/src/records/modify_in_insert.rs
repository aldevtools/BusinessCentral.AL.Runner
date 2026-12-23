//! The error of a `Modify` or `Rename` of Rec inside the running `Insert` of it, before the insert's write: "You cannot change the value
//! of the SystemId field.". A rule of the Insert, whatever runs it: the operation is the entry of `running_ops.rs`, not the
//! xRec call of `write_call_xrec.rs`, which only some statements open.

use super::Rec;
use super::running_ops::RunningOp;
use crate::Session;
use crate::version_entry::system_id_of;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use al_builtins::record_op::RecordOp;
use al_data::TableDef;
use std::rc::Rc;

impl Session {
    /// Before the write of a `Modify` or `Modify(true)` of `rec` (table `t`), also under `if ... then`: raises the SystemId
    /// error, code `19@1438`, while an `Insert` of `rec` runs that has not written its row
    /// (XRecRecMethodsSTests.al:768-793 `S_Ins_E1I_Modify`, `S_Ins_E1I_ModifyTrue`; `Modify(true)` raises it after its
    /// OnBeforeModify, the table's OnModify and the extension's OnModify). On a temporary table it raises nothing (the
    /// header there). A `Rename` raises it on the same facts, after its OnBeforeRename and OnRename and under `if` too, its
    /// identification the new key (corpus PR 2555, not yet pinned, `SidTriggerActs_*Rename*`); a `Delete` raises nothing of
    /// its own. The facts:
    /// - The buffer holds the version of a stored row ([`RecordState::row_id`]), whatever put it there, also a `Get` or `:=`
    ///   inside the Insert, and whatever code runs the Insert: a Record or RecordRef variable, a report or XmlPort row, a row
    ///   of a `ModifyAll` or `DeleteAll` (corpus PR 2555, not yet pinned, XRecNestedMatrixSidActsSources*Tests.Codeunit.al
    ///   `SidSources_*`, XRecNestedMatrixSidTriggerActs*; own `Insert`: XRecRecMethodsSTests.al:43-66). A record that holds
    ///   none (a fresh variable, the new row of a page) keeps main's answer, the error of a row that is not there (corpus PR
    ///   1829 XRecMsTablesTests.al:1239-1262, `DB:RecordNotFound`).
    /// - Rec's SystemId is neither the null Guid nor that row's. What the code did to Rec since the Insert began decides
    ///   through these two ids: a read of a stored row replaces both, `Init` and `Clear(Rec.SystemId)` leave no id, a failed
    ///   `Get`, `TransferFields` or a key assignment leaves them, and an assigned id is not the held one, also after a `Get`
    ///   (corpus PR 2483, not yet pinned, XRecNestedMatrixModifyActs{Ext,Plain}Tests.Codeunit.al
    ///   `ModifyActs_<place>_<Act>`; corpus PR 2555 XRecNestedMatrixSidActs*Tests.Codeunit.al `SidActs_*`).
    /// - The statement stands in a measured place ([`Self::before_write_of`]).
    ///
    /// [`RecordState::row_id`]: al_builtins::value::RecordState::row_id
    pub(super) fn modify_in_insert(&self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        let another_id = {
            let r = rec.borrow();
            let id = system_id_of(t, &r.fields).filter(|_| !r.temporary);
            id.is_some_and(|id| r.row_id.is_some_and(|held| held != id))
        };
        let handle = Rc::as_ptr(rec) as usize;
        let raises = another_id
            && self.running_ops.borrow().iter().any(|op| {
                op.facts.method == RecordOp::Insert
                    && op.handle() == handle
                    && self.before_write_of(op)
            });
        if !raises {
            return Ok(());
        }
        assume(Assumption::XrecCopyAtCall);
        let br = super::BR;
        let fields = rec.borrow().fields.clone();
        Err(Signal::Error(Box::new(AlError {
            message: format!(
                "You cannot change the value of the SystemId field.{br}{br}Table: {}{br}{br}Identification fields and values:{br}{}",
                self.caption(t),
                self.identification(t, &fields)?
            ),
            code: "19@1438".into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }

    /// Whether the newest frame is code the Insert `op` runs before its write, in a place the cells measure: a trigger of
    /// the insert itself ([`Self::insert_trigger_at`]), the subscriber of its `OnBeforeInsertEvent`, or the subscriber of an
    /// integration event that such a trigger, or a procedure it called unqualified, raised (corpus PR 2483, not yet pinned,
    /// XRecDefReadsInsertTests.Codeunit.al `InsertTrue_<place>_Modify*`, `InsertFalse_BeforeSub_Modify*`). Every other frame
    /// (a procedure) keeps main's answer.
    fn before_write_of(&self, op: &RunningOp) -> bool {
        let table = op.table as usize;
        let before_subscriber = || {
            matches!(
                self.engine.events.subscriptions_of(self.frames[op.depth], self.call_stack[op.depth].routine).as_slice(),
                [(p, e)] if *p == table && *e == "onbeforeinsertevent"
            )
        };
        if self.frames.len() == op.depth + 1 {
            return self.insert_trigger_at(table, op.depth) || before_subscriber();
        }
        self.integration_event_raiser(table).is_some_and(|raiser| {
            raiser >= op.depth
                && self.caller_on_instance(raiser, op.depth) == op.depth
                && self.insert_trigger_at(table, op.depth)
        })
    }

    /// Whether frame `d`, the first one an Insert into table object `table` runs, is a trigger before the write: the
    /// table's `OnInsert`, or `OnBeforeInsert` or `OnInsert` of one of its extensions.
    fn insert_trigger_at(&self, table: usize, d: usize) -> bool {
        let (_, routine) = self.routine_at(d);
        let of_insert = ["OnBeforeInsert", "OnInsert"]
            .iter()
            .any(|n| routine.name.eq_ignore_ascii_case(n));
        let object = self.frames[d];
        of_insert
            && routine.is_trigger
            && routine.field.is_none()
            && (object == table || crate::table_facts::extensions_of(&self.engine.program, table).contains(&object))
    }
}

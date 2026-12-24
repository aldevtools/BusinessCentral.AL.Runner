//! Which facts of a Validate a pinned test of a table procedure's xRec has (`Session::pinned_site` in `innermost_operation.rs`):
//! the record as the Validate found it (`untouched_since`) and the code that called the Validate (`measured_validate_caller`)
//! (al-runner issue 8306, corpus:"XRS Tests").

use crate::Session;
use crate::records::{Rec, ValidateRun, ValidateSite};
use al_ir::ObjKind;

impl Session {

    /// Whether the record `rc` is as the Validate `run` found it: no record method ran on it since, its fields are those it had
    /// when the Validate's triggers started, and its buffer came from no TransferFields. Also read by `cell_facts` in
    /// `running_call_xrec.rs`.
    pub(super) fn untouched_since(&self, run: &ValidateRun, rc: &Rec) -> bool {
        let r = rc.borrow();
        !run.touched() && Self::same_values(&r.fields, &run.entered) && r.row_origin.is_none_or(|o| !o.lock_only)
    }

    /// Whether the one Validate of the record at `handle` that runs now came from a caller the cells measured; the code that
    /// called it runs in the frames below `depth`:
    /// - `Record.Validate` from a test codeunit's own procedures (:633 and the other cells, :1238 with one argument), from a
    ///   page action's OnAction (:1192), or from a subscriber of the record's table's OnAfterModifyEvent (:1294);
    /// - `FieldRef.Validate` (:1257) and the write of a TestPage control (:1215 SetValue; not on the line a trapped static
    ///   card's `New()` started) from a test codeunit's own procedures.
    pub(super) fn measured_validate_caller(&self, handle: usize, depth: usize, table: usize) -> bool {
        let test_code = || depth > 0 && self.only_test_codeunit_frames(0, self.frames.len() - depth);
        match self.sole_validate_site(handle) {
            Some(ValidateSite::AlRecordValidate) => {
                test_code() || self.page_action_at(depth - 1) || self.after_modify_subscriber_at(depth - 1, table)
            }
            Some(
                ValidateSite::FieldRef
                | ValidateSite::TestPageControl {
                    new_line_of_trapped_static_card: false,
                    ..
                },
            ) => test_code(),
            _ => false,
        }
    }

    /// Whether frame `i` runs the OnAction trigger of a page action.
    pub(super) fn page_action_at(&self, i: usize) -> bool {
        let (o, cf) = (self.frames[i], self.call_stack[i]);
        let object = &self.engine.program.objects[o];
        let r = &object.routines[cf.routine];
        object.kind == ObjKind::Page
            && !cf.event
            && r.is_trigger
            && r.name.eq_ignore_ascii_case("OnAction")
            && r.container.as_ref().is_some_and(|(sec, _)| sec == "action")
    }

    /// Whether frame `i` runs a subscriber of the OnAfterModifyEvent of table `table`, and of nothing else, in a codeunit that is
    /// neither bound manually nor SingleInstance.
    fn after_modify_subscriber_at(&self, i: usize, table: usize) -> bool {
        let (o, cf) = (self.frames[i], self.call_stack[i]);
        let facts = &self.engine.object_facts[o];
        self.engine.program.objects[o].kind == ObjKind::Codeunit
            && !cf.event
            && !facts.manual_subscriber
            && !facts.single_instance
            && self.engine.events.subscriptions_of(o, cf.routine) == [(table, "onaftermodifyevent")]
    }
}

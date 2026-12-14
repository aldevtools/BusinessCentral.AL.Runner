//! The trigger's xRec bound to a `var` parameter of a procedure on Rec (assumption `xrec-var-param-alias`, corpus PR 1912
//! table-objects/extensions/xrec-rec-methods/XRecParam*.al, not yet pinned; al-runner issue 6924).
//!
//! WORK IN PROGRESS (runner PR 10290): only the part an assignment needs is here. The bind and the entry come next.
//!
//! Entry point: `Session::kept_buffer_marks`.

use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, HitBits};
use std::rc::Rc;

impl Session {
    /// The marks an assignment into `rec` keeps of its own buffer (`RecordState::buffer_assumptions`):
    /// `xrec-var-param-alias` while `rec` is a trigger xRec that a running procedure on Rec shares and names
    /// (`WriteCall::aliases`), so a read after code assigned a record to it still marks the id; none otherwise.
    pub(crate) fn kept_buffer_marks(&self, rec: &Rec) -> HitBits {
        let calls = self.write_calls.borrow();
        match (calls.iter()).any(|c| c.aliases.borrow().iter().any(|a| Rc::ptr_eq(a, rec))) {
            true => HitBits::of(Assumption::XrecVarParamAlias),
            false => HitBits::EMPTY,
        }
    }
}

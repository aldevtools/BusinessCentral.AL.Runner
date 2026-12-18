//! The xRec a procedure on Rec shares with the trigger that called it, when the trigger's xRec is bound to one of the
//! procedure's var parameters (assumption `xrec-var-param-alias`, corpus PR 1912 open, `XRP S Tests` and `XRP O Tests`, and
//! corpus PR 1940 `XVF Tests`; documented in `crates/al-builtins/src/assumptions/xrec-var-param-alias.rs`).
//!
//! In BC the procedure's xRec and the parameter are one object, so a write through the parameter shows in the procedure's
//! xRec (XRecParamSTests.al header "By var, the parameter is xRec itself"; `S_Mod_TM_TPVar`: `tx x=OLD,xch,4`). Main hands the
//! procedure a copy of the call's xRec instead ([`ProcXrec::OfWriteCall`], `write_call_xrec.rs`; for a table procedure called
//! from a table extension's trigger the copy of `running_call_xrec.rs`, [`ProcXrec::PlainWith`]). Here the procedure gets the
//! trigger's xRec itself, so the answer differs from main's exactly where a value written through the parameter is read
//! through the procedure's xRec.
//!
//! The mark is one list on the buffer ([`al_builtins::xrec_alias::SharedXrecWatch`]): the fields code wrote by the name `xRec`
//! (main writes the procedure's own copy there). Writes through the parameter and reads of it are main's answer; a read through
//! a handle while a by-name write is in the buffer, a by-name read of a field the buffer holds differently from main's copy, and a
//! copy or the trigger's xRec after the procedure that hold a by-name write, mark the id (`write_call_xrec.rs`).

use super::nested_validate::ProcXrec;
use super::write_call_xrec::CopyPlace;
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::value::Value;
use al_builtins::xrec_alias::SharedXrecWatch;

/// An xRec a procedure on Rec shares while it runs: it watches its fields until the procedure ends.
pub(crate) struct VarParamAlias {
    x: Rec,
}

impl Drop for VarParamAlias {
    /// At the end of the procedure the trigger's xRec keeps the mark of a by-name write still in it.
    fn drop(&mut self) {
        let carried = {
            let x = self.x.borrow();
            x.alias_watch.kept(&x)
        };
        self.x.borrow_mut().alias_watch = carried;
    }
}

impl Session {
    /// The xRec of procedure `routine` of `object` called on `rc`, `values` its arguments: the trigger's xRec itself when a
    /// trigger of a call on `rc` calls it, or a procedure that trigger called unqualified, with that trigger's xRec bound to a
    /// var parameter (a table's own trigger, or a table extension's, the caller not a subscriber of the call's event:
    /// [`CopyPlace`]). Any other answer comes back unchanged, so a procedure called without the xRec, one that gets its own
    /// copy by var, and one called by value keep main's copy.
    pub(crate) fn write_call_var_param_xrec(
        &mut self,
        proc_xrec: ProcXrec,
        (object, routine): (usize, usize),
        rc: &Rec,
        f: &Frame,
        values: &[Value],
    ) -> (ProcXrec, Option<VarParamAlias>) {
        if !matches!(proc_xrec, ProcXrec::OfWriteCall(..) | ProcXrec::PlainWith(_)) {
            return (proc_xrec, None);
        }
        let Some((call, place)) = self.write_call_proc_xrec(object, rc, f) else {
            return (proc_xrec, None);
        };
        let by_var = &self.engine.program.objects[object].routines[routine].by_var;
        let shared = match place {
            // The table's trigger, an extension's OnBefore, own and OnAfter trigger and the procedures below them: corpus PR 1912
            // `XRecParam*Tests.al` (`{S,O}_*_{T,EB,E,EA}*_{TPVar,EPVar,Ch*}`); the sinks of PR 2360 reach T, EB and EA.
            CopyPlace::OwnTrigger | CopyPlace::ExtTrigger | CopyPlace::ExtProcedure => {
                call.var_bound_trigger_xrec(by_var, values)
            }
            CopyPlace::Subscriber => None,
        };
        let Some((x, base)) = shared else {
            return (proc_xrec, None);
        };
        let watching = x.borrow().alias_watch.is_window();
        if watching {
            return (ProcXrec::Shared(x), None);
        }
        let carried = x.borrow().alias_watch.is_carried();
        // What main's xRec of the procedure holds: the copy of the running trigger's xRec for a call under a nested Validate
        // (`ProcXrec::PlainWith`), else the call's fields.
        let base = match &proc_xrec {
            ProcXrec::PlainWith(copy) => copy.to_vec(),
            _ => base,
        };
        let watch = SharedXrecWatch::window(base, carried, &x.borrow());
        x.borrow_mut().alias_watch = watch;
        (ProcXrec::Shared(x.clone()), Some(VarParamAlias { x }))
    }
}

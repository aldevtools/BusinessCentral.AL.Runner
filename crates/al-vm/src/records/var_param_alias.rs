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
//! The mark is the value, not the sharing ([`al_builtins::xrec_alias::SharedXrecWatch`]): while the procedure runs, the shared xRec
//! watches its fields against the call's copy, and a read of it marks the id only once they differ. A read of the parameter
//! that no write changed answers as main does and marks nothing. A copy decides at the copy whether it holds such a value.

use super::nested_validate::ProcXrec;
use super::write_call_xrec::CopyPlace;
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;
use al_builtins::xrec_alias::SharedXrecWatch;
use al_ir::ObjKind;
use std::rc::Rc;

/// An xRec a procedure on Rec shares while it runs: it watches its fields until the procedure ends.
pub(crate) struct VarParamAlias {
    x: Rec,
}

impl Drop for VarParamAlias {
    fn drop(&mut self) {
        self.x.borrow_mut().alias_watch = SharedXrecWatch::None;
    }
}

/// A sink (a page, a filter page builder) takes `rec`, which may hold a value written through a shared xRec: refused where no cell
/// measures what the sink does with it. `measured`: the kind of sink is one of the cells (an unopened Page variable's SetRecord
/// and SetTableView, `Page.Run` trapped by a TestPage, `FilterPageBuilder.AddRecord`); a buffer of a route without measured
/// sinks is refused at every sink (`SharedXrecWatch::unmeasured_sink`).
pub(crate) fn refuse_unmeasured_sink(rec: &Rec, measured: bool) -> Result<(), Signal> {
    let r = rec.borrow();
    if r.alias_watch.unmeasured_sink(&r.fields, measured) {
        return unsupported(
            "a value written through the xRec a procedure shares reaches a page or filter page here: the cells measure it only \
             for a table procedure on a normal record, called from the table's own trigger or an extension's OnBefore or \
             OnAfter trigger, and an unopened Page variable (corpus PR 2360)",
        );
    }
    Ok(())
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
            CopyPlace::OwnTrigger | CopyPlace::ExtTrigger | CopyPlace::ExtProcedure => {
                call.var_bound_trigger_xrec(by_var, values)
            }
            CopyPlace::Subscriber => None,
        };
        let Some((x, base)) = shared else {
            return (proc_xrec, None);
        };
        let watching = matches!(x.borrow().alias_watch, SharedXrecWatch::Window { .. });
        if watching {
            return (ProcXrec::Shared(x), None);
        }
        // The cells of corpus PR 2360 run table procedures on normal records, from the places of `sink_place_measured`.
        let sinks = !x.borrow().temporary
            && self.engine.program.objects[object].kind == ObjKind::Table
            && self.sink_place_measured(&call, rc, place);
        x.borrow_mut().alias_watch = SharedXrecWatch::Window {
            base: Rc::from(base),
            named: false,
            sinks,
        };
        (ProcXrec::Shared(x.clone()), Some(VarParamAlias { x }))
    }

    /// Code of the frame's instance reached its global `i` by its name. When that is the xRec slot and it holds an xRec a
    /// procedure shares, the procedure names its xRec ([`SharedXrecWatch::name`]): a read of a value written through the
    /// parameter then differs from main's, which gives the slot the call's copy.
    pub(crate) fn note_xrec_named(&self, i: usize, f: &Frame) {
        if self.engine.program.objects[f.object].xrec_slot != Some(i) {
            return;
        }
        if let Value::Record(x) = &f.instance.borrow().globals[i] {
            x.borrow_mut().alias_watch.name();
        }
    }
}

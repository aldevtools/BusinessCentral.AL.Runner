//! The trigger's xRec bound to a `var` parameter of a procedure on Rec: the procedure runs with that xRec as its own xRec
//! (assumption `xrec-var-param-alias`, corpus PR 1912 table-objects/extensions/xrec-rec-methods/XRecParam*.al, not yet
//! pinned; al-runner issue 6924).
//!
//! - The bind ([`Session::write_call_var_param_xrec`], by `call_site` in `interp.rs`) shares the xRec and lists it in
//!   the call ([`SharedXrec`], `WriteCall::aliases`). It marks nothing: through the parameter the procedure reads and
//!   writes the trigger's xRec as every `var` parameter does.
//! - A statement of a table or a table extension that names `xRec` ([`stmt_xrec_use`], compiled to `Op::XrecNamed` by
//!   `exec/compile.rs`) arms the innermost procedure that shares the xRec its instance holds, when it runs
//!   ([`Session::xrec_named`]): the id goes onto the xRec's buffer (`RecordState::buffer_assumptions`), so every read
//!   of it marks the id, through `xRec` and through the parameter. A statement that only reads fields that still hold
//!   what the pinned copy of main holds arms nothing ([`SharedXrec::pinned_copy`]).
//! - When the procedure returns ([`VarParamAlias`]), the xRec drops the id it got here unless a statement that ran
//!   may have written it through the name `xRec` ([`XrecUse::Writes`]): then the trigger's later reads rest on the
//!   sharing too.
//! - A copy carries the id with the buffer: a clone (by-value parameter, event argument, Variant), a page hand-over
//!   (`RecordState::copy_buffer_from`), and an assignment `Y := xRec` ([`Session::assigned_buffer_marks`]), which is
//!   not a read of this id: only a read of the copy marks it. An assignment into an armed xRec keeps the id.
//!
//! Entry points: `Session::write_call_var_param_xrec`, `Session::xrec_named`, `stmt_xrec_use`,
//! `Session::assigned_buffer_marks`.

use super::nested_validate::ProcXrec;
use super::write_call_xrec::{CopyPlace, WriteCall};
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, HitBits};
use al_builtins::record_fields::Fields;
use al_builtins::value::{Instance, Value};
use al_ir as ir;
use std::cell::RefCell;
use std::rc::Rc;

const ALIAS: Assumption = Assumption::XrecVarParamAlias;

/// What a statement that names `xRec` may do to it ([`stmt_xrec_use`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub(crate) enum XrecUse {
    /// It loads fields of `xRec` as values and hands nothing on by reference: nothing writes the xRec between the
    /// start of the statement and its reads.
    Fields,
    /// It loads `xRec` as a value, or a field of it next to an argument by reference.
    Reads,
    /// Anything else: an assignment target, a `var` argument, a loop variable, the receiver of a method or of a
    /// procedure call, a global of the record's instance.
    Writes,
}

/// How statement `s` itself (not the statements nested in it) names global `slot`, the `xRec` of its object.
pub(crate) fn stmt_xrec_use(s: &ir::Stmt, slot: usize) -> Option<XrecUse> {
    let rooted = |p: &ir::Place| rooted_at(p, slot);
    let mut found = match s {
        ir::Stmt::Assign(p, _) | ir::Stmt::For { var: p, .. } | ir::Stmt::Foreach { var: p, .. } if rooted(p) => {
            Some(XrecUse::Writes)
        }
        _ => None,
    };
    let mut by_ref = false;
    ir::types::stmt_roots_nested(s, &mut |e, nested| {
        if !nested {
            found = found.max(expr_xrec_use(e, slot));
            by_ref = by_ref || hands_on_by_ref(e);
        }
    });
    match found {
        Some(XrecUse::Fields) if by_ref => Some(XrecUse::Reads),
        found => found,
    }
}

/// Whether `e` or an expression inside it takes a place by reference: a `var` argument, or the receiver of a method.
fn hands_on_by_ref(e: &ir::Expr) -> bool {
    let is_ref = |a: &ir::Arg| matches!(a, ir::Arg::Ref(_));
    let mut found = match e {
        ir::Expr::Call { args, .. } | ir::Expr::InterfaceCall { args, .. } | ir::Expr::DotNet { args, .. } => {
            args.iter().any(is_ref)
        }
        ir::Expr::Builtin { receiver, args, .. } => receiver.as_deref().is_some_and(is_ref) || args.iter().any(is_ref),
        _ => false,
    };
    ir::types::children(e, &mut |c| found = found || hands_on_by_ref(c));
    found
}

/// Whether place `p` is global `slot` or a part of it.
fn rooted_at(p: &ir::Place, slot: usize) -> bool {
    match p {
        ir::Place::Global(i) => *i == slot,
        ir::Place::Field(base, _) | ir::Place::Index(base, _) | ir::Place::RecGlobal(base, ..) => rooted_at(base, slot),
        ir::Place::Local(_) | ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..) => false,
    }
}

/// How a load of place `p`, global `slot` or a part of it, uses it.
fn load_use(p: &ir::Place, slot: usize) -> XrecUse {
    match p {
        ir::Place::Global(_) => XrecUse::Reads,
        ir::Place::Field(base, _) if matches!(**base, ir::Place::Global(i) if i == slot) => XrecUse::Fields,
        _ => XrecUse::Writes,
    }
}

/// [`stmt_xrec_use`] of expression `e` and the expressions inside it.
fn expr_xrec_use(e: &ir::Expr, slot: usize) -> Option<XrecUse> {
    let by_ref = |a: &ir::Arg| matches!(a, ir::Arg::Ref(p) if rooted_at(p, slot));
    let load = |e: &ir::Expr| matches!(e, ir::Expr::Load(p) if rooted_at(p, slot));
    let receiver = |a: &ir::Arg| match a {
        ir::Arg::Ref(p) => rooted_at(p, slot),
        ir::Arg::Value(e) => load(e),
    };
    let writes = match e {
        ir::Expr::Call { instance, args, .. } => instance.as_deref().is_some_and(load) || args.iter().any(by_ref),
        ir::Expr::InterfaceCall { receiver: r, args, .. } => load(r) || args.iter().any(by_ref),
        ir::Expr::DotNet { receiver: r, args, .. } => r.as_deref().is_some_and(load) || args.iter().any(by_ref),
        ir::Expr::Builtin { receiver: r, args, .. } => r.as_deref().is_some_and(receiver) || args.iter().any(by_ref),
        _ => false,
    };
    let mut found = match (writes, e) {
        (true, _) => Some(XrecUse::Writes),
        (false, ir::Expr::Load(p)) if rooted_at(p, slot) => Some(load_use(p, slot)),
        _ => None,
    };
    ir::types::children(e, &mut |c| found = found.max(expr_xrec_use(c, slot)));
    found
}

/// A trigger's xRec that a procedure on Rec shares as its own xRec while it runs ([`VarParamAlias`]).
pub(crate) struct SharedXrec {
    x: Rec,
    /// A statement that names `xRec` ran in the procedure: what the strongest one may do.
    armed: Option<XrecUse>,
    /// The first of those statements put the id on the xRec: it was not there before.
    added: bool,
    /// The copy of the trigger's xRec values the procedure gets from the pinned chains without the parameter
    /// (`ProcXrec::PlainWith`): while the xRec holds these values, a statement that only reads its fields
    /// ([`XrecUse::Fields`]) reads what that copy holds, and arms nothing.
    pinned_copy: Option<Fields>,
}

/// A procedure on Rec that shares a trigger's xRec ([`Session::write_call_var_param_xrec`]), while it runs. When it is
/// dropped the xRec leaves the call's list, and drops the id it got in the procedure unless a statement that ran may
/// have written it through `xRec`.
pub(crate) struct VarParamAlias {
    call: Rc<WriteCall>,
}

impl Drop for VarParamAlias {
    fn drop(&mut self) {
        let Some(shared) = self.call.aliases.borrow_mut().pop() else {
            return;
        };
        if shared.added && shared.armed < Some(XrecUse::Writes) {
            let mut xs = shared.x.borrow_mut();
            xs.buffer_assumptions = xs.buffer_assumptions.without(HitBits::of(ALIAS));
        }
    }
}

impl Session {
    /// The xRec of procedure `routine` of `object` called on `rc` from frame `f`, where [`Session::table_proc_xrec`]
    /// answered `proc_xrec`: the xRec of a trigger of a running call bound to one of the procedure's `var` parameters
    /// (`values`: the arguments), shared, so a write through the parameter shows in the procedure's xRec (corpus PR
    /// 1912 XRecParamSTests.al header "By var, the parameter is xRec itself"; XRecParamSObjects.al:105-115 `TPVar`,
    /// XRecParamSExt.al:371 `EPVar`, :395 `ChVarVar`; XRecParamSTests.al:1454-1462 `S_Mod_TM_TPVar`: `tx
    /// x=OLD,xch,4`). Served where every fact below holds; any other call keeps `proc_xrec`:
    /// - the caller stands in the table's own trigger of the call or in a table extension's, or in a procedure it
    ///   called unqualified outside the chain of `CopyPlace::ExtProcedure`: the procedure would get the copy of the
    ///   call (`ProcXrec::OfWriteCall`), or the copy of the trigger's xRec a table procedure gets from the pinned
    ///   chains of `running_call_xrec.rs` `write_trigger_own_call_xrec` (`ProcXrec::PlainWith`; `S_Mod_EBM_TPVar`);
    /// - the call is one statement, and the argument is the xRec the call handed that trigger for every reader, with
    ///   its own fields (`WriteCall::trigger_xrec_of_statement`).
    pub(crate) fn write_call_var_param_xrec(
        &mut self,
        proc_xrec: ProcXrec,
        (object, routine): (usize, usize),
        rc: &Rec,
        values: &[Value],
        f: &Frame,
    ) -> (ProcXrec, Option<VarParamAlias>) {
        let (call, pinned_copy) = match &proc_xrec {
            ProcXrec::OfWriteCall(call, CopyPlace::OwnTrigger | CopyPlace::ExtTrigger) => (call.clone(), None),
            ProcXrec::PlainWith(copy) => match self.write_call_proc_xrec(object, rc, f) {
                Some((call, CopyPlace::OwnTrigger | CopyPlace::ExtTrigger)) => (call, Some(copy.clone())),
                _ => return (proc_xrec, None),
            },
            _ => return (proc_xrec, None),
        };
        let by_var = &self.engine.program.objects[object].routines[routine].by_var;
        let bound = values.iter().zip(by_var).find_map(|(a, var)| match a {
            Value::Record(x) if *var && call.trigger_xrec_of_statement(x) => Some(x.clone()),
            _ => None,
        });
        let Some(x) = bound else {
            return (proc_xrec, None);
        };
        call.aliases.borrow_mut().push(SharedXrec {
            x: x.clone(),
            armed: None,
            added: false,
            pinned_copy,
        });
        (ProcXrec::Shared(x), Some(VarParamAlias { call }))
    }

    /// A statement that names `xRec` runs on `instance` (`Op::XrecNamed`, [`stmt_xrec_use`]): where that xRec is one a
    /// procedure shares ([`SharedXrec`]), the innermost such procedure is armed, and the xRec's buffer holds the id
    /// from now on.
    pub(crate) fn xrec_named(&self, instance: &Rc<RefCell<Instance>>, how: XrecUse) {
        let calls = self.write_calls.borrow();
        if calls.iter().all(|c| c.aliases.borrow().is_empty()) {
            return;
        }
        let x = {
            let inst = instance.borrow();
            let slot = self.engine.program.objects[inst.object as usize].xrec_slot;
            match slot.and_then(|s| inst.globals.get(s)) {
                Some(Value::Record(x)) => x.clone(),
                _ => return,
            }
        };
        for call in calls.iter().rev() {
            let mut aliases = call.aliases.borrow_mut();
            let Some(shared) = aliases.iter_mut().rev().find(|a| Rc::ptr_eq(&a.x, &x)) else {
                continue;
            };
            let mut xs = x.borrow_mut();
            let as_pinned = |copy: &Fields| Self::same_values(&xs.fields, copy);
            if how == XrecUse::Fields && shared.armed.is_none() && shared.pinned_copy.as_ref().is_some_and(as_pinned) {
                return;
            }
            if shared.armed.is_none() {
                shared.added = !xs.buffer_assumptions.has(ALIAS);
            }
            shared.armed = shared.armed.max(Some(how));
            xs.buffer_assumptions = xs.buffer_assumptions.with(ALIAS);
            return;
        }
    }

    /// A builtin call that is no record method (`exec/run.rs` `builtin_prologue`; a record method notes its own
    /// record, `records.rs` `Session::record_op`): a record among its arguments whose buffer holds the id is read by
    /// the call, its view included (`FilterPageBuilder.AddRecord`, `Page.Run`, `Format`).
    pub(crate) fn note_builtin_operands(recv: Option<&Value>, values: &[Value]) {
        if matches!(recv, Some(Value::Record(_))) {
            return;
        }
        let holds = |v: &Value| matches!(v, Value::Record(r) if r.borrow().buffer_assumptions.has(ALIAS));
        if values.iter().any(holds) {
            al_builtins::assumptions::add_hit_bits(HitBits::of(ALIAS));
        }
    }

    /// The marks the buffer of `dst` holds after the assignment `dst := src` of one record variable to another: the
    /// id `src` carries (the copy is no read of it, a read of `dst` is), and the id `dst` holds itself while an armed
    /// procedure shares it, so a read after code assigned a record to the shared xRec still marks it. Every other
    /// mark of `src` is read by the assignment and ends in `dst`, as on main (`records.rs` `assign_refused_mark`).
    pub(crate) fn assigned_buffer_marks(&self, src: &Rec, dst: &Rec) -> HitBits {
        let carried = src.borrow().buffer_assumptions.has(ALIAS);
        let calls = self.write_calls.borrow();
        let kept = dst.borrow().buffer_assumptions.has(ALIAS)
            && (calls.iter()).any(|c| (c.aliases.borrow().iter()).any(|a| a.armed.is_some() && Rc::ptr_eq(&a.x, dst)));
        match carried || kept {
            true => HitBits::of(ALIAS),
            false => HitBits::EMPTY,
        }
    }
}

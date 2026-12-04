//! xRec of an `Insert(true)`, `Delete(true)`, `Modify(true)` or `Rename` call: a copy of Rec taken at the call, for the
//! triggers of the table and of every table extension, for a procedure of the table called on Rec while they run, and for
//! the OnValidate of a Validate on Rec in them (assumption `xrec-copy-at-call`, corpus PR 1912
//! table-objects/extensions/xrec-rec-methods/, not yet pinned; facts: XRecRecMethodsSTests.al header, :1-30).
//!
//! What the probe measures, in the call shape [`Session::write_call_miss`] admits:
//! - No act on Rec changes xRec's fields: field assignment, `Validate`, `Get`, `Find`, `SetRange`, `Modify`, `Modify(true)`,
//!   `CalcFields`, `TestField`, `Init`, `TransferFields(Src, false)`, a procedure of the table, a codeunit taking Rec by var
//!   or by value, an event and a manually bound subscriber ([`MEASURED_ACTS`]). Any other record method on Rec ends the
//!   measured shape: from then on the call answers as main does ([`WriteCall::touched`]).
//! - A procedure of the table called on Rec while the call runs gets a copy of the call's xRec
//!   ([`Session::write_call_proc_xrec`]; acts `Proc`, `TableProc`, `ProcCuNoSub`, `ProcCuSub`).
//! - The OnValidate of a Validate on Rec while the call runs gets a copy of the call's xRec, not Rec before the Validate
//!   ([`Session::write_call_validate_xrec`]; acts `ValW`, `AssignValW`).
//! - On a normal record xRec's filters follow Rec: after `Rec.SetRange`, `xRec.GetFilters` shows the filter, in the same
//!   trigger and in later ones ([`Session::follow_rec_filters`], run at every record method on a registered xRec; act
//!   `SetRange`). On a temporary record xRec keeps its own filters (set M).
//! - A procedure of the table or of a table extension called on Rec from such a trigger, with the trigger's xRec bound to a
//!   `var` parameter, shares that xRec as its own: a write through the parameter shows in its xRec
//!   ([`Session::write_call_var_param_xrec`], assumption `xrec-var-param-alias`, corpus PR 1912 XRecParam*.al, not yet pinned).
//! - A `Modify(true)` in a trigger opens a call of its own, with its own copy; the outer call keeps its xRec (act
//!   `ModifyTrue`, the newest call of a record handle answers).
//!
//! Entry points: `Session::open_write_call`, `Session::write_call_miss`, `Session::write_call_proc_xrec`,
//! `Session::write_call_validate_xrec`, `Session::write_call_var_param_xrec`, `Session::follow_rec_filters`,
//! `Session::note_write_call_touch`.

use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::{CallKind, record_miss};
use super::nested_validate::ProcXrec;
use crate::Session;
use crate::records::{Rec, same_filters};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::native::{AlError, Signal};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::{Cell, RefCell};
use std::rc::{Rc, Weak};

/// The record methods on Rec that corpus PR 1912 runs in the triggers and after which xRec still holds the copy of the call
/// (XRecRecMethodsSObjects.al:42-70 `case Act`), with the reads its log runs on Rec (`GetFilters`, :41) and the reads the
/// earlier probes of the insert and delete triggers ran (`MarkedOnly`, `CurrentKey`, `Count`, XRecInsDelObjects.al:112-137;
/// `IsTemporary`, `RecordId`, XRecMsTablesTests.al:109).
const MEASURED_ACTS: [RecordOp; 16] = [
    RecordOp::Validate,
    RecordOp::Get,
    RecordOp::Find,
    RecordOp::SetRange,
    RecordOp::Modify,
    RecordOp::CalcFields,
    RecordOp::TestField,
    RecordOp::Init,
    RecordOp::TransferFields,
    RecordOp::GetFilters,
    RecordOp::GetFilter,
    RecordOp::MarkedOnly,
    RecordOp::CurrentKey,
    RecordOp::Count,
    RecordOp::IsTemporary,
    RecordOp::RecordId,
];

/// Whether record method `method` on Rec is one of [`MEASURED_ACTS`] (`None`: a whole record or another record's filters
/// written into it, which none is).
pub(crate) fn measured_act(method: Option<RecordOp>) -> bool {
    method.is_some_and(|m| MEASURED_ACTS.contains(&m))
}

/// Whether an xRec of a call on `rec` takes Rec's filters: on a normal record (sets S, N, O1-O3,
/// XRecRecMethodsSTests.al:2543 `S_Mod_TM_SetRange` `T.M! x=OLD,buf,sto,No,{V: flt}`); on a temporary record xRec keeps its
/// own (set M, XRecRecMethodsMTests.al:162 `M_Ins_TI_SetRange` `T.I! x=NEW,buf,buf,No r=NEW,buf,buf,No,{V: flt}`).
fn follows_filters(rec: &Rec) -> bool {
    !rec.borrow().temporary
}

/// The calls of [`WriteCall`] still running (`Session::write_calls`), newest last. A [`WriteCallGuard`] removes its own entry
/// when it is dropped.
pub(crate) type WriteCalls = Rc<RefCell<Vec<Rc<WriteCall>>>>;

/// One running call of the measured shape.
pub(crate) struct WriteCall {
    /// The record handle the call runs on.
    handle: usize,
    kind: CallKind,
    /// The call's row went to the store: for an `Insert`, set before the write, after the triggers that run before it.
    written: Cell<bool>,
    /// Rec, for the filters an xRec of the call follows.
    rec: Weak<RefCell<RecordState>>,
    /// `Session::call_stack` length at the call.
    depth: usize,
    /// Rec's fields at the call: the copy every xRec of the call holds.
    fields: Vec<Value>,
    /// The xRecs handed out in the call, with the filters last copied into each from Rec: an xRec whose own code set its
    /// filters (they differ from the last copy) keeps them, as on main.
    xrecs: RefCell<Vec<HandedXrec>>,
    /// A record method outside [`MEASURED_ACTS`], or a write of a whole record, ran on Rec since the call
    /// ([`Session::note_write_call_touch`]): the call answers as main does from then on.
    touched: Cell<bool>,
    /// The xRecs of the call procedures on Rec share while they run, innermost last ([`VarParamAlias`]).
    aliases: RefCell<Vec<Rec>>,
    /// At the call Rec's buffer came from its own write (`RecordState::row_origin` with `own_write`), as in the cells of
    /// [`Session::modify_before_insert_write`] that raise the SystemId error.
    after_own_write: bool,
}

/// An xRec a [`WriteCall`] handed out, with the filters last copied into it from Rec, and whether it is a copy of the call's
/// xRec made for a procedure or an OnValidate ([`WriteCall::hand_out_copy`]) rather than a trigger's.
type HandedXrec = (Weak<RefCell<RecordState>>, Vec<FieldFilter>, bool);

impl WriteCall {
    /// Notes that the call writes its row now (`written`).
    pub(crate) fn writes(&self) {
        self.written.set(true);
    }

    /// Registers `x` as an xRec of the call: it follows Rec's filters from now on.
    pub(crate) fn hand_out(&self, x: &Rec) {
        self.register(x, false);
    }

    fn register(&self, x: &Rec, copy: bool) {
        let filters = x.borrow().filters.clone();
        self.xrecs.borrow_mut().push((Rc::downgrade(x), filters, copy));
    }

    /// Registers `x`, the xRec of a procedure called on Rec or of an OnValidate, as an xRec of the call that holds the copy
    /// of the call: a read of its buffer marks `xrec-copy-at-call` (`RecordState::buffer_assumption`); a test whose code
    /// never reads it passes as on main.
    fn hand_out_copy(&self, x: &Rec) {
        x.borrow_mut().buffer_assumption = Some(Assumption::XrecCopyAtCall);
        self.register(x, true);
    }

    /// Fills the blank xRec `x` of a procedure called on `rec` with the copy of the call and Rec's filters; registered
    /// ([`Self::hand_out_copy`]).
    pub(crate) fn fill(&self, x: &Rec, rec: &Rec) {
        {
            let mut xs = x.borrow_mut();
            xs.fields = self.fields.clone().into();
            if follows_filters(rec) {
                xs.filters = rec.borrow().filters.clone();
            }
        }
        self.hand_out_copy(x);
    }

    /// Whether the call handed out `x`, and then whether as a copy ([`Self::hand_out_copy`]).
    fn handed(&self, x: &Rec) -> Option<bool> {
        let xrecs = self.xrecs.borrow();
        xrecs
            .iter()
            .find(|(w, _, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(x)))
            .map(|(_, _, copy)| *copy)
    }

    /// The xRec of a trigger of the call bound to a `var` parameter of a called procedure (`by_var`: the procedure's
    /// parameters, `values`: the arguments), if any; a copy made for a procedure or an OnValidate is none.
    fn bound_xrec(&self, by_var: &[bool], values: &[Value]) -> Option<Rec> {
        values.iter().zip(by_var).find_map(|(a, var)| match a {
            Value::Record(r) if *var && self.handed(r) == Some(false) => Some(r.clone()),
            _ => None,
        })
    }

    /// A new xRec of the call for the OnValidate of a Validate on `rec`: the copy of the call, Rec's filters and its other
    /// state; registered ([`Self::hand_out_copy`]).
    pub(crate) fn xrec(&self, rec: &Rec) -> Rec {
        let x = Session::xrec_handle(rec, self.fields.clone());
        self.hand_out_copy(&x);
        x
    }
}

/// An xRec of a call that a procedure on Rec shares as its own xRec ([`Session::write_call_var_param_xrec`]) while the
/// procedure runs: listed in the call's `aliases`, so every read of its buffer marks `xrec-var-param-alias`
/// ([`Session::note_var_param_alias_read`]) next to any mark the xRec holds, also after code assigned to it or cleared it.
pub(crate) struct VarParamAlias {
    call: Rc<WriteCall>,
}

impl Drop for VarParamAlias {
    fn drop(&mut self) {
        self.call.aliases.borrow_mut().pop();
    }
}

/// A call while it runs; its [`WriteCall`] leaves `Session::write_calls` when this is dropped.
pub(crate) struct WriteCallGuard {
    call: Rc<WriteCall>,
    calls: WriteCalls,
}

impl WriteCallGuard {
    pub(crate) fn call(&self) -> &WriteCall {
        &self.call
    }
}

impl Drop for WriteCallGuard {
    fn drop(&mut self) {
        self.calls.borrow_mut().retain(|c| !Rc::ptr_eq(c, &self.call));
    }
}

impl Session {
    /// The call shape corpus PR 1912 measures, or the first fact of it that does not hold: a statement of AL code on a Record
    /// variable (`of_al`), outside a TryFunction, standing where `insert_delete_cells.rs` `Session::call_site_miss` admits, on a
    /// record (`caller`: for a row of a `DeleteAll`, the caller's) with the facts of `insert_delete_xrec.rs` `record_miss`.
    /// Which table, which apps and how many extensions are no fact of the xRec (XRecRecMethodsSTests.al header: "This holds
    /// in every app layout, for a temporary record and in the nested call").
    pub(crate) fn write_call_miss(
        &self,
        kind: CallKind,
        of_al: bool,
        table: usize,
        caller: &Rec,
        delete_all: bool,
    ) -> Result<(), ExtXrecMiss> {
        if !of_al {
            return Err(ExtXrecMiss::NotAlStatement);
        }
        if self.tx.try_depth != 0 {
            return Err(ExtXrecMiss::InTryFunction);
        }
        self.call_site_miss(kind, table)?;
        record_miss(&caller.borrow(), delete_all)
    }

    /// Opens the call of `kind` on `rec`, whose xRec is a copy of `fields`, when [`Self::write_call_miss`] admits it; `None`
    /// keeps main's xRec everywhere in the call.
    pub(crate) fn open_write_call(
        &mut self,
        kind: CallKind,
        of_al: bool,
        rec: &Rec,
        fields: Vec<Value>,
    ) -> Option<WriteCallGuard> {
        let table = rec.borrow().table as usize;
        self.write_call_miss(kind, of_al, table, rec, false).ok()?;
        Some(self.push_write_call(kind, rec, fields))
    }

    /// The xRec handle of a `Modify` or `Rename` of `rec` with fields `image` (the copy of Rec before a `Modify(true)`
    /// statement of AL code, the old row of a `Rename`), and the call of `kind` it opens ([`Self::open_write_call`]).
    pub(crate) fn write_call_xrec(
        &mut self,
        kind: CallKind,
        of_al: bool,
        rec: &Rec,
        image: Vec<Value>,
    ) -> (Rec, Option<WriteCallGuard>) {
        let call = self.open_write_call(kind, of_al, rec, image.clone());
        let xrec = Self::xrec_handle(rec, image);
        if let Some(c) = &call {
            c.call().hand_out(&xrec);
        }
        (xrec, call)
    }

    /// The xRec of a `Modify` of `rec`: the image a page left for it, else a copy of Rec; a `Modify(true)` statement of AL
    /// code (`statement`) without a page image opens a call with it ([`Self::write_call_xrec`]).
    pub(crate) fn modify_xrec(&mut self, rec: &Rec, statement: bool) -> (Rec, Option<WriteCallGuard>) {
        let page_image = self.pages.page_xrec.take();
        let of_al = page_image.is_none() && statement;
        let image = page_image.unwrap_or_else(|| rec.borrow().fields.to_vec());
        self.write_call_xrec(CallKind::Modify, of_al, rec, image)
    }

    /// Pushes a call on `rec` with xRec `fields` whose shape the caller checked.
    pub(crate) fn push_write_call(&mut self, kind: CallKind, rec: &Rec, fields: Vec<Value>) -> WriteCallGuard {
        let call = Rc::new(WriteCall {
            handle: Rc::as_ptr(rec) as usize,
            kind,
            written: Cell::new(false),
            rec: Rc::downgrade(rec),
            depth: self.call_stack.len(),
            fields,
            xrecs: RefCell::new(Vec::new()),
            touched: Cell::new(false),
            aliases: RefCell::new(Vec::new()),
            after_own_write: rec.borrow().row_origin.is_some_and(|o| o.own_write),
        });
        self.write_calls.borrow_mut().push(call.clone());
        WriteCallGuard {
            call,
            calls: self.write_calls.clone(),
        }
    }

    /// The newest call running on `rc` while it is still in its measured shape.
    fn live_write_call(&self, rc: &Rec) -> Option<Rc<WriteCall>> {
        let handle = Rc::as_ptr(rc) as usize;
        let calls = self.write_calls.borrow();
        let call = calls.iter().rev().find(|c| c.handle == handle)?;
        (!call.touched.get()).then(|| call.clone())
    }

    /// The live call on `rc` when the code running in the newest frame is one of the call's triggers on `rc`, or a procedure
    /// that trigger called unqualified ([`Self::trigger_of_call_at`]): the places the cells call a procedure on Rec or a
    /// Validate from.
    fn call_of_running_trigger(&self, rc: &Rec) -> Option<Rc<WriteCall>> {
        let call = self.live_write_call(rc)?;
        let d = self.frames.len().checked_sub(1)?;
        self.trigger_of_call_at(&call, rc, d).then_some(call)
    }

    /// Whether frame `d` runs, on an instance whose Rec is `rc` and whose xRec the call handed out:
    /// - a table-level trigger of `call`'s kind (OnBefore, On and OnAfter of the operation) of the table of `rc` or of one of
    ///   its table extensions: the positions `T`, `E1B`, `E1` and `E1A` of corpus PR 1912 (XRecRecMethodsSObjects.al:35-70
    ///   `case Act` in the table's triggers, XRecRecMethodsSExt1.al:17-45 in the extension's);
    /// - or a procedure that such a trigger called unqualified, each frame between them a procedure on the same instance:
    ///   the table's OnInsert, OnModify and OnDelete calling `RunWriteTrigger`, which calls `Rec.ProcRead` and
    ///   `Rec.ProcValidateOther` (record/validate/XRecTableProcThroughCodeunit.al:104-119, `OnInsert_RecProc` :577
    ///   `T x=10;R x=10;`, `OnInsert_RecProcValidates` :587).
    fn trigger_of_call_at(&self, call: &WriteCall, rc: &Rec, d: usize) -> bool {
        if d < call.depth {
            return false;
        }
        let instance = self.call_stack[d].instance;
        let mut t = d;
        while t > call.depth
            && !self.routine_at(t).1.is_trigger
            && std::ptr::eq(self.call_stack[t - 1].instance, instance)
        {
            t -= 1;
        }
        let (_, r) = self.routine_at(t);
        let names = match call.kind {
            CallKind::Insert => ["OnBeforeInsert", "OnInsert", "OnAfterInsert"],
            CallKind::Delete => ["OnBeforeDelete", "OnDelete", "OnAfterDelete"],
            CallKind::Modify => ["OnBeforeModify", "OnModify", "OnAfterModify"],
            CallKind::Rename => ["OnBeforeRename", "OnRename", "OnAfterRename"],
        };
        let of_kind = names.iter().any(|n| r.name.eq_ignore_ascii_case(n));
        if !(r.is_trigger && r.field.is_none() && of_kind) {
            return false;
        }
        let table = rc.borrow().table as usize;
        let running = self.running_xrecs(table, rc);
        let instances = rc.borrow().globals.instances();
        instances.iter().any(|(o, inst)| {
            std::ptr::eq(Rc::as_ptr(inst), instance)
                && running
                    .iter()
                    .any(|(ro, x)| *ro == *o as usize && call.handed(x).is_some())
        })
    }

    /// The xRec of a procedure of the table called on `rc` from a trigger of a call running on it, or from a procedure it
    /// called unqualified ([`Self::call_of_running_trigger`]): a copy of the call's xRec (acts `Proc`, `TableProc`, `ProcCuNoSub`, `ProcCuSub`,
    /// XRecRecMethodsSTests.al header "No act on Rec changes the fields of xRec, in the same trigger, in later triggers or in
    /// procedures called on Rec"). A call from other code keeps main's answer.
    pub(super) fn write_call_proc_xrec(&self, rc: &Rec) -> Option<Rc<WriteCall>> {
        self.call_of_running_trigger(rc)
    }

    /// The xRec of procedure `routine` of `object` called on `rc` from a trigger of a running call
    /// ([`Self::write_call_proc_xrec`]) with the xRec of a trigger of the call bound to one of its `var` parameters (`values`:
    /// the arguments): that xRec itself, shared, so a write through the parameter shows in the procedure's xRec and in every
    /// later read of the caller (corpus PR 1912 XRecParamSTests.al header "By var, the parameter is xRec itself";
    /// XRecParamSObjects.al:105-115 `TPVar`, XRecParamSExt.al:371 `EPVar`, :395 `ChVarVar`; XRecParamSTests.al:1454-1462
    /// `S_Mod_TM_TPVar`: `tx x=OLD,xch,4`). It replaces a copy of the call's xRec (`ProcXrec::OfWriteCall`) and the copy of
    /// the trigger's xRec a table procedure gets from a table extension's OnBeforeModify (`ProcXrec::PlainWith`,
    /// `running_call_xrec.rs` `write_trigger_own_call_xrec`; `S_Mod_EBM_TPVar`). Any other answer comes back unchanged.
    pub(crate) fn write_call_var_param_xrec(
        &self,
        proc_xrec: ProcXrec,
        (object, routine): (usize, usize),
        rc: &Rec,
        values: &[Value],
    ) -> (ProcXrec, Option<VarParamAlias>) {
        if !matches!(proc_xrec, ProcXrec::OfWriteCall(_) | ProcXrec::PlainWith(_)) {
            return (proc_xrec, None);
        }
        let Some(call) = self.write_call_proc_xrec(rc) else {
            return (proc_xrec, None);
        };
        let by_var = &self.engine.program.objects[object].routines[routine].by_var;
        let Some(x) = call.bound_xrec(by_var, values) else {
            return (proc_xrec, None);
        };
        call.aliases.borrow_mut().push(x.clone());
        (ProcXrec::Shared(x), Some(VarParamAlias { call }))
    }

    /// A read of `rec`'s buffer (`records.rs` `note_buffer_read`): marks `xrec-var-param-alias` while `rec` is an xRec a
    /// procedure on Rec shares ([`VarParamAlias`]).
    pub(crate) fn note_var_param_alias_read(&self, rec: &Rec) {
        let calls = self.write_calls.borrow();
        if (calls.iter()).any(|c| c.aliases.borrow().iter().any(|a| Rc::ptr_eq(a, rec))) {
            assume(Assumption::XrecVarParamAlias);
        }
    }

    /// A copy of `rc` that is a variable of its own ([`RecordState::copy_as_new_variable`]): the one constructor of a copy
    /// out of a record in this crate (`clippy.toml` `disallowed-methods`). A copy reads the source's buffer (`records.rs`
    /// `note_buffer_read`). The copy is a new state that no alias list holds, so the read of an xRec a procedure on Rec
    /// shares is marked here ([`Self::note_var_param_alias_read`]). The marks the state holds
    /// (`RecordState::buffer_assumption`) go with the copy and mark its own reads.
    #[allow(clippy::disallowed_methods)]
    pub(crate) fn copy_record_state(&self, rc: &Rec) -> RecordState {
        self.note_var_param_alias_read(rc);
        rc.borrow().copy_as_new_variable()
    }

    /// [`Self::copy_record_state`] for a copy the corpus does not measure ([`RecordState::copy_as_unmeasured_variable`]).
    #[allow(clippy::disallowed_methods)]
    pub(crate) fn copy_record_state_unmeasured(&self, rc: &Rec) -> RecordState {
        self.note_var_param_alias_read(rc);
        rc.borrow().copy_as_unmeasured_variable()
    }

    /// The xRec of the OnValidate of a Validate on `rec` in a trigger of a call running on it, or in a procedure it called
    /// unqualified ([`Self::call_of_running_trigger`]), newer than every Validate running on it (`Session::validate_sites`): a copy of the
    /// call's xRec (XRecRecMethodsSTests.al header "The OnValidate of a Validate inside these triggers sees the same outer
    /// xRec"). A Validate in other code keeps main's answer.
    pub(crate) fn write_call_validate_xrec(&self, rec: &Rec) -> Option<Rec> {
        let call = self.call_of_running_trigger(rec)?;
        let handle = Rc::as_ptr(rec) as usize;
        if (self.validate_sites.iter()).any(|v| v.handle == handle && v.depth >= call.depth) {
            return None;
        }
        Some(call.xrec(rec))
    }

    /// Before a record method on `x`: when `x` is an xRec of a running call, its filters become Rec's (XRecRecMethodsSTests.al
    /// header "Only the filters follow Rec"), unless code set its own since the last copy.
    pub(crate) fn follow_rec_filters(&self, x: &Rec) {
        let calls = self.write_calls.borrow();
        for call in calls.iter().rev() {
            let mut xrecs = call.xrecs.borrow_mut();
            let Some((_, synced, _)) = xrecs
                .iter_mut()
                .find(|(w, _, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(x)))
            else {
                continue;
            };
            let Some(rec) = call.rec.upgrade() else {
                return;
            };
            if call.touched.get() || !follows_filters(&rec) || !same_filters(&x.borrow().filters, synced) {
                return;
            }
            let filters = rec.borrow().filters.clone();
            if !same_filters(&filters, synced) {
                assume(Assumption::XrecCopyAtCall);
            }
            x.borrow_mut().filters.clone_from(&filters);
            *synced = filters;
            return;
        }
    }

    /// Notes record method `method` on `rec` (`None`: a whole record or another record's filters written into it) to the calls
    /// running on it: one outside [`MEASURED_ACTS`] ends their measured shape.
    pub(crate) fn note_write_call_touch(&self, method: Option<RecordOp>, rec: &Rec) {
        if self.write_calls.borrow().is_empty() || measured_act(method) {
            return;
        }
        let handle = Rc::as_ptr(rec) as usize;
        for call in self.write_calls.borrow().iter().filter(|c| c.handle == handle) {
            call.touched.set(true);
        }
    }

    /// A `Modify` of `rec` (table `t`) in a trigger of a running `Insert` of it that runs before the insert's write, on a
    /// normal table: "You cannot change the value of the SystemId field." with code `19@1438`, also under `if ... then`
    /// (XRecRecMethodsSTests.al:768-793 `S_Ins_E1I_Modify`, `S_Ins_E1I_ModifyTrue`; the header: OnBeforeInsert, OnInsert and the
    /// table's OnInsert; `Modify(true)` raises it after its OnBeforeModify, the table's OnModify and the extension's
    /// OnModify). On a temporary table it raises nothing (the header). Only where Rec's buffer came from its own write at
    /// the call (the cells insert from the variable that inserted row 'OLD' and then ran `Init`, XRecRecMethodsSTests.al:43-66);
    /// on a fresh record main's answer runs (corpus PR 1829 XRecMsTablesTests.al:1239-1262 `Own_Modify_Insert`:
    /// `DB:RecordNotFound`).
    pub(crate) fn modify_before_insert_write(&mut self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        let handle = Rc::as_ptr(rec) as usize;
        let raises = (self.write_calls.borrow().iter()).any(|c| {
            c.handle == handle
                && c.kind == CallKind::Insert
                && !c.written.get()
                && !c.touched.get()
                && c.after_own_write
        });
        if !raises || rec.borrow().temporary {
            return Ok(());
        }
        assume(Assumption::XrecCopyAtCall);
        let br = crate::records::BR;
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
}

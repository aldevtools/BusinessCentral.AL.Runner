//! The one rule of `ClearAll()` for the codeunit instances the globals of its object hold (al-runner issue 12493): each
//! instance a codeunit or Interface global holds, as a scalar or in an array, is reset in place, with the instances it
//! holds, so every variable that shares one reads the declared values. Its temporary rows stay, a SingleInstance codeunit
//! keeps its state, and an Interface global stays assigned. The state of the instance (never called, called, written) and
//! what shares it do not matter. Assumption clear-all-shared-instance.
//!
//! [`Session::reach`] is the one walk over the instances a reset reaches: the gate and the reset
//! ([`Session::reset_keeping_rows`], which the older pins and assumptions use too) read the same set.
//! Entry point: `Session::clear_all_shared_instance`, called by `Session::clear_all_in_place` where no older pin or
//! assumption serves the global: those keep their own mark.

use super::*;
use al_builtins::library_kind::LibraryKind as L;

/// What a reset of a value reaches ([`Session::reach`]). Each instance is read once, so instances that reach themselves end
/// (cells A01 to A06).
#[derive(Default)]
struct Reach {
    /// The instances the reset sets back to their declared values, each before the ones it holds.
    reset: Vec<Rc<RefCell<Instance>>>,
    /// The instances it reaches and leaves as they are: a SingleInstance codeunit, and one no call made yet (cells U01 to
    /// U10).
    left: Vec<Rc<RefCell<Instance>>>,
    /// Whether an instance of `reset` has a global of a kind the reset is not measured for, or a TableNo record.
    unmeasured: bool,
    /// Whether an instance of `reset` holds an assigned interface, scalar or array element.
    interface: bool,
}

impl Reach {
    fn has(&self, rc: &Rc<RefCell<Instance>>) -> bool {
        self.reset.iter().chain(&self.left).any(|i| Rc::ptr_eq(i, rc))
    }
}

impl Session {
    /// The instances a reset of `v` (a codeunit instance, or an array of them) reaches through codeunit and Interface
    /// globals, scalars and array elements alike.
    fn reach(&self, v: &Value) -> Reach {
        let mut reach = Reach::default();
        self.reach_into(v, &mut reach);
        reach
    }

    fn reach_into(&self, v: &Value, reach: &mut Reach) {
        let rc = match v {
            Value::Codeunit(rc) => rc,
            Value::Array(items) => return items.borrow().iter().for_each(|e| self.reach_into(e, reach)),
            _ => return,
        };
        if reach.has(rc) {
            return;
        }
        let inst = rc.borrow();
        if !inst.initialized || !self.plain_codeunit(inst.object as usize) {
            return reach.left.push(rc.clone());
        }
        reach.reset.push(rc.clone());
        let o = &self.engine.program.objects[inst.object as usize];
        reach.unmeasured |= o.rec_slot.is_some();
        for (i, slot) in o.globals.iter().enumerate() {
            let held = inst.globals.get(i);
            let instance = holds_instances(&slot.ty) && matches!(held, Some(Value::Codeunit(_)));
            reach.unmeasured |= if slot.plain_label || slot.label {
                !slot.plain_label
            } else {
                !instance && !measured_kind(&slot.ty)
            };
            if let Some(held) = held.filter(|_| holds_instances(&slot.ty)) {
                reach.interface |= holds_interface(&slot.ty) && references(held, None) > 0;
                self.reach_into(held, reach);
            }
        }
    }

    /// Whether AL code is measured to tell a reset in place of `v`, the value of global `slot` of `owner` that nothing else
    /// holds, from main's fresh value: it is an Interface global or an array of interfaces, an instance it reaches holds an
    /// assigned interface, or a variable outside `v` shares one (cells C01 and C02).
    pub(super) fn holds_shared_link(&self, owner: usize, slot: usize, v: &Value) -> bool {
        let Some(g) = self.engine.program.objects[owner].globals.get(slot) else {
            return false;
        };
        if holds_interface(&g.ty) {
            return true;
        }
        if !holds_instances(&g.ty) {
            return false;
        }
        let reach = self.reach(v);
        // A fresh value would also drop the binding of a bound instance (cells BD05 and BD09b).
        reach.interface
            || reach.reset.iter().chain(&reach.left).any(|rc| self.is_bound(rc))
            || self.shared_outside(v, &reach)
    }

    /// Whether a variable outside `v` and the instances its reset reaches holds one of them. The instance `v` itself is, is
    /// for the caller to judge, and a SingleInstance codeunit is one instance for a fresh holder too. A link only those
    /// instances see (one that holds itself) is not one: no cell reads it.
    fn shared_outside(&self, v: &Value, reach: &Reach) -> bool {
        reach.reset.iter().chain(&reach.left).any(|rc| {
            let root = matches!(v, Value::Codeunit(r) if Rc::ptr_eq(r, rc));
            if root || !self.plain_codeunit(rc.borrow().object as usize) {
                return false;
            }
            let inside: usize = (reach.reset.iter())
                .map(|i| {
                    i.borrow()
                        .globals
                        .iter()
                        .map(|g| references(g, Some(rc)))
                        .sum::<usize>()
                })
                .sum();
            // One reference more is the walk's own.
            Rc::strong_count(rc) > references(v, Some(rc)) + inside + 1
        })
    }

    /// Resets the instances `v`, the value of global `slot` of `owner`, holds in place, when the rule covers all of them, and
    /// says whether it did. The global is declared a codeunit or an Interface, or an array of them: a Variant holds the same
    /// instance but is not measured as the global `ClearAll()` clears. An array has one dimension and is reset element by
    /// element, every element covered, shared or not (cells A06 and E4).
    pub(crate) fn clear_all_shared_instance(&mut self, owner: usize, slot: usize, v: &Value) -> Result<bool, Signal> {
        let ty = &self.engine.program.objects[owner].globals[slot].ty;
        let measured_type = holds_instances(ty) && !matches!(ty, RtType::Array(dims, _) if dims.len() != 1);
        if !measured_type || !self.shared_instance_owner(owner) {
            return Ok(false);
        }
        let reach = self.reach(v);
        if !self.reset_measured(v, &reach) {
            return Ok(false);
        }
        assume(Assumption::ClearAllSharedInstance);
        self.reset(&reach)?;
        Ok(true)
    }

    /// Whether the rule covers `v`: it holds an instance, every instance the reset reaches has only globals of a measured
    /// kind and no record outside shares a temporary table in it. A binding made by BindSubscription stays with its instance
    /// (cells BD01 to BD10d), except that a bound SingleInstance codeunit is not measured. A routine of an instance that
    /// runs goes on with the reset instance (cells D01 to D03).
    fn reset_measured(&self, v: &Value, reach: &Reach) -> bool {
        let own_tables = |v: &Value| matches!(self.temp_hold(v), TempHold::Empty | TempHold::Rows);
        !(reach.reset.is_empty() && reach.left.is_empty())
            && !reach.unmeasured
            && match v {
                Value::Array(items) => items.borrow().iter().all(own_tables),
                _ => own_tables(v),
            }
            && !(reach.left.iter()).any(|rc| !self.plain_codeunit(rc.borrow().object as usize) && self.is_bound(rc))
    }

    /// Resets instance `rc` in place, as `ClearAll()` in a measured owner does to a store global: its globals go back to
    /// their declared values, a temporary record keeping its table (`keep_temp_table`), so its rows stay
    /// (ClearSharedCodeunitSIOwner.al A3_Step3_ClearAllInOwner :447, rows=1 ref11=0 int1=0), and the record loses its
    /// filters, marks, current key, sort order and field values (open corpus PR 1800 ClearAllTempRowsRun.al
    /// TempMarksKeyAuto_ClearAll :438, a fresh record state on the same table; assumption clear-all-unshared-temp-store); the store a
    /// [`Store::Wrapper`] holds is reset in place the same way and kept, so its alias sees the reset
    /// (ClearSharedCodeunitOwnerKinds.al Deep_StoreAliasWroteBefore :723). An instance nothing made yet stays as it is. A
    /// SingleInstance codeunit keeps its state and stays the session's one instance
    /// (ClearSharedCodeunitNestedSingleInstance.al D1_Written_OwnerClearAll :2025, D3_Written_OwnerClearAll :2209,
    /// Chain_Written_OwnerClearAll :2270; assumption clear-all-register-single-instance). The caller marks its assumption.
    pub(super) fn reset_keeping_rows(&mut self, rc: &Rc<RefCell<Instance>>) -> Result<(), Signal> {
        let reach = self.reach(&Value::Codeunit(rc.clone()));
        self.reset(&reach)
    }

    /// Resets each instance of `reach` once. A codeunit or Interface global, or an array of them, keeps the instances it
    /// holds, so the back link of a cycle stays (ClearSharedCodeunitTableNoRegister.al CycReg_Primed_OwnerRun :829-832,
    /// 'cyc=0/1': the nested Integer reset, the caller reads the register through the link; assumption
    /// clear-all-tableno-register) and the variable that shares an array element sees the reset
    /// (ClearSharedCodeunitGlobalKinds.al ClearAll_SetterVar_Codeunits :801-802 'arr1' 'arr2' 0, :809 'ha' 0).
    fn reset(&mut self, reach: &Reach) -> Result<(), Signal> {
        let engine = self.engine.clone();
        for rc in &reach.reset {
            self.reset_unwatched(rc)?;
            let object = rc.borrow().object as usize;
            let slots = &engine.program.objects[object].globals;
            let mut fresh = self.slot_defaults(slots);
            for ((old, new), slot) in rc.borrow().globals.iter().zip(fresh.iter_mut()).zip(slots) {
                // A report variable, alone or in an array, gets a new instance, like a page variable: its globals and
                // temporary rows are gone (open corpus pull request 2845, ClearAllVariableTests.al ReportUsed :71,
                // ClearAllVariableKindTests.al ReportsBothUsed :66; in a store another variable shares, without rows:
                // ClearAllWalkReportTests.al SingleProcedure :48, ArrayProcedure :159). One nothing made reads the same.
                if is_report(&engine.program, &slot.ty) {
                    if any_made(old) {
                        assume(Assumption::ClearAllKeepsTempRows);
                    }
                } else if holds_instances(&slot.ty) && matches!(old, Value::Codeunit(_) | Value::Array(_)) {
                    *new = old.clone();
                } else {
                    crate::interp::keep_temp_table(old, new);
                }
            }
            rc.borrow_mut().globals = fresh;
        }
        Ok(())
    }

    /// Whether the rule is measured for `ClearAll()` in object `owner`: a codeunit of an [`Owner`] kind, a table or table
    /// extension, or a page or report no extension of which declares a global that holds codeunit instances (what
    /// `ClearAll()` does to an instance shared there is not measured).
    fn shared_instance_owner(&self, owner: usize) -> bool {
        use al_ir::ObjKind;
        let objects = &self.engine.program.objects;
        let o = &objects[owner];
        match o.kind {
            ObjKind::Codeunit => self.owner_kind(owner).is_some(),
            ObjKind::Table | ObjKind::TableExtension => true,
            // While a report runs, `ClearAll()` clears the records of its data items too, and Business Central reads their rows
            // in another way than the runner then (cells B10 and B11): such a report keeps main's answer.
            ObjKind::Report if self.report_in_run() && o.report.as_ref().is_some_and(|r| !r.items.is_empty()) => false,
            ObjKind::Page | ObjKind::Report => !objects.heads().iter().enumerate().any(|(i, h)| {
                h.kind.extended() == Some(o.kind)
                    && objects[i].extends_id == o.id
                    && objects[i].globals.iter().any(|g| holds_instances(&g.ty))
            }),
            _ => false,
        }
    }

    /// Whether a report runs now, started by Run, RunModal, Execute or a SaveAs.
    fn report_in_run(&self) -> bool {
        let r = &self.report;
        !r.report_running.is_empty() || !r.report_preview_pinned.is_empty() || r.dataset.is_some()
    }
}

/// Whether a global of type `t` holds codeunit instances a reset reaches: a codeunit, an Interface, or an array of them.
fn holds_instances(t: &RtType) -> bool {
    match t {
        RtType::Codeunit(_) | RtType::Interface(_) => true,
        RtType::Array(_, e) => holds_instances(e),
        _ => false,
    }
}

/// Whether a global of type `t` is a report, or an array of reports.
fn is_report(program: &al_ir::Program, t: &RtType) -> bool {
    match t {
        RtType::Codeunit(c) => program.objects[*c as usize].kind == al_ir::ObjKind::Report,
        RtType::Array(_, e) => is_report(program, e),
        _ => false,
    }
}

/// Whether `v` is an instance a call made, or an array that holds one.
fn any_made(v: &Value) -> bool {
    match v {
        Value::Codeunit(n) => n.borrow().initialized,
        Value::Array(items) => items.borrow().iter().any(any_made),
        _ => false,
    }
}

/// Whether a global of type `t` is an Interface or an array of them.
fn holds_interface(t: &RtType) -> bool {
    match t {
        RtType::Interface(_) => true,
        RtType::Array(_, e) => holds_interface(e),
        _ => false,
    }
}

/// The codeunit references `v` holds, itself or in an array: those to instance `to`, or all of them.
fn references(v: &Value, to: Option<&Rc<RefCell<Instance>>>) -> usize {
    match v {
        Value::Codeunit(rc) => usize::from(to.is_none_or(|to| Rc::ptr_eq(rc, to))),
        Value::Array(items) => items.borrow().iter().map(|e| references(e, to)).sum(),
        _ => 0,
    }
}

/// Whether the reset is measured for a global of type `t`: the kinds of [`store_global_kind`], an array of interfaces, and
/// the DateFormula and four more library kinds the probe's handlers hold.
fn measured_kind(t: &RtType) -> bool {
    store_global_kind(t, &|_| true)
        || matches!(t, RtType::DateFormula)
        || matches!(t, RtType::Array(d, e) if d.len() == 1 && matches!(**e, RtType::Interface(_)))
        || matches!(
            t,
            RtType::Library(L::XmlDocument | L::InStream | L::HttpClient | L::SecretText)
        )
}

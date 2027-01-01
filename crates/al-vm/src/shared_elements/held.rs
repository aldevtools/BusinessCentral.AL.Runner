//! A reset of globals that hold an array of [`super`] further down: through a codeunit, an interface, a record's table, or an
//! array of these. BC resets what a global holds in place, however deep, so the array keeps its object. A page and a report
//! variable get a new instance instead, and a SingleInstance codeunit keeps its state
//! (corpus-pr2811:"COL ASO Holder Tests"/ClearAllInCodeunit_HoldsCodeunitTwoDown and its siblings: fifteen holders in thirteen
//! resets, assumption `array-elements-share-one-object`). A second variable on the held codeunit sees the reset, and temporary
//! rows beside the array stay (corpus-pr2811:"COL ASO Twice Tests"/ClearRecord_HoldsCodeunit_SecondVariable and its siblings).
//! A page resets a copy: the second variable keeps what it has (`PageSetValue_SourceTableHoldsCodeunit_SecondVariable`).
//!
//! Entry: `Session::reset_held`. A global that reaches no such array keeps the caller's answer.

use super::reset_keeps;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::shared_elements::{self as shared, is_shared_array};
use al_builtins::value::{Instance, RecordState, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The instances a walk has met, each one once: codeunits can hold themselves or each other (`ClearAll_CodeunitHoldsItself`,
/// `ClearAll_TwoCodeunitsHoldEachOther`).
pub(crate) type Seen = Vec<*const RefCell<Instance>>;

type Inst = Rc<RefCell<Instance>>;

/// The instances [`Session::copy_held`] has copied, each with its copy.
type Copies = Vec<(Inst, Inst)>;

/// Who resets the globals of a table.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum ResetBy {
    /// `Clear` or `Reset` of the record variable, or a reset of the object that holds it.
    Variable,
    /// A page, before it validates or saves the record.
    Page,
}

impl Session {
    /// The global of type `ty` that held `old` is reset, and `new` is its default. Where `old` reaches an array whose elements
    /// are one object, what it holds is reset in place and `new` holds it. The caller put the running instance into `seen`: it
    /// is not touched here.
    pub(crate) fn reset_held(
        &mut self,
        ty: &RtType,
        old: &Value,
        new: &mut Value,
        seen: &mut Seen,
    ) -> Result<(), Signal> {
        if !holds_objects(ty) || !self.reaches_shared_array(old, &mut Vec::new()) {
            return Ok(());
        }
        // An interface, a second variable and temporary rows show the difference before an element of the array is read.
        assume(Assumption::ArrayElementsShareOneObject);
        match (old, ty) {
            (Value::Codeunit(rc), RtType::Codeunit(_) | RtType::Interface(_)) => {
                self.reset_once(rc, seen)?;
                *new = old.clone();
            }
            (Value::Record(old), RtType::Record(..)) => {
                let Value::Record(new) = new else { return Ok(()) };
                self.reset_record_instances(old, ResetBy::Variable, seen)?;
                for (object, inst) in old.borrow().globals.instances() {
                    new.borrow().globals.set_instance(object, inst);
                }
            }
            (Value::Array(old), RtType::Array(_, element)) => {
                let Value::Array(new) = new else { return Ok(()) };
                let olds = old.borrow().clone();
                for (i, old) in olds.iter().enumerate() {
                    let mut fresh = new.borrow()[i].clone();
                    self.reset_held(element, old, &mut fresh, seen)?;
                    new.borrow_mut()[i] = fresh;
                }
            }
            _ => {}
        }
        Ok(())
    }

    /// Resets the globals of the table and its extensions that `rec` has called, in place.
    pub(crate) fn reset_record_instances(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        by: ResetBy,
        seen: &mut Seen,
    ) -> Result<(), Signal> {
        let instances = rec.borrow().globals.instances();
        let engine = self.engine.clone();
        for (object, inst) in instances {
            if seen.contains(&Rc::as_ptr(&inst)) {
                continue;
            }
            seen.push(Rc::as_ptr(&inst));
            self.reset_unwatched(&inst)?;
            let o = &engine.program.objects[object as usize];
            let keeps_rows = self.instance_reaches_shared_array(&inst, &mut Vec::new());
            for (i, slot) in o.globals.iter().enumerate() {
                if Some(i) == o.rec_slot || Some(i) == o.xrec_slot {
                    continue;
                }
                let mut old = inst.borrow().globals[i].clone();
                if reset_keeps(o, i, &old) {
                    continue;
                }
                if by == ResetBy::Page && holds_objects(&slot.ty) && self.reaches_shared_array(&old, &mut Vec::new()) {
                    old = self.copy_held(&old, &mut Vec::new());
                }
                let mut v = self.slot_default(slot);
                self.reset_held(&slot.ty, &old, &mut v, seen)?;
                // Measured for a table with such an array (`ClearRecord_OwnTemporaryRows`), or with one
                // in a codeunit it holds (`ClearRecord_OwnTemporaryRows_ArrayInHeldCodeunit`); in another table the rows go, as before.
                if keeps_rows && matches!(old, Value::Record(_)) && self.temp_rows_now(&old) {
                    assume(Assumption::ArrayElementsShareOneObject);
                    crate::interp::keep_temp_table(&old, &v);
                }
                inst.borrow_mut().globals[i] = v;
            }
        }
        Ok(())
    }

    /// What `v` holds, copied: new instances, arrays and records that hold the objects of the old ones and the rows of their
    /// temporary tables (`PageSetValue_SourceTableHoldsCodeunit_SecondVariableWrites`: a write through the old codeunit shows
    /// in the array and the table of the new one, its Integer global does not). The caller resets the copy.
    /// Each global has copies of its own: two globals of the table that hold one codeunit hold two afterwards, as before (not
    /// measured).
    fn copy_held(&mut self, v: &Value, copies: &mut Copies) -> Value {
        match v {
            Value::Codeunit(rc) if self.plain_codeunit(rc.borrow().object as usize) => {
                Value::Codeunit(self.copy_instance(rc, copies))
            }
            Value::Record(r) => {
                // The copy has no instances of its own yet (`TableGlobals::clone`).
                let copy = Rc::new(RefCell::new(r.borrow().working_copy()));
                for (object, inst) in r.borrow().globals.instances() {
                    let inst = self.copy_instance(&inst, copies);
                    copy.borrow().globals.set_instance(object, inst);
                }
                Value::Record(copy)
            }
            Value::Array(items) => {
                let olds = items.borrow().clone();
                let elements = olds.iter().map(|e| self.copy_held(e, copies)).collect();
                let copy = Rc::new(RefCell::new(elements));
                shared::note_copy(items, &copy);
                Value::Array(copy)
            }
            _ => v.clone(),
        }
    }

    fn copy_instance(&mut self, inst: &Inst, copies: &mut Copies) -> Inst {
        if let Some((_, copy)) = copies.iter().find(|(old, _)| Rc::ptr_eq(old, inst)) {
            return copy.clone();
        }
        let object = inst.borrow().object as usize;
        if !inst.borrow().initialized {
            // Nobody called it yet: a new unused one, or a later write through one would show in the other
            // (corpus-pr2811:"COL ASO Twice Tests"/PageSetValue_UnusedCodeunitInHeldCodeunit).
            if let Value::Codeunit(copy) = Value::default_for(&RtType::Codeunit(object as u32)) {
                copies.push((inst.clone(), copy.clone()));
                return copy;
            }
        }
        let copy = self.instance(object);
        copies.push((inst.clone(), copy.clone()));
        let engine = self.engine.clone();
        let o = &engine.program.objects[object];
        let olds = inst.borrow().globals.clone();
        for (i, old) in olds.iter().enumerate() {
            if Some(i) != o.rec_slot && Some(i) != o.xrec_slot {
                let new = self.copy_held(old, copies);
                copy.borrow_mut().globals[i] = new;
            }
        }
        copy.borrow_mut().initialized = true;
        copy
    }

    /// Whether `v` holds an instance, at any depth, that has a global array whose elements are one object.
    fn reaches_shared_array(&self, v: &Value, seen: &mut Seen) -> bool {
        match v {
            Value::Codeunit(rc) => {
                self.plain_codeunit(rc.borrow().object as usize) && self.instance_reaches_shared_array(rc, seen)
            }
            Value::Record(r) => {
                let instances = r.borrow().globals.instances();
                instances
                    .iter()
                    .any(|(_, inst)| self.instance_reaches_shared_array(inst, seen))
            }
            Value::Array(items) => items.borrow().iter().any(|e| self.reaches_shared_array(e, seen)),
            _ => false,
        }
    }

    fn instance_reaches_shared_array(&self, inst: &Inst, seen: &mut Seen) -> bool {
        if !inst.borrow().initialized || seen.contains(&Rc::as_ptr(inst)) {
            return false;
        }
        seen.push(Rc::as_ptr(inst));
        let inst = inst.borrow();
        let o = &self.engine.program.objects[inst.object as usize];
        // The record a codeunit ran on is the caller's (`ClearAllInCodeunit_HoldsCodeunitThatRanOnARecord`).
        let own = |i: usize| Some(i) != o.rec_slot && Some(i) != o.xrec_slot;
        o.globals.iter().any(|g| is_shared_array(&g.ty))
            || (o.globals.iter().zip(&inst.globals).enumerate())
                .any(|(i, (g, v))| own(i) && holds_objects(&g.ty) && self.reaches_shared_array(v, seen))
    }
}

/// The types a reset goes through: a codeunit, an interface, a record, or an array of one of them.
fn holds_objects(ty: &RtType) -> bool {
    match ty {
        RtType::Codeunit(_) | RtType::Interface(_) | RtType::Record(..) => true,
        RtType::Array(_, element) => holds_objects(element),
        _ => false,
    }
}

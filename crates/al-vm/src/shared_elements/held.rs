//! A reset of globals that hold an array of [`super`] further down: through a codeunit, an interface, a record's table, or an
//! array of these. BC resets what a global holds in place, however deep, so the array keeps its object. A page and a report
//! variable get a new instance instead, and a SingleInstance codeunit keeps its state
//! (corpus-pr2811:"COL ASO Holder Tests"/ClearAllInCodeunit_HoldsCodeunitTwoDown and its siblings: fifteen holders in thirteen
//! resets, assumption `array-elements-share-one-object`).
//!
//! Entry: `Session::reset_held`. A global that reaches no such array keeps the caller's answer.

use super::reset_keeps;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::shared_elements::is_shared_array;
use al_builtins::value::{Instance, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The instances a walk has met, each one once: codeunits can hold themselves or each other (`ClearAll_CodeunitHoldsItself`,
/// `ClearAll_TwoCodeunitsHoldEachOther`).
pub(crate) type Seen = Vec<*const RefCell<Instance>>;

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
        match (old, ty) {
            (Value::Codeunit(rc), RtType::Codeunit(_) | RtType::Interface(_)) => {
                if matches!(ty, RtType::Interface(_)) {
                    // The variable would be empty without the rule, so the test depends on it before it reads an element.
                    assume(Assumption::ArrayElementsShareOneObject);
                }
                self.reset_once(rc, seen)?;
                *new = old.clone();
            }
            (Value::Record(old), RtType::Record(..)) => {
                let Value::Record(new) = new else { return Ok(()) };
                self.reset_record_instances(old, seen)?;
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
        rec: &Rc<RefCell<al_builtins::value::RecordState>>,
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
            for (i, slot) in o.globals.iter().enumerate() {
                if Some(i) == o.rec_slot || Some(i) == o.xrec_slot {
                    continue;
                }
                let old = inst.borrow().globals[i].clone();
                if reset_keeps(o, i, &old) {
                    continue;
                }
                let mut v = self.slot_default(slot);
                self.reset_held(&slot.ty, &old, &mut v, seen)?;
                inst.borrow_mut().globals[i] = v;
            }
        }
        Ok(())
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

    fn instance_reaches_shared_array(&self, inst: &Rc<RefCell<Instance>>, seen: &mut Seen) -> bool {
        if !inst.borrow().initialized || seen.contains(&Rc::as_ptr(inst)) {
            return false;
        }
        seen.push(Rc::as_ptr(inst));
        let inst = inst.borrow();
        let slots = &self.engine.program.objects[inst.object as usize].globals;
        slots.iter().any(|g| is_shared_array(&g.ty))
            || (slots.iter().zip(&inst.globals))
                .any(|(g, v)| holds_objects(&g.ty) && self.reaches_shared_array(v, seen))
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

//! Which variables of a report and of its extensions were written before the run: those keep their value over the stored
//! request page values (`pages/open/values.rs`).
use crate::var_option::Store;
use crate::{Session, Signal};
use al_builtins::value::{Instance, Value};
use std::cell::RefCell;
use std::collections::HashSet;
use std::rc::{Rc, Weak};

/// The global slots of one reportextension instance that AL code wrote since the instance was made.
pub(crate) struct ExtWrites {
    pub(crate) inst: Weak<RefCell<Instance>>,
    slots: HashSet<usize>,
    /// Slots that got back the value they held, from a `var` argument the callee may write or a builtin: nobody sees whether code
    /// wrote it.
    unsure: HashSet<usize>,
}

/// What the runner knows of the writes on one variable before the run.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum ExtWrite {
    Written,
    Unsure,
    Nothing,
}

impl ExtWrites {
    pub(crate) fn of(&self, slot: usize) -> ExtWrite {
        match (self.slots.contains(&slot), self.unsure.contains(&slot)) {
            (true, _) => ExtWrite::Written,
            (false, true) => ExtWrite::Unsure,
            (false, false) => ExtWrite::Nothing,
        }
    }
}

impl Session {
    /// A procedure the caller runs on a report variable before its run: the globals it can write win over the saved request page
    /// values (`restore_page_values`). A write that cannot be followed is refused rather than guessed.
    pub(crate) fn note_caller_writes(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        object: usize,
        routine: usize,
    ) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let o = &engine.program.objects[object];
        if o.report.is_none() || o.routines[routine].is_trigger || self.report.report_trigger.is_some() {
            return Ok(());
        }
        if !self
            .report
            .prepared
            .iter()
            .any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
        {
            return Ok(());
        }
        let Some(slots) = crate::pages::written_by_routine(&o.routines, object, routine) else {
            return Err(Signal::Unsupported(
                "a report procedure that writes a variable through an interface call, run before a SaveValues request page (not pinned)".into(),
            ));
        };
        match self
            .report
            .caller_writes
            .iter_mut()
            .find(|(w, _)| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
        {
            Some((_, have)) => have.extend(slots),
            None => self.report.caller_writes.push((Rc::downgrade(inst), slots)),
        }
        Ok(())
    }

    /// Starts to note the writes on a reportextension's new instance. The run ends it when it restores the stored values
    /// (`take_ext_writes`), so the triggers and the rows of a run with a request page note nothing.
    pub(crate) fn watch_ext_writes(&mut self, inst: &Rc<RefCell<Instance>>) {
        self.report.ext_writes.retain(|w| w.inst.strong_count() > 0);
        self.report.ext_writes.push(ExtWrites {
            inst: Rc::downgrade(inst),
            slots: HashSet::new(),
            unsure: HashSet::new(),
        });
    }

    /// A write of global `g` of `inst` ran. A write in a branch that is not taken never comes here (corpus pull request 2736,
    /// "RPT SVX Close Tests" Caller_BranchNotTaken_Nothing, _TextOnly and _FlagOnly).
    #[inline]
    pub(crate) fn note_ext_write(&mut self, inst: &Rc<RefCell<Instance>>, g: usize) {
        if !self.report.ext_writes.is_empty() {
            self.note_ext_write_slow(inst, g, None);
        }
    }

    /// `note_ext_write` where only the value `v` that comes back is seen: a procedure's or a subscriber's `var` parameter, a
    /// builtin's write-back. Another value than the global holds is a write; the same value may be one (`ExtWrite::Unsure`) where
    /// the callee `may_write` the parameter, and is none where it does not, nor for the receiver of a builtin.
    #[inline]
    pub(crate) fn note_ext_write_back(&mut self, inst: &Rc<RefCell<Instance>>, g: usize, v: &Value, may_write: bool) {
        if !self.report.ext_writes.is_empty() {
            self.note_ext_write_slow(inst, g, Some((v, may_write)));
        }
    }

    /// The note for a store `how` that puts `v` into global `g` of `inst`.
    pub(crate) fn note_ext_store(&mut self, inst: &Rc<RefCell<Instance>>, g: usize, v: &Value, how: Store) {
        match how {
            Store::CallBack { may_write, .. } => self.note_ext_write_back(inst, g, v, may_write),
            Store::Builtin(_) => self.note_ext_write_back(inst, g, v, true),
            Store::Receiver | Store::HandedBack => self.note_ext_write_back(inst, g, v, false),
            _ => self.note_ext_write(inst, g),
        }
    }

    /// Whether `callee` may write its parameter `slot`, asked only while writes are noted.
    #[inline]
    pub(crate) fn ext_write_possible(&self, callee: (usize, usize), slot: usize) -> bool {
        !self.report.ext_writes.is_empty() && !self.leaves_parameter(callee, slot)
    }

    #[cold]
    #[inline(never)]
    fn note_ext_write_slow(&mut self, inst: &Rc<RefCell<Instance>>, g: usize, back: Option<(&Value, bool)>) {
        let of = Rc::as_ptr(inst);
        let Some(w) = self.report.ext_writes.iter_mut().find(|w| w.inst.as_ptr() == of) else {
            return;
        };
        match back {
            Some((v, may_write)) if Self::same_value(&inst.borrow().globals[g], v) => {
                if may_write {
                    w.unsure.insert(g);
                }
            }
            _ => {
                w.slots.insert(g);
            }
        }
    }

    /// The writes on `inst` so far; they are not noted any more.
    pub(crate) fn take_ext_writes(&mut self, inst: &Rc<RefCell<Instance>>) -> Option<ExtWrites> {
        let of = Rc::as_ptr(inst);
        let at = self.report.ext_writes.iter().position(|w| w.inst.as_ptr() == of)?;
        Some(self.report.ext_writes.swap_remove(at))
    }
}

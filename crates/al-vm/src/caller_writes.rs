//! Which variables of a report and of its extensions were written before the run: those keep their value over the stored
//! request page values (`pages/open/values.rs`).
use crate::{Session, Signal};
use al_builtins::value::{Instance, Value};
use std::cell::RefCell;
use std::collections::HashSet;
use std::rc::{Rc, Weak};

/// The global slots of one reportextension instance that AL code wrote since the instance was made.
pub(crate) struct ExtWrites {
    pub(crate) inst: Weak<RefCell<Instance>>,
    slots: HashSet<usize>,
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
        });
    }

    /// A write of global `g` of `inst` ran. A write in a branch that is not taken never comes here (corpus pull request 2736,
    /// "RPT SVX Close Tests" Caller_BranchNotTaken_Nothing, _TextOnly and _FlagOnly).
    #[inline]
    pub(crate) fn note_ext_write(&mut self, inst: &Rc<RefCell<Instance>>, g: usize) {
        if !self.report.ext_writes.is_empty() {
            self.note_ext_write_slow(inst, g);
        }
    }

    /// `note_ext_write` for a builtin's write-back: the value the global already holds is no write.
    #[inline]
    pub(crate) fn note_ext_write_back(&mut self, inst: &Rc<RefCell<Instance>>, g: usize, v: &Value) {
        if !self.report.ext_writes.is_empty() {
            let held = inst.borrow().globals[g].clone();
            if !Self::same_values(std::slice::from_ref(&held), std::slice::from_ref(v)) {
                self.note_ext_write_slow(inst, g);
            }
        }
    }

    #[cold]
    #[inline(never)]
    fn note_ext_write_slow(&mut self, inst: &Rc<RefCell<Instance>>, g: usize) {
        let of = Rc::as_ptr(inst);
        if let Some(w) = self.report.ext_writes.iter_mut().find(|w| w.inst.as_ptr() == of) {
            w.slots.insert(g);
        }
    }

    /// The slots written on `inst` so far; its writes are not noted any more.
    pub(crate) fn take_ext_writes(&mut self, inst: &Rc<RefCell<Instance>>) -> HashSet<usize> {
        let of = Rc::as_ptr(inst);
        match self.report.ext_writes.iter().position(|w| w.inst.as_ptr() == of) {
            Some(at) => self.report.ext_writes.swap_remove(at).slots,
            None => HashSet::new(),
        }
    }
}

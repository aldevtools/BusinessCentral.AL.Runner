//! Which globals of a report variable, and of its extensions, the procedures its caller runs before the run can write.
use crate::{Session, Signal};
use al_builtins::value::Instance;
use std::cell::RefCell;
use std::collections::HashSet;
use std::rc::Rc;

/// In the caller-written set of a reportextension: a procedure's writes could not be followed, so every global is in the set.
pub(crate) const UNFOLLOWED: usize = usize::MAX;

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
        if o.routines[routine].is_trigger || self.report.report_trigger.is_some() {
            return Ok(());
        }
        if o.report_ext.is_some() {
            // Only the restore of a stored value asks for these (`restore_page_values`): a write that cannot be followed may
            // reach every global.
            let slots = crate::pages::written_by_routine(&o.routines, object, routine)
                .unwrap_or_else(|| (0..o.globals.len()).chain([UNFOLLOWED]).collect());
            self.add_caller_writes(inst, slots);
            return Ok(());
        }
        if o.report.is_none()
            || !self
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
        self.add_caller_writes(inst, slots);
        Ok(())
    }

    fn add_caller_writes(&mut self, inst: &Rc<RefCell<Instance>>, slots: HashSet<usize>) {
        match self
            .report
            .caller_writes
            .iter_mut()
            .find(|(w, _)| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
        {
            Some((_, have)) => have.extend(slots),
            None => self.report.caller_writes.push((Rc::downgrade(inst), slots)),
        }
    }

    /// The globals of `inst`, a report variable or one of its extensions, that the procedures its caller ran can write.
    pub(crate) fn caller_written(&self, inst: &Rc<RefCell<Instance>>) -> HashSet<usize> {
        self.report
            .caller_writes
            .iter()
            .find(|(w, _)| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
            .map(|(_, slots)| slots.clone())
            .unwrap_or_default()
    }
}

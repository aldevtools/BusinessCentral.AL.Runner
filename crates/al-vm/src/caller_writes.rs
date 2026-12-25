//! Which variables of a report and of its extensions were written before the run: those keep their value over the stored
//! request page values (`pages/open/values.rs`).
use crate::var_option::Store;
use crate::{Session, Signal};
use al_builtins::value::{Instance, Value};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::{Rc, Weak};

/// What AL code did to the globals of one reportextension instance since the instance was made.
pub(crate) struct ExtWrites {
    pub(crate) inst: Weak<RefCell<Instance>>,
    slots: HashMap<usize, ExtWrite>,
}

/// What the runner knows of the writes on one variable before the run, the strongest last.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub(crate) enum ExtWrite {
    Nothing,
    /// A `var` argument or the receiver of a builtin came back with the value the variable held: no write, also where the callee
    /// assigned that value.
    HandedBack,
    /// A builtin other than `Evaluate` gave a by-reference argument the value it held: not measured.
    Unsure,
    Written,
}

impl ExtWrites {
    pub(crate) fn of(&self, slot: usize) -> ExtWrite {
        self.slots.get(&slot).copied().unwrap_or(ExtWrite::Nothing)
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
            slots: HashMap::new(),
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

    /// The note for a store `how` that puts `v` into global `g` of `inst`. Of a value that comes back (a `var` argument of a
    /// procedure or an event, a builtin's write-back) another value than the global holds is a write. The same value is none
    /// (corpus pull request 2736, "RPT SVX Writer Tests" ByVarRead_RunModal, ByVarSame_RunModal, BuiltinReads_RunModal), but it is
    /// one after an `Evaluate` that answered true (EvaluateSame_RunModal; one that answered false stores nothing:
    /// EvaluateFails_RunModal).
    #[inline]
    pub(crate) fn note_ext_store(&mut self, inst: &Rc<RefCell<Instance>>, g: usize, v: &Value, how: Store) {
        if self.report.ext_writes.is_empty() {
            return;
        }
        let same_is = match how {
            Store::CallBack { .. } | Store::Receiver | Store::HandedBack => ExtWrite::HandedBack,
            Store::Builtin(id) if !crate::var_decimal_field::is_evaluate(id) => ExtWrite::Unsure,
            Store::Builtin(_) | Store::Assign | Store::AssignCompound(_) | Store::AssignVarSection => ExtWrite::Written,
        };
        self.note_ext_write_slow(inst, g, Some((v, same_is)));
    }

    /// Notes a write of global `g` of `inst`, or for a store of value `v`: what it is when the global holds `v` already.
    #[cold]
    #[inline(never)]
    fn note_ext_write_slow(&mut self, inst: &Rc<RefCell<Instance>>, g: usize, store: Option<(&Value, ExtWrite)>) {
        let of = Rc::as_ptr(inst);
        let Some(w) = self.report.ext_writes.iter_mut().find(|w| w.inst.as_ptr() == of) else {
            return;
        };
        let what = match store {
            Some((v, same_is)) if Self::same_value(&inst.borrow().globals[g], v) => same_is,
            _ => ExtWrite::Written,
        };
        let noted = w.slots.entry(g).or_insert(what);
        *noted = what.max(*noted);
    }

    /// The writes on `inst` so far; they are not noted any more.
    pub(crate) fn take_ext_writes(&mut self, inst: &Rc<RefCell<Instance>>) -> Option<ExtWrites> {
        let of = Rc::as_ptr(inst);
        let at = self.report.ext_writes.iter().position(|w| w.inst.as_ptr() == of)?;
        Some(self.report.ext_writes.swap_remove(at))
    }
}

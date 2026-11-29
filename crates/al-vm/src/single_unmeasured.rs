//! SingleInstance codeunits whose state the run found somewhere no pin covers (al-runner issue 8239). The caller that
//! found it marks the instance (`Instance::unmeasured`): [`Session::mark_single_unmeasured`] when what it holds is not
//! BC's value, then every read of one of its globals by name is refused, from any code (a test, session-open code, the
//! runner's steps around a test, a handler, a subscriber a RecordRef write reaches), and a write reads nothing and runs;
//! [`Session::mark_single_assumed`] when an assumption entry gives BC's value, then every such read marks the entry. The
//! read checks it ([`read`], from `Session::global_value`, interp.rs). The mark is on the instance: it moves with it to a
//! later session (`take_single_instances`, `adopt_single_instances`) and goes when the session drops it
//! (`reset_single_instances`).
//!
//! SingleInstance codeunits whose state the run found somewhere no pin covers (al-runner issue 8239):
//! `Instance::unmeasured` holds a `SingleMark`; `mark_single_unmeasured` (Refused) makes every read
//! of one of their globals by name (`interp.rs` `global_value`, through `read`) refused, a write
//! runs; `mark_single_assumed` (Assumed, only on an unmarked instance) makes every such read mark the
//! assumption entry, `replace_single_assumed` swaps one entry for another. The mark moves with the
//! instance to a later session. Set by al-testrun `partner_login::raise`.

use crate::Session;
use al_builtins::assumptions::Assumption;
use al_builtins::native::Signal;
use al_builtins::value::SingleMark;
use std::rc::Rc;

impl Session {
    /// Marks the single instance of codeunit `object`, if the session has one: what it holds is not BC's value, for `why`.
    pub fn mark_single_unmeasured(&mut self, object: usize, why: Rc<str>) {
        if let Some(inst) = self.singletons.get(&object) {
            inst.borrow_mut().unmeasured = Some(SingleMark::Refused(why));
        }
    }

    /// Marks the single instance of codeunit `object`, if the session has one and it carries no mark yet: what it holds is
    /// BC's value by assumption entry `a`.
    pub fn mark_single_assumed(&mut self, object: usize, a: Assumption) {
        if let Some(inst) = self.singletons.get(&object) {
            let mut inst = inst.borrow_mut();
            if inst.unmeasured.is_none() {
                inst.unmeasured = Some(SingleMark::Assumed(a));
            }
        }
    }

    /// Runs `f` and returns, with its result, the codeunits (object index order) whose marked single instance had a global
    /// read by name while it ran, from any code it reached. A scope inside another adds its reads to the outer one too
    /// (`globaltriggers.rs` `global_setup` in al-testrun `suite_rows::write`).
    pub fn marked_reads_in<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> (T, Vec<usize>) {
        let outer = self.events.marked_reads.replace(Vec::new());
        let r = f(self);
        let mut read = std::mem::replace(&mut self.events.marked_reads, outer).unwrap_or_default();
        read.sort_unstable();
        read.dedup();
        if let Some(o) = &mut self.events.marked_reads {
            o.extend_from_slice(&read);
        }
        (r, read)
    }

    /// A read of a global of the marked single instance of codeunit `object` (`Session::global_value`), noted by the
    /// [`Session::marked_reads_in`] scope that runs.
    pub(crate) fn marked_read(&mut self, object: usize) {
        if let Some(r) = &mut self.events.marked_reads {
            r.push(object);
        }
    }

    /// Whether a single instance of the session carries the mark of assumption entry `a` (al-testrun `al_runner.rs`: the
    /// test runner's rows are written on a setup ask such an instance may have answered).
    pub fn holds_single_assumed(&self, a: Assumption) -> bool {
        (self.singletons.keys()).any(|&o| self.single_holds_assumed(o, a))
    }

    /// Whether the single instance of codeunit `object`, if the session has one, carries the mark of assumption entry `a`.
    pub fn single_holds_assumed(&self, object: usize, a: Assumption) -> bool {
        (self.singletons.get(&object))
            .is_some_and(|i| matches!(i.borrow().unmeasured, Some(SingleMark::Assumed(x)) if x == a))
    }

    /// Marks the single instance of codeunit `object` with assumption entry `to`, if the session has one and its mark is
    /// exactly entry `from`: a later change kept through `to`, whose text covers the earlier one too (al-testrun
    /// `partner_login::raise`).
    pub fn replace_single_assumed(&mut self, object: usize, from: Assumption, to: Assumption) {
        if let Some(inst) = self.singletons.get(&object) {
            let mut inst = inst.borrow_mut();
            if matches!(inst.unmeasured, Some(SingleMark::Assumed(a)) if a == from) {
                inst.unmeasured = Some(SingleMark::Assumed(to));
            }
        }
    }
}

/// A read of a global of a marked single instance: refused, or the assumption entry marked.
pub(crate) fn read(mark: &SingleMark) -> Result<(), Signal> {
    match mark {
        SingleMark::Refused(why) => Err(Signal::unsupported(why.to_string())),
        SingleMark::Assumed(a) => {
            al_builtins::assumptions::assume(*a);
            Ok(())
        }
    }
}

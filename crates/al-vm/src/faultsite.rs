//! Where a refusal or a failure was raised, for `al-test-cli --explain`.
//!
//! With tracing on, a routine that an error or a refusal leaves records the call stack it left
//! from. The innermost routine runs first, so the first snapshot is the deepest; a shallower one
//! that is a prefix of it (the same statements on the way out) does not replace it. A snapshot of
//! another branch does, so an error that was caught earlier does not outlive a later one.
//! Tracing is off in a normal run: nothing is recorded and the cost is one flag test on the
//! error path.
//!
//! The first call site of a record operation on each table the store's access watch watches (`MemStore::watch`) is kept
//! too, for the reason of code that reached the rows of install code that did not run to its end (al-runner issue 9114).
//!
//! Entry points: `FaultFrame`, `trace_faults`, `fault_site`, `note_fault`, `take_watch_sites`.

use crate::Session;

/// One routine on the stack: its object, its routine index and the statement it was running.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct FaultFrame {
    pub object: usize,
    pub routine: usize,
    /// `Program::positions` id of the statement; `al_ir::NO_POS` before the first one.
    pub pos: u32,
}

impl Session {
    /// Starts or stops recording fault sites. Starting forgets the last one.
    pub fn trace_faults(&mut self, on: bool) {
        self.fault_trace = on;
        self.fault_site.clear();
        self.fault_site_lost = false;
    }

    /// The call stack (outermost first) the last error or refusal was raised from; empty when
    /// nothing was recorded.
    pub fn fault_site(&self) -> &[FaultFrame] {
        &self.fault_site
    }

    /// Forgets the recorded site (before the next test).
    pub fn clear_fault_site(&mut self) {
        self.fault_site.clear();
        self.fault_site_lost = false;
    }

    /// The call stack (outermost first) the last refusal since [`Session::clear_fault_site`] left from: recorded with
    /// tracing off too (a refusal ends the test, so this costs nothing in a run that passes). `None` when nothing was
    /// recorded, or when a refusal was raised where no routine's statement can be named (the end of a routine that
    /// leaves an open test page in a state whose end is not pinned, a look at report output never produced): the
    /// recorded site may then belong to an earlier refusal that was caught.
    pub fn refusal_site(&self) -> Option<&[FaultFrame]> {
        (!self.fault_site_lost && !self.fault_site.is_empty()).then_some(&self.fault_site[..])
    }

    /// A record operation on table `table` (object index, `records/op_inner.rs`): between [`Session::arm_watch_sites`] and
    /// [`Session::take_watch_sites`], the first one on a table the store's access watch watches keeps its call stack.
    pub(crate) fn note_watch_site(&mut self, table: u32) {
        let Some(sites) = &self.coverage.watch_sites else {
            return;
        };
        if self.store.watches(table) && !sites.contains_key(&table) {
            let site = self.stack_now();
            self.coverage.watch_sites.get_or_insert_default().insert(table, site);
        }
    }

    /// Starts keeping the call sites of record operations on watched tables (al-testrun `watching_skipped_installs`).
    pub fn arm_watch_sites(&mut self) {
        self.coverage.watch_sites = Some(Default::default());
    }

    /// The call stack of the first record operation on each watched table since [`Session::arm_watch_sites`], and stops
    /// keeping them.
    pub fn take_watch_sites(&mut self) -> std::collections::BTreeMap<u32, Vec<FaultFrame>> {
        self.coverage.watch_sites.take().unwrap_or_default()
    }

    /// The call stack now, outermost first.
    pub(crate) fn stack_now(&self) -> Vec<FaultFrame> {
        (self.frames.iter().zip(&self.call_stack))
            .map(|(&object, f)| FaultFrame {
                object,
                routine: f.routine,
                pos: f.pos,
            })
            .collect()
    }

    /// Called by a routine an error or a refusal is leaving, before its frame is popped.
    pub(crate) fn note_fault(&mut self) {
        let now = self.stack_now();
        let deeper_branch_already_seen = now.len() <= self.fault_site.len() && self.fault_site[..now.len()] == now[..];
        if !deeper_branch_already_seen {
            self.fault_site = now;
        }
    }
}

#[cfg(test)]
mod tests {
    use crate::{Engine, Session};

    /// A record operation on a table the store watches outside `al-testrun`'s watch of skipped installs (the watch of an
    /// OnRun or a test method) keeps no call site: the coverage state stays at rest (review of PR 9758, round 1, L1).
    #[test]
    fn a_watched_table_outside_the_skipped_install_watch_keeps_no_site() {
        let l = al_testkit::compile(
            "table 50100 T { fields { field(1; K; Integer) { } } }
             codeunit 50101 Probe { procedure Read() var R: Record T; begin if R.FindFirst() then; end; }",
        );
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        let probe = (s.engine.program.objects.iter())
            .position(|o| o.name == "Probe")
            .expect("Probe");
        let table = (s.engine.program.objects.iter())
            .position(|o| o.name == "T")
            .expect("T") as u32;
        s.store_mut().watch([table].into());
        let inst = s.codeunit_instance(probe);
        s.call(probe, 0, inst, vec![]).expect("Read");
        s.store_mut().watch(Default::default());
        assert!(crate::install_left::clients::coverage_at_rest(&s.coverage));
    }
}

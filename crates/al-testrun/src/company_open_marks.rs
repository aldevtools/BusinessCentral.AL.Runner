//! The marks of install facts that the code the test session runs when it opens the company reads, and the tests that carry
//! them. That step (Company Triggers subscribers, the login) reads tables whose rows rest on an assumption
//! (`InstallFacts::assumed`, al-vm `Session::install_assumed`); a mark that every test of the codeunit carried for it marked
//! the whole run. What a test can see of the step is what the step wrote: the rows of a table it changed, the globals of a
//! SingleInstance codeunit it changed. So a step that read a marked table gives its marks to the tests that see its writes
//! ([`Followed::finish`]: `CompanyOpenWrites::company_open_marks`, carried like the held login's marks). One owner for the
//! state the step wrote: [`Followed`]. Entry points: [`Followed::begin`], [`Followed::end`], [`Followed::finish`].

use crate::install::{CompanyOpenWrites, HeldMarks};
use al_builtins::assumptions::{HitBits, add_hit_bits};
use al_vm::{LeftStamp, Session};
use std::collections::BTreeSet;

/// What the steps that read a marked table wrote so far.
#[derive(Default)]
pub(crate) struct Followed {
    marks: HitBits,
    tables: BTreeSet<u32>,
    singles: BTreeSet<usize>,
    /// The manual event bindings changed: a read of the bindings carries the marks (al-vm `Session::mark_binding_reads`).
    bindings: bool,
    /// A step wrote state a read cannot be followed to: the session language, WorkDate, number sequences, isolated
    /// storage or `Random`. Any code reads those.
    unfollowed: bool,
}

/// The state of the session when a step began.
pub(crate) struct StepStart {
    stamp: LeftStamp,
    counter: u64,
}

impl Followed {
    /// Before a step. `None` when the program has no install fact a read can mark: no step has marks to carry.
    pub fn begin(session: &mut Session) -> Option<StepStart> {
        session.company_open_assumed.set(HitBits::EMPTY);
        let marked = session
            .engine
            .install_facts
            .get()
            .is_some_and(|f| !f.assumed.is_empty());
        marked.then(|| StepStart {
            stamp: session.left_stamp(),
            counter: session.store_mut().change_counter(),
        })
    }

    /// After a step that began with `start`: when it read a marked table, what it wrote carries the marks.
    pub fn end(&mut self, session: &mut Session, start: Option<StepStart>) {
        let marks = session.company_open_assumed.replace(HitBits::EMPTY);
        let Some(start) = start.filter(|_| marks != HitBits::EMPTY) else {
            return;
        };
        let after = session.left_stamp();
        let change = start.stamp.changed(&after);
        self.unfollowed |=
            change.language_or_work_date() || change.number_sequences || change.isolated_storage || change.random;
        self.bindings |= change.bindings_only();
        // A filter in filter group 1 applies to every access to its table.
        self.tables.extend(start.stamp.group1_changed(&after));
        self.marks = self.marks | marks;
        self.tables
            .extend(session.store_mut().tables_changed_since(start.counter));
        self.singles.extend(change.singles.into_keys());
    }

    /// After the last step: the tests that see what the steps wrote carry their marks (`wrote.company_open_marks`); where
    /// the writes cannot be followed, every test does.
    pub fn finish(self, wrote: &mut CompanyOpenWrites) {
        if self.marks == HitBits::EMPTY {
            return;
        }
        if self.unfollowed {
            add_hit_bits(self.marks);
            return;
        }
        if self.bindings {
            wrote.company_open_bindings = self.marks;
        }
        wrote.company_open_marks = Some(HeldMarks {
            tables: self.tables,
            session: false,
            singles: Some(self.singles),
            setups: BTreeSet::new(),
            marks: self.marks,
        });
    }
}

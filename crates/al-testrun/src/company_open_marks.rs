//! The marks of install facts that the code the test session runs when it opens the company reads, and the tests that carry
//! them. That step (Company Triggers subscribers, the login) reads tables whose rows rest on an assumption
//! (`InstallFacts::assumed`, al-vm `Session::take_company_open_marks`); a mark that every test of the codeunit carried for it marked
//! the whole run. What a test can see of the step is what the step wrote: the rows of a table it changed, the globals of a
//! SingleInstance codeunit it changed. So a step that read a marked table gives its marks to the tests that see its writes
//! ([`Followed::finish`]: `CompanyOpenWrites::company_open_marks`, carried like the held login's marks), and so does a step
//! whose place in the order rests on an assumption ([`crate::open_order_apps::OpenOrder::marks`]). One owner for the
//! state the step wrote: [`Followed`]. Entry points: [`Followed::begin`], [`Followed::end`], [`Followed::finish`].
//!
//! The install session runs the same subscribers of the other apps before an app's per-company install code, and what they
//! wrote there is what the rows the tests see rest on (`install-company-triggers-all-apps`). [`OtherOpens`] follows it the
//! same way: per subscriber of another app, the tables it changed. At the end of the install run they replace the tables
//! the subscribers' code can write ([`OtherOpens::finish`]); where a subscriber did not run to its end, the code's tables
//! mark, as before.

use crate::install::{CompanyOpenWrites, HeldMarks};
use crate::stability::MethodOrder;
use al_builtins::assumptions::{HitBits, add_hit_bits};
use al_sema::lower::Lowered;
use al_vm::{Engine, LeftStamp, Session};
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
    /// What the step's writes carry whatever it reads.
    marks: HitBits,
}

impl Followed {
    /// Before a step whose place in the order has `marks` ([`crate::open_order_apps::OpenOrder::marks`]). `None` when it has
    /// none and no read of a row can mark: the step has no marks to carry.
    pub fn begin(session: &mut Session, marks: HitBits) -> Option<StepStart> {
        session.take_company_open_marks();
        (marks != HitBits::EMPTY || session.rows_are_assumed()).then(|| StepStart {
            marks,
            stamp: session.left_stamp(),
            counter: session.store_mut().change_counter(),
        })
    }

    /// After a step that began with `start`: what it wrote carries the marks of its place and of the marked tables it read.
    pub fn end(&mut self, session: &mut Session, start: Option<StepStart>) {
        let read = session.take_company_open_marks();
        let Some(start) = start else { return };
        let marks = read | start.marks;
        if marks == HitBits::EMPTY {
            return;
        }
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

/// A Company Triggers subscriber of another app that runs in an app's install session: the app and the store's change
/// counter before it.
pub(crate) struct OtherOpens {
    app: u32,
    counter: u64,
}

impl OtherOpens {
    /// Before subscriber `object` of the install session of the installing app (`Session::installing_app`); `None` when it is
    /// the app's own (pinned: record/BfInstallTests.al:125-140), whose writes mark nothing.
    pub fn watch(lowered: &Lowered, session: &mut Session, object: usize) -> Option<OtherOpens> {
        let app = session.installing_app()?;
        (lowered.program.objects[object].app != app).then(|| {
            // The subscriber of another app runs with the install session's SOAP client, which a subscriber that writes only
            // for another client type needs to write nothing here.
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::InstallCompanyOpenSoapClient);
            OtherOpens {
                app,
                counter: session.store_mut().change_counter(),
            }
        })
    }

    /// After it: the tables it changed. `ran`: it ran to its end; when it did not, the rest of the open did not run either
    /// and the writes of the app's other subscribers cannot be followed.
    pub fn record(session: &mut Session, watch: Option<OtherOpens>, ran: bool) {
        let Some(OtherOpens { app, counter }) = watch else {
            return;
        };
        let changed = session.store_mut().tables_changed_since(counter);
        let Some(facts) = session.engine.install_facts.get() else {
            return;
        };
        let mut seen = facts
            .opened_by_others
            .lock()
            .expect("the install run follows on one thread");
        seen.changed.entry(app).or_default().extend(changed);
        if !ran {
            seen.unfollowed.insert(app);
        }
    }

    /// Before the install run: nothing followed yet.
    pub fn begin(engine: &Engine) {
        if let Some(facts) = engine.install_facts.get() {
            *facts.opened_by_others.lock().expect("one thread") = Default::default();
        }
    }

    /// After the install run: the tables the install rows rest on `install-company-triggers-all-apps` for
    /// (`InstallFacts::company_triggers_marks`), also returned for the baseline's file ([`Self::restore`]).
    pub fn finish(engine: &Engine, lowered: &Lowered, order: MethodOrder) -> Option<BTreeSet<u32>> {
        let facts = engine.install_facts.get()?;
        let seen = facts.opened_by_others.lock().expect("one thread").clone();
        let marks = crate::install::company_triggers_marks(lowered, &engine.events, order, &seen);
        let _ = facts.company_triggers_marks.set(marks.clone());
        Some(marks)
    }

    /// The marks a baseline of the file followed.
    pub fn restore(
        engine: &Engine,
        lowered: &Lowered,
        order: MethodOrder,
        marks: &BTreeSet<u32>,
        copied_into: &BTreeSet<u32>,
    ) {
        crate::install::ensure_facts(engine, lowered, order);
        if let Some(facts) = engine.install_facts.get() {
            facts.add_copied_tables(copied_into.iter().copied());
            let _ = facts.company_triggers_marks.set(marks.clone());
        }
    }
}

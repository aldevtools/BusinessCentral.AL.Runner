//! The marks of install facts that the code the test session runs when it opens the company reads, and the tests that carry
//! them. That step (Company Triggers subscribers, the login) reads tables whose rows rest on an assumption
//! (`InstallFacts::assumed`, al-vm `Session::install_assumed`); a mark that every test of the codeunit carried for it marked
//! the whole run. What a test can see of the step is what the step wrote: the rows of a table it changed, the globals of a
//! SingleInstance codeunit it changed. So a step that read a marked table gives its marks to the tests that see its writes
//! ([`Followed::finish`]: `CompanyOpenWrites::company_open_marks`, carried like the held login's marks). One owner for the
//! state the step wrote: [`Followed`]. Entry points: [`Followed::begin`], [`Followed::end`], [`Followed::finish`].
//!
//! The install session runs the same subscribers of the other apps before an app's per-company install code, and what they
//! wrote there is what the rows the tests see rest on (`install-company-triggers-all-apps`). [`OtherOpens`] follows it the
//! same way: per subscriber of another app, the tables it changed. At the end of the install run they replace the tables
//! the subscribers' code can write ([`OtherOpens::finish`]); where a subscriber did not run to its end, the code's tables
//! mark, as before.

use crate::install::{CompanyOpenWrites, HeldMarks};
use crate::open_order_apps::{Moves, Step};
use crate::stability::MethodOrder;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits};
use al_builtins::library_kind::LibraryKind;
use al_builtins::value::RtType;
use al_sema::lower::Lowered;
use al_vm::{Engine, LeftStamp, Session, TxStartAside};
use std::collections::BTreeSet;

/// What the steps that read a marked table wrote so far, and what each step did while it ran when the dependency order
/// changed the order of some ([`Moves`]).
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
    moves: Moves,
    /// What each step did, by the place it ran at ([`Moves`]); filled only while `moves` follows the steps.
    steps: Vec<Step>,
    /// The places of the steps that used the database (a read or a lock) as far as main's order knows
    /// ([`Followed::begin`]).
    used: BTreeSet<usize>,
    /// The transaction had started before the first step.
    started_before: bool,
}

/// The state of the session when a step began.
pub(crate) struct StepStart {
    stamp: LeftStamp,
    counter: u64,
    /// The unstamped lines of the session ([`Session::unstamped_lines`]).
    unstamped: Vec<String>,
    /// The transaction state of the session ([`Session::tx_left_line`]).
    tx: String,
    /// The place the step runs at when the run records it as a [`Step`].
    place: Option<usize>,
    /// The start of the transaction by steps main runs after this one, set aside while it runs.
    aside: Option<TxStartAside>,
}

impl Followed {
    /// Follows `moves`: the steps whose order the dependency order changed (`open_order_apps`).
    pub fn new(moves: Moves) -> Self {
        Self {
            moves,
            ..Self::default()
        }
    }

    /// Whether the run records every step ([`Moves::follows`]).
    pub fn follows(&self) -> bool {
        self.moves.follows()
    }

    /// Before the step that runs at `place`. `None` when the program has no install fact a read can mark and the moves do
    /// not follow the steps: no step has marks to carry.
    ///
    /// Company-open code runs around every test, so it keeps main's answer where what refuses it is only that another
    /// step runs first now: where every step that used the database before this one is one main runs after it, this step
    /// starts in a transaction nothing has started (al-vm `Session::set_aside_tx_start`). Its set of the transaction type
    /// then takes effect (review of PR 11055, round 5). The pair carries the mark ([`Step::left_tx`]).
    pub fn begin(&mut self, session: &mut Session, place: Option<usize>) -> Option<StepStart> {
        session.company_open_assumed.set(HitBits::EMPTY);
        let marked = session
            .engine
            .install_facts
            .get()
            .is_some_and(|f| !f.assumed.is_empty());
        (marked || place.is_some()).then(|| {
            if place == Some(0) {
                self.started_before = session.tx_started();
            }
            let aside = place
                .filter(|&p| !self.started_before && self.used.iter().all(|&q| self.moves.crossed(q, p)))
                .and_then(|_| session.set_aside_tx_start());
            if place.is_some() {
                session.store_mut().access_log_begin();
                session.watch_last_error();
            }
            StepStart {
                stamp: session.left_stamp(),
                counter: session.store_mut().change_counter(),
                unstamped: if place.is_some() {
                    session.unstamped_lines()
                } else {
                    Vec::new()
                },
                tx: if place.is_some() {
                    session.tx_left_line()
                } else {
                    String::new()
                },
                place,
                aside,
            }
        })
    }

    /// After a step that began with `start`: when it read a marked table, what it wrote carries the marks.
    pub fn end(&mut self, session: &mut Session, start: Option<StepStart>) {
        let marks = session.company_open_assumed.replace(HitBits::EMPTY);
        let Some(start) = start else {
            return;
        };
        let after = session.left_stamp();
        let change = start.stamp.changed(&after);
        let unfollowed =
            change.language_or_work_date() || change.number_sequences || change.isolated_storage || change.random;
        let bindings = change.bindings_only();
        let tables = session.store_mut().tables_changed_since(start.counter);
        // A filter in filter group 1 applies to every access to its table.
        let group1 = start.stamp.group1_changed(&after);
        if let Some(place) = start.place {
            let log = session.store_mut().access_log_end();
            let mut step = Step {
                singles_changed: (change.singles.iter())
                    .filter(|&(&o, globals)| log.other.contains(&o) || !only_secret_texts(session, o, globals))
                    .map(|(&o, _)| o)
                    .collect(),
                singles_touched: log.other,
                left_tx: !tables.is_empty() || start.tx != session.tx_left_line(),
                error_written: session.last_error_written(),
                error_read: log.last_error_read,
                state: unfollowed || bindings || !group1.is_empty() || start.unstamped != session.unstamped_lines(),
            };
            step.singles_touched.extend(step.singles_changed.iter().copied());
            if self.steps.len() <= place {
                self.steps.resize(place + 1, Step::default());
            }
            self.steps[place] = step;
            // A step that set nothing aside runs after one main runs before it, which counts for every later step too.
            let used = start.aside.is_none() || session.tx_started();
            if let Some(aside) = start.aside {
                session.take_back_tx_start(aside);
            }
            if used {
                self.used.insert(place);
            }
        }
        if marks == HitBits::EMPTY {
            return;
        }
        self.unfollowed |= unfollowed;
        self.bindings |= bindings;
        self.tables.extend(group1);
        self.marks = self.marks | marks;
        self.tables.extend(tables);
        self.singles.extend(change.singles.into_keys());
    }

    /// After the last step: the tests that see what the steps wrote carry their marks (`wrote.company_open_marks`); where
    /// the writes cannot be followed, every test does. Every test carries `company-open-order-across-apps` where the order
    /// of two steps the dependency order reversed can show ([`Moves::conflict`]).
    pub fn finish(self, wrote: &mut CompanyOpenWrites) {
        if self.moves.conflict(&self.steps) {
            add_hit_bits(HitBits::EMPTY.with(Assumption::CompanyOpenOrderAcrossApps));
        }
        if self.marks == HitBits::EMPTY {
            return;
        }
        if self.unfollowed {
            add_hit_bits(self.marks);
            return;
        }
        if self.bindings {
            wrote.company_open_bindings = wrote.company_open_bindings | self.marks;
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

/// Whether each of the globals `globals` of codeunit `o` is declared as a SecretText. A SecretText has no comparable form, so
/// a stamp counts one that is set as changed at every step (al-vm `LeftChange::singles`), also in the session where the
/// login left one before the steps (corpus:"LGN RS Write Subs"/AfterLogin, tests/al-language/events/platform-triggers/
/// LgnRunnerSessions.al:618). It is a value no other variable shares and no method changes, so only an assignment to the
/// global changes it, and only code that runs on the codeunit's instance assigns its globals: a step that made no call on
/// the instance (al-vm `Session::shared_instance` notes every call) did not change it.
fn only_secret_texts(session: &Session, o: usize, globals: &BTreeSet<usize>) -> bool {
    let slots = &session.engine.program.objects[o].globals;
    (globals.iter()).all(|&g| {
        slots
            .get(g)
            .is_some_and(|s| s.ty == RtType::Library(LibraryKind::SecretText))
    })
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
    pub fn restore(engine: &Engine, lowered: &Lowered, order: MethodOrder, marks: &BTreeSet<u32>) {
        crate::install::ensure_facts(engine, lowered, order);
        if let Some(facts) = engine.install_facts.get() {
            let _ = facts.company_triggers_marks.set(marks.clone());
        }
    }
}

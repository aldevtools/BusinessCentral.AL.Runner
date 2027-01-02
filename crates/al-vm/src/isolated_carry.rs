//! The isolated storage keys a test codeunit under Disabled isolation leaves to the next codeunit, followed by key: which
//! keys its one change is followed for ([`Session::isolated_keys_followed`], `al-testrun` `numbers_taken.rs`
//! `disabled_unpinned`), and the flag of every later call that names one (`Baseline::isolated_from_disabled`).

use crate::{Baseline, SequenceSite, Session};
use al_builtins::assumptions::{Assumption, assume};
use std::collections::{BTreeMap, BTreeSet, HashMap};

/// An isolated storage slot (scope, key) as `storage_kind.rs` `iso_slot` writes it.
type Slot = (String, String);

/// The one change of a slot since the baseline, when it is of a followed kind.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum OneChange {
    /// A `Set` in a test method body.
    TestSet,
    /// A `Set` in the test codeunit's OnRun trigger or what it calls.
    OnRunSet,
    /// A `Delete` there.
    OnRunDelete,
}

/// The isolated storage of a session at one moment ([`Session::isolated_left`]) and the changes that led to it.
pub struct IsolatedLeft {
    pub(crate) storage: HashMap<Slot, (String, bool, bool)>,
    one_change: HashMap<Slot, Option<OneChange>>,
    outside_tests: u64,
}

/// What a later codeunit keeps finding of what ran after this moment ([`Session::lasting_changed_since`]): table rows and
/// number sequences. Files and SingleInstance values are not held.
pub struct LastingMark {
    changes: u64,
    sequences: HashMap<Slot, crate::sessionops::Sequence>,
}

impl IsolatedLeft {
    /// The slots changed since the baseline, also one that a later change put back.
    pub fn changed(&self) -> crate::IsoScope {
        crate::IsoScope::Keys(self.one_change.keys().cloned().collect())
    }
}

impl Session {
    /// The [`LastingMark`] of now.
    pub fn lasting_mark(&mut self) -> LastingMark {
        LastingMark {
            changes: self.store_mut().change_counter(),
            sequences: self.sequences.clone(),
        }
    }

    /// Whether a table changed after `mark`, with no rollback since, or a number sequence holds another state.
    pub fn lasting_changed_since(&mut self, mark: &LastingMark) -> bool {
        self.sequences != mark.sequences || !self.store_mut().tables_changed_since(mark.changes).is_empty()
    }

    /// Notes a `Set`, `SetEncrypted` or `Delete` (`method`) of `slot`: the slot keeps a [`OneChange`] while its one change
    /// since the baseline is one that is followed. A change in a data source method, or in a session that `StartSession`
    /// started (its company open and its codeunit), is made at no site: it is no followed kind, on any route.
    pub(crate) fn note_isolated_change(&mut self, slot: &Slot, method: &str) {
        let notes = &mut self.access_notes;
        let site = notes.site.filter(|_| !notes.in_data_source && !self.background_session);
        if site != Some(SequenceSite::TestBody) {
            notes.isolated_outside_tests += 1;
        }
        let change = match (method, site) {
            ("Set", Some(SequenceSite::TestBody)) => Some(OneChange::TestSet),
            ("Set", Some(SequenceSite::OnRun)) => Some(OneChange::OnRunSet),
            ("Delete", Some(SequenceSite::OnRun)) => Some(OneChange::OnRunDelete),
            _ => None,
        };
        (notes
            .isolated_one_change
            .entry(crate::storage_kind::iso_slot(&slot.0, &slot.1)))
        .and_modify(|only| *only = None)
        .or_insert(change);
    }

    /// The baseline a codeunit starts from, for [`Session::isolated_keys_followed`]: the changes it counts begin here,
    /// after what the session ran to get there (the install code of the apps under test).
    pub fn capture_codeunit_start(&mut self) -> Baseline {
        self.access_notes.isolated_one_change.clear();
        self.capture_baseline()
    }

    /// A call names the slot of `scope` and `key`: what it finds there is assumed when an earlier codeunit under Disabled
    /// isolation set it. After a company open this session undid, what BC holds there is not known: the call is noted
    /// ([`crate::StorageCalls::unknown_key`]), and the test is refused when the codeunit has run to its end.
    pub(crate) fn note_isolated_from_disabled(&mut self, scope: &str, key: &str) {
        let set = &self.access_notes.isolated_from_disabled;
        if !set.is_none() && set.reads(&[crate::storage_kind::iso_slot(scope, key)].into()) {
            if self.undid_started_open() && self.outside_uncounted_step() {
                self.access_notes.isolated_unknown_key = true;
            }
            assume(Assumption::DisabledTestIsolatedKeyNextCodeunit);
        }
    }

    /// The isolated storage as it is now, for [`Session::restore_isolated`].
    pub fn isolated_left(&self) -> IsolatedLeft {
        IsolatedLeft {
            storage: self.isolated_storage.clone(),
            one_change: self.access_notes.isolated_one_change.clone(),
            outside_tests: self.access_notes.isolated_outside_tests,
        }
    }

    /// Runs `f`, a call of an `ITestDataSource` method: what it changes in isolated storage is no test's change, also
    /// where it runs inside the test (`GetTestCase`).
    pub fn in_data_source<V>(&mut self, f: impl FnOnce(&mut Session) -> V) -> V {
        let before = std::mem::replace(&mut self.access_notes.in_data_source, true);
        let out = f(self);
        self.access_notes.in_data_source = before;
        out
    }

    /// Whether a `Set`, `SetEncrypted` or `Delete` that no test made ran after `left` was taken: outside every test
    /// method body (`ListTestCases`), in a data source method, or in a started session.
    pub fn isolated_changed_outside_tests_since(&self, left: &IsolatedLeft) -> bool {
        self.access_notes.isolated_outside_tests != left.outside_tests
    }

    /// Takes back everything since `left`, as if the code that ran since then had not: [`Session::restore_isolated`], and
    /// the count of changes that no test made (the undo of a company open that is not served).
    pub(crate) fn undo_isolated(&mut self, left: &IsolatedLeft) {
        self.restore_isolated(left);
        self.access_notes.isolated_outside_tests = left.outside_tests;
    }

    /// Puts the isolated storage back to `left`: what changed it since then is not there and is not counted as a change.
    pub fn restore_isolated(&mut self, left: &IsolatedLeft) {
        self.isolated_storage = left.storage.clone();
        self.access_notes.isolated_one_change = left.one_change.clone();
    }

    /// The keys followed by key, each with one change since the baseline that `start` was taken at:
    /// - set in a test method body: Module scope, absent at `start` (corpus-pr2934:"SVT Reader");
    /// - set in the OnRun trigger: Module or Company scope, absent at `start` (corpus-pr2941:"LT ISC Hub Reader");
    /// - deleted in the OnRun trigger: Module scope, present at `start` (the same codeunit).
    ///
    /// The body of OnRun is not read: a later codeunit finds what one run did, also where a second run would differ
    /// (corpus-pr2941:"LT IRR Run Reader").
    ///
    /// A set counts as a `Set` (not `SetEncrypted`) of a value that is not a SecretText. BC keeps the key for every value
    /// type that compiles, a Guid as `Format(Guid)` (assumption `disabled-test-isolated-key-next-codeunit`).
    pub fn isolated_keys_followed(&self, start: &Baseline) -> BTreeSet<Slot> {
        let slot_of = |k: &Slot| crate::storage_kind::iso_slot(&k.0, &k.1);
        let held: BTreeSet<Slot> = start.isolated_storage.keys().map(slot_of).collect();
        let now: BTreeMap<Slot, bool> = (self.isolated_storage.iter())
            .map(|(k, (_, encrypted, secret))| (slot_of(k), !encrypted && !secret))
            .collect();
        // The scopes as `sessionops.rs` `storage_scope` writes them: the app alone is Module.
        let module = |slot: &Slot| !slot.0.contains(':');
        let user = |slot: &Slot| slot.0.contains(":user:");
        (self.access_notes.isolated_one_change.iter())
            .filter(|(slot, change)| {
                let plain = now.get(*slot) == Some(&true);
                match change {
                    Some(OneChange::TestSet) => plain && module(slot) && !held.contains(*slot),
                    Some(OneChange::OnRunSet) => plain && !user(slot) && !held.contains(*slot),
                    Some(OneChange::OnRunDelete) => !now.contains_key(*slot) && module(slot) && held.contains(*slot),
                    None => false,
                }
            })
            .map(|(slot, _)| slot.clone())
            .collect()
    }
}

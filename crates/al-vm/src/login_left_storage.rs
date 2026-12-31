//! The isolated storage entries a partner dependency app's login subscriber wrote in the test session (al-runner issue
//! 12677). The login's writes are ordinary stored keys, committed before the first test, and every IsolatedStorage call
//! runs on them as on any other. al-testrun `partner_login::raise` marks where each partner subscriber starts
//! ([`Session::begin_login_storage`]) and ends ([`Session::watch_login_storage`]). `sessionops.rs` `isolated_storage_op`
//! notes each write ([`Session::note_login_storage_write`]) and each read ([`Session::note_login_storage_read`]).
//!
//! - An entry is a scope and a key without its trailing spaces (`trailing_twin` finds a key without them). Letter case counts
//!   (corpus:"LT EnT Isolated Storage"/KeyCase_Characters).
//! - A call that reads an entry the login changed (Get, Contains, a Delete, whose answer says whether the key was there)
//!   takes the assumption `partner-login-isolated-storage`. An entry that holds the value it held before the login (the
//!   login of the app's install session stored the same) reads as if there had been no login.
//! - Session-open code and the test runner's steps may keep a copy of the value in a row, a global or another key. Their
//!   read is noted (`read_aside`), and the tests that begin after it take the assumption.
//! - BC logs in several times before the first test, how often depends on the tool that publishes the apps. For a codeunit
//!   whose reach is not known or uses isolated storage al-testrun (`runtime/login_settled.rs`) runs the login again after
//!   other logins, aside. An entry that a login reads ([`LoginReads`]) must be alike in all of them, else the codeunit is
//!   not run; of another entry a read of what the other logins change is refused ([`Session::settle_login_storage`]).
//! - The same assumption covers two places where an entry the login wrote differs from a key the test wrote, changed by the
//!   login or not: the hub's TestIsolation Function puts it back after a test ([`Session::put_back_login_storage`]), and a
//!   page background task reads it as stored, behind no lock ([`Session::worker_reads_login_storage`]).
//!
//! Entry points: `Session::watch_login_storage`, `Session::note_login_storage_read`.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use std::collections::{BTreeMap, BTreeSet, HashMap};

/// One entry: the scope, and the key without trailing spaces.
type Entry = (String, String);

/// A scope and a key as `Session::isolated_storage` holds them.
type Slot = (String, String);

/// A stored value: the text, whether SetEncrypted stored it, whether it is a SecretText.
type Stored = (String, bool, bool);

/// Why a read of what one more login changes is refused, after the name of what is read.
pub const COUNTS_LOGINS: &str = "that the login of a dependency app changes at each login: how often BC ran that login depends on how the apps were published";

/// Whether code of the test codeunit wrote an entry after the login.
#[derive(Debug, Clone, Copy, PartialEq)]
enum Written {
    No,
    /// Before the first test method, in the codeunit's OnRun: no test's isolation takes it back.
    BeforeTests,
    InTest,
}

/// An entry a partner login subscriber wrote.
#[derive(Debug, Clone, PartialEq)]
struct Left {
    /// What the login left (`None`: removed).
    value: Option<Stored>,
    /// The value is not the one from before the login, or Function isolation put it back over what a test left: a read of it
    /// takes the assumption.
    changed: bool,
    /// What depends on how many logins ran before the test ([`Session::settle_login_storage`]).
    counts: Counts,
    written: Written,
}

/// What of an entry one more login changes.
#[derive(Debug, Clone, Copy, PartialEq)]
enum Counts {
    Nothing,
    /// The value; the key is there after each login.
    Value,
    /// Whether the key is there.
    Presence,
}

/// What a part of the login wrote to one slot.
#[derive(Debug, Clone, PartialEq)]
struct Noted {
    before: Option<Stored>,
    last: Option<Stored>,
}

/// A part of the login that runs.
#[derive(Debug, Default, Clone, PartialEq)]
struct Writing {
    wrote: BTreeMap<Slot, Noted>,
}

/// The entries a login read that it had not written itself: what of the logins before it can decide what it does.
#[derive(Debug, Default, Clone, PartialEq)]
pub struct LoginReads {
    /// Entry -> whether its value was read (Get), not only whether the key is there.
    read: BTreeMap<Entry, bool>,
    /// What the login itself stored last. After a rollback an entry holds something else: a read of that counts.
    wrote: BTreeMap<Slot, Option<Stored>>,
}

impl LoginReads {
    /// Whether an entry this login read is not alike in all of `states`.
    pub fn differ(&self, states: &[&crate::LeftStamp]) -> bool {
        let (Some((first, rest)), read) = (states.split_first(), &self.read) else {
            return false;
        };
        let first = by_entry(first);
        rest.iter().map(|state| by_entry(state)).any(|state| {
            read.iter().any(|(entry, value)| {
                let (a, b) = (first.get(entry), state.get(entry));
                if *value { a != b } else { a.is_some() != b.is_some() }
            })
        })
    }
}

fn by_entry(state: &crate::LeftStamp) -> BTreeMap<Entry, &Stored> {
    (state.isolated_storage().iter())
        .map(|(slot, stored)| (entry(&slot.0, &slot.1), stored))
        .collect()
}

/// What the partner login left in the isolated storage.
#[derive(Debug, Default, Clone, PartialEq)]
pub(crate) struct LoginStorage {
    /// While a part of the login runs.
    writing: Option<Writing>,
    /// What the login read, from its first partner subscriber until [`Session::take_login_reads`] or the first test.
    reads: Option<LoginReads>,
    /// The entries a partner login subscriber added, stored again, changed or removed.
    left: BTreeMap<Entry, Left>,
    /// Code that is not the test's read a changed entry: session-open code or a step of the test runner.
    read_aside: bool,
    /// [`Session::settle_login_storage`] ran: the codeunit's reach is not known or uses isolated storage.
    settled: bool,
    /// The first test method began.
    test_began: bool,
}

impl LoginStorage {
    /// A test method begins, after the steps the test runner takes before it: it may read the copy such code made.
    pub(crate) fn begin_test(&mut self) {
        self.test_began = true;
        self.reads = None;
        if self.settled && self.read_aside {
            assume(Assumption::PartnerLoginIsolatedStorage);
        }
    }
}

fn entry(scope: &str, key: &str) -> Entry {
    (scope.to_string(), key.trim_end_matches(' ').to_string())
}

impl Session {
    /// A partner subscriber of the login starts: what it writes to isolated storage is noted until
    /// [`Session::watch_login_storage`].
    pub fn begin_login_storage(&mut self) {
        self.login_storage.writing = Some(Writing::default());
        self.login_storage.reads.get_or_insert_default();
    }

    /// What the login that just ended read; nothing is noted after it.
    pub fn take_login_reads(&mut self) -> LoginReads {
        self.login_storage.reads.take().unwrap_or_default()
    }

    /// `slot` is about to hold `value` (`None`: a Delete).
    pub(crate) fn note_login_storage_write(&mut self, slot: &Slot, value: Option<&Stored>) {
        if let Some(reads) = &mut self.login_storage.reads {
            reads.wrote.insert(slot.clone(), value.cloned());
        }
        if let Some(writing) = &mut self.login_storage.writing {
            let before = self.isolated_storage.get(slot);
            let noted = writing.wrote.entry(slot.clone()).or_insert_with(|| Noted {
                before: before.cloned(),
                last: None,
            });
            noted.last = value.cloned();
        } else if !self.login_storage.left.is_empty() && self.in_login_storage_test() {
            let in_test = self.login_storage.test_began;
            if let Some(left) = self.login_storage.left.get_mut(&entry(&slot.0, &slot.1))
                && left.written == Written::No
            {
                left.written = if in_test { Written::InTest } else { Written::BeforeTests };
            }
        }
    }

    /// The part of the login ended: notes the entries it wrote. A value it stored and did not leave there (a rollback took
    /// it back) is no write.
    pub fn watch_login_storage(&mut self) {
        let writing = self.login_storage.writing.take().unwrap_or_default();
        for (slot, noted) in writing.wrote {
            let value = self.isolated_storage.get(&slot).cloned();
            let changed = value != noted.before;
            if !changed && value != noted.last {
                continue;
            }
            let entry = entry(&slot.0, &slot.1);
            let earlier = self.login_storage.left.get(&entry);
            let left = Left {
                // Another part of the login may have changed the key before this one stored the same value.
                changed: changed || earlier.is_some_and(|l| l.changed),
                counts: Counts::Nothing,
                written: Written::No,
                value,
            };
            self.login_storage.left.insert(entry, left);
        }
    }

    /// Whether a partner login subscriber changed an entry, or the session's data holds one that counts logins from an
    /// earlier codeunit, and [`Session::settle_login_storage`] did not run since.
    pub fn login_storage_unsettled(&self) -> bool {
        !self.login_storage.settled
            && (self.held_logins.storage_counts || self.login_storage.left.values().any(|left| left.changed))
    }

    /// `last`: what this login leaves after logins of other sessions, on the data this session's login ran on. Of an entry it
    /// leaves differently only what is alike is read. Every app's entries: an app under test may store a copy of a
    /// partner's value under a key of its own.
    pub fn settle_login_storage(&mut self, last: &crate::LeftStamp) {
        self.login_storage.settled = true;
        let last = last.isolated_storage();
        let slots: BTreeSet<&Slot> = self.isolated_storage.keys().chain(last.keys()).collect();
        for slot in slots {
            let (own, other) = (self.isolated_storage.get(slot), last.get(slot));
            if own == other {
                continue;
            }
            let both = own.is_some() && other.is_some();
            let left = Left {
                changed: true,
                counts: if both { Counts::Value } else { Counts::Presence },
                written: Written::No,
                value: own.cloned(),
            };
            self.held_logins.storage_counts = true;
            self.login_storage.left.insert(entry(&slot.0, &slot.1), left);
        }
    }

    /// A test's isolation gives the storage back and `then` is the checkpoint: the entries the login wrote go back to it
    /// (corpus-pr3147:"LUT Iso Change Function"/Isolated_T2_NextTest, assumption `partner-login-isolated-storage`, which
    /// the read of one that had another value takes).
    pub(crate) fn put_back_login_storage(&mut self, then: &HashMap<Slot, Stored>) {
        if self.login_storage.left.is_empty() {
            return;
        }
        // Also an entry the test stored the same value in is the login's again (corpus PR 3147, codeunit 98182: a page
        // background task of the next test reads it).
        for left in self.login_storage.left.values_mut() {
            if left.written == Written::InTest {
                left.written = Written::No;
            }
        }
        let slots: Vec<Slot> = (then.keys().chain(self.isolated_storage.keys()))
            .filter(|slot| then.get(*slot) != self.isolated_storage.get(*slot))
            .cloned()
            .collect();
        for slot in slots {
            let Some(left) = self.login_storage.left.get_mut(&entry(&slot.0, &slot.1)) else {
                continue;
            };
            left.changed = true;
            match then.get(&slot) {
                Some(v) => {
                    self.isolated_storage.insert(slot.clone(), v.clone());
                    self.isolated_committed.insert(slot, v.clone());
                }
                None => {
                    self.isolated_storage.remove(&slot);
                    self.isolated_committed.remove(&slot);
                }
            }
        }
    }

    /// Whether `slot` holds, committed, what the partner login left there and no code of the test codeunit wrote it since:
    /// a page background task reads it as stored, under the assumption
    /// (corpus-pr3147:"LUT Iso Read Disabled"/Isolated_T2_PageBackgroundTask_DoesNotLogIn). A key an earlier test wrote is
    /// locked, also when it wrote the login's value (corpus PR 3147, codeunit 98181).
    pub(crate) fn worker_reads_login_storage(&self, slot: &Slot) -> bool {
        let stored = self.isolated_storage.get(slot);
        let as_left = self.isolated_committed.get(slot) == stored
            && (self.login_storage.left.get(&entry(&slot.0, &slot.1)))
                .is_some_and(|left| left.written == Written::No && left.value.as_ref() == stored);
        if as_left {
            assume(Assumption::PartnerLoginIsolatedStorage);
        }
        as_left
    }

    /// Whether the code that runs now is the test's: the test codeunit is on the call stack (its OnRun too), or the first
    /// test method began and no step of the test runner runs.
    fn in_login_storage_test(&self) -> bool {
        let on_stack = (self.test_object()).is_some_and(|t| self.frames.contains(&t));
        on_stack || (self.login_storage.test_began && self.runner_steps == 0)
    }

    /// Notes that the IsolatedStorage call `method` reads `slot`. Of an entry the login changed: a read of what one more
    /// login changes is refused, also in a step of the test runner; another read of a test takes the assumption, and one of
    /// other code is noted. A Set reads nothing of it.
    pub(crate) fn note_login_storage_read(&mut self, slot: &Slot, method: &str) -> Result<(), Signal> {
        if !matches!(method, "Get" | "Contains" | "Delete") {
            return Ok(());
        }
        if let Some(reads) = &mut self.login_storage.reads
            && reads.wrote.get(slot).map(Option::as_ref) != Some(self.isolated_storage.get(slot))
        {
            *reads.read.entry(entry(&slot.0, &slot.1)).or_default() |= method == "Get";
        }
        let Some(left) = (self.login_storage.left.get(&entry(&slot.0, &slot.1))).filter(|left| left.changed) else {
            return Ok(());
        };
        let stored = self.isolated_storage.get(slot);
        let counted = match left.counts {
            Counts::Nothing => false,
            Counts::Value => method == "Get",
            Counts::Presence => true,
        };
        if counted && (left.written == Written::No || left.value.as_ref() == stored) {
            return unsupported(format!("IsolatedStorage.{method} of a key {COUNTS_LOGINS}"));
        }
        if self.login_storage.writing.is_some() || !self.in_login_storage_test() {
            self.login_storage.read_aside = true;
            return Ok(());
        }
        assume(Assumption::PartnerLoginIsolatedStorage);
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_entry_ignores_trailing_spaces_but_not_case_or_scope() {
        assert_eq!(entry("Module", "Key  "), entry("Module", "Key"));
        assert_ne!(entry("Module", "key"), entry("Module", "Key"));
        assert_ne!(entry("Company", "Key"), entry("Module", "Key"));
    }

    /// A read of what the login wrote itself does not count, one of what was there does: Contains for the key only.
    #[test]
    fn a_login_reads_what_was_there_before_it_wrote() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let slot: Slot = ("Module".into(), "K".into());
        let stored = |value: &str| (value.to_string(), false, false);
        let after = |value: Option<&str>| {
            let mut session = Session::new(engine.clone());
            (session.isolated_storage).extend(value.map(|v| (slot.clone(), stored(v))));
            session.left_stamp()
        };
        let states = [after(Some("1")), after(Some("2")), after(None)];
        // Method, whether the login wrote the key before: whether another value, and a missing key, is a difference.
        for (method, writes, value, key) in [
            ("Get", false, true, true),
            ("Contains", false, false, true),
            ("Get", true, false, false),
        ] {
            let mut session = Session::new(engine.clone());
            session.isolated_storage.insert(slot.clone(), stored("1"));
            session.begin_login_storage();
            if writes {
                session.note_login_storage_write(&slot, Some(&stored("1")));
            }
            assert!(session.note_login_storage_read(&slot, method).is_ok());
            let reads = session.take_login_reads();
            assert_eq!(reads.differ(&[&states[0], &states[1]]), value, "{method} {writes}");
            assert_eq!(reads.differ(&[&states[0], &states[2]]), key, "{method} {writes}");
        }
    }

    /// A session that starts from what a codeunit left keeps that the storage counts logins: its own login may change
    /// no entry (a subscriber that stores a value only once), so no noted entry says it.
    #[test]
    fn data_that_counts_logins_stays_unsettled_in_a_session_that_starts_from_it() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let slot: Slot = ("Module".into(), "First".into());
        let after = |value: &str| {
            let mut other = Session::new(engine.clone());
            other
                .isolated_storage
                .insert(slot.clone(), (value.into(), false, false));
            other.left_stamp()
        };
        for (first, second, counts) in [("2", "3", true), ("2", "2", false)] {
            let mut settled = Session::new(engine.clone());
            (settled.isolated_storage).insert(slot.clone(), (first.into(), false, false));
            settled.settle_login_storage(&after(second));
            let left = settled.capture_baseline();
            let mut later = Session::new(engine.clone());
            later.restore_baseline(&left);
            assert_eq!(later.login_storage_unsettled(), counts, "{first} {second}");
        }
    }
}

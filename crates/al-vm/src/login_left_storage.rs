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
//!   whose reach is not known or uses isolated storage al-testrun (`runtime/login_settled.rs`) runs other logins aside.
//!   Where they change nothing of what the login leaves, its storage is settled ([`Session::login_storage_is_settled`]).
//!   Otherwise it is unsure ([`Session::login_storage_is_unsure`]): an earlier login may have left any key, also one this
//!   login never names, so every call that reads a key is refused, until the test codeunit writes that key itself. A
//!   rollback or a test isolation may take such a write back: then the key is unsure again
//!   ([`Session::forget_known_storage`]). al-testrun runs such a codeunit only where the login code changes nothing but
//!   isolated storage and no install code read it after a login (`partner_login::changes_more_than_storage`).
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

/// Why a read of an unsure key is refused.
const UNSURE: &str = "a read of isolated storage after a login subscriber of a dependency app changed it: what the earlier logins left there depends on how the apps were published";

/// What al-testrun found about the logins before the test session's.
#[derive(Debug, Default, Clone, PartialEq)]
enum Earlier {
    #[default]
    NotAsked,
    /// Any number of them leaves what the login left.
    Settled,
    /// They may have left any key but these, which other code than the login wrote since.
    Unsure { known: BTreeSet<Entry> },
}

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
    written: Written,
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

/// What the partner login left in the isolated storage.
#[derive(Debug, Default, Clone, PartialEq)]
pub(crate) struct LoginStorage {
    /// While a part of the login runs.
    writing: Option<Writing>,
    /// The entries a partner login subscriber added, stored again, changed or removed.
    left: BTreeMap<Entry, Left>,
    /// Code that is not the test's read a changed entry: session-open code or a step of the test runner.
    read_aside: bool,
    /// A partner login subscriber read a key, changed or not.
    read_in_login: bool,
    /// Code that is neither the login's nor the test's read a key, changed or not.
    read_outside: bool,
    /// The login subscribers of an install session, whose reads are the login's own.
    install_login: Vec<(usize, usize)>,
    /// Asked where the codeunit's reach is not known or uses isolated storage.
    earlier: Earlier,
    /// The first test method began.
    test_began: bool,
}

impl LoginStorage {
    /// A test method begins, after the steps the test runner takes before it: it may read the copy such code made.
    pub(crate) fn begin_test(&mut self) {
        self.test_began = true;
        if self.earlier == Earlier::Settled && self.read_aside {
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
    }

    /// `slot` is about to hold `value` (`None`: a Delete).
    pub(crate) fn note_login_storage_write(&mut self, slot: &Slot, value: Option<&Stored>) {
        if let Earlier::Unsure { known } = &mut self.login_storage.earlier {
            // A background session logs in again: what it writes is the login's.
            match self.login_storage.writing {
                Some(_) => known.remove(&entry(&slot.0, &slot.1)),
                None => known.insert(entry(&slot.0, &slot.1)),
            };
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
                written: Written::No,
                value,
            };
            self.login_storage.left.insert(entry, left);
        }
    }

    /// Whether a partner login subscriber changed an entry, and nobody asked yet whether the earlier logins matter.
    pub fn login_storage_unsettled(&self) -> bool {
        self.login_storage.earlier == Earlier::NotAsked && self.login_storage.left.values().any(|left| left.changed)
    }

    /// What the login left does not depend on how many logins ran before it (al-testrun `runtime/login_settled.rs`).
    pub fn login_storage_is_settled(&mut self) {
        self.login_storage.earlier = Earlier::Settled;
    }

    /// What the login left may depend on the logins before it: a read of any key is refused from now on (module header).
    pub fn login_storage_is_unsure(&mut self) {
        self.login_storage.earlier = Earlier::Unsure { known: BTreeSet::new() };
    }

    /// Whether a partner login subscriber read isolated storage: what else it left may be made from it.
    pub fn login_read_storage(&self) -> bool {
        self.login_storage.read_in_login
    }

    /// Whether session-open code read isolated storage, other than the partner login subscribers; in a session that installs,
    /// whether its install code did.
    pub fn storage_read_outside_login(&self) -> bool {
        self.login_storage.read_outside
    }

    /// The test session is about to open in the session that ran the install code: what that code read is no read of
    /// session-open code.
    pub fn forget_install_storage_reads(&mut self) {
        self.login_storage.read_outside = false;
    }

    /// The storage went back to an earlier state, maybe to what the logins left.
    pub(crate) fn forget_known_storage(&mut self) {
        if let Earlier::Unsure { known } = &mut self.login_storage.earlier {
            known.clear();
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

    /// An install session goes on after other logins: the login subscribers `subscribers` run in it too, and what they read
    /// is no read of its install code ([`Session::storage_read_outside_login`]).
    pub fn install_goes_on_after_logins(&mut self, subscribers: Vec<(usize, usize)>) {
        self.login_storage.install_login = subscribers;
    }

    /// Whether the login of an install session runs: one of its subscribers is on the call stack.
    fn install_login_runs(&self) -> bool {
        let subscribers = &self.login_storage.install_login;
        !subscribers.is_empty()
            && (self.frames.iter().zip(&self.call_stack))
                .any(|(&object, frame)| frame.subscriber && subscribers.contains(&(object, frame.routine)))
    }

    /// Notes that the IsolatedStorage call `method` reads `slot`: of an entry the login changed, a read of a test takes the
    /// assumption, and one of other code is noted. A Set reads nothing of it. `Err`: the key is unsure (module header).
    pub(crate) fn note_login_storage_read(&mut self, slot: &Slot, method: &str) -> Result<(), Signal> {
        if !matches!(method, "Get" | "Contains" | "Delete") {
            return Ok(());
        }
        let read = entry(&slot.0, &slot.1);
        if let Earlier::Unsure { known } = &self.login_storage.earlier {
            return match known.contains(&read) {
                true => Ok(()),
                false => unsupported(UNSURE),
            };
        }
        let in_login = self.login_storage.writing.is_some();
        let outside = !in_login && !self.in_login_storage_test();
        self.login_storage.read_in_login |= in_login;
        self.login_storage.read_outside |= outside && !self.install_login_runs();
        if !(self.login_storage.left.get(&read)).is_some_and(|left| left.changed) {
            return Ok(());
        }
        if in_login || outside {
            self.login_storage.read_aside = true;
        } else {
            assume(Assumption::PartnerLoginIsolatedStorage);
        }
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
}

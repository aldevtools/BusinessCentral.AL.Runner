//! What the end of a test under BC's TestRunnerHub with RequiredTestIsolation = Function leaves of an isolated storage
//! key that was there at the checkpoint after OnRun and that the test changed ([`restored`]), from the calls the
//! codeunit's OnRun and the test made on it (the log of `runner_rollback.rs`, begun by `Session::begin_runner_log`).
//!
//! Corpus PR 1749 (open; assumption `hub-function-storage`), tests/al-language-isolation-probe/src/SqNextNoCommit.al,
//! one reading on a local BC 29.0 through the hub with RequiredTestIsolation = Function. Cells K4 (codeunit 79387: a
//! SetEncrypted of a Text on a key with DataScope Module) and K5 (79388: a Set of a Text on a key with DataScope Company):
//! install codeunit 79389 set the key to v0 with a plain Set; OnRun only read it and made no Commit(); test a, the
//! codeunit's first test, ran Initialize's one Commit(), then its one write, and passed; test b, the next test, reads v0.
//! Put back, for the next test only. Every other shape keeps main's result (the key as the test left it). Entry points:
//! `Session::restore_hub_keys`, `restored`.

use super::runner_rollback::{Kind, Stretch, TestEnd};
use super::{Key, StorageCheckpoint, loose};
use crate::Session;
use al_builtins::assumptions::Assumption;

/// The facts of one slot [`restored`] reads.
pub(crate) struct Facts<'a> {
    /// The slot as the log holds it (loose): (scope, key).
    pub key: &'a Key,
    /// The session's company.
    pub company: &'a str,
    /// The BC major of the run.
    pub major: Option<u16>,
    /// The checkpoint holds the slot with a value set with a plain Set (not SetEncrypted, not a SecretText).
    pub plain: bool,
    /// The test that ended is the codeunit's first, and the tests run from the first one in order (`Log::first_test`).
    pub first_test: bool,
    pub end: TestEnd,
}

/// Whether the end of the test puts the slot back to the checkpoint, by cells K4 and K5 of corpus PR 1749 (module
/// header). `on_run` and `test`: the calls of the codeunit's OnRun and of the test that ended.
pub(crate) fn restored(f: &Facts, on_run: &Stretch, test: &Stretch) -> bool {
    let test_writes = test.writes(Kind::Storage, f.key);
    // The one write of the test, one Commit() before it (Initialize) and none after it.
    let [only] = test_writes.as_slice() else {
        return false;
    };
    let shape = f.major == Some(29)
        && f.first_test
        && f.end == TestEnd::Passed
        && f.plain
        && on_run.writes(Kind::Storage, f.key).is_empty()
        && on_run.commits == 0
        && only.commits_before == 1
        && test.commits == 1;
    let module = Session::module_scope(&f.key.0);
    // The slot scope of DataScope::Company is `app<id>:company:<company>` (`Session::storage_scope`).
    let company = f.key.0.split_once(':').map(|(_, rest)| rest) == Some(&format!("company:{}", f.company));
    // K4: SetEncrypted of a Text, Module. K5: Set of a Text, Company.
    shape && ((only.method == "SetEncrypted" && module) || (only.method == "Set" && company))
}

impl Session {
    /// A test under the hub's Function isolation ended, after its database rollback: each isolated storage key `cp`
    /// held that the test changed in a shape cells K4 and K5 measure goes back to `cp`, and its calls in the next test
    /// pass through assumption `hub-function-storage`. Returns those keys (scope, key); every other key stays as the
    /// test left it (main's result). First the marks the test before this one served end
    /// ([`Session::end_next_test_marks`]). Nothing is logged without [`Session::begin_runner_log`].
    pub fn restore_hub_keys(&mut self, cp: &StorageCheckpoint, end: TestEnd) -> Vec<Key> {
        self.end_next_test_marks();
        let major = self.engine.target.as_ref().map(|t| t.bc.major);
        let company = self.cx.company.to_string();
        let Some(log) = &mut self.unmeasured.runner_log else {
            return Vec::new();
        };
        let test = log.end_test();
        let first_test = log.first_test();
        log.note_ended();
        let served: Vec<Key> = super::unkept(&cp.isolated, &self.isolated_storage)
            .into_iter()
            .filter(|slot| {
                let plain = cp
                    .isolated
                    .get(slot)
                    .is_some_and(|(_, enc, secret)| (*enc, *secret) == (false, false));
                let key = loose(&slot.0, &slot.1);
                let facts = Facts {
                    key: &key,
                    company: &company,
                    major,
                    plain,
                    first_test,
                    end,
                };
                restored(&facts, log.on_run(), &test)
            })
            .collect();
        for slot in &served {
            let then = cp.isolated[slot].clone();
            self.isolated_storage.insert(slot.clone(), then.clone());
            self.isolated_committed.insert(slot.clone(), then);
            (self.unmeasured.assumed_keys).insert(loose(&slot.0, &slot.1), Assumption::HubFunctionStorage);
        }
        served
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage_checkpoint::runner_rollback::Call;

    fn stretch(k: &Key, calls: &[(&'static str, u32)], commits: u32) -> Stretch {
        let list = calls
            .iter()
            .map(|&(method, commits_before)| Call { method, commits_before })
            .collect();
        Stretch::of(Kind::Storage, k.clone(), list, commits)
    }

    fn facts(k: &Key) -> Facts<'_> {
        Facts {
            key: k,
            company: "c",
            major: Some(29),
            plain: true,
            first_test: true,
            end: TestEnd::Passed,
        }
    }

    #[test]
    fn the_k4_and_k5_cells_and_one_fact_flipped_each() {
        let module = ("app1".to_string(), "k".to_string());
        let company = ("app1:company:c".to_string(), "k".to_string());
        let found = |k: &Key| stretch(k, &[("Get", 0), ("Get", 0)], 0);
        let write = |k: &Key, m| stretch(k, &[("Get", 1), ("Get", 1), (m, 1), ("Get", 1)], 1);
        // K4, K5.
        assert!(restored(
            &facts(&module),
            &found(&module),
            &write(&module, "SetEncrypted")
        ));
        assert!(restored(&facts(&company), &found(&company), &write(&company, "Set")));
        // No read in OnRun or in the test (the shape of the issue's repro for its Company key): reads are not gated.
        assert!(restored(
            &facts(&company),
            &stretch(&company, &[], 0),
            &stretch(&company, &[("Set", 1)], 1)
        ));
        // Flipped, one fact each: the method by scope; a value that is not a Text; Delete; another company; the user
        // scopes; another major; not the first test; failed; refused; not plain at the checkpoint; OnRun wrote it;
        // OnRun committed; no Commit() before; two before; one after; two writes.
        assert!(!restored(&facts(&module), &found(&module), &write(&module, "Set")));
        assert!(!restored(
            &facts(&company),
            &found(&company),
            &write(&company, "SetEncrypted")
        ));
        assert!(!restored(
            &facts(&company),
            &found(&company),
            &write(&company, "SetNotText")
        ));
        assert!(!restored(
            &facts(&module),
            &found(&module),
            &write(&module, "SetEncryptedNotText")
        ));
        assert!(!restored(&facts(&module), &found(&module), &write(&module, "Delete")));
        assert!(!restored(
            &facts(&company),
            &found(&company),
            &write(&company, "Delete")
        ));
        let other = ("app1:company:d".to_string(), "k".to_string());
        assert!(!restored(&facts(&other), &found(&other), &write(&other, "Set")));
        let user = ("app1:user:u".to_string(), "k".to_string());
        assert!(!restored(&facts(&user), &found(&user), &write(&user, "Set")));
        let both = ("app1:company:c:user:u".to_string(), "k".to_string());
        assert!(!restored(&facts(&both), &found(&both), &write(&both, "Set")));
        for flip in [
            Facts {
                major: Some(28),
                ..facts(&company)
            },
            Facts {
                major: Some(27),
                ..facts(&company)
            },
            Facts {
                major: None,
                ..facts(&company)
            },
            Facts {
                first_test: false,
                ..facts(&company)
            },
            Facts {
                end: TestEnd::FailedTrusted,
                ..facts(&company)
            },
            Facts {
                end: TestEnd::Other,
                ..facts(&company)
            },
            Facts {
                plain: false,
                ..facts(&company)
            },
        ] {
            assert!(!restored(&flip, &found(&company), &write(&company, "Set")));
        }
        assert!(!restored(
            &facts(&company),
            &stretch(&company, &[("Set", 0)], 0),
            &write(&company, "Set")
        ));
        assert!(!restored(
            &facts(&company),
            &stretch(&company, &[], 1),
            &write(&company, "Set")
        ));
        assert!(!restored(
            &facts(&company),
            &found(&company),
            &stretch(&company, &[("Set", 0)], 0)
        ));
        assert!(!restored(
            &facts(&company),
            &found(&company),
            &stretch(&company, &[("Set", 2)], 2)
        ));
        assert!(!restored(
            &facts(&company),
            &found(&company),
            &stretch(&company, &[("Set", 1)], 2)
        ));
        assert!(!restored(
            &facts(&company),
            &found(&company),
            &stretch(&company, &[("Set", 1), ("Set", 1)], 1)
        ));
    }
}

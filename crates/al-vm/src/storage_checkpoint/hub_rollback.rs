//! What the end of a test under BC's TestRunnerHub with RequiredTestIsolation = Function leaves of an isolated storage
//! key that was there at the checkpoint after OnRun and that the test changed ([`restored`]), from the calls the
//! codeunit's OnRun and the test made on it (the log of `runner_rollback.rs`, begun by `Session::begin_storage_log`).
//!
//! Corpus PR 1749 (open; assumption `hub-function-storage`), tests/al-language-isolation-probe/src/SqNextNoCommit.al,
//! one reading on a local BC 29.0 through the hub with RequiredTestIsolation = Function. Cells K4 (codeunit 79387: a
//! SetEncrypted of a Text on a key with DataScope Module) and K5 (79388: a Set of a Text on a key with DataScope Company):
//! install codeunit 79389 set the key to v0 with a plain Set; OnRun only read it and made no Commit(); test a, the
//! codeunit's first test, ran Initialize's one Commit(), then its one write, and passed; test b, the next test, reads v0.
//! Put back. Later tests read it through the assumption up to test [`LAST_MEASURED_TEST`], for two seeds ([`seeded`]):
//!
//! - install code, OnRun with no write and no Commit(): corpus PR 1836 (open draft),
//!   tests/al-language/session-system/IsolatedStorageHubChain30.al, chains at lines 20 and 314 (a Get in tests 2 to 30)
//!   and late readers at 604 and 810 (no read in tests 2 to 29, a Get in test 30), keys set by install codeunit 73339
//!   (tests/al-language/codeunits/run-onrun/SeqNextHubFunction.al:884-887);
//! - OnRun's one plain Set, then its one Commit(): the same file, lines 1016, 1313, 1606 and 1815; and corpus PR 1832
//!   (open), tests/al-language/session-system/IsolatedStorageHubChain.al, tests 2 to 8 (chains at 76 and 180, Contains
//!   readers at 886 and 955, no read, OnRun read only and a skipped test b at 284 to 787).
//!
//! Every reader read v0 on 27.5, 28.5 and 29.0 (the standalone run of PR 1836's codeunits: 248 of 248 passed on each).
//! From test [`LAST_MEASURED_TEST`] + 1 on (not measured), a Get of the key is refused (`past_hub_keys`) while no test
//! after the first one wrote it, and every other call keeps main's result. Every other shape keeps main's result (the
//! key as the test left it). Entry points: `Session::restore_hub_keys`,
//! `restored`.

use super::runner_rollback::{Kind, Stretch, TestEnd};
use super::{Key, StorageCheckpoint, loose};
use crate::Session;
use al_builtins::assumptions::Assumption;

/// The last test of a codeunit (the first is 1) whose read of a put-back key `hub-function-storage` measures: test 30 of
/// the chains and late readers of corpus PR 1836 (module header).
pub(crate) const LAST_MEASURED_TEST: u32 = 30;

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
        && seeded(on_run, f.key)
        && only.commits_before == 1
        && test.commits == 1;
    let module = Session::module_scope(&f.key.0);
    let company = Session::company_scope(&f.key.0, f.company);
    // K4: SetEncrypted of a Text, Module. K5: Set of a Text, Company.
    shape && ((only.method == "SetEncrypted" && module) || (only.method == "Set" && company))
}

/// How the key got the value the checkpoint holds, in one of the two measured ways: before the codeunit, with an OnRun
/// that neither writes the key nor makes a Commit() (install code: corpus PR 1749 cells K4 and K5; corpus PR 1836
/// IsolatedStorageHubChain30.al:20, 314, 604, 810), or by OnRun's one plain Set of a Text, before OnRun's one Commit()
/// (corpus PR 1832 IsolatedStorageHubChain.al:85-86, 189-190; corpus PR 1836 IsolatedStorageHubChain30.al:1025-1026).
fn seeded(on_run: &Stretch, key: &Key) -> bool {
    match (on_run.writes(Kind::Storage, key).as_slice(), on_run.commits) {
        ([], 0) => true,
        ([seed], 1) => seed.method == "Set" && seed.commits_before == 0,
        _ => false,
    }
}

impl Session {
    /// A test under the hub's Function isolation ended, after its database rollback: each isolated storage key `cp`
    /// held that the test changed in a shape cells K4 and K5 measure goes back to `cp`, and its calls in the tests
    /// up to the [`LAST_MEASURED_TEST`]th pass through assumption `hub-function-storage`; every other key stays as the
    /// test left it (main's result), except what a partner login wrote (`login_left_storage.rs`).
    pub fn restore_hub_keys(&mut self, cp: &StorageCheckpoint, end: TestEnd) {
        self.restore_logged_keys(cp, end);
        self.put_back_login_storage(&cp.isolated);
    }

    /// The keys the runner log measures. Nothing is logged without [`Session::begin_storage_log`].
    fn restore_logged_keys(&mut self, cp: &StorageCheckpoint, end: TestEnd) {
        let major = self.engine.target.as_ref().map(|t| t.bc.major);
        let company = self.cx.company.to_string();
        let Some(log) = &mut self.unmeasured.runner_log else {
            return;
        };
        let test = log.end_test();
        let first_test = log.first_test();
        let position = log.position();
        log.note_ended(None, None);
        let served: Vec<Key> = super::unkept(&cp.isolated, &self.isolated_storage)
            .into_iter()
            .filter(|slot| {
                let plain = super::plain_at(&cp.isolated, slot);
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
            (self.unmeasured.assumed_keys).insert(loose(&slot.0, &slot.1), (Assumption::HubFunctionStorage, false));
        }
        if position >= LAST_MEASURED_TEST {
            self.end_measured_tests();
        }
    }
}

impl Session {
    /// A Set, SetEncrypted or Delete of isolated storage slot `slot` ran: the store
    /// no longer holds the value `hub-function-storage` put back, so a Get of it keeps main's result. Before the last
    /// measured test the key is marked; after it, its refusal ends.
    pub(crate) fn note_hub_key_written(&mut self, slot: &Key) {
        let key = &loose(&slot.0, &slot.1);
        let unmeasured = &mut self.unmeasured;
        unmeasured.past_hub_keys.remove(key);
        if matches!(
            unmeasured.assumed_keys.get(key),
            Some((Assumption::HubFunctionStorage, _))
        ) {
            unmeasured.hub_rewritten.insert(key.clone());
        }
    }

    /// The test that ended is the last one `hub-function-storage` measures: the keys it served stop being served, and a
    /// Get of one that no test after the first one wrote is refused in a later test ([`Session::check_unmeasured_key`]).
    fn end_measured_tests(&mut self) {
        let unmeasured = &mut self.unmeasured;
        let rewritten = std::mem::take(&mut unmeasured.hub_rewritten);
        unmeasured.assumed_keys.retain(|key, (a, _)| {
            if *a != Assumption::HubFunctionStorage {
                return true;
            }
            if rewritten.contains(key) {
                return false;
            }
            let reason = format!(
                "a read of isolated storage key '{}' in a test after the {LAST_MEASURED_TEST}th of this codeunit, which an \
                 earlier test changed: what BC's TestRunnerHub under RequiredTestIsolation = Function leaves of it that \
                 late is not measured (assumption hub-function-storage, corpus issue 1759)",
                key.1
            );
            unmeasured.past_hub_keys.insert(key.clone(), reason);
            false
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage_checkpoint::runner_rollback::Call;

    fn stretch(k: &Key, calls: &[(&'static str, u32)], commits: u32) -> Stretch {
        let list = calls
            .iter()
            .map(|&(method, commits_before)| Call {
                method,
                commits_before,
                all_commits_before: commits_before,
                world_commits_before: 0,
            })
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
        // The OnRun seed of corpus PRs 1832 and 1836: one plain Set of a Text, then OnRun's one Commit(); flipped, one fact each:
        // the Set after the Commit, two Commits, two Sets, a SetEncrypted, a Set of a value that is not a Text, a Delete.
        let seeded = |calls: &[(&'static str, u32)], commits| {
            restored(
                &facts(&company),
                &stretch(&company, calls, commits),
                &write(&company, "Set"),
            )
        };
        assert!(seeded(&[("Set", 0), ("Get", 1)], 1));
        assert!(restored(
            &facts(&module),
            &stretch(&module, &[("Set", 0)], 1),
            &write(&module, "SetEncrypted")
        ));
        assert!(!seeded(&[("Set", 1)], 1));
        assert!(!seeded(&[("Set", 0)], 2));
        assert!(!seeded(&[("Set", 0), ("Set", 0)], 1));
        assert!(!seeded(&[("SetEncrypted", 0)], 1));
        assert!(!seeded(&[("SetNotText", 0)], 1));
        assert!(!seeded(&[("Delete", 0)], 1));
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

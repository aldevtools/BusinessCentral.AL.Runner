//! A stale write in the test method right after a `TransactionModel::None` test of the same codeunit.
//!
//! BC raises DB:RecordChanged there as in any test (`stale_rule.rs`), but for one case: the codeunit has
//! `TestPermissions = Disabled` and BC refused a write or a LockTable of the None test because it had no transaction
//! (DB:BWTMissing, caught or not). Then BC accepts the write from the 28 series on
//! (`al_version::stale_write_accepted_after_refused_write`). What the None test only read, set a lock level for, wrote
//! through a `Codeunit.Run` or committed does not matter, and neither does a `[TestPermissions]` on one of the two methods
//! (corpus PR 3233, tests/al-language/datatypes/record/modify/StaleNoneBodyDisabledTests.al and
//! StaleNoneBodyPermissionTests.al; the method attributes and the lock bodies are a local BC's answers, see the assumption).
//!
//! Entry points: `Session::begin_test_model` starts the note of a test, `Session::note_transaction_refused` fills it, and
//! `Session::stale_write_accepted_after_none_test` decides.

use crate::Session;
use al_builtins::assumptions::inherited_in;

/// What a stale write in the next test method asks about a `TransactionModel::None` test.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) struct NoneTest {
    /// BC refused a write or a LockTable of it because it had no transaction.
    transaction_refused: bool,
}

impl Session {
    /// The running test method asked for a transaction it does not have. Every write that raises DB:BWTMissing comes here,
    /// and every LockTable of a database table: BC raises DB:BWTMissing for it
    /// (corpus-pr3233:"LT SWNB Dis LockTable Tests"/N1_None_LockTableGet), which the runner does not (al-runner issue 12897).
    pub(crate) fn note_transaction_refused(&mut self) {
        if let Some(none) = &mut self.tx.none_test {
            none.transaction_refused = true;
        }
    }

    /// Whether BC accepts a stale write of the running test method because of the None test right before it (module header).
    pub(crate) fn stale_write_accepted_after_none_test(&self) -> bool {
        if !self.tx.none_test_before.is_some_and(|n| n.transaction_refused) || !self.test_permissions_disabled() {
            return false;
        }
        let target = self.engine.target.as_ref();
        inherited_in(target, al_version::stale_write_accepted_after_refused_write(target))
    }
}

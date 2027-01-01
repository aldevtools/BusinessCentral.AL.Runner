//! A stale write in the test method right after a `TransactionModel::None` test of the same codeunit.
//!
//! BC raises DB:RecordChanged there as in any test (`stale_rule.rs`), but for one case: the codeunit has
//! `TestPermissions = Disabled` and BC refused a write of the None test because it had no transaction (DB:BWTMissing, caught
//! or not). Then BC accepts the write from the 28 series on (`al_version::stale_write_accepted_after_refused_write`).
//! What the None test only read, wrote through a `Codeunit.Run` or committed does not matter (corpus PR 3233,
//! tests/al-language/datatypes/record/modify/StaleNoneBodyDisabledTests.al and StaleNoneBodyPermissionTests.al).
//!
//! Entry points: `Session::begin_test_model` starts the note of a test, `Session::note_transaction_refused` fills it, and
//! `Session::stale_write_accepted_after_none_test` decides.

use super::Rec;
use crate::Session;
use crate::recmeta::{ISOLATION_REPEATABLE_READ, ISOLATION_UPDLOCK};
use al_builtins::assumptions::inherited_in;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;

/// What a stale write in the next test method asks about a `TransactionModel::None` test.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) struct NoneTest {
    /// BC refused a write of it because it had no transaction, or it took a lock, for which BC may have refused it.
    transaction_refused: bool,
    /// It declares a `[TestPermissions]` of its own (not measured).
    own_permissions: bool,
}

impl Session {
    /// The running test method asked for a transaction it does not have. Every write that raises DB:BWTMissing comes here.
    /// So does a lock: BC raises DB:BWTMissing for a LockTable and the Get after it
    /// (corpus-pr3233:"LT SWNB Dis LockTable Tests"/N1_None_LockTableGet), which the runner does not (al-runner issue 12897).
    /// No other lock is measured; a stale write after one keeps main's answer.
    pub(crate) fn note_transaction_refused(&mut self) {
        let own_permissions = self.test_method_declares_permissions();
        if let Some(none) = &mut self.tx.none_test {
            none.transaction_refused = true;
            none.own_permissions = own_permissions;
        }
    }

    /// A record method of a None test ran: one under RepeatableRead or UpdLock, or a `FindSet(true)`, takes a lock.
    #[cold]
    #[inline(never)]
    pub(crate) fn note_lock_in_none_test(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) {
        let locks = {
            let r = rec.borrow();
            let by_level = matches!(
                r.read_isolation.assigned(),
                ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK
            );
            let for_update = method == RecordOp::FindSet && matches!(args.first(), Some(Value::Boolean(true)));
            !r.temporary && (by_level || for_update)
        };
        if locks && self.no_transaction() {
            self.note_transaction_refused();
        }
    }

    /// Whether BC accepts a stale write of the running test method because of the None test right before it (module header).
    /// A `[TestPermissions]` on one of the two methods is not measured and keeps main's answer, the accepted write; it
    /// matters only after a refused write, because without one BC raises for every value.
    pub(crate) fn stale_write_accepted_after_none_test(&self) -> bool {
        let Some(none) = self.tx.none_test_before.filter(|n| n.transaction_refused) else {
            return false;
        };
        let target = self.engine.target.as_ref();
        (self.test_permissions_disabled() || none.own_permissions || self.test_method_declares_permissions())
            && inherited_in(target, al_version::stale_write_accepted_after_refused_write(target))
    }
}

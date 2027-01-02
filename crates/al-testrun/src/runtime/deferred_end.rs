//! The end of a test method while the error of an Insert is still deferred (al-vm `records/insert_buffer.rs`): what the
//! test runner does with it, per TransactionModel. Entry point: `deferred_insert_at_end`, from `run.rs`.

use crate::isolation::TestIsolation;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_vm::{Session, TxModel};

/// A duplicate-key Insert whose error is still deferred when the test ends: the next access to the table or a Commit raises
/// it (corpus:"Probe Record Texts"/Record_Insert_DuplicateKey_WithoutBlobField_IsDeferred_AndSurfacesAtTheNextAccess).
///
/// - The default TransactionModel (and an explicit AutoCommit, the same `TxModel`): the runner raises it at the end of the
///   test, the test fails with the error, whose AL call stack has no frame of the test, and is rolled back
///   (corpus:"Isol Probe Fixture"/T8_EndsWithDeferredDuplicateInsert, corpus:"Isol Probe Fixture"/T9_RowOfT8IsGoneAfterItsDeferredDuplicate,
///   corpus:"Isol Probe Fixture"/T10_EndsWithDeferredDuplicateInsertAfterCommit, corpus:"Isol Probe Fixture"/T11_CommittedRowOfT10IsGone,
///   under TestIsolation = Codeunit and Function, oracle of BC 28.5). A row committed before stays under Codeunit; under
///   Function the checkpoint restore removes it (T11).
///   The range error of a Decimal ends the test the same way (assumption `stored-decimal-range`; corpus PR 3342,
///   corpus-pr3342:"DEC Isol Pending Range"/A_EndsWithPendingRangeError_FailsOnPurpose).
/// - AutoRollback, a duplicate key, TestIsolation Codeunit or Function (`dropped_with_rollback`): the test passes and its
///   rollback drops the error (assumption `autorollback-end-drops-deferred-duplicate`).
/// - Every other end (AutoRollback with a value its SQL column cannot hold deferred, TestIsolation Disabled): not run.
///
/// `handled`: every handler the test declares ran.
pub(super) fn deferred_insert_at_end<T>(
    session: &mut Session,
    result: Result<T, Signal>,
    model: TxModel,
    isolation: TestIsolation,
    handled: bool,
) -> Result<T, Signal> {
    match result {
        Ok(_) if handled => match session.deferred_insert_table() {
            Some(_) if model == TxModel::AutoCommit => {
                let mut e = session.take_deferred_insert_error().expect("checked");
                e.call_stack.clear();
                e.frames = Default::default();
                Err(Signal::Error(Box::new(e)))
            }
            Some(_) if dropped_with_rollback(session, model, isolation) => {
                assume(Assumption::AutorollbackEndDropsDeferredDuplicate);
                result
            }
            // The Insert marked the assumption `stored-decimal-range` (corpus PR 3342, DecimalStoredRangeShapes.al
            // Insert_LastStatementOfAnAutoRollbackTest_PastRange).
            Some(_) if range_error_dropped(session, model, isolation) => result,
            Some(t) => Err(Signal::unsupported(format!(
                "the test ends while the error of an Insert into table {t} is deferred: what the test runner does with it is measured for the default TransactionModel, and for a duplicate key under AutoRollback"
            ))),
            None => result,
        },
        r => r,
    }
}

/// An AutoRollback test that ends while the range error of a Decimal is deferred passes as well.
fn range_error_dropped(session: &Session, model: TxModel, isolation: TestIsolation) -> bool {
    model == TxModel::AutoRollback
        && session.deferred_insert_is_decimal_range()
        && !session.deferred_insert_has_date()
        && matches!(isolation, TestIsolation::Codeunit | TestIsolation::Function)
}

/// An AutoRollback test that ends while a duplicate key's error is deferred passes; the runner's rollback of the test drops
/// the error, and the next test does not find the row. Measured under TestIsolation Codeunit and Function on the three BC majors
/// the corpus CI runs (corpus pull request 1955, open: Y7407DuplicateInsertBuffer.al:459-486, also after an ignored Commit :716-744;
/// IsolProbeFixture.Codeunit.al:190-208 T14, T15).
fn dropped_with_rollback(session: &Session, model: TxModel, isolation: TestIsolation) -> bool {
    model == TxModel::AutoRollback
        && session.deferred_insert_is_duplicate_key()
        && !session.deferred_insert_has_date()
        && matches!(isolation, TestIsolation::Codeunit | TestIsolation::Function)
}

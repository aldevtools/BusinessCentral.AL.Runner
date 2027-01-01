//! The errors `LockTable` raises before it locks anything, one owner for Record and RecordRef: the Wait = FALSE error of
//! its argument forms, and TryFunctionWrite inside a TryFunction whose result is used.
//!
//! Entry: `Session::lock_table_wait_check`, the first step of the Record arm (`recmeta.rs`) and of
//! `RecordRef.LockTable` (`refs.rs`). It decides only which shapes raise; what a LockTable that raises nothing does
//! (ReadIsolation, the write transaction, the locked tables) stays with its caller.
//!
//! Corpus PR 1858 (open; record/crud/RcLockTableWaitShapes.al, measured on BC 27.5, 28.5 and 29.0) measures the
//! seven argument forms as literals and Boolean variables, on Record and RecordRef, caught by asserterror, by
//! `Codeunit.Run` and by a TryFunction whose result is used, on the tables `measured_table` names. Its asserterror rows
//! run inside and outside a write transaction; its TryFunction rows run with no write transaction open and lock a fresh
//! RecordRef. Shapes outside it keep main's answer.

use crate::Session;
use crate::transactions::{TRY_FUNCTION_WRITE, TxModel, al_error_code};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unpinned_text_error, unsupported};
use al_builtins::value::Value;
use al_data::TableDef;

/// Which variable the AL code called `LockTable` on.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum LockVia {
    Record,
    /// A RecordRef, with the ReadIsolation it holds (0: none set).
    RecordRef {
        read_isolation: i32,
    },
}

/// Where the LockTable runs, as far as PR 1858 tells them apart.
enum LockPlace {
    /// No TryFunction whose result is used is on the call stack (also inside a TryFunction called as a statement).
    Plain,
    /// Inside a TryFunction whose result is used, in the shape PR 1858 measures (`measured_used_try`).
    UsedTry,
    /// Inside a TryFunction whose result is used, in a shape PR 1858 does not measure.
    OtherTry,
}

/// PR 1858's platform tables: Integer, Date and Company (RcLockTableWaitShapes.al:695, :719, :743).
const MEASURED_PLATFORM_TABLES: [u32; 3] = [2_000_000_026, 2_000_000_007, 2_000_000_006];

impl Session {
    /// What `LockTable` of a database table notes. It starts the write transaction, on a temporary table not
    /// (corpus:"Test Codeunit Run Write Tx"/RN_LockTable_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_LockTable_Temporary_WriteTransactionState RN_LockTable_WriteTransactionState, _Temporary_),
    /// and it closes the set of rows of a loop as a write does (`records/flowfield_place.rs`).
    pub(crate) fn lock_database_table(&mut self, rec: &crate::records::Rec, t: &TableDef) {
        self.tx.open.locks.lock_tx = true;
        let table = rec.borrow().table;
        self.tx.open.note_locked_table(&rec.borrow());
        self.note_table_locked(rec, table);
        self.note_row_lock_table(table);
        self.note_write_asked(rec, t);
        if self.no_transaction() {
            self.note_transaction_refused();
        }
    }

    /// Raises the error a LockTable of these arguments raises, before it changes anything (the record, its filters and
    /// its ReadIsolation stay as they were). `temporary` is the record's own temporary flag. Every other shape returns
    /// Ok and runs the caller's LockTable.
    pub(crate) fn lock_table_wait_check(
        &self,
        t: &TableDef,
        temporary: bool,
        args: &[Value],
        via: LockVia,
    ) -> Result<(), Signal> {
        let place = self.lock_place();
        let measured = self.measured_table(t);
        let temp = temporary || self.table_type_is(t, Some(al_ir::TableType::Temporary));
        // Inside a TryFunction whose result is used, on a table that is not temporary, every form raises TryFunctionWrite
        // and the try does not trap it; its text names the call stack and is not pinned (RcLockTableWaitShapes.al:503
        // Table_Norm `rec try` and `ref try`, the other Table_* tests of a table that is not temporary, :794
        // Variables_Norm, :846 Direct_TryFunction_Forms).
        if matches!(place, LockPlace::UsedTry) && measured && !temp && measured_try_var(via) {
            assume(Assumption::LockTableInUsedTry);
            return Err(Signal::Error(Box::new(unpinned_text_error(
                TRY_FUNCTION_WRITE,
                "the TryFunctionWrite text of LockTable",
            ))));
        }
        match args {
            // Wait = false, with or without VersionCheck: corpus:"LT RcB Meta Test"/LockTable_Variants (`LockTable(false)`),
            // corpus:"Test Record Lock"/Record_LockTable_WaitFalse_CloudSandbox_Throws (`(false, true)`), corpus:"Test BC Locking Contracts"/LockTable_WithWaitFalse_CloudSandbox_Throws
            // (`(false, false)`); the RecordRef forms corpus:"LT RfT Views"/LockTable_WaitFalse_OneArgument, corpus:"LT RfT Views"/LockTable_WaitFalse_VersionCheckTrue, corpus:"LT RfT Views"/LockTable_WaitFalse_VersionCheckFalse.
            [Value::Boolean(false), ..] => Err(lock_table_bad_parm(t)),
            // RecordRef.LockTable(true, true) raises the same error (corpus:"LT RfT Views"/LockTable_WaitArgument_Overloads).
            [Value::Boolean(true), Value::Boolean(true)] if matches!(via, LockVia::RecordRef { .. }) => {
                Err(lock_table_bad_parm(t))
            }
            [Value::Boolean(true), Value::Boolean(true)] => match place {
                // Outside a used try, and inside one on a temporary record or a TableType = Temporary table (the try
                // returns false with the wait text: RcLockTableWaitShapes.al:527 Table_NormTempVar, :599 Table_TempType,
                // :647 Table_CustTempVar).
                LockPlace::Plain | LockPlace::UsedTry if measured => {
                    assume(Assumption::RecordLockTableTrueTrue);
                    Err(lock_table_bad_parm(t))
                }
                LockPlace::OtherTry => unsupported(
                    "Record.LockTable(true, true) inside a TryFunction whose result is used, in a shape corpus PR 1858 does not measure",
                ),
                _ => unsupported(
                    "Record.LockTable(true, true) on a table corpus PR 1858 does not measure (a TableType other than Temporary, or a platform table other than Integer, Date and Company)",
                ),
            },
            [] if !temp => self.request_handler_lock_check(),
            _ => Ok(()),
        }
    }

    /// Where a LockTable runs. `UsedTry` is the shape PR 1858 measures: the innermost TryFunction whose result is used
    /// (`used_try_write_applies`) was called from the test codeunit with no `Codeunit.Run`, TestPage operation, report or
    /// XmlPort around it, in the default mode of a BC container (writes in a TryFunction denied), outside install code,
    /// under the default TransactionModel, with no XmlPort export started in a try, in the test session (no background
    /// worker) and with no write, lock or locking read since the last Commit (every `try` row of RcLockTableWaitShapes.al:418-456 runs with
    /// Inside = false).
    fn lock_place(&self) -> LockPlace {
        if self.tx.used_tries.is_empty() {
            return LockPlace::Plain;
        }
        let measured_used_try = self.used_try_write_applies()
            && self.tx.tx_world == 0
            && !self.engine.write_in_try_allowed
            && !self.install_without_client
            && self.tx_model == TxModel::AutoCommit
            && self.tx.xp_export_try_world.is_none()
            && self.pages.bg_worker.is_none()
            && self.tx.open.locks.lock_unpinned.is_none()
            && matches!(self.in_write_transaction(), Ok(false));
        if measured_used_try {
            LockPlace::UsedTry
        } else {
            LockPlace::OtherTry
        }
    }

    /// The tables PR 1858 measures: a table with an id below 2000000000 (of the test app, in a namespace, with a table
    /// extension, or of a dependency app: RcLockTableWaitShapes.al:503-693) that states no TableType or TableType =
    /// Temporary (:599), and the platform tables Integer, Date and Company (:695-765).
    fn measured_table(&self, t: &TableDef) -> bool {
        let id = self.engine.program.objects[t.object as usize].id;
        let declared = matches!(id, Some(1..=1_999_999_999))
            && (self.table_type_is(t, None) || self.table_type_is(t, Some(al_ir::TableType::Temporary)));
        declared || id.is_some_and(|id| MEASURED_PLATFORM_TABLES.contains(&id))
    }

    fn table_type_is(&self, t: &TableDef, table_type: Option<al_ir::TableType>) -> bool {
        self.engine.object_facts[t.object as usize].table_type == table_type
    }
}

/// The variable PR 1858's TryFunction rows lock: a Record, or a RecordRef with no ReadIsolation set (a fresh `LckRef`,
/// RcLockTableWaitShapes.al:418-456).
fn measured_try_var(via: LockVia) -> bool {
    matches!(via, LockVia::Record | LockVia::RecordRef { read_isolation: 0 })
}

/// The error of `LockTable` with Wait = false (corpus:"LT RcB Meta Test"/LockTable_Variants).
fn lock_table_bad_parm(t: &TableDef) -> Signal {
    let text = format!(
        "The request to lock the {} table with a Wait parameter of FALSE is not supported.",
        t.name
    );
    al_error_code(&text, "AL:LockTableBadParm")
}

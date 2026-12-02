//! The Wait = FALSE error of `LockTable`, one owner for Record and RecordRef.
//!
//! Entry: `Session::lock_table_wait_check`, the first step of the Record arm (`recmeta.rs`) and of
//! `RecordRef.LockTable` (`refs.rs`). It decides only which argument shapes raise; what a LockTable that raises
//! nothing does (ReadIsolation, the write transaction, the locked tables) stays with its caller.

use crate::Session;
use crate::transactions::al_error_code;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;
use al_data::TableDef;

/// Which variable the AL code called `LockTable` on.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum LockVia {
    Record,
    RecordRef,
}

impl Session {
    /// Raises the Wait = FALSE error for the argument shapes that raise it, before the LockTable changes anything (the
    /// record, its filters and its ReadIsolation stay as they were). Every other shape returns Ok and runs the caller's
    /// LockTable.
    pub(crate) fn lock_table_wait_check(&self, t: &TableDef, args: &[Value], via: LockVia) -> Result<(), Signal> {
        match args {
            // Wait = false, with or without VersionCheck: record/crud/RcBMeta.al:415-419 (`LockTable(false)`),
            // record/TestRecordLock.al:38 (`(false, true)`), session-system/TestBCLockingContracts.al:124
            // (`(false, false)`); the RecordRef forms recordref-fieldref/recordref/RfTViews.al:326-361.
            [Value::Boolean(false), ..] => Err(lock_table_bad_parm(t)),
            // RecordRef.LockTable(true, true) raises the same error (recordref-fieldref/recordref/RfTViews.al:314-322).
            [Value::Boolean(true), Value::Boolean(true)] if via == LockVia::RecordRef => Err(lock_table_bad_parm(t)),
            [Value::Boolean(true), Value::Boolean(true)] if self.record_lock_true_true_measured(t) => {
                assume(Assumption::RecordLockTableTrueTrue);
                Err(lock_table_bad_parm(t))
            }
            // The shapes the assumption does not measure keep main's refusal.
            [Value::Boolean(true), Value::Boolean(true)] => unsupported(
                "Record.LockTable(true, true) inside a TryFunction, or on a platform table or a table with a TableType (not pinned)",
            ),
            _ => Ok(()),
        }
    }

    /// The shape corpus PR 1858 (record/crud/RcLockTableWait.al) measures for `Record.LockTable(true, true)`: a table
    /// declared in an app (ids below 2000000000) with no TableType property, outside any TryFunction (BC rejects
    /// LockTable inside one, with a text the corpus does not pin).
    fn record_lock_true_true_measured(&self, t: &TableDef) -> bool {
        let object = t.object as usize;
        self.tx.try_depth == 0
            && self.engine.object_facts[object].table_type.is_none()
            && matches!(self.engine.program.objects[object].id, Some(1..=1_999_999_999))
    }
}

/// The error of `LockTable` with Wait = false (record/crud/RcBMeta.al:418-419).
fn lock_table_bad_parm(t: &TableDef) -> Signal {
    let text = format!(
        "The request to lock the {} table with a Wait parameter of FALSE is not supported.",
        t.name
    );
    al_error_code(&text, "AL:LockTableBadParm")
}

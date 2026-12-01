//! The AutoIncrement key of a row appended to a table the partner login wrote (al-runner issue 9699): the Insert leaves the
//! key field [`APPENDED_KEY`], a `Value::Unknown` that travels with every copy of the field (an assignment, a by-value
//! argument, Copy, TransferFields, `RecordRef.GetTable`). A field read and a write into a variable refuse it as every unknown
//! value (`interp.rs`); a method of a Record, RecordRef or FieldRef whose buffer holds it refuses, unless it reads neither
//! the key nor the buffer ([`Session::appended_key_record_op`], [`Session::appended_key_ref_op`]). A write of the field
//! drops it. Entry points: [`Session::mark_appended_key`], the two gates.

use super::*;
use std::cell::Cell;

/// Why the key refuses: the value counts the login's inserts. BC raises the login once in the session
/// (corpus PR 1758, AutoIncrementAfterLogin.al, `login calls in the session` = 1, not merged); the runner raises it for each
/// test codeunit (`al-testrun` `partner_login.rs`), so the counter it gives is not BC's.
pub(crate) const APPENDED_KEY: &str = "the AutoIncrement key of a row appended to a table the partner login wrote: its value counts the login's inserts, which no pin measures";

thread_local! {
    /// Whether this thread marked a key: until then no buffer can hold the mark, and the gates check nothing.
    static MARKED: Cell<bool> = const { Cell::new(false) };
}

/// Whether `v` is the mark of [`Session::mark_appended_key`].
fn is_appended_key(v: &Value) -> bool {
    matches!(v, Value::Unknown(why) if **why == *APPENDED_KEY)
}

/// Whether a field of `rec` holds the mark.
fn holds_appended_key(rec: &Rec) -> bool {
    MARKED.get() && rec.borrow().fields.iter().any(is_appended_key)
}

impl Session {
    /// After an append the store counted ([`al_data::memory::MemStore::insert_appending`]): the key field `auto` of `rec`
    /// takes the mark.
    pub(super) fn mark_appended_key(rec: &Rec, auto: Option<usize>, appended: bool) {
        if let (Some(a), true) = (auto, appended) {
            MARKED.set(true);
            rec.borrow_mut().fields[a] = Value::Unknown(APPENDED_KEY.into());
        }
    }

    /// Before Record `method` on `rec` (`Session::record_op`; a RecordRef's Insert, Modify, Init and the like go through it
    /// too): a buffer that holds the mark runs only the methods that read neither the key nor another field of the buffer.
    pub(crate) fn appended_key_record_op(method: RecordOp, rec: &Rec) -> Result<(), Signal> {
        let runs = reads_table_metadata(method)
            || matches!(
                method,
                RecordOp::FieldName
                    | RecordOp::IsTemporary
                    | RecordOp::ReadPermission
                    | RecordOp::WritePermission
                    | RecordOp::Init
                    | RecordOp::Clear
                    | RecordOp::Reset
            );
        if runs || !holds_appended_key(rec) {
            return Ok(());
        }
        unsupported(format!("Record.{}(): {APPENDED_KEY}", method.name()))
    }

    /// Before `kind` (`RecordRef` or `FieldRef`) `method` on the buffer `rec` (`refs.rs` `open_ref_by_value`,
    /// `fieldref_op`): as [`Session::appended_key_record_op`]. A FieldRef's `Value` runs: a read of the marked field refuses
    /// the unknown value, a read of another field is that field's, a write of the marked field drops the mark.
    pub(crate) fn appended_key_ref_op(kind: &str, method: &str, rec: &Rec) -> Result<(), Signal> {
        let runs = match kind {
            "RecordRef" => matches!(
                method,
                "Number"
                    | "Name"
                    | "Caption"
                    | "KeyCount"
                    | "FieldCount"
                    | "IsTemporary"
                    | "Field"
                    | "FieldIndex"
                    | "FieldExist"
                    | "ReadPermission"
                    | "WritePermission"
            ),
            "FieldRef" => matches!(
                method,
                "Value" | "Number" | "Name" | "Caption" | "Type" | "Class" | "Length"
            ),
            _ => false,
        };
        if runs || !holds_appended_key(rec) {
            return Ok(());
        }
        unsupported(format!("{kind}.{method}(): {APPENDED_KEY}"))
    }
}

//! The AutoIncrement key of a row appended to a table the partner login wrote (al-runner issue 9699): the Insert leaves the
//! key field [`APPENDED_KEY`], a `Value::Unknown` that travels with every copy of the field (an assignment, a by-value
//! argument, Copy, TransferFields, `RecordRef.GetTable`). A field read and a write into a variable refuse it as every unknown
//! value (`interp.rs`); a method of a Record, RecordRef or FieldRef whose buffer holds it refuses, unless it reads neither
//! the key nor the buffer ([`Session::appended_key_record_op`], [`Session::appended_key_ref_op`]), and a builtin that takes
//! such a buffer as an argument (a Page, Report, XmlPort, Codeunit or native that reads the key itself) refuses
//! ([`Session::appended_key_args`]). A write of the field drops it. The gates scan a buffer only once an Insert marked one
//! (`Session::appended_key_marked`). Only an Insert whose whole key the counter gave marks ([`counter_gave_the_key`]).
//! Entry points: [`Session::mark_appended_key`], the three gates.

use super::*;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::value::LibraryValue;

/// Why the key refuses: the value counts the login's inserts. BC raises the login once in the session
/// (corpus PR 1758, AutoIncrementAfterLogin.al, `login calls in the session` = 1, not merged); the runner raises it for each
/// test codeunit (`al-testrun` `partner_login.rs`), so the counter it gives is not BC's.
pub(crate) const APPENDED_KEY: &str = "the AutoIncrement key of a row appended to a table the partner login wrote: its value counts the login's inserts, which no pin measures";

/// Why the key of a `TableType = CRM` record refuses while `OnInsert` (an empty Guid) or `OnRename` runs: the pinned triggers
/// (corpus:"SES CRM Triggered Tests") do not read it. `crm/triggers.rs` sets the mark and takes it off.
pub(crate) const CRM_TRIGGER_KEY: &str = "the key of a TableType = CRM record while OnInsert (an empty Guid) or OnRename runs: the corpus does not measure what it holds";

/// The mark `v` is, if it is one: that of [`Session::mark_appended_key`] or [`CRM_TRIGGER_KEY`]. Both follow the same rules.
fn key_mark(v: &Value) -> Option<&'static str> {
    let Value::Unknown(why) = v else { return None };
    [APPENDED_KEY, CRM_TRIGGER_KEY].into_iter().find(|m| **why == **m)
}

/// The mark a field of `rec` holds.
fn marked_key(rec: &Rec) -> Option<&'static str> {
    rec.borrow().fields.iter().find_map(key_mark)
}

/// The mark of the record buffer `v` is or holds: the one resolver from a value to its buffer. A Record, a RecordRef,
/// FieldRef, KeyRef, KeyFieldRef or user-name FieldRef share the `Rc` buffer (a Variant holds the same values), and an array
/// holds any of them in its elements. A new `LibraryValue` that owns a buffer needs an arm here.
fn marked_buffer(v: &Value) -> Option<&'static str> {
    match v {
        Value::Record(r) => marked_key(r),
        Value::Library(_, h) => match &*h.borrow() {
            LibraryValue::RecordRef(r)
            | LibraryValue::FieldRef(r, _)
            | LibraryValue::KeyFieldRef(r, _)
            | LibraryValue::KeyRef(r, _)
            | LibraryValue::UserNameFieldRef { rec: r, .. } => marked_key(r),
            _ => None,
        },
        Value::Array(a) => a.borrow().iter().find_map(marked_buffer),
        _ => None,
    }
}

/// Whether an Insert into `t` is an append for the store's watch ([`al_data::memory::MemStore::insert_appending`]): the
/// AutoIncrement counter gave (`taken`) the value of `auto`, and `auto` is the whole primary key, as in the pin
/// (corpus:"LT DJ Isol After Rollback"/S5_AutoIncrementNotReset, table "LT DJ Isol Counter Row": key(PK; "Entry No.")).
/// Any other key holds a value the test chose, which may meet a row of the login: that Insert reads the table.
pub(super) fn counter_gave_the_key(t: &TableDef, auto: Option<usize>, taken: bool) -> bool {
    taken && auto.is_some_and(|a| t.keys[0] == [a])
}

impl Session {
    /// After an append the store counted ([`al_data::memory::MemStore::insert_appending`]): the key field `auto` of `rec`
    /// takes the mark.
    pub(super) fn mark_appended_key(&mut self, rec: &Rec, auto: Option<usize>, appended: bool) {
        if let (Some(a), true) = (auto, appended) {
            self.appended_key_marked = true;
            rec.borrow_mut().fields[a] = Value::Unknown(APPENDED_KEY.into());
        }
    }

    /// Before Record `method` on `rec` (`Session::record_op`; a RecordRef's Insert, Modify, Init and the like go through it
    /// too): a buffer that holds the mark runs only the methods that read neither the key nor another field of the buffer.
    pub(crate) fn appended_key_record_op(&self, method: RecordOp, rec: &Rec) -> Result<(), Signal> {
        if !self.appended_key_marked {
            return Ok(());
        }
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
        match marked_key(rec) {
            Some(why) if !runs => unsupported(format!("Record.{}(): {why}", method.name())),
            _ => Ok(()),
        }
    }

    /// Before `kind` (`RecordRef` or `FieldRef`) `method` on the buffer `rec` (`refs.rs` `appended_key_ref_gate`, the first
    /// line of `recordref_op` and `user_name_fieldref_op`; a FieldRef or KeyFieldRef is gated where `fieldref_op` binds its buffer): as [`Session::appended_key_record_op`]. A FieldRef's `Value` runs: a read of the marked field refuses
    /// the unknown value, a read of another field is that field's, a write of the marked field drops the mark.
    pub(crate) fn appended_key_ref_op(&self, kind: &str, method: &str, rec: &Rec) -> Result<(), Signal> {
        if !self.appended_key_marked {
            return Ok(());
        }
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
                    // Open, Close, GetTable and Copy replace the ref's buffer and read none of the marked one (a Copy or GetTable
                    // source keeps its mark through `appended_key_args`).
                    | "Open"
                    | "Close"
                    | "GetTable"
                    | "Copy"
            ),
            "FieldRef" => matches!(
                method,
                "Value" | "Number" | "Name" | "Caption" | "Type" | "Class" | "Length"
            ),
            _ => false,
        };
        match marked_key(rec) {
            Some(why) if !runs => unsupported(format!("{kind}.{method}(): {why}")),
            _ => Ok(()),
        }
    }

    /// Before builtin `id` runs on `args` (`exec/run.rs` `builtin_guards`, the one place the operands of every builtin
    /// call are bound): a value that holds the mark (`marked_buffer`: a Record, RecordRef, FieldRef, KeyRef or an array of them, also as a
    /// Variant's content) refuses unless `id` only
    /// copies the buffer (the copy keeps the mark): `Record.Copy`, `TransferFields`, `RecordRef.GetTable`, `Clear`. A
    /// host that takes the record or a ref to it (`Page.Run`, `RunModal`, `SetRecord`, `TestPage.GoToRecord`, `Report`, `XmlPort` and
    /// `Query` `SetTableView`, a Codeunit's `Run`) reads its key to open the row. The receiver is gated by the two
    /// functions above.
    pub(crate) fn appended_key_args(&self, id: BuiltinId, args: &[Value]) -> Result<(), Signal> {
        use al_builtins::builtin_id::ids;
        if !self.appended_key_marked
            || matches!(
                id,
                ids::RECORD_COPY_1
                    | ids::RECORD_TRANSFERFIELDS_1
                    | ids::RECORD_TRANSFERFIELDS_2
                    | ids::RECORDREF_GETTABLE_1
                    | ids::SYSTEM_CLEAR_1
            )
        {
            return Ok(());
        }
        match args.iter().find_map(marked_buffer) {
            Some(why) => unsupported(format!("{}: {why}", id.name())),
            None => Ok(()),
        }
    }
}

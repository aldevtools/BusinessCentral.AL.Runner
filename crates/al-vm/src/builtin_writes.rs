//! What a builtin does to the variable it is given (ADR-066 amendment 3, R1).
//!
//! [`in_place`] is the table of builtins that change their receiver or first argument in place, read by `exec/compile.rs`
//! (`Op::SingleWrite`).
//!
//! [`Session::note_builtin_back`] answers the one question "did this builtin write the place it handed back?" for the
//! xRec marks (`MarkedUses::written`, `MarkedUses::wrote_other`, read by `records/xrec_written.rs`), without a list of
//! mutators: a by-reference argument is a write; a receiver is a write unless the builtin is a known read of it
//! ([`reads_receiver`]) or the receiver is a plain value no method changes ([`Sharing::Plain`]). A write to a global is
//! named; a write to a handle held by a local, a parameter or an element, which another place may share, is a write to an
//! unknown place. A builtin the list does not know is a write, so a new builtin is conservative until it is listed. Entry
//! point: [`Session::note_builtin_back`].

use crate::Session;
use crate::exec::SingleWriteKind;
use crate::var_option::Store;
use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::value::{Instance, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// Which operand the builtin changes.
#[derive(Clone, Copy)]
pub(crate) enum Target {
    FirstArg,
    Receiver,
}

/// The operand builtin `id` changes in place and how it writes it, `None` for a builtin that changes none of them.
pub(crate) fn in_place(id: BuiltinId) -> Option<(Target, SingleWriteKind)> {
    Some(match id {
        ids::SYSTEM_CLEAR_1 | ids::SYSTEM_CLEAR_2 | ids::SYSTEM_CLEAR_3 => (Target::FirstArg, SingleWriteKind::Replace),
        ids::RECORD_GET_1
        | ids::RECORD_GETBYSYSTEMID_1
        | ids::RECORD_INIT_1
        | ids::RECORD_FIND_1
        | ids::RECORD_FINDFIRST_1
        | ids::RECORD_FINDLAST_1
        | ids::RECORD_FINDSET_1
        | ids::RECORD_FINDSET_2
        | ids::RECORD_COPY_1 => (Target::Receiver, SingleWriteKind::Replace),
        // The other entries stay: a write, never the refill of a guard (corpus
        // corpus:"XH Log": `if Entries.ContainsKey(Id) then Entries.Set(..) else Entries.Add(..)`
        // is a log that a later test codeunit reads, corpus:"LT BI XH Reader"/BiXh_Plain_Final, corpus:"LT BI XH Reader"/BiXh_Own_Final).
        ids::LIST_ADD_1
        | ids::LIST_ADDRANGE_1
        | ids::LIST_ADDRANGE_2
        | ids::LIST_INSERT_1
        | ids::LIST_REMOVE_1
        | ids::LIST_REMOVEAT_1
        | ids::LIST_REMOVERANGE_1
        | ids::LIST_SET_1
        | ids::LIST_SET_2
        | ids::DICTIONARY_ADD_1
        | ids::DICTIONARY_SET_1
        | ids::DICTIONARY_SET_2
        | ids::DICTIONARY_REMOVE_1 => (Target::Receiver, SingleWriteKind::Modify),
        ids::RECORD_INSERT_1
        | ids::RECORD_INSERT_2
        | ids::RECORD_INSERT_3
        | ids::RECORD_DELETE_1
        | ids::RECORD_DELETEALL_1 => (Target::Receiver, SingleWriteKind::ModifyTemp),
        _ => return None,
    })
}

/// How the value of a variable takes part in state outside its own place.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Sharing {
    /// A value no method changes and no other variable shares (Text, Integer, Date, Option, ...).
    Plain,
    /// State the variable owns: a method may change it, another variable shares it only through a `var` parameter, which
    /// the alias writes note (a Record, an array).
    Owned,
    /// A handle another variable may hold too (`L := G`, a by-value parameter): a method changes what they all see.
    Shared,
}

/// The sharing of `v`. Exhaustive: a new `Value` variant does not compile until it is classified.
fn sharing(v: &Value) -> Sharing {
    match v {
        Value::Null
        | Value::Boolean(_)
        | Value::Integer(_)
        | Value::BigInteger(_)
        | Value::Decimal(_)
        | Value::Byte(_)
        | Value::Char(_)
        | Value::Text(_)
        | Value::TextConst(..)
        | Value::Code(_)
        | Value::Date(..)
        | Value::Time(_)
        | Value::DateTime(_)
        | Value::Duration(_)
        | Value::Guid(_)
        | Value::DateFormula(_)
        | Value::Option(..)
        | Value::CaptionedOption(_)
        | Value::Enum(..)
        | Value::Unknown(_)
        | Value::SqlCount(_)
        | Value::PlaceholderSize(..) => Sharing::Plain,
        Value::Record(_) | Value::Array(_) => Sharing::Owned,
        Value::List(_)
        | Value::Dictionary(_)
        | Value::Codeunit(_)
        | Value::Library(..)
        | Value::Blob(_)
        | Value::TestPage(_)
        | Value::TestControl(_)
        | Value::Query(_)
        | Value::DotNet(_) => Sharing::Shared,
    }
}

/// Whether builtin `id` only reads its receiver: the one list of reads. Any other builtin counts as a write of its receiver.
fn reads_receiver(id: BuiltinId) -> bool {
    let name = id.name();
    let Some((ty, rest)) = name.split_once('.') else {
        return false;
    };
    let method = rest.split('#').next().unwrap_or(rest);
    match ty {
        "List" => matches!(
            method,
            "Count" | "Contains" | "Get" | "GetRange" | "IndexOf" | "LastIndexOf"
        ),
        "Dictionary" => matches!(method, "ContainsKey" | "Count" | "Get" | "Keys" | "Values"),
        "TextBuilder" => matches!(method, "Capacity" | "Length" | "MaxCapacity" | "ToText"),
        "JsonObject" | "JsonArray" | "JsonToken" | "JsonValue" => {
            method.starts_with("Get")
                || method.starts_with("As")
                || method.starts_with("Is")
                || matches!(
                    method,
                    "Contains"
                        | "Keys"
                        | "Values"
                        | "Path"
                        | "SelectToken"
                        | "SelectTokens"
                        | "WriteTo"
                        | "WriteToYaml"
                        | "WriteWithSecretsTo"
                        | "Clone"
                        | "Count"
                        | "IndexOf"
                )
        }
        "Record" => matches!(
            method,
            "Count"
                | "CountApprox"
                | "IsEmpty"
                | "IsTemporary"
                | "GetFilter"
                | "GetFilters"
                | "GetView"
                | "HasFilter"
                | "TableName"
                | "TableCaption"
                | "FieldCaption"
                | "FieldName"
                | "FieldNo"
                | "RecordId"
                | "GetPosition"
                | "GetRangeMin"
                | "GetRangeMax"
                | "IsDirty"
                | "CurrentKey"
                | "TestField"
        ),
        _ => false,
    }
}

impl Session {
    /// A builtin handed `v` back to place `p` of the frame whose instance is `inst` (`Session::write_as`), noted by the
    /// [`Session::marked_uses_in`] scope that runs: a write of the global `p` is rooted in (`MarkedUses::written`, whether or
    /// not the value changed), or of an unknown place when `p` is no global and `v` is a handle another variable may
    /// share (`MarkedUses::wrote_other`). A receiver that is a plain value, or that the builtin only reads
    /// ([`reads_receiver`]), is no write.
    pub(crate) fn note_builtin_back(&mut self, p: &al_ir::Place, v: &Value, inst: &Rc<RefCell<Instance>>, how: Store) {
        if self.events.marked_uses.is_none() {
            return;
        }
        let (id, receiver) = match how {
            Store::Builtin(id) => (id, false),
            Store::BuiltinReceiver(id) => (id, true),
            _ => return,
        };
        let sharing = sharing(v);
        if receiver && (sharing == Sharing::Plain || reads_receiver(id)) {
            return;
        }
        match (crate::single_unmeasured::root_global(p), sharing) {
            (Some(g), _) => self.note_global_written(inst, Some(g)),
            (None, Sharing::Shared) => {
                if let Some(u) = &mut self.events.marked_uses {
                    u.wrote_other = true;
                }
            }
            (None, _) => {}
        }
    }
}

//! What a builtin does to the variable it is given (ADR-066 amendment 3, R1).
//!
//! [`in_place`] is the table of builtins that change their receiver or first argument in place, read by `exec/compile.rs`
//! (`Op::SingleWrite`).
//!
//! [`Session::note_builtin_call`] answers, at the call and for every receiver form (a variable, a call result, an element,
//! a by-value parameter), the one question "can this builtin write state that no named global of a SingleInstance
//! instance records?" for the xRec marks (`MarkedUses::wrote_other`, read by `records/xrec_written.rs`), by denying by
//! default: a call is harmless only when its receiver is a known read ([`reads_receiver`]) or stays in its variable
//! ([`stays_in_variable`]: a plain value, a database record, an owned array) and every by-reference argument is a named
//! place whose value stays in it. A handle another variable may hold, a temporary record (whose table another variable may
//! share) and anything the list does not know is a write to an unknown place, so a new builtin is conservative until it is
//! listed. [`Session::note_builtin_back`] only names the global a write-back reached. Entry point:
//! [`Session::note_builtin_call`].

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

/// Whether a builtin that writes `v` through a place changes nothing but that variable's own state, or database rows (which
/// `tables_changed_since` sees): a plain value, a database record, or an array the variable holds (`named`: a Local or Global
/// place). A handle another variable may hold and a temporary record, whose rows another variable may share, are not.
fn stays_in_variable(v: &Value, named: bool) -> bool {
    match sharing(v) {
        Sharing::Plain => true,
        Sharing::Owned => match v {
            Value::Record(r) => !r.borrow().temporary,
            _ => named,
        },
        Sharing::Shared => false,
    }
}

/// Whether `p` names a variable of the running object (a Local or a Global), not an element, a field or another instance's.
pub(crate) fn named_place(p: &al_ir::Place) -> bool {
    matches!(p, al_ir::Place::Local(_) | al_ir::Place::Global(_))
}

impl Session {
    /// Decides at the call of builtin `id` whether it can write state outside the running procedure's locals that no named
    /// global of a SingleInstance instance records, and sets `MarkedUses::wrote_other` if so (deny by default). `receiver`
    /// and `args` are the operands as lowered, `recv` and `values` their values before the native runs. A call writes
    /// nothing unknown when its receiver is no operand, is a known read ([`reads_receiver`]), or stays in its variable
    /// ([`stays_in_variable`], in any form: a call result, an element, a by-value parameter included), and each
    /// by-reference argument is a named place whose value stays in it. A write to a named global is told apart by
    /// [`Session::note_builtin_back`]. Read by `builtin_prologue`, the one place every builtin call passes.
    #[inline]
    pub(crate) fn note_builtin_call(
        &mut self,
        id: BuiltinId,
        receiver: Option<&al_ir::Arg>,
        args: &[al_ir::Arg],
        recv: Option<&Value>,
        values: &[Value],
    ) {
        if self.events.marked_uses.is_none() {
            return;
        }
        let receiver_named = matches!(receiver, Some(al_ir::Arg::Ref(p)) if named_place(p));
        let receiver_ok = recv.is_none_or(|v| reads_receiver(id) || stays_in_variable(v, receiver_named));
        let args_ok = args.iter().zip(values).all(|(a, v)| match a {
            al_ir::Arg::Ref(p) => named_place(p) && stays_in_variable(v, true),
            al_ir::Arg::Value(_) => true,
        });
        if !(receiver_ok && args_ok) {
            self.note_wrote_other();
        }
    }

    /// A builtin handed `v` back to place `p` of the frame whose instance is `inst` (`Session::write_as`), noted by the
    /// [`Session::marked_uses_in`] scope that runs as a write of the global `p` is rooted in (`MarkedUses::written`, whether
    /// or not the value changed). A receiver that is a plain value, or that the builtin only reads ([`reads_receiver`]), is no
    /// write. Writes to anything else are decided at the call ([`Session::note_builtin_call`]).
    pub(crate) fn note_builtin_back(&mut self, p: &al_ir::Place, v: &Value, inst: &Rc<RefCell<Instance>>, how: Store) {
        if self.events.marked_uses.is_none() {
            return;
        }
        let (id, receiver) = match how {
            Store::Builtin(id) => (id, false),
            Store::BuiltinReceiver(id) => (id, true),
            _ => return,
        };
        if receiver && (sharing(v) == Sharing::Plain || reads_receiver(id)) {
            return;
        }
        if let Some(g) = crate::single_unmeasured::root_global(p) {
            self.note_global_written(inst, Some(g));
        }
    }
}

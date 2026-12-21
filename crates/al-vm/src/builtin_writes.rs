//! The one table of builtins that change a variable they are given (their receiver or their first argument) in place
//! (ADR-066 amendment 3, R1). A builtin outside it that writes back the value the variable holds changed nothing
//! (`D.ContainsKey(K)`, `L.Count`, `L.Contains(X)`); one that writes back another value is told by comparing the values.
//! Read by `exec/compile.rs` (`Op::SingleWrite`) and by `Session::write_as` (what counts as a write of a global,
//! `MarkedUses::written`). Entry point: [`in_place`].

use crate::exec::SingleWriteKind;
use al_builtins::builtin_id::{BuiltinId, ids};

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

//! Whether running a routine can change the rows of one table (the read on of `pages/open_read_on.rs`, al-runner issue 5808).
//! Entry point: `Engine::may_change_table`.
//!
//! The walk is [`Walk`] with `keeps_table` set, over every routine a call or an event reaches. It is an allowlist: a builtin is
//! let through only when it runs no AL code and writes no database row, or is the one write the cells measure; anything else
//! (`Codeunit.Run`, `Validate`, a write with a trigger, `Truncate`, a report or page run, `Commit`, `ClearAll`, a .NET or
//! interface call, a dialog whose handler runs, a subscribed event, a routine without a body) counts as a change.

use super::{Inst, Walk, collection_read, plain_builtin};
use crate::Engine;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::value::RtType;
use al_ir::{Arg, Expr, Place};

impl Engine {
    /// Whether a run of routine `routine` of object `object` may change the rows of table `source`, or runs code this walk
    /// cannot follow. Writes to variables are not rows and count for nothing here.
    pub(crate) fn may_change_table(&self, object: usize, routine: usize, source: u32) -> bool {
        let mut w = Walk::new(self, false, (object, routine));
        w.keeps_table = Some(source);
        w.routine(object, routine, Inst::Transient).is_err()
    }
}

impl Walk<'_> {
    /// A builtin of the walk that keeps table `source`: it runs no AL code and writes no database row, or writes another one
    /// as measured.
    pub(super) fn keeps_the_table(
        &self,
        id: BuiltinId,
        receiver: Option<&Arg>,
        args: &[Arg],
        at: (usize, usize),
        source: u32,
    ) -> bool {
        let written = id.written_base();
        let class = written.name().split_once('.').map_or("", |(c, _)| c);
        plain_builtin(id)
            || collection_read(id)
            // What these write lives in variables; a `var` argument is the caller's to check.
            || matches!(class, "List" | "Dictionary" | "TextBuilder" | "Enum")
            // Error with a text raises and runs no code.
            || (super::dialog_checked_at_run_time(id) && !matches!(id.name(), "Dialog.Message#1" | "Dialog.Confirm#1"))
            || self.writes_another_table(id, receiver, args, at, source)
    }

    /// An Insert, Modify, Delete or DeleteAll without arguments (no RunTrigger) through a record variable of the routine or
    /// its object of a table other than `source` that no subscriber listens to (corpus PR 2509, testpage/
    /// EditableReadOnOtherTableWrite.al: OtherTable_Insert_Direct30, OtherTable_Insert_Callee60, OtherTable_Modify_Direct60,
    /// OtherTable_Modify_Callee60, OtherTable_Delete_Direct60, OtherTable_Delete_Callee60, OtherTable_DeleteAll_Direct60,
    /// OtherTable_DeleteAll_Callee60).
    fn writes_another_table(
        &self,
        id: BuiltinId,
        receiver: Option<&Arg>,
        args: &[Arg],
        (object, routine): (usize, usize),
        source: u32,
    ) -> bool {
        if !matches!(
            id.name(),
            "Record.Insert#1" | "Record.Modify#1" | "Record.Delete#1" | "Record.DeleteAll#1"
        ) || !args.is_empty()
        {
            return false;
        }
        let Some(Arg::Ref(place) | Arg::Value(Expr::Load(place))) = receiver else {
            return false;
        };
        let o = &self.engine.program.objects[object];
        let slot = match place {
            Place::Local(n) => o.routines.get(routine).and_then(|r| r.locals.get(*n)),
            Place::Global(g) => o.globals.get(*g),
            _ => None,
        };
        let Some(RtType::Record(table, _)) = slot.map(|s| &s.ty) else {
            return false;
        };
        *table != source
            && !self
                .engine
                .events
                .subscribers
                .keys()
                .any(|(o, _)| *o == *table as usize)
    }
}

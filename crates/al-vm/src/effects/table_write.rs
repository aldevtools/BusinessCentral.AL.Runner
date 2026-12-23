//! What running a row trigger can do to the rows of one table (the read on of `pages/open_read_on.rs`, al-runner issue 5808).
//! Entry points: `Engine::row_code_writes`, `touches_rec`.
//!
//! The walk is [`Walk`] with `watch` set, over every routine a call, an event, `Codeunit.Run` or `Validate` reaches. It is an
//! allowlist: a builtin is let through only when it runs no AL code and writes no database row, or is a write the cells
//! measure (corpus PR 2509, testpage/EditableReadOnOtherTableWrite.al, for another table; corpus PR 2580,
//! testpage/EditableExpressionReadOnTriggerWrites.al, codeunit 70026 "TP RT Trigger Writes", for the watched table).
//! Anything else (a write with a trigger, a report or page run, `Commit`, `ClearAll`, a .NET or interface call, a dialog
//! whose handler runs, a subscribed event, a routine without a body) is not followed.

use super::open_risk::RECORD_CAPTION_READ;
use super::{Inst, Walk, collection_read, plain_builtin};
use crate::Engine;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::value::RtType;
use al_ir::{Arg, Const, Expr, ObjKind, Place, Stmt};

/// The table a walk watches, and whether it met a measured write of its rows.
pub(crate) struct Watch {
    source: u32,
    wrote: bool,
}

impl Engine {
    /// Whether a run of routine `routine` of object `object` writes rows of table `source`, by the measured writes only
    /// (`Some(false)`: it writes none); `None` when it may do anything else to them or runs code this walk cannot follow.
    /// Writes to variables are not rows and count for nothing here.
    pub(crate) fn row_code_writes(&self, object: usize, routine: usize, source: u32) -> Option<bool> {
        let mut w = Walk::new(self, false, (object, routine));
        w.watch = Some(Watch { source, wrote: false });
        w.routine(object, routine, Inst::Transient).ok()?;
        w.watch.map(|watch| watch.wrote)
    }
}

impl Walk<'_> {
    /// A builtin of the watching walk: let through, noted as a write of the watched table, or `Err`.
    pub(super) fn watched_builtin(
        &mut self,
        id: BuiltinId,
        receiver: Option<&Arg>,
        args: &[Arg],
        ret_used: bool,
        at: (usize, usize),
    ) -> Result<(), String> {
        let source = self.watch.as_ref().map(|w| w.source);
        let written = id.written_base();
        let class = written.name().split_once('.').map_or("", |(c, _)| c);
        let refused = || Err(format!("calls {}", id.name()));
        // A field's caption runs its CaptionClass, which is AL code.
        if (plain_builtin(id) && !(class == "Record" && RECORD_CAPTION_READ.contains(&written.method())))
            || collection_read(id)
            // What these write lives in variables; a `var` argument is the caller's to check.
            || matches!(class, "List" | "Dictionary" | "TextBuilder" | "Enum")
            // Error with a text raises and runs no code.
            || (super::dialog_checked_at_run_time(id) && !matches!(id.name(), "Dialog.Message#1" | "Dialog.Confirm#1"))
        {
            return Ok(());
        }
        // `Codeunit.Run` without a read result, by instance and by id, runs OnRun (2580 RunIdMod30_OpenLast,
        // RunInstMod30_OpenLast, RunIdDelAll30_OpenLast).
        if matches!(id.name(), "Codeunit.Run#1" | "Codeunit.Run#3") && !ret_used {
            return match self.run_target(id, receiver, args, at) {
                Some(object) => self.on_run(object),
                None => refused(),
            };
        }
        let Some(table) = receiver.and_then(|r| self.record_table(r, at)) else {
            return refused();
        };
        let listened = (self.engine.events.subscribers.keys()).any(|(o, _)| *o == table as usize);
        if listened {
            return refused();
        }
        let watched = Some(table) == source;
        let writes = match id.name() {
            // Another table: Insert, Modify, Delete and DeleteAll without arguments (2509 OtherTable_Insert_Direct30,
            // OtherTable_Insert_Callee60, OtherTable_Modify_Direct60, OtherTable_Modify_Callee60, OtherTable_Delete_Direct60,
            // OtherTable_Delete_Callee60, OtherTable_DeleteAll_Direct60, OtherTable_DeleteAll_Callee60).
            "Record.Insert#1" | "Record.Modify#1" | "Record.Delete#1" | "Record.DeleteAll#1"
                if !watched && args.is_empty() =>
            {
                false
            }
            // The watched table: Modify (2580 DirectMod30_OpenLast, DirectMod60_OpenLast), DeleteAll from a codeunit
            // (RunIdDelAll30_OpenLast, RunIdWipe30_OpenLast) and Truncate (TruncLater30_OpenLast, TruncAll30_OpenLast).
            "Record.Modify#1" if watched && args.is_empty() => true,
            "Record.DeleteAll#1"
                if watched && args.is_empty() && self.engine.program.objects[at.0].kind == ObjKind::Codeunit =>
            {
                true
            }
            "Record.Truncate#1" if watched && args.is_empty() => true,
            // Validate of the watched table's own OnValidate (2580 ValidateMod30_OpenLast).
            "Record.Validate#1" if watched => return self.on_validate(table, args).map_or_else(refused, Ok),
            _ => return refused(),
        };
        if let Some(watch) = self.watch.as_mut() {
            watch.wrote |= writes;
        }
        Ok(())
    }

    /// The table of a record variable of the routine or its object.
    fn record_table(&self, receiver: &Arg, (object, routine): (usize, usize)) -> Option<u32> {
        let (Arg::Ref(place) | Arg::Value(Expr::Load(place))) = receiver else {
            return None;
        };
        let o = &self.engine.program.objects[object];
        let slot = match place {
            Place::Local(n) => o.routines.get(routine)?.locals.get(*n),
            Place::Global(g) => o.globals.get(*g),
            _ => None,
        };
        match slot?.ty {
            RtType::Record(table, _) => Some(table),
            _ => None,
        }
    }

    /// The codeunit object `Codeunit.Run` runs: the variable's, or the compiled one of a constant id.
    fn run_target(
        &self,
        id: BuiltinId,
        receiver: Option<&Arg>,
        args: &[Arg],
        (object, routine): (usize, usize),
    ) -> Option<usize> {
        if id.name() == "Codeunit.Run#3" {
            let Some(Arg::Value(Expr::Const(Const::Integer(n)))) = args.first() else {
                return None;
            };
            return self.engine.compiled_codeunit(u32::try_from(*n).ok());
        }
        let Some(Arg::Ref(place) | Arg::Value(Expr::Load(place))) = receiver else {
            return None;
        };
        let o = &self.engine.program.objects[object];
        let slot = match place {
            Place::Local(n) => o.routines.get(routine)?.locals.get(*n),
            Place::Global(g) => o.globals.get(*g),
            _ => None,
        };
        match slot?.ty {
            RtType::Codeunit(target) => Some(target as usize),
            _ => None,
        }
    }

    /// Walks OnRun of codeunit `object`; a codeunit with a Subtype (test, upgrade) is not followed.
    fn on_run(&mut self, object: usize) -> Result<(), String> {
        let o = &self.engine.program.objects[object];
        if o.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("Subtype")) {
            return Err("runs a codeunit with a Subtype".into());
        }
        match o
            .routines
            .iter()
            .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"))
        {
            Some(routine) => self.routine(object, routine, Inst::Transient),
            None => Err("runs a codeunit the runtime has no OnRun for".into()),
        }
    }

    /// Walks the OnValidate the field runs: a field in no key, without table extension triggers, whose own trigger calls no
    /// procedure and leaves its Rec as it is. `None` for any other.
    fn on_validate(&mut self, table: u32, args: &[Arg]) -> Option<()> {
        let Some(Arg::Value(Expr::Const(Const::FieldPos(pos)))) = args.first() else {
            return None;
        };
        let pos = *pos as usize;
        let def = self.engine.program.objects[table as usize].table.as_ref()?;
        let field = def.fields.get(pos)?;
        if def.keys.iter().any(|k| k.contains(&pos))
            || !field.ext_before_validate.is_empty()
            || !field.ext_after_validate.is_empty()
        {
            return None;
        }
        let (object, routine) = field.on_validate?;
        let o = &self.engine.program.objects[object];
        let body = o.routines.get(routine)?.body.stmts();
        let mut calls = false;
        al_ir::types::for_each_expr_post(body, &mut |e| calls |= matches!(e, Expr::Call { .. }));
        let own_rec = |p: &Place| matches!(p, Place::Global(g) if Some(*g) == o.rec_slot);
        if calls || touches_rec(body, &own_rec, false) {
            return None;
        }
        self.routine(object, routine, Inst::Transient).ok()
    }
}

/// Whether `body` may move or change the record `is_rec` names: it calls a method of it, assigns it or a field of it, loops over
/// it, hands it or a field of it on by `var`, or runs ClearAll. `but_validate`: `Validate` on it is left to the watching walk.
pub(crate) fn touches_rec(body: &[Stmt], is_rec: &dyn Fn(&Place) -> bool, but_validate: bool) -> bool {
    let rooted = |p: &Place| is_rec(root(p));
    if !super::stmts_keep_local(body, &rooted) {
        return true;
    }
    let by_var = |a: &Arg| matches!(a, Arg::Ref(p) if rooted(p));
    let mut touched = false;
    al_ir::types::for_each_expr_post(body, &mut |e| match e {
        Expr::Builtin { id, receiver, args, .. } => {
            let validate = but_validate && id.name() == "Record.Validate#1";
            touched |= *id == al_builtins::builtin_id::ids::SYSTEM_CLEARALL_1
                || args.iter().any(by_var)
                || (!validate
                    && receiver.as_deref().is_some_and(
                        |r| matches!(r, Arg::Ref(p) | Arg::Value(Expr::Load(p)) if is_rec(p) || rooted(p)),
                    ));
        }
        Expr::Call { args, .. } | Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => {
            touched |= args.iter().any(by_var);
        }
        _ => {}
    });
    touched
}

/// The variable place `p` is part of: the record of a field, the array of an element.
pub(crate) fn root(p: &Place) -> &Place {
    match p {
        Place::Field(inner, _) | Place::Index(inner, _) | Place::RecGlobal(inner, _, _) => root(inner),
        _ => p,
    }
}

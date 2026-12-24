//! What running a row trigger can do to the rows of one table (the read on of `pages/open_read_on.rs`, al-runner issue 5808).
//! Entry points: `Engine::row_code_writes`, `Engine::touches_rec`.
//!
//! The walk is [`Walk`] with `watch` set, over every routine a call, an event, `Codeunit.Run` or `Validate` reaches. It is an
//! allowlist: a builtin is let through only when it runs no AL code and writes no database row, or is a write the cells
//! measure (corpus PR 2509, testpage/EditableReadOnOtherTableWrite.al, for another table; corpus PR 2580,
//! testpage/EditableExpressionReadOnTriggerWrites.al, codeunit 70026 "TP RT Trigger Writes", for the watched table).
//! Anything else (a write with a trigger, a report or page run, `Commit`, `ClearAll`, a .NET or interface call, a dialog
//! whose handler runs, a subscribed event, a routine without a body) is not followed.

use super::open_risk::RECORD_CAPTION_READ;
use super::{Inst, Walk, collection_read, plain_builtin, stmts_keep_local};
use crate::Engine;
use crate::pages::trace_boolean::never_on;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::value::RtType;
use al_ir::{Arg, Const, Expr, ObjKind, Place, Stmt};
use std::collections::HashSet;

/// The table a walk watches, and what it met.
pub(crate) struct Watch {
    source: u32,
    writes: Writes,
}

/// The measured writes a run may make: of rows of the watched table, and of rows of another table.
#[derive(Clone, Copy, Default, PartialEq, Eq)]
pub(crate) struct Writes {
    pub source: bool,
    pub other: bool,
}

impl Engine {
    /// The rows a run of routine `routine` of object `object` writes, by the measured writes only, table `source` apart from
    /// every other; `None` when it may do anything else to them or runs code this walk cannot follow. Writes to variables are
    /// not rows and count for nothing here.
    pub(crate) fn row_code_writes(&self, object: usize, routine: usize, source: u32) -> Option<Writes> {
        let mut w = Walk::new(self, false, (object, routine));
        w.watch = Some(Watch {
            source,
            writes: Writes::default(),
        });
        w.routine(object, routine, Inst::Transient).ok()?;
        w.watch.map(|watch| watch.writes)
    }
}

impl Walk<'_> {
    /// Whether the watching walk leaves out the `then` branch of `if <global>`: a switch of a SingleInstance codeunit that
    /// nothing in the program sets (`pages/trace_boolean.rs`), as the trace the pinned trees log to has (corpus PR 2147).
    pub(super) fn switched_off(&self, object: usize, global: usize) -> bool {
        self.watch.is_some() && self.single_instance(object) && never_on(self.engine, object, global)
    }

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
        let (writes_source, writes_other) = match id.name() {
            // Another table: Insert, Modify, Delete and DeleteAll without arguments (2509 OtherTable_Insert_Direct30,
            // OtherTable_Insert_Callee60, OtherTable_Modify_Direct60, OtherTable_Modify_Callee60, OtherTable_Delete_Direct60,
            // OtherTable_Delete_Callee60, OtherTable_DeleteAll_Direct60, OtherTable_DeleteAll_Callee60).
            "Record.Insert#1" | "Record.Modify#1" | "Record.Delete#1" | "Record.DeleteAll#1"
                if !watched && args.is_empty() =>
            {
                (false, true)
            }
            // The watched table: Modify (2580 DirectMod30_OpenLast, DirectMod60_OpenLast), DeleteAll from a codeunit
            // (RunIdDelAll30_OpenLast, RunIdWipe30_OpenLast) and Truncate (TruncLater30_OpenLast, TruncAll30_OpenLast).
            "Record.Modify#1" if watched && args.is_empty() => (true, false),
            "Record.DeleteAll#1"
                if watched && args.is_empty() && self.engine.program.objects[at.0].kind == ObjKind::Codeunit =>
            {
                (true, false)
            }
            "Record.Truncate#1" if watched && args.is_empty() => (true, false),
            // Validate of the watched table's own OnValidate (2580 ValidateMod30_OpenLast).
            "Record.Validate#1" if watched => return self.on_validate(table, args).map_or_else(refused, Ok),
            _ => return refused(),
        };
        if let Some(watch) = self.watch.as_mut() {
            watch.writes.source |= writes_source;
            watch.writes.other |= writes_other;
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

    /// Walks the OnValidate the field runs: a field in no key, without table extension triggers, whose own trigger modifies a
    /// row of the table (2580 ValidateMod30_OpenLast), calls no procedure and leaves its Rec as it is. `None` for any other.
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
        let (mut calls, mut modifies) = (false, false);
        al_ir::types::for_each_expr_post(body, &mut |e| match e {
            Expr::Call { .. } => calls = true,
            Expr::Builtin { id, receiver, args, .. } if id.name() == "Record.Modify#1" && args.is_empty() => {
                modifies |= receiver
                    .as_deref()
                    .is_some_and(|r| self.record_table(r, (object, routine)) == Some(table));
            }
            _ => {}
        });
        let own_rec = |p: &Place| matches!(p, Place::Global(g) if Some(*g) == o.rec_slot);
        if calls || !modifies || self.engine.touches_rec(body, &own_rec, false) {
            return None;
        }
        self.routine(object, routine, Inst::Transient).ok()
    }
}

impl Engine {
    /// Whether `body` may move, filter or change the record `is_rec` names: it calls a builtin method of it, assigns it or a
    /// field of it, loops over it, hands it or a field of it on by `var`, runs ClearAll, or calls a procedure on it that is
    /// not shown to leave its implicit Rec as it is. `but_validate`: `Validate` on it is left to the watching walk.
    pub(crate) fn touches_rec(&self, body: &[Stmt], is_rec: &dyn Fn(&Place) -> bool, but_validate: bool) -> bool {
        self.touches(body, is_rec, but_validate, false, &mut HashSet::new())
    }

    /// `touches_rec`. `table_code`: `body` runs on the record as its implicit Rec, so a call without an instance and a
    /// Record method without a receiver run on it too.
    fn touches(
        &self,
        body: &[Stmt],
        is_rec: &dyn Fn(&Place) -> bool,
        but_validate: bool,
        table_code: bool,
        seen: &mut HashSet<(usize, usize)>,
    ) -> bool {
        let rooted = |p: &Place| is_rec(root(p));
        if !stmts_keep_local(body, &rooted) {
            return true;
        }
        let by_var = |a: &Arg| matches!(a, Arg::Ref(p) if rooted(p));
        let mut touched = false;
        let mut on_rec = Vec::new();
        al_ir::types::for_each_expr_post(body, &mut |e| match e {
            Expr::Builtin { id, receiver, args, .. } => {
                let validate = but_validate && id.name() == "Record.Validate#1";
                let on_it = match receiver.as_deref() {
                    Some(r) => matches!(r, Arg::Ref(p) | Arg::Value(Expr::Load(p)) if is_rec(p) || rooted(p)),
                    None => table_code && id.name().starts_with("Record."),
                };
                touched |= *id == al_builtins::builtin_id::ids::SYSTEM_CLEARALL_1
                    || args.iter().any(by_var)
                    || (!validate && on_it);
            }
            Expr::Call {
                object,
                routine,
                instance,
                args,
                ..
            } => {
                touched |= args.iter().any(by_var);
                let on_it = match instance.as_deref() {
                    Some(Expr::Load(p)) => rooted(p),
                    Some(_) => false,
                    None => table_code,
                };
                if on_it {
                    on_rec.push((*object, *routine));
                }
            }
            Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => {
                touched |= args.iter().any(by_var);
            }
            _ => {}
        });
        touched || on_rec.into_iter().any(|(o, r)| !self.keeps_its_rec(o, r, seen))
    }

    /// Whether procedure `routine` of `object`, called on a record, leaves that record, its implicit Rec, as it is.
    fn keeps_its_rec(&self, object: usize, routine: usize, seen: &mut HashSet<(usize, usize)>) -> bool {
        if !seen.insert((object, routine)) {
            return true;
        }
        let o = &self.program.objects[object];
        let own = |p: &Place| matches!(p, Place::Global(g) if Some(*g) == o.rec_slot);
        o.routines
            .get(routine)
            .is_some_and(|r| !self.touches(r.body.stmts(), &own, false, true, seen))
    }
}

/// The variable place `p` is part of: the record of a field, the array of an element.
pub(crate) fn root(p: &Place) -> &Place {
    match p {
        Place::Field(inner, _) | Place::Index(inner, _) | Place::RecGlobal(inner, _, _) => root(inner),
        _ => p,
    }
}

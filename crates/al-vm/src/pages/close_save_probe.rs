//! The environment the open probe of corpus PR 2066 measured `TestPage.Close()` in (assumption `close-save-error-page-types`),
//! by equality: every path of `pages/close_save_failed.rs` that only the probe measured runs where this module says the page,
//! its source table and the code around them are the probe's kind, and keeps main's behavior everywhere else. Entry point:
//! `Session::probe_environment`.
//!
//! The probe's pages and tables are plain: a page has some of OnOpenPage, OnNewRecord, OnInsertRecord, OnModifyRecord and
//! always OnQueryClosePage and OnClosePage, its table some of OnInsert and OnModify, each body only logs (a call of the
//! `SingleInstance` log codeunit, one `Text` global, `Lines += Line + ';'`), tests the record's fields, raises an Error or
//! answers `exit(true)` (Y67CloseSaveError.al:2888 on, pages 93716-93740, tables 93675 and 93645; the Delayed and CleanSave
//! files likewise). So the environment is that, and nothing else:
//! - the target is the major of the probe's run (`al_version::close_save_probe_measured`), no hidden part is open;
//! - the page and its table are unextended and unsubscribed, declare only the probe's triggers and properties and have no
//!   procedure or field trigger (`page_own_code_is`, `table_code_is`), and OnQueryClosePage and OnClosePage are there;
//! - every trigger body is `plain_trigger`: no write, no commit, no call but the log codeunit's `Add`.

use super::pinned_shape::PinnedCode;
use super::*;
use al_builtins::builtin_id::ids;
use al_builtins::value::RtType;

/// The page triggers of the probe's pages (all but OnQueryClosePage and OnClosePage optional).
const PAGE_TRIGGERS: [&str; 6] = [
    "onopenpage",
    "onnewrecord",
    "oninsertrecord",
    "onmodifyrecord",
    "onqueryclosepage",
    "onclosepage",
];

/// The table triggers of the probe's tables.
const TABLE_TRIGGERS: [&str; 2] = ["oninsert", "onmodify"];

/// The properties the probe's pages state besides PageType, SourceTable, ApplicationArea, UsageCategory and Caption.
/// `InsertAllowed`, `ModifyAllowed`, `Editable`, `SourceTableView` and the like are not among them: a page that states one is
/// not the probe's.
const PROBE_PROPERTIES: [&str; 9] = [
    "delayedinsert",
    "sourcetabletemporary",
    "extensible",
    "apipublisher",
    "apigroup",
    "apiversion",
    "entityname",
    "entitysetname",
    "odatakeyfields",
];

impl Session {
    /// The page `st`, its source table and the code around them are the probe's kind (the module header). The path that asks
    /// adds its own facts (page type, cell, DelayedInsert, source).
    pub(super) fn probe_environment(&self, st: &St) -> bool {
        if !al_version::close_save_probe_measured(self.engine.target.as_ref()) || !st.borrow().hidden_parts.is_empty() {
            return false;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let names: Vec<&str> = page.triggers.iter().map(|(n, _)| n.as_str()).collect();
        let pin = PinnedCode {
            triggers: &names,
            control_triggers: &[],
            properties: &PROBE_PROPERTIES,
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        let page_ok = names.iter().all(|n| PAGE_TRIGGERS.contains(n))
            && names.contains(&"onqueryclosepage")
            && names.contains(&"onclosepage")
            && self.page_own_code_is(st, &pin);
        let table = self.page_rec(st).borrow().table as usize;
        let table_names: Vec<String> = engine.program.objects[table]
            .routines
            .iter()
            .map(|r| r.name.to_ascii_lowercase())
            .collect();
        let table_names: Vec<&str> = table_names.iter().map(String::as_str).collect();
        page_ok
            && table_names.iter().all(|n| TABLE_TRIGGERS.contains(n))
            && self.table_code_is(table, &table_names)
            && [object, table].iter().all(|o| {
                engine.program.objects[*o]
                    .routines
                    .iter()
                    .all(|r| self.plain_trigger(table, *o, r))
            })
            && self.close_triggers_are_the_cells(object)
    }

    /// OnQueryClosePage is the cells' `Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec.Code); exit(true)` in kind (log
    /// calls, then `exit(true)`: it neither vetoes the close nor raises) and OnClosePage only logs. Another body decides the
    /// close or runs code the cells did not (the probe's cells: Y67CloseSaveError.al:9051 on, the queryclose and close lines of
    /// the logs).
    fn close_triggers_are_the_cells(&self, object: usize) -> bool {
        use ir::{Const, Expr, Stmt};
        let o = &self.engine.program.objects[object];
        let code = |r: &ir::Routine| {
            r.body
                .stmts()
                .iter()
                .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_)))
                .cloned()
                .collect::<Vec<_>>()
        };
        let logs = |s: &Stmt| matches!(s, Stmt::Expr(Expr::Call { .. }));
        o.routines.iter().all(|r| {
            let mut stmts = code(r);
            if r.name.eq_ignore_ascii_case("onqueryclosepage") {
                // The lowering ends a trigger with a return value by an `exit` of its default, unreachable after the `exit`.
                if let [.., Stmt::Exit(Some(_)), Stmt::Exit(Some(_))] = stmts.as_slice() {
                    stmts.pop();
                }
                matches!(stmts.split_last(), Some((Stmt::Exit(Some(t)), rest))
                    if matches!(t.unconverted(), Expr::Const(Const::Boolean(true))) && rest.iter().all(logs))
            } else if r.name.eq_ignore_ascii_case("onclosepage") {
                stmts.iter().all(logs)
            } else {
                true
            }
        })
    }

    /// `r`, a trigger of object `owner` (the page or its source table `table`), only logs, tests the record's fields, raises an
    /// Error and answers a constant: no write, no commit, no call but `Add` of the probe's log codeunit.
    fn plain_trigger(&self, table: usize, owner: usize, r: &ir::Routine) -> bool {
        r.is_trigger
            && r.params <= 1
            && r.locals
                .iter()
                .skip(r.params)
                .all(|l| matches!(l.ty, RtType::Codeunit(_)))
            && self.plain_stmts(table, owner, r.body.stmts())
    }

    fn plain_stmts(&self, table: usize, owner: usize, stmts: &[ir::Stmt]) -> bool {
        use ir::{Arg, Const, Expr, Stmt};
        stmts.iter().all(|s| match s {
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) => true,
            Stmt::Exit(None) => true,
            Stmt::Exit(Some(e)) => matches!(e.unconverted(), Expr::Const(Const::Boolean(_))),
            Stmt::If(cond, then, otherwise) => {
                self.pure_expr(table, owner, cond)
                    && self.plain_stmts(table, owner, then)
                    && self.plain_stmts(table, owner, otherwise)
            }
            Stmt::Expr(Expr::Call {
                object: callee,
                routine,
                instance: Some(instance),
                args,
                try_call: false,
            }) => {
                matches!(**instance, Expr::Load(ir::Place::Local(_)))
                    && self.probe_logger(*callee, *routine)
                    && matches!(args.as_slice(), [Arg::Value(a)] if self.pure_expr(table, owner, a))
            }
            Stmt::Expr(Expr::Builtin {
                id,
                receiver: None,
                args,
                ..
            }) => {
                if *id == ids::CODEUNIT_RUN_3 {
                    return self.plain_run(table, args);
                }
                (*id == ids::DIALOG_ERROR_1 || *id == ids::DIALOG_ERROR_2)
                    && args
                        .iter()
                        .all(|a| matches!(a, Arg::Value(e) if self.pure_expr(table, owner, e)))
            }
            _ => false,
        })
    }

    /// `Codeunit.Run(Codeunit::"X", Rec)` of a codeunit whose only code is a plain OnRun over the source table `table` (the
    /// probe's `LT Y67 CS Fail Run`: it logs and raises an Error).
    fn plain_run(&self, table: usize, args: &[ir::Arg]) -> bool {
        use ir::{Arg, Const, Expr, ObjKind, Place};
        let [Arg::Value(id), rec] = args else {
            return false;
        };
        let Expr::Const(Const::Integer(n)) = id.unconverted() else {
            return false;
        };
        let rec_ok = matches!(
            rec,
            Arg::Ref(Place::Global(_)) | Arg::Value(Expr::Load(Place::Global(_)))
        );
        let objects = &self.engine.program.objects;
        let Some(c) = objects
            .iter()
            .position(|o| o.kind == ObjKind::Codeunit && o.id.is_some_and(|i| i64::from(i) == i64::from(*n)))
        else {
            return false;
        };
        rec_ok
            && objects[c]
                .routines
                .iter()
                .all(|r| r.name.eq_ignore_ascii_case("onrun") && self.plain_trigger(table, c, r))
    }

    /// An expression that reads constants, the trigger's parameter and fields of the record, and formats them.
    fn pure_expr(&self, table: usize, owner: usize, e: &ir::Expr) -> bool {
        use ir::{Arg, Expr, Place};
        match e {
            Expr::Const(_) => true,
            Expr::Load(Place::Local(_)) => true,
            Expr::Load(p @ Place::Field(..)) => self.rec_field(table, owner, p).is_some(),
            Expr::Unary(_, a) | Expr::Convert(_, a) => self.pure_expr(table, owner, a),
            Expr::Binary(_, a, b) => self.pure_expr(table, owner, a) && self.pure_expr(table, owner, b),
            Expr::Builtin {
                id,
                receiver: None,
                args,
                ..
            } => {
                (*id == ids::SYSTEM_FORMAT_1 || *id == ids::SYSTEM_FORMAT_2)
                    && args
                        .iter()
                        .all(|a| matches!(a, Arg::Value(e) if self.pure_expr(table, owner, e)))
            }
            _ => false,
        }
    }

    /// The first field of table `table` outside its primary key: the field the cells write after the key (`Name`).
    pub(super) fn first_outside_key(&self, table: usize) -> Option<usize> {
        let t = self.engine.program.objects[table].table.as_ref()?;
        (0..t.fields.len()).find(|p| !t.keys[0].contains(p))
    }

    /// The field position of a read of `Rec.<field>` in a trigger of `owner`: the global is a record variable of the page's
    /// source table `table`.
    pub(super) fn rec_field(&self, table: usize, owner: usize, p: &ir::Place) -> Option<usize> {
        let ir::Place::Field(base, f) = p else {
            return None;
        };
        let ir::Place::Global(g) = **base else {
            return None;
        };
        let slot = self.engine.program.objects[owner].globals.get(g)?;
        matches!(slot.ty, RtType::Record(t, _) if t as usize == table).then_some(*f)
    }

    /// Procedure `routine` of codeunit `callee` is the probe's log procedure: `Lines += Line + ';'` of a `SingleInstance`
    /// codeunit whose only global is one `Text` without a length (an append to a bounded Text would fail at the limit).
    pub(super) fn probe_logger(&self, callee: usize, routine: usize) -> bool {
        let program = &self.engine.program;
        let o = &program.objects[callee];
        super::pinned_shape::text_log_routine(program, callee, routine)
            && o.properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("SingleInstance") && v.trim().eq_ignore_ascii_case("true"))
            && matches!(o.globals.as_slice(), [g] if matches!(g.ty, RtType::Text(None)))
    }
}

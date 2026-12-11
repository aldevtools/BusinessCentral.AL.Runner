//! The environment the open probe of corpus PR 2066 measured `TestPage.Close()` in (assumption `close-save-error-page-types`),
//! by equality: every path of `pages/close_save_failed.rs` that only the probe measured runs where this module says the page,
//! its source table and the code around them are the probe's kind, and keeps main's behavior everywhere else. Entry points:
//! `Session::probe_environment` (the cells of `Y67CloseSaveError.al`, `...CleanSave.al` and `...Delayed.al`) and
//! `Session::failing_modify_environment` (the cells of `Y67CloseSaveErrorBodies.al`, codeunit "LT Y67 CB Tests").
//!
//! The probe's pages and tables are plain: a page has some of OnOpenPage, OnNewRecord, OnInsertRecord, OnModifyRecord and
//! OnQueryClosePage and OnClosePage, its table some of OnInsert and OnModify, each body only logs (a call of the
//! `SingleInstance` log codeunit, one `Text` global, `Lines += Line + ';'`), raises an Error under a guard on a field of the
//! record, or answers `exit(true)` (Y67CloseSaveError.al:2888 on, pages 93716-93740, tables 93675 and 93645; the Delayed and
//! CleanSave files likewise). So the environment is that, and nothing else:
//! - the target is the major of the probe's run (`al_version::close_save_probe_measured`);
//! - the page and its table are unextended and unsubscribed, declare only the probe's triggers and properties and have no
//!   procedure or field trigger (`page_own_code_is`, `table_code_is`); the table states only DataClassification, has a one
//!   field `Code` key and a Text field outside it (`probe_table_shape`);
//! - every trigger body is a statement of the classes the cells ran (`measured_stmt`), nothing else: a log call, a call of a
//!   helper codeunit, a write of a global or of a field of Rec, `exit(true)`, and under a guard on a field of Rec an Error with
//!   a text, a helper that raises, a write of another table, a Commit; no empty Error text, no unguarded Error, no
//!   `exit(false)`;
//! - the cells of `Y67CloseSaveErrorBodies.al` (the failing Modify of a List: G0 to G7, corpus PR 2066 head 7c7ebca1c5)
//!   widen that for the failing-Modify cell on a List: OnQueryClosePage and OnClosePage are any code or absent, they do not
//!   run after a failing save (Y67CloseSaveErrorBodies.al:3630 G2_QcAbsent_List_SecondClose, :3882 G2_QcVeto_List, :3966
//!   G2_QcError_List, :4218 G3_CpAbsent_List, :4386 G3_CpWritesGlobal_List); a hidden part is there (:5082
//!   G6_PartHidden_List); OnModifyRecord is absent, `exit(true)` only, a helper call, a global write or a Rec field assignment
//!   (:3210 G1_MrAbsent_List, :3294 G1_MrExitOnly_List, :3378 G1_MrHelperLogs_List, :3462 G1_MrWritesGlobal_List, :3546
//!   G1_MrAssignsRecField_List, :5250 G7_CfgDelegating_List); the table's OnModify raises in a helper, after a write of
//!   another table, or after a Commit (:4470 G4_TableCallsFailingCodeunit_List, :4554 G4_TableWritesOtherThenRaises_List, :4646
//!   G4_TableCommitsThenRaises_List); a table extension and a subscriber of OnBeforeModifyEvent raise for a name the cells do
//!   not write and are in the app of every cell (:4738 G5_SubscriberRaises_List, :4822 G5_TableExtensionRaises_List). The
//!   baseline is :3126 G0_Baseline_List.

use super::pinned_shape::PinnedCode;
use super::*;
use al_builtins::builtin_id::ids;
use al_builtins::value::RtType;

/// The page triggers of the probe's pages (the cells of the first three files).
const PAGE_TRIGGERS: [&str; 6] = [
    "onopenpage",
    "onnewrecord",
    "oninsertrecord",
    "onmodifyrecord",
    "onqueryclosepage",
    "onclosepage",
];

/// The page triggers of the pages of `Y67CloseSaveErrorBodies.al`.
const BODIES_PAGE_TRIGGERS: [&str; 4] = ["onopenpage", "onmodifyrecord", "onqueryclosepage", "onclosepage"];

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

/// Which cells of the probe the environment is asked for.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Env {
    /// The first three files.
    Cells,
    /// `Y67CloseSaveErrorBodies.al`: the failing Modify of a List.
    FailingModify,
}

impl Session {
    /// The page `st`, its source table and the code around them are the cells' kind (the module header). The path that asks
    /// adds its own facts (page type, cell, DelayedInsert, source).
    pub(super) fn probe_environment(&self, st: &St) -> bool {
        self.probe_env(st, Env::Cells)
    }

    /// The page and table are the kind of `Y67CloseSaveErrorBodies.al` (the module header): the cell of a failing Modify on a
    /// List, with the code the cells of groups G0 to G7 ran.
    pub(super) fn failing_modify_environment(&self, st: &St) -> bool {
        self.probe_env(st, Env::FailingModify)
    }

    fn probe_env(&self, st: &St, env: Env) -> bool {
        let wide = env == Env::FailingModify;
        if !al_version::close_save_probe_measured(self.engine.target.as_ref())
            || (!wide && !st.borrow().hidden_parts.is_empty())
        {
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
            part_props: wide.then_some(&[][..]),
            table_triggers: &[],
            action_groups: false,
        };
        let allowed: &[&str] = if wide { &BODIES_PAGE_TRIGGERS } else { &PAGE_TRIGGERS };
        let page_ok = names.iter().all(|n| allowed.contains(n))
            && (wide || (names.contains(&"onqueryclosepage") && names.contains(&"onclosepage")))
            && self.page_own_code_is(st, &pin);
        let table = self.page_rec(st).borrow().table as usize;
        let table_names: Vec<String> = engine.program.objects[table]
            .routines
            .iter()
            .map(|r| r.name.to_ascii_lowercase())
            .collect();
        let table_names: Vec<&str> = table_names.iter().map(String::as_str).collect();
        // After a failing save the close triggers do not run (Y67CloseSaveErrorBodies.al G2 and G3), so on that path their
        // bodies are not read.
        let unread = |o: usize, r: &ir::Routine| {
            wide && o == object
                && (r.name.eq_ignore_ascii_case("onqueryclosepage") || r.name.eq_ignore_ascii_case("onclosepage"))
        };
        page_ok
            && table_names.iter().all(|n| TABLE_TRIGGERS.contains(n))
            && if wide {
                self.table_code_with_cell_extras(table, &table_names)
            } else {
                self.table_code_is(table, &table_names)
            }
            && self.probe_table_shape(table)
            && [object, table].iter().all(|o| {
                engine.program.objects[*o]
                    .routines
                    .iter()
                    .all(|r| unread(*o, r) || self.measured_trigger(table, *o, r))
            })
            && (wide || self.close_triggers_are_the_cells(object))
    }

    /// `table_code_is`, but the code around the table is that of `Y67CloseSaveErrorBodies.al` (G5): the table extension whose
    /// OnModify raises for one name, and a subscriber to OnBeforeModifyEvent that raises for one name. Both are in the app of the
    /// cells for every test of the codeunit, with names (FAILEXT, FAILSUB) the cells do not write, so the cells G0 to G4 run
    /// with them. Their bodies are the statements of the cells (`measured_stmt`).
    fn table_code_with_cell_extras(&self, table: usize, triggers: &[&str]) -> bool {
        let engine = self.engine();
        let t = &engine.program.objects[table];
        let mut names: Vec<String> = t.routines.iter().map(|r| r.name.to_ascii_lowercase()).collect();
        let mut want: Vec<String> = triggers.iter().map(|n| n.to_string()).collect();
        names.sort_unstable();
        want.sort_unstable();
        t.routines.iter().all(|r| r.is_trigger && r.field.is_none())
            && names == want
            && t.table.as_ref().is_some_and(|x| {
                x.extensions.iter().all(|e| {
                    let ext = &engine.program.objects[*e];
                    !ext.routines.is_empty()
                        && ext.routines.iter().all(|r| {
                            r.is_trigger
                                && r.field.is_none()
                                && r.name.eq_ignore_ascii_case("onmodify")
                                && self.measured_trigger(table, *e, r)
                        })
                })
            })
            && !engine.events.missing.keys().any(|(o, _)| *o == table)
            && engine
                .events
                .subscribers
                .iter()
                .filter(|((o, _), _)| *o == table)
                .all(|((_, event), subs)| {
                    event == "onbeforemodifyevent"
                        && subs
                            .iter()
                            .all(|s| !s.manual && s.element.is_empty() && self.cell_subscriber(table, s))
                })
    }

    /// The subscriber `s` of OnBeforeModifyEvent of table `table` is the cells': `(var Rec, var xRec, RunTrigger)` over the
    /// table, codeunit locals only, the statements of the cells.
    fn cell_subscriber(&self, table: usize, s: &crate::events::Subscriber) -> bool {
        let o = &self.engine.program.objects[s.object];
        let Some(r) = o.routines.get(s.routine) else {
            return false;
        };
        o.kind == ir::ObjKind::Codeunit
            && r.params == 3
            && matches!(r.locals.first().map(|l| &l.ty), Some(RtType::Record(t, _)) if *t as usize == table)
            && r.locals.iter().skip(3).all(|l| matches!(l.ty, RtType::Codeunit(_)))
            && Self::trigger_code(r)
                .iter()
                .all(|code| self.measured_stmt(table, s.object, code, false))
    }

    /// The source table is the probe's: it states no property but DataClassification (a `TableType` or a `Caption` makes it
    /// another table), its primary key is one `Code` field and the first field outside it is a Text field. The cells write
    /// those two fields.
    pub(super) fn probe_table_shape(&self, table: usize) -> bool {
        let o = &self.engine.program.objects[table];
        let Some(t) = o.table.as_ref() else {
            return false;
        };
        o.properties
            .iter()
            .all(|(k, _)| k.eq_ignore_ascii_case("DataClassification"))
            && matches!(t.keys[0].as_slice(), [k] if matches!(t.fields[*k].ty, RtType::Code(_)))
            && self
                .first_outside_key(table)
                .is_some_and(|p| matches!(t.fields[p].ty, RtType::Text(_)))
    }

    /// OnQueryClosePage is the cells' `Log.Add('queryclose ' + Format(CloseAction) + ' ' + Rec.Code); exit(true)` in kind (log
    /// calls, then `exit(true)`: it neither vetoes the close nor raises) and OnClosePage only logs. Another body decides the
    /// close or runs code the cells did not (the probe's cells: Y67CloseSaveError.al:9051 on, the queryclose and close lines of
    /// the logs).
    fn close_triggers_are_the_cells(&self, object: usize) -> bool {
        use ir::{Const, Expr, Stmt};
        let o = &self.engine.program.objects[object];
        let logs = |s: &Stmt| matches!(s, Stmt::Expr(Expr::Call { .. }));
        o.routines.iter().all(|r| {
            let stmts = Self::trigger_code(r);
            if r.name.eq_ignore_ascii_case("onqueryclosepage") {
                matches!(stmts.split_last(), Some((Stmt::Exit(Some(t)), rest))
                    if matches!(t.unconverted(), Expr::Const(Const::Boolean(true))) && rest.iter().all(|s| logs(s)))
            } else if r.name.eq_ignore_ascii_case("onclosepage") {
                stmts.iter().all(|s| logs(s))
            } else {
                true
            }
        })
    }

    /// The statements of the body of `r` without the markers the lowering adds; the lowering ends a routine with a return
    /// value by an `exit` of its default, unreachable after an `exit`: that one is dropped.
    fn trigger_code(r: &ir::Routine) -> Vec<&ir::Stmt> {
        use ir::Stmt;
        let mut stmts: Vec<&Stmt> = r
            .body
            .stmts()
            .iter()
            .filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_)))
            .collect();
        if let [.., Stmt::Exit(Some(_)), Stmt::Exit(Some(_))] = stmts.as_slice() {
            stmts.pop();
        }
        stmts
    }

    /// `r`, a trigger of object `owner` (the page or its source table `table`), has the statements of the cells (`measured_stmt`)
    /// and no locals but codeunits and records of other tables.
    fn measured_trigger(&self, table: usize, owner: usize, r: &ir::Routine) -> bool {
        self.measured_routine(table, owner, r, false)
    }

    /// `measured_trigger`; with `raises` the statements are those of the `OnRun` of the cells' codeunit that logs and then
    /// raises an Error (`Codeunit.Run` of it in a guard of OnModifyRecord): its Error is not under a guard.
    fn measured_routine(&self, table: usize, owner: usize, r: &ir::Routine, raises: bool) -> bool {
        r.is_trigger
            && r.params <= 1
            && r.locals
                .iter()
                .skip(r.params)
                .all(|l| matches!(l.ty, RtType::Codeunit(_) | RtType::Record(..)))
            && Self::trigger_code(r)
                .iter()
                .all(|s| self.measured_stmt(table, owner, s, raises))
    }

    /// One statement of the classes the cells ran. `guarded` is inside the `if` on a field of Rec: only there an Error, a write
    /// of another table and a Commit were run.
    fn measured_stmt(&self, table: usize, owner: usize, s: &ir::Stmt, guarded: bool) -> bool {
        use ir::{Arg, Const, Expr, Place, Stmt};
        match s {
            Stmt::Pos(_) | Stmt::Assume(_) | Stmt::TddMark(_) | Stmt::Exit(None) => true,
            Stmt::Exit(Some(e)) => {
                matches!(e.unconverted(), Expr::Const(Const::Boolean(true))) || self.helper_answers_true(e)
            }
            Stmt::If(cond, then, otherwise) => {
                !guarded
                    && otherwise.is_empty()
                    && self.guard(table, owner, cond)
                    && then.iter().all(|s| self.measured_stmt(table, owner, s, true))
            }
            // `Counter += 1` (a global), `Rec.Note := 'x'` (a field of Rec), and in a guard `Other.Code := Rec.Code`.
            Stmt::Assign(place, value) => {
                self.pure_expr(table, owner, value)
                    && match place {
                        Place::Global(g) => self.engine.program.objects[owner]
                            .globals
                            .get(*g)
                            .is_some_and(|slot| !matches!(slot.ty, RtType::Record(..) | RtType::Codeunit(_))),
                        Place::Field(..) => self.rec_field(table, owner, place).is_some() || guarded,
                        _ => false,
                    }
            }
            Stmt::Expr(Expr::Call {
                object: callee,
                routine,
                instance: Some(instance),
                args,
                try_call: false,
            }) => {
                matches!(**instance, Expr::Load(Place::Local(_)))
                    && self.engine.program.objects[*callee].kind == ir::ObjKind::Codeunit
                    && if self.probe_logger(*callee, *routine) {
                        matches!(args.as_slice(), [Arg::Value(a)] if self.pure_expr(table, owner, a))
                    } else {
                        args.iter().all(|a| self.helper_arg(table, owner, a))
                    }
            }
            Stmt::Expr(Expr::Builtin { id, receiver, args, .. }) if guarded => {
                if *id == ids::CODEUNIT_RUN_3 {
                    return self.plain_run(table, args);
                }
                if *id == ids::DATABASE_COMMIT_1 {
                    return true;
                }
                // `Other.Insert()` of a local record of another table.
                if matches!(*id, ids::RECORD_INSERT_1 | ids::RECORD_INSERT_2 | ids::RECORD_INSERT_3) {
                    return matches!(receiver.as_deref(), Some(Arg::Ref(Place::Local(_)))) && args.len() <= 1;
                }
                // `Error('<text>', ...)`: a text, never empty.
                (*id == ids::DIALOG_ERROR_1 || *id == ids::DIALOG_ERROR_2)
                    && matches!(args.first(), Some(Arg::Value(e))
                        if matches!(e.unconverted(), Expr::Const(Const::Text(t)) if !t.is_empty()))
                    && args
                        .iter()
                        .all(|a| matches!(a, Arg::Value(e) if self.pure_expr(table, owner, e)))
            }
            _ => false,
        }
    }

    /// The condition of the cells' guard: a field of Rec equals a text constant, alone or two of them with `or`.
    fn guard(&self, table: usize, owner: usize, cond: &ir::Expr) -> bool {
        use ir::{BinOp, Const, Expr};
        match cond {
            Expr::Binary(BinOp::Or, a, b) => self.guard(table, owner, a) && self.guard(table, owner, b),
            Expr::Binary(BinOp::Eq, a, b) => {
                matches!(&**a, Expr::Load(p @ ir::Place::Field(..)) if self.rec_field(table, owner, p).is_some())
                    && matches!(&**b, Expr::Const(Const::Text(_)))
            }
            _ => false,
        }
    }

    /// An argument of a helper call: a pure value or `Rec` (the record of the source table, by reference).
    fn helper_arg(&self, table: usize, owner: usize, a: &ir::Arg) -> bool {
        use ir::{Arg, Expr, Place};
        let rec = |g: &usize| {
            matches!(
                self.engine.program.objects[owner].globals.get(*g).map(|s| &s.ty),
                Some(RtType::Record(t, _)) if *t as usize == table
            )
        };
        match a {
            Arg::Ref(Place::Global(g)) | Arg::Value(Expr::Load(Place::Global(g))) if rec(g) => true,
            Arg::Value(e) => self.pure_expr(table, owner, e),
            _ => false,
        }
    }

    /// `exit(Helper.Proc(...))` where the procedure only calls and answers `exit(true)` (the cells' `PageModify` of the
    /// delegating configuration codeunit).
    fn helper_answers_true(&self, e: &ir::Expr) -> bool {
        use ir::{Const, Expr, Stmt};
        let Expr::Call {
            object: callee,
            routine,
            instance: Some(_),
            try_call: false,
            ..
        } = e.unconverted()
        else {
            return false;
        };
        let o = &self.engine.program.objects[*callee];
        let Some(r) = o.routines.get(*routine) else {
            return false;
        };
        o.kind == ir::ObjKind::Codeunit
            && matches!(Self::trigger_code(r).split_last(), Some((Stmt::Exit(Some(t)), rest))
                if matches!(t.unconverted(), Expr::Const(Const::Boolean(true)))
                    && rest.iter().all(|s| matches!(s, Stmt::Expr(Expr::Call { .. }))))
    }

    /// `Codeunit.Run(Codeunit::"X", Rec)` of a codeunit whose only code is an OnRun over the source table `table` with the
    /// statements of the cells (the probe's `LT Y67 CS Fail Run`: it logs and raises an Error).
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
                .all(|r| r.name.eq_ignore_ascii_case("onrun") && self.measured_routine(table, c, r, true))
    }

    /// An expression that reads constants, the trigger's parameter and fields of the record, and formats them.
    fn pure_expr(&self, table: usize, owner: usize, e: &ir::Expr) -> bool {
        use ir::{Arg, Expr, Place};
        match e {
            Expr::Const(_) => true,
            Expr::Load(Place::Local(_)) => true,
            Expr::Load(p @ Place::Field(..)) => self.rec_field(table, owner, p).is_some() || self.local_field(p),
            Expr::Load(Place::Global(g)) => self.engine.program.objects[owner]
                .globals
                .get(*g)
                .is_some_and(|slot| !matches!(slot.ty, RtType::Record(..) | RtType::Codeunit(_))),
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

    /// A field of a local record of another table (`Other.Code := Rec.Code` in a guard of the cells).
    fn local_field(&self, p: &ir::Place) -> bool {
        matches!(p, ir::Place::Field(base, _) if matches!(**base, ir::Place::Local(_)))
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
        // In a subscriber (a codeunit procedure) `Rec` is its first parameter.
        if matches!(**base, ir::Place::Local(0)) && self.engine.program.objects[owner].kind == ir::ObjKind::Codeunit {
            return Some(*f);
        }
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

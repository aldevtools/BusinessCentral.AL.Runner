//! The environment the open probe of corpus PR 2066 measured `TestPage.Close()` in (assumption `close-save-error-page-types`),
//! by equality: every path of `pages/close_save_failed.rs` that only the probe measured runs where this module says the page,
//! its source table and the code around them are the probe's kind, and keeps main's behavior everywhere else. Entry points:
//! `Session::probe_environment` (the cells of `Y67CloseSaveError.al`, `...CleanSave.al` and `...Delayed.al`) and
//! `Session::failing_modify_environment` (the cells of `Y67CloseSaveErrorBodies.al`, codeunit "LT Y67 CB Tests").
//!
//! The probe's pages and tables are plain: a page has some of OnOpenPage, OnNewRecord, OnInsertRecord, OnModifyRecord and
//! OnQueryClosePage and OnClosePage, its table some of OnInsert and OnModify. Each body is read by `pages/close_save_bodies.rs`
//! against the bodies the cells ran, never by the kind of statement. So the environment is that, and nothing else:
//! - the target is the major of the probe's run (`al_version::close_save_probe_measured`);
//! - the page and its table are unextended and unsubscribed, declare only the probe's triggers and properties and have no
//!   procedure or field trigger (`page_own_code_is`, `table_code_is`); the table states only DataClassification, has a one
//!   field `Code` key and a Text field outside it (`probe_table_shape`);
//! - `Env::Cells` (the first three files, Y67CloseSaveError.al:2888 on, pages 93716-93740, tables 93675 and 93645; the Delayed
//!   and CleanSave files likewise): every trigger body is a log call, a guarded Error (or the probe's `Codeunit.Run`) and
//!   `exit(true)` (`cells_routine`);
//! - `Env::FailingModify` (the cells of `Y67CloseSaveErrorBodies.al`, corpus PR 2066 head 7c7ebca1c5, G0 to G7) serves the
//!   failing Modify of a List with the bodies of those cells, each bound to its trigger (`modify_page_routine`,
//!   `modify_table_routine`, `modify_table_extras`): OnQueryClosePage and OnClosePage are not read, they do not run after a
//!   failing save (Y67CloseSaveErrorBodies.al:3630 G2_QcAbsent_List_SecondClose, :3882 G2_QcVeto_List, :3966 G2_QcError_List,
//!   :4218 G3_CpAbsent_List, :4386 G3_CpWritesGlobal_List); a hidden part is there (:5082 G6_PartHidden_List); the page
//!   OnModifyRecord is one of G0, G1 and G7 (:3126 G0_Baseline_List, :3210 G1_MrAbsent_List, :3294 G1_MrExitOnly_List, :3378
//!   G1_MrHelperLogs_List, :3462 G1_MrWritesGlobal_List, :3546 G1_MrAssignsRecField_List, :5250 G7_CfgDelegating_List); the
//!   table OnModify is one of G0, G4 and G7 (:4470 G4_TableCallsFailingCodeunit_List, :4554 G4_TableWritesOtherThenRaises_List,
//!   :4646 G4_TableCommitsThenRaises_List); one table extension and one OnBeforeModifyEvent subscriber of G5 (:4738
//!   G5_SubscriberRaises_List, :4822 G5_TableExtensionRaises_List) are in the app of every cell.

use super::pinned_shape::PinnedCode;
use super::*;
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
        page_ok
            && if wide {
                // The cells' table has its OnModify and no other trigger: with none, only an extension or a subscriber raises.
                table_names == ["onmodify"]
            } else {
                table_names.iter().all(|n| TABLE_TRIGGERS.contains(n))
            }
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
                    .all(|r| match (wide, *o == object) {
                        (true, true) => self.modify_page_routine(table, *o, r),
                        (true, false) => self.modify_table_routine(table, *o, r),
                        (false, _) => self.cells_routine(table, *o, r),
                    })
            })
            && (wide || self.close_triggers_are_the_cells(object))
    }

    /// `table_code_is`, but the code around the table is that of `Y67CloseSaveErrorBodies.al` (G5): at most one table extension
    /// and one subscriber of OnBeforeModifyEvent, each the cells' guarded raise (`modify_table_extras`).
    fn table_code_with_cell_extras(&self, table: usize, triggers: &[&str]) -> bool {
        let engine = self.engine();
        let t = &engine.program.objects[table];
        let mut names: Vec<String> = t.routines.iter().map(|r| r.name.to_ascii_lowercase()).collect();
        let mut want: Vec<String> = triggers.iter().map(|n| n.to_string()).collect();
        names.sort_unstable();
        want.sort_unstable();
        t.routines.iter().all(|r| r.is_trigger && r.field.is_none()) && names == want && self.modify_table_extras(table)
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
    pub(super) fn trigger_code(r: &ir::Routine) -> Vec<&ir::Stmt> {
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
        (slot.name.eq_ignore_ascii_case("rec") && matches!(slot.ty, RtType::Record(t, _) if t as usize == table))
            .then_some(*f)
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

//! Whether the modify code of a page whose typed row could be saved before an action of another page is code the runner reads
//! completely (`read_page_again.rs` `save_beside_action`, assumption `testpage-row-reread`).
//!
//! The walk follows direct procedure calls and lets through only what `Engine::read_code` lists: assignments, value functions,
//! record reads, row writes of a table with no trigger and no subscriber, a dialog no handler answers, and with no handler bound the
//! static `Report.RunModal(Id)` and `Report.RunRequestPage(Id)` with a constant id in the modify trigger or a procedure it calls
//! (cells RunModalStateCleared, RR_N_O_nowrite). Everything else (an event with a subscriber, Validate or `Insert(true)` that runs
//! a trigger, Codeunit.Run, an interface, a TryFunction, a RecordRef, a report while a subscriber can substitute it, a dialog
//! with a handler bound, any other report run) is not read: nothing is saved before the action, and the edit waits for its next save as in a runner that saves nothing beside the action.

use super::*;
use crate::effects::class_method;
use crate::reports::transaction_world::ReportCall;
use crate::ui::UiKind;
use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::record_op::RecordOp;
use std::collections::HashSet;

/// What the walk found in some code. `Engine::modify_code` keeps it per (object, routine).
#[derive(Clone, Copy)]
pub(crate) struct ModifyCode {
    /// Every statement is one the walk knows.
    read: bool,
    /// It can show a message, a confirmation or a choice.
    dialog: bool,
    /// It can run a report in the measured form.
    report: bool,
}

impl crate::Engine {
    /// The code routine `root` (object, routine) reaches, a report it runs included. Worked out once per routine.
    fn modify_code(&self, root: (usize, usize)) -> ModifyCode {
        if let Some(known) = self.modify_code.lock().expect("modify code lock").get(&root) {
            return *known;
        }
        let mut reports = Vec::new();
        let own = self.read_code(vec![root], &mut reports);
        let of_reports =
            (reports.iter()).flat_map(|&o| (0..self.program.objects[o].routines.len()).map(move |r| (o, r)));
        let mut nested = Vec::new();
        let inside = self.read_code(of_reports.collect(), &mut nested);
        let found = ModifyCode {
            read: own.read && inside.read && nested.is_empty(),
            dialog: own.dialog || inside.dialog,
            report: !reports.is_empty(),
        };
        self.modify_code.lock().expect("modify code lock").insert(root, found);
        found
    }

    /// Reads the routines `next` and those they call. The reports they run go to `reports`.
    fn read_code(&self, mut next: Vec<(usize, usize)>, reports: &mut Vec<usize>) -> ModifyCode {
        let mut found = ModifyCode {
            read: true,
            dialog: false,
            report: false,
        };
        let mut seen: HashSet<(usize, usize)> = next.iter().copied().collect();
        while let Some(at) = next.pop() {
            let blocked = (self.blocked.get(at.0).and_then(|o| o.get(at.1))).is_some_and(Option::is_some);
            let routine = (self.program.objects.get(at.0)).and_then(|o| o.routines.get(at.1));
            let Some(r) =
                routine.filter(|r| !blocked && !self.event_runs_code(at) && !catches_an_error(r.body.stmts()))
            else {
                found.read = false;
                break;
            };
            al_ir::types::for_each_expr_post(r.body.stmts(), &mut |e| match e {
                ir::Expr::Const(_)
                | ir::Expr::Load(_)
                | ir::Expr::Unary(..)
                | ir::Expr::Binary(..)
                | ir::Expr::In(..)
                | ir::Expr::Ternary(..)
                | ir::Expr::Convert(..)
                | ir::Expr::FieldOf(..)
                | ir::Expr::CharAt(..)
                | ir::Expr::IndexOf(..)
                | ir::Expr::BaseInstance
                | ir::Expr::ThisInstance => {}
                ir::Expr::Call {
                    object,
                    routine,
                    try_call: false,
                    ..
                } => {
                    let to = (*object, *routine);
                    let procedure = (self.program.objects.get(to.0))
                        .and_then(|o| o.routines.get(to.1))
                        .is_some_and(|r| !r.is_trigger);
                    found.read &= procedure;
                    if procedure && seen.insert(to) {
                        next.push(to);
                    }
                }
                ir::Expr::Builtin { id, receiver, args, .. } => match (*id, &args[..]) {
                    (ids::REPORT_RUNMODAL_3 | ids::REPORT_RUNREQUESTPAGE_2, [ir::Arg::Value(id)]) => {
                        match self.plain_report(id) {
                            Some(report) => reports.push(report),
                            None => found.read = false,
                        }
                    }
                    _ => match class_method(*id) {
                        ("Dialog", "Message" | "Confirm" | "StrMenu") => found.dialog = true,
                        ("Record", _) => found.read &= self.plain_record_call(*id, receiver.as_deref(), args.len(), at),
                        (class, method) => found.read &= value_function(class, method),
                    },
                },
                _ => found.read = false,
            });
            if !found.read {
                break;
            }
        }
        found
    }

    /// Whether routine `at` is an event some subscriber answers, or may answer.
    fn event_runs_code(&self, at: (usize, usize)) -> bool {
        self.events.publishers.get(&at).is_some_and(|p| {
            let key = (p.object, p.event.clone());
            self.events.missing.contains_key(&key) || self.events.subscribers.get(&key).is_some_and(|s| !s.is_empty())
        })
    }

    /// The report with the constant id `id`, when no reportextension changes it and it declares no TransactionType (the cells' reports).
    fn plain_report(&self, id: &ir::Expr) -> Option<usize> {
        let id = match id {
            ir::Expr::Const(ir::Const::Integer(id)) => u32::try_from(*id).ok()?,
            ir::Expr::Convert(_, inner) => return self.plain_report(inner),
            _ => return None,
        };
        let objects = &self.program.objects;
        let report = (objects.heads().iter()).position(|h| h.kind == ir::ObjKind::Report && h.id == Some(id))?;
        let own = objects[report].report.as_ref()?;
        (own.transaction_type.is_none() && objects.extensions(ir::ObjKind::Report, Some(id)).is_empty())
            .then_some(report)
    }

    /// Whether the record method `id` runs no AL code: a read, or a row write of a table that has none for it.
    fn plain_record_call(&self, id: BuiltinId, receiver: Option<&ir::Arg>, args: usize, at: (usize, usize)) -> bool {
        use RecordOp as Op;
        let Some(op) = RecordOp::from_name(class_method(id).1) else {
            return false;
        };
        let field_triggers = match op {
            Op::Get
            | Op::Find
            | Op::FindFirst
            | Op::FindLast
            | Op::Next
            | Op::IsEmpty
            | Op::Count
            | Op::SetRange
            | Op::SetFilter
            | Op::SetCurrentKey
            | Op::Reset
            | Op::Init
            | Op::TestField
            | Op::FieldNo
            | Op::FieldCaption
            | Op::TableCaption
            | Op::TableName
            | Op::IsTemporary
            | Op::GetFilter
            | Op::GetFilters
            | Op::CalcFields
            | Op::CalcSums
            | Op::TransferFields => return true,
            // With an argument it can lock the rows it reads.
            Op::FindSet => return args == 0,
            Op::Insert | Op::Modify | Op::Delete | Op::DeleteAll => false,
            Op::Validate => true,
            _ => return false,
        };
        let Some(ir::Arg::Ref(place) | ir::Arg::Value(ir::Expr::Load(place))) = receiver else {
            return false;
        };
        let Some(RtType::Record(table, _)) = self.place_ty(place, at) else {
            return false;
        };
        let table = *table as usize;
        let has_trigger = |t: usize| {
            let routines = &self.program.objects[t].routines;
            routines
                .iter()
                .any(|r| r.is_trigger && r.field.is_some() == field_triggers)
        };
        self.events.subscribers_of(table).is_empty()
            && !self.events.missing.keys().any(|(publisher, _)| *publisher == table)
            && !has_trigger(table)
            && !(crate::table_facts::extensions_of(&self.program, table).iter()).any(|&t| has_trigger(t))
    }
}

/// Whether `method` of `class` only works out a value or changes its own receiver, or raises the error it is given.
fn value_function(class: &str, method: &str) -> bool {
    match class {
        "Text" | "Label" | "List" | "Dictionary" | "TextBuilder" | "Enum" | "Guid" => true,
        "Dialog" => method == "Error",
        "Database" => method == "CompanyName" || method == "UserId",
        "System" => matches!(
            method,
            "Abs"
                | "ArrayLen"
                | "CalcDate"
                | "Clear"
                | "CreateDateTime"
                | "CreateGuid"
                | "CurrentDateTime"
                | "Format"
                | "IsNullGuid"
                | "Power"
                | "Round"
                | "TextConstText"
                | "Time"
                | "Today"
                | "TranslatedText"
                | "WorkDate"
        ),
        _ => false,
    }
}

/// Whether `body` has an `asserterror`.
fn catches_an_error(body: &[ir::Stmt]) -> bool {
    body.iter().any(|s| match s {
        ir::Stmt::AssertError(_) => true,
        ir::Stmt::If(_, a, b) => catches_an_error(a) || catches_an_error(b),
        ir::Stmt::While(_, b)
        | ir::Stmt::Repeat(b, _)
        | ir::Stmt::For { body: b, .. }
        | ir::Stmt::Foreach { body: b, .. } => catches_an_error(b),
        ir::Stmt::Case {
            branches, otherwise, ..
        } => branches.iter().any(|(_, b)| catches_an_error(b)) || catches_an_error(otherwise),
        _ => false,
    })
}

impl Session {
    /// Whether the runner reads the modify code of `page` completely (module header): its OnModifyRecord, the table's modify
    /// triggers, those of their extensions, the subscribers of their modify events, and the database trigger subscribers of every app
    /// but Microsoft's, which ran in every cell.
    pub(super) fn modify_code_read(&self, page: &St) -> bool {
        let engine = self.engine();
        let object = page.borrow().object as usize;
        let table = self.page_rec(page).borrow().table as usize;
        let shown = page_of(&engine, page);
        let own = (shown.triggers.iter()).filter_map(|(n, r)| (n == "onmodifyrecord").then_some((object, *r)));
        let extended = (shown.ext_triggers.iter()).filter_map(|(n, e, r)| (n == "onmodifyrecord").then_some((*e, *r)));
        let mut roots: Vec<(usize, usize)> = own.chain(extended).collect();
        for t in std::iter::once(table).chain(
            crate::table_facts::extensions_of(&engine.program, table)
                .iter()
                .copied(),
        ) {
            let routines = engine.program.objects[t].routines.iter().enumerate();
            roots.extend(routines.filter(|(_, r)| is_modify_trigger(r)).map(|(i, _)| (t, i)));
        }
        let triggers = roots.len();
        for (publisher, event) in [
            (object, "onmodifyrecordevent"),
            (table, "onbeforemodifyevent"),
            (table, "onaftermodifyevent"),
        ] {
            let subscribers = engine.events.subscribers.get(&(publisher, event.to_string()));
            roots.extend(subscribers.into_iter().flatten().map(|s| (s.object, s.routine)));
        }
        let database = engine.events.subscribers_of(engine.events.global_key).iter().copied();
        roots.extend(database.filter(|(o, _)| !self.of_microsoft_app(engine.program.objects[*o].app)));
        let answered = |kinds: &[UiKind]| kinds.iter().any(|k| self.has_ui_handler(*k));
        // A lock of the test before the action stops the report run, which no cell has.
        let no_report_handler = !answered(&[UiKind::RequestPage, UiKind::Report]) && !self.tx.open.locks.any();
        let no_dialog_handler = !answered(&[UiKind::Message, UiKind::Confirm, UiKind::StrMenu]);
        let as_named = !self.report_may_be_substituted();
        roots.into_iter().enumerate().all(|(i, root)| {
            let code = engine.modify_code(root);
            // No cell runs a report in a subscriber.
            code.read
                && (!code.dialog || no_dialog_handler)
                && (!code.report || no_report_handler && as_named && i < triggers)
        })
    }

    /// Whether a subscriber can put another report in the place of the one the code names: then the report read is not the
    /// report that runs. Microsoft's subscriber of `SubstituteReport` (ReportManagement) ran in every cell, and only raises
    /// its own event.
    fn report_may_be_substituted(&self) -> bool {
        let engine = self.engine();
        let events = &engine.events;
        let platform = (crate::events::REPORTING_TRIGGERS, "substitutereport".to_string());
        let management = ("reportmanagement".to_string(), "onaftersubstitutereport".to_string());
        let can_run = |object: usize, manual: bool| {
            !self.of_microsoft_app(engine.program.objects[object].app) && (!manual || self.is_bound_object(object))
        };
        events.missing.contains_key(&platform)
            || (events.subscribers.get(&platform).into_iter().flatten()).any(|s| can_run(s.object, s.manual))
            || (events.unraised.get(&management).into_iter().flatten()).any(|u| can_run(u.object, u.manual))
    }

    /// Whether a report start in the save before an action goes on. `modify_code_read` let only these starts through.
    pub(crate) fn report_held_beside_action(&self, call: ReportCall) -> bool {
        self.pages.beside_action && matches!(call, ReportCall::RequestPage | ReportCall::StaticRunModal)
    }
}

/// Whether `r` is OnModify of a table, or a modify trigger of a table extension.
pub(super) fn is_modify_trigger(r: &ir::Routine) -> bool {
    r.is_trigger
        && r.field.is_none()
        && ["onbeforemodify", "onmodify", "onaftermodify"]
            .iter()
            .any(|n| r.name.eq_ignore_ascii_case(n))
}

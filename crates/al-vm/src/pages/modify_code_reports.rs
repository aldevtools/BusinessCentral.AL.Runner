//! The report runs in the modify code of a page whose typed row is saved before an action of another page (`read_page_again.rs`
//! `save_beside_action`, assumption `testpage-row-reread`). `report_held_beside_action` decides each report start from the frames
//! that reached it, with no handler bound for the page or the report unless said:
//! - in the modify trigger or a procedure it calls: static `Report.RunModal(Id)` and `Report.RunRequestPage(Id)` (cells
//!   RunModalStateCleared, RR_N_O_nowrite);
//! - behind a Codeunit.Run: any report run (cells RunInCuAlways, RunModalInCuAlways, VarRunInCuCleared, RunArgsInCuCleared,
//!   VarRunModalInCuCleared, VarRequestPageInCuCleared);
//! - behind a Codeunit.Run with a handler bound: static `Report.Run(Id)` and `Report.RunModal(Id)`, answered by a request page
//!   handler that invokes Cancel or by a report handler (cells RunModalInCuRequestHandled, RunInCuRequestHandled,
//!   RunModalInCuReportHandled, RunInCuReportHandled). Any other answer is refused: it is known only after the handler ran.
//!
//! Every other way (an event subscriber, another trigger such as Validate or `Insert(true)`, a database trigger, a handler) stops the
//! save at the report, and the edit waits for its next save, as in a runner that saves nothing beside the action.
//! `modify_code_reports_measured` answers from the code alone what it can see, so that such modify code runs once.

use super::*;
use crate::reports::transaction_world::ReportCall;
use crate::ui::UiKind;
use al_builtins::builtin_id::ids;
use std::collections::HashSet;

/// The report runs some code can reach. `Engine::modify_report_runs` keeps them per (object, routine).
#[derive(Clone, Copy, Default)]
pub(crate) struct ReportRuns {
    /// `Report.RunModal(Id)` or `Report.RunRequestPage(Id)`.
    measured: bool,
    /// A static `Report.Run`, a run of a report variable, or a static RunModal or RunRequestPage with more arguments.
    other: bool,
}

/// The save before an action of another page that runs now.
#[derive(Clone, Copy)]
pub(crate) struct BesideAction {
    /// The frames and the TryFunction depth when the save started: the modify code runs above them.
    frames: usize,
    try_depth: usize,
    /// A report run with a handler bound was let through.
    handled: bool,
    /// Its handler did something no cell has: refused when the save returns.
    pub(super) unmeasured_answer: bool,
}

impl crate::Engine {
    /// The report runs routine `root` (object, routine) and the code it calls can reach. Worked out once per routine.
    fn report_runs(&self, root: (usize, usize)) -> ReportRuns {
        if let Some(known) = self.modify_report_runs.lock().expect("report runs lock").get(&root) {
            return *known;
        }
        let mut found = ReportRuns::default();
        let (mut seen, mut next) = (HashSet::from([root]), vec![root]);
        while let Some((object, routine)) = next.pop() {
            let Some(r) = self.program.objects.get(object).and_then(|o| o.routines.get(routine)) else {
                continue;
            };
            al_ir::types::for_each_expr_post(r.body.stmts(), &mut |e| {
                let targets = match e {
                    ir::Expr::Call { object, routine, .. } => &[(*object, *routine)][..],
                    ir::Expr::InterfaceCall { targets, .. } => targets,
                    ir::Expr::Builtin { id, args, .. } => {
                        match *id {
                            ids::REPORT_RUNMODAL_3 | ids::REPORT_RUNREQUESTPAGE_2 if args.len() == 1 => {
                                found.measured = true
                            }
                            ids::REPORT_RUN_1
                            | ids::REPORT_RUN_3
                            | ids::REPORT_RUNMODAL_1
                            | ids::REPORT_RUNMODAL_3
                            | ids::REPORT_RUNREQUESTPAGE_1
                            | ids::REPORT_RUNREQUESTPAGE_2 => found.other = true,
                            _ => {}
                        }
                        &[]
                    }
                    _ => &[],
                };
                next.extend(targets.iter().filter(|t| seen.insert(**t)));
            });
        }
        self.modify_report_runs
            .lock()
            .expect("report runs lock")
            .insert(root, found);
        found
    }
}

impl Session {
    /// Whether the save of `page` can reach no report run but the measured ones: its OnModifyRecord, the table's modify triggers, those of
    /// their extensions, and the subscribers of their modify events.
    pub(super) fn modify_code_reports_measured(&self, page: &St) -> bool {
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
        // The direct calls in the cells ran with no handler bound for the page or the report.
        let no_handler = !self.has_ui_handler(UiKind::RequestPage) && !self.has_ui_handler(UiKind::Report);
        roots.into_iter().enumerate().all(|(i, root)| {
            let runs = engine.report_runs(root);
            // No cell runs a report in a subscriber.
            !runs.other && (!runs.measured || no_handler && i < triggers)
        })
    }

    pub(super) fn beside_action(&self) -> BesideAction {
        BesideAction {
            frames: self.frames.len(),
            try_depth: self.tx.try_depth,
            handled: false,
            unmeasured_answer: false,
        }
    }

    /// Whether a report start in the save before an action goes on: the one rule of the module header. `object` is the report.
    pub(crate) fn report_held_beside_action(&mut self, object: u32, call: ReportCall) -> bool {
        let Some(beside) = self.pages.beside_action else {
            return false;
        };
        if self.tx.try_depth != beside.try_depth {
            return false;
        }
        let mut behind_run = false;
        let running = self.frames.iter().zip(&self.call_stack).skip(beside.frames);
        for (depth, (&at, frame)) in running.enumerate() {
            if frame.event || frame.subscriber {
                return false;
            }
            let r = &self.engine.program.objects[at].routines[frame.routine];
            let named = |name: &str| r.name.eq_ignore_ascii_case(name);
            if depth == 0 {
                // The save's own trigger.
                if !(r.is_trigger && (named("onmodifyrecord") || is_modify_trigger(r))) {
                    return false;
                }
            } else if r.is_trigger {
                if !named("onrun") {
                    return false;
                }
                behind_run = true;
            } else if r.attributes.iter().any(|a| UiKind::from_attribute(&a.name).is_some()) {
                return false;
            }
        }
        let handler =
            self.has_page_handler(UiKind::RequestPage, object) || self.has_page_handler(UiKind::Report, object);
        let held = match (behind_run, handler) {
            (true, false) => true,
            (true, true) => matches!(call, ReportCall::StaticRun | ReportCall::StaticRunModal),
            (false, false) => matches!(call, ReportCall::RequestPage | ReportCall::StaticRunModal),
            (false, true) => false,
        };
        if held && handler {
            self.pages.beside_action = Some(BesideAction {
                handled: true,
                ..beside
            });
        }
        held
    }

    /// The handler of a report run returned: `measured` for a request page closed by Cancel and for a report handler that ran
    /// through. One that wrote a row is not measured either.
    pub(crate) fn note_report_handler_answer(&mut self, measured: bool) {
        let wrote = self.store.has_uncommitted();
        if let Some(beside) = self.pages.beside_action.as_mut() {
            beside.unmeasured_answer |= beside.handled && (!measured || wrote);
        }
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

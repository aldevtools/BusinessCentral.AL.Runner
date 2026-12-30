//! The report runs the modify code of a page can reach, for the save of a typed row before an action of another page
//! (`read_page_again.rs` `measured_modify_code`). The cells of assumption `testpage-row-reread` measure `Report.RunModal(Id)` and
//! `Report.RunRequestPage(Id)` with no handler bound for the page or the report. Code that can reach another report run with a request
//! page is not saved there: the edit waits for its next save, so the modify code runs once. The answer comes from the code alone,
//! before anything runs. Code the walk does not see (a `Codeunit.Run`, a global or database trigger subscriber) is decided as it
//! runs: any report start is held there too, static or of a variable (cells RunInCuAlways, RunModalInCuAlways,
//! VarRunInCuCleared, RunArgsInCuCleared, VarRunModalInCuCleared, VarRequestPageInCuCleared), and with a handler bound the handler is
//! called and the save goes on (cells RunModalInCuRequestHandled, RunInCuRequestHandled, RunModalInCuReportHandled,
//! RunInCuReportHandled).

use super::*;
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
        for (publisher, event) in [
            (object, "onmodifyrecordevent"),
            (table, "onbeforemodifyevent"),
            (table, "onaftermodifyevent"),
        ] {
            let subscribers = engine.events.subscribers.get(&(publisher, event.to_string()));
            roots.extend(subscribers.into_iter().flatten().map(|s| (s.object, s.routine)));
        }
        use crate::ui::UiKind::{Report, RequestPage};
        // The direct calls in the cells ran with no handler bound for the page or the report.
        let no_handler = !self.has_ui_handler(RequestPage) && !self.has_ui_handler(Report);
        roots.into_iter().all(|root| {
            let runs = engine.report_runs(root);
            !runs.other && (!runs.measured || no_handler)
        })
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

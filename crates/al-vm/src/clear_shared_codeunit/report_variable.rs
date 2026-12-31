//! What `ClearAll()` does with a report variable of a store it resets ([`Session::report_gets_new_instance`], called by
//! `Session::reset`): a new instance for the measured uses, main's answer (the instance kept) for every other, and a
//! refusal while a method or a trigger of that report runs. [`measured_use`] names the measured report methods;
//! `reports/excel_sheets.rs` `report_call` records a variable that had any other one.

use super::*;
use al_builtins::builtin_id::ids;

/// Whether the call `id` with `args` on a report variable is a use of it the reset is measured after: `SetTableView`,
/// `UseRequestPage(false)` and `Run()` (open corpus pull request 2845, ClearAllReportVarTests.al
/// Single_Rows_SetTableView_NewReport :55, Single_Rows_UseRequestPage_NewReport :61, Single_Rows_Run_NewReport :67). A
/// procedure of the report is no such call, and is measured too (Single_Rows_Procedure_NewReport :49).
pub(crate) fn measured_use(id: al_ir::BuiltinId, args: &[Value]) -> bool {
    match id {
        ids::REPORT_SETTABLEVIEW_1 | ids::REPORT_RUN_1 => true,
        ids::REPORT_USEREQUESTPAGE_1 => matches!(args.first(), Some(Value::Boolean(false))),
        _ => false,
    }
}

/// Whether a global of type `t` is a report, or an array of reports.
pub(super) fn is_report(program: &al_ir::Program, t: &RtType) -> bool {
    match t {
        RtType::Codeunit(c) => program.objects[*c as usize].kind == al_ir::ObjKind::Report,
        RtType::Array(_, e) => is_report(program, e),
        _ => false,
    }
}

/// The report instances `v` is or holds.
fn reports_of(v: &Value, out: &mut Vec<Rc<RefCell<Instance>>>) {
    match v {
        Value::Codeunit(n) => out.push(n.clone()),
        Value::Array(items) => items.borrow().iter().for_each(|e| reports_of(e, out)),
        _ => {}
    }
}

fn holds_temporary_record(v: &Value) -> bool {
    match v {
        Value::Record(r) => r.borrow().temporary,
        Value::Array(items) => items.borrow().iter().any(holds_temporary_record),
        _ => false,
    }
}

impl Session {
    /// Whether `ClearAll()` gives the report global that holds `old` a new instance, like a page variable: its globals,
    /// view, temporary rows and bindings are gone, and a record outside that shared its temporary table keeps the rows
    /// (open corpus pull request 2845, ClearAllReportVarTests.al Single_Rows_Procedure_NewReport :49,
    /// Array_Rows_Procedure_NewReport :152, Single_Rows_Shared_OutsideKeepsRows :252, Single_Rows_Bound_SubscriberGone
    /// :399; ClearAllVariableTests.al ReportUsed :71, ClearAllWalkReportTests.al ArrayProcedure :159). `false` keeps the
    /// instance: a variable that had an unmeasured report method ([`measured_use`]), or an array of a store with rows that
    /// another variable holds too (`shared_rows_store`; one report there is measured, TwoGlobals_Procedure_NewReport
    /// :587). While a method or a trigger of the report runs, Business Central crashes when that report reads its temporary
    /// record again (ClearAll() in OnPreReport crashes it without such a read): a report that declares one is refused.
    pub(super) fn report_gets_new_instance(&self, old: &Value, shared_rows_store: bool) -> Result<bool, Signal> {
        let mut reports = Vec::new();
        reports_of(old, &mut reports);
        let mut measured = !(shared_rows_store && matches!(old, Value::Array(_)));
        for n in &reports {
            let inst = n.borrow();
            let parts = || std::iter::once(n).chain(inst.exts.iter().map(|(_, e)| e));
            let runs = parts().any(|p| self.call_stack.iter().any(|f| std::ptr::eq(f.instance, Rc::as_ptr(p))));
            if runs {
                if parts().any(|p| p.borrow().globals.iter().any(holds_temporary_record)) {
                    return Err(Signal::unsupported(
                        "ClearAll while a method or a trigger of a report with a temporary record runs, for the store \
                         that holds that report variable: Business Central crashes when the report reads the record",
                    ));
                }
                measured = false;
            }
            measured &= !(self.report.unmeasured_use.iter()).any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, n)));
        }
        Ok(measured)
    }
}

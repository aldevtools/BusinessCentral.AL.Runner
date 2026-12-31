//! What `ClearAll()` does with a report variable of a store it resets ([`Session::report_gets_new_instance`], called by
//! `Session::reset`): a new instance for the measured uses, main's answer (the instance kept) for every other. While a
//! method of that report runs, its temporary records are refused from their next use ([`Session::dropped_record_use`]);
//! in a report trigger the `ClearAll()` itself is refused. [`measured_use`] names the measured report methods;
//! `reports/excel_sheets.rs` `report_call` records a variable that had any other one.

use super::*;
use al_builtins::builtin_id::ids;
use al_builtins::value::RecordState;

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

/// The temporary records `v` is or holds.
fn temporary_records(v: &Value, out: &mut Vec<Rc<RefCell<RecordState>>>) {
    match v {
        Value::Record(r) if r.borrow().temporary => out.push(r.clone()),
        Value::Array(items) => items.borrow().iter().for_each(|e| temporary_records(e, out)),
        _ => {}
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
    /// :587). While a method of the report runs, its instance is kept and it goes on (CTRVRunning Method Tests
    /// Single_Rows_Running_OldInstanceGoesOn :496), but Business Central crashes when it uses its temporary record again:
    /// those records are marked for [`Session::dropped_record_use`]. ClearAll() in OnPreReport crashes it without such a
    /// use, so in a report trigger it is refused here (measured with the same corpus pull request, not assertable in AL).
    pub(super) fn report_gets_new_instance(&mut self, old: &Value, shared_rows_store: bool) -> Result<bool, Signal> {
        let mut reports = Vec::new();
        reports_of(old, &mut reports);
        let mut measured = !(shared_rows_store && matches!(old, Value::Array(_)));
        for n in &reports {
            let inst = n.borrow();
            let parts = || std::iter::once(n).chain(inst.exts.iter().map(|(_, e)| e));
            // The outermost running call on the report or an extension of it.
            let running = (self.call_stack.iter()).find(|f| parts().any(|p| std::ptr::eq(f.instance, Rc::as_ptr(p))));
            if let Some(serial) = running.map(|f| f.serial) {
                let mut records = Vec::new();
                for p in parts() {
                    p.borrow()
                        .globals
                        .iter()
                        .for_each(|g| temporary_records(g, &mut records));
                }
                if !records.is_empty() && self.report.report_trigger.is_some() {
                    return Err(Signal::unsupported(
                        "ClearAll while a trigger of a report with a temporary record runs, for the store that holds \
                         that report variable: Business Central crashes",
                    ));
                }
                let marked = records.iter().map(|r| (serial, Rc::downgrade(r)));
                self.report.dropped_temp_records.extend(marked);
                measured = false;
            }
            measured &= !(self.report.unmeasured_use.iter()).any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, n)));
        }
        Ok(measured)
    }

    /// Refuses a record method on a temporary record [`Session::report_gets_new_instance`] marked, as the record or as an
    /// argument, while the call that was running then still runs. A read or write of a field alone is not measured and
    /// keeps main's answer.
    pub(crate) fn dropped_record_use(&self, rec: &Rc<RefCell<RecordState>>, args: &[Value]) -> Result<(), Signal> {
        let used = |r: &Rc<RefCell<RecordState>>| {
            (self.report.dropped_temp_records.iter()).any(|(serial, w)| {
                std::ptr::eq(w.as_ptr(), Rc::as_ptr(r)) && self.call_stack.iter().any(|f| f.serial == *serial)
            })
        };
        if used(rec) || args.iter().any(|a| matches!(a, Value::Record(r) if used(r))) {
            return Err(Signal::unsupported(
                "use of a temporary record of a report that was running when ClearAll reset the store that holds that \
                 report variable: Business Central crashes",
            ));
        }
        Ok(())
    }
}

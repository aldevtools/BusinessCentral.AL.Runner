//! Execute on a report under lowered permissions, where a report declares `InherentPermissions = X`: `Report.Run(Id)`,
//! `Report.RunModal(Id)` and `Report.SaveAs(Id, '', Xml, OutStream)` of a report with an RDLC layout, a dataset and no request
//! page. Measured by corpus PR 2075 (`corpus-pr2075:"LT RI Report Execute"`, BC 27.5, 28.5, 29.0) under
//! `SetExactPermissionSet` of one set (assumption `report-inherent-permissions-execute`). Every other start of such a report
//! is refused where the Execute denial would be raised (`permission_gate_execute_decided`); a report without the property
//! keeps the denial.

use super::*;
use crate::permissions::Verdict;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Born;

/// The shape of the probe's reports: an RDLC layout, a dataset, no request page.
fn measured_report(report: &ir::Report) -> bool {
    report.layout == ir::ReportLayout::Rdlc && !report.processing_only && report.use_request_page == Some(false)
}

impl Session {
    /// The report declares `InherentPermissions = X` (alone or with `InherentEntitlements = X`; the Entitlements property
    /// grants nothing and is not read).
    pub(crate) fn report_declares_inherent_x(&self, object: usize) -> bool {
        matches!(crate::platform::table_inherent(&self.engine, object), Some(Ok(l)) if l == [0, 0, 0, 0, 1])
    }

    /// The one assigned set of the session grants no Execute on the report, and the report's `InherentPermissions = X`
    /// grants it (corpus-pr2075:"LT RI Report Execute"/Report_Run_ExactSetWithoutExecute, ap_run and ab_run). The calls of
    /// the report's own triggers are not checked again (OnPreReport ran in those cells), so the instance is marked unchecked.
    fn grant_execute_by_inherent_x(&mut self, inst: &Inst, object: usize) -> bool {
        let granted = self.permission_roles.len() == 1
            && self.report_declares_inherent_x(object)
            && matches!(self.execute_verdict(object), Verdict::Deny { .. });
        if granted {
            assume(Assumption::ReportInherentPermissionsExecute);
            inst.borrow_mut().born = Born(false);
        }
        granted
    }

    /// ADR-062 stage 3: Execute on a report made under restricted permissions (corpus:"LT Y24 Perm Execute" tdonly_report_run).
    /// `static_by_id`: the call is `Report.Run(Id)` or `Report.RunModal(Id)` with the id alone and no SubstituteReport
    /// number. Of a report of the probe's shape (`measured_report`) with `InherentPermissions = X` it goes on where the one
    /// assigned set grants no Execute; of a report without the property, or with `InherentEntitlements` alone, it raises
    /// the denial (corpus-pr2075:"LT RI Report Execute"/Report_Run_ExactSetWithoutExecute, an_run, ae_run, an_modal, ae_modal).
    pub(super) fn report_run_gate(&mut self, inst: &Inst, schema: &Schema, static_by_id: bool) -> Result<(), Signal> {
        if self.permissions.is_none() || !inst.borrow().born.0 {
            return Ok(());
        }
        if static_by_id && measured_report(schema.report()) && self.grant_execute_by_inherent_x(inst, schema.object) {
            return Ok(());
        }
        self.permission_gate_execute(schema.object)
    }

    /// `Report.SaveAs(Id, '', Xml, OutStream)` of a report with an RDLC layout and a dataset, the result used, under one
    /// assigned set: a report with `InherentPermissions = X` runs where the set grants no Execute on it, and its triggers are
    /// not checked again (corpus-pr2075:"LT RI Report Execute"/Report_Save_ExactSetWithoutExecute, ap_save and ab_save).
    /// `call` is the format, the parameters, the RecordRef and the target of the SaveAs. The denied SaveAs of a report without
    /// the property is not decided here: its OnPreReport call is refused the Execute (`permission_gate_call`), and the call
    /// answers false with the result used, as the probe measured (an_save, ae_save).
    pub(super) fn report_save_gate(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        (format, parameters, record_ref, target): (&str, &str, Option<&Value>, &SaveTarget),
    ) {
        if format == "Xml"
            && parameters.is_empty()
            && record_ref.is_none()
            && matches!(target, SaveTarget::Stream(_))
            && measured_report(schema.report())
            && self.ret_used
            && self.permissions.is_some()
        {
            self.grant_execute_by_inherent_x(inst, schema.object);
        }
    }
}

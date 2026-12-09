//! Execute on a report under lowered permissions, where a report declares `InherentPermissions = X`: `Report.Run(Id)`,
//! `Report.RunModal(Id)` and `Report.SaveAs(Id, '', Xml, OutStream)` of a report with an RDLC layout, a dataset, no request
//! page and no reportextension, whose InherentPermissions is exactly `X`. Measured by corpus PR 2075 (`corpus-pr2075:"LT RI Report Execute"`, BC 27.5, 28.5, 29.0) under
//! `SetExactPermissionSet` of one set (assumption `report-inherent-permissions-execute`). Every other start of such a report
//! is refused where the Execute denial would be raised (`permission_gate_execute_decided`), and so is a report with any other
//! value of the property; every SaveAs start of such a report reaches that check (`report_save_gate`). A report without the property
//! keeps the denial.

use super::*;
use crate::permissions::Verdict;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Born;

/// The shape of the probe's reports: an RDLC layout, a dataset, no request page, no reportextension.
fn measured_report(report: &ir::Report) -> bool {
    report.layout == ir::ReportLayout::Rdlc
        && !report.processing_only
        && report.use_request_page == Some(false)
        && !report.items.is_empty()
        && report.extensions.is_empty()
}

/// What a report's `InherentPermissions` decides for its Execute: this is the one owner of the rule. Only the text `X` is
/// measured (corpus-pr2075:"LT RI Report Execute"); any other value (`x`, `RX`, `R`, `RIMD`) is not.
#[derive(PartialEq)]
pub(crate) enum ReportInherent {
    /// No property, or `InherentEntitlements` alone (an_ and ae_ of the probe): the plain Execute check decides.
    Absent,
    /// `InherentPermissions = X`, alone or with `InherentEntitlements` (ap_ and ab_): granted only for the served starts.
    X,
    /// Any other value: not measured, so every Execute denial on the report refuses.
    Other,
}

impl Session {
    /// The property of the report (`ReportInherent`).
    pub(crate) fn report_inherent(&self, object: usize) -> ReportInherent {
        match crate::platform::inherent_text(&self.engine, object).as_deref() {
            None => ReportInherent::Absent,
            Some("X") => ReportInherent::X,
            Some(_) => ReportInherent::Other,
        }
    }

    /// The one assigned set of the session grants no Execute on the report, and the report's `InherentPermissions = X`
    /// grants it (corpus-pr2075:"LT RI Report Execute"/Report_Run_ExactSetWithoutExecute, ap_run and ab_run). The calls of
    /// the report's own triggers are not checked again (OnPreReport ran in those cells), so the instance is marked unchecked.
    fn grant_execute_by_inherent_x(&mut self, inst: &Inst, object: usize) -> bool {
        let granted = self.permission_roles.len() == 1
            && self.report_inherent(object) == ReportInherent::X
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

    /// Every `Report.SaveAs` start of a report that declares `InherentPermissions`, whatever the value, reaches an Execute
    /// check here, so a start that runs no trigger of the report cannot run silently. The served start (`served`, from
    /// `served_save`) is `Report.SaveAs(Id, '', Xml, OutStream)` of a report of the probe's shape with the result used, under
    /// one assigned set: the report with `InherentPermissions = X` runs where the set grants no Execute on it, and its
    /// triggers are not checked again (corpus-pr2075:"LT RI Report Execute"/Report_Save_ExactSetWithoutExecute, ap_save and
    /// ab_save). A report without the property is not decided here: its OnPreReport call is refused the Execute
    /// (`permission_gate_call`), and the call answers false with the result used, as the probe measured (an_save, ae_save).
    pub(super) fn report_save_gate(&mut self, inst: &Inst, schema: &Schema, served: bool) -> Result<(), Signal> {
        if self.permissions.is_none() || !inst.borrow().born.0 || !self.report_declares_inherent(schema.object) {
            return Ok(());
        }
        if served && measured_report(schema.report()) && self.grant_execute_by_inherent_x(inst, schema.object) {
            return Ok(());
        }
        self.permission_gate_execute(schema.object)
    }

    /// The form of the served SaveAs: an Xml save with no parameters and no RecordRef to a stream.
    pub(super) fn served_save(
        &self,
        format: &str,
        parameters: &str,
        record_ref: Option<&Value>,
        target: &SaveTarget,
    ) -> bool {
        format == "Xml" && parameters.is_empty() && record_ref.is_none() && matches!(target, SaveTarget::Stream(_))
    }

    /// The report declares `InherentPermissions` with any value.
    pub(crate) fn report_declares_inherent(&self, object: usize) -> bool {
        self.report_inherent(object) != ReportInherent::Absent
    }
}

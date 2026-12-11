//! Execute on a report under lowered permissions, where a report declares `InherentPermissions` or `InherentEntitlements`.
//! Served, when no event subscriber is on the call stack (a boundary the probe did not cross) and under an Execute verdict that is
//! known (not `Verdict::Refuse`): `Report.Run(Id)`, `Report.RunModal(Id)` and `Report.SaveAs(Id, '', Xml, OutStream)` with the result used and no
//! SubstituteReport, of a report of the probe's shape (`measured_report`: an RDLC layout, one data item, no request page, no
//! reportextension, OnPreReport its only trigger), whose properties are exactly one of: `InherentPermissions = X` alone or
//! with `InherentEntitlements = X` (Execute is granted, OnPreReport runs), or `InherentEntitlements = X` alone (main's Execute
//! denial: Run and RunModal raise it, SaveAs answers false). Measured by corpus PR 2075 (`corpus-pr2075:"LT RI Report Execute"`,
//! three BC versions) under `SetExactPermissionSet` of one set (assumption `report-inherent-permissions-execute`). Everything
//! else a report declaring either property is started with refuses where an Execute denial would be raised, before any routine
//! of the report runs (`report_start_gate` on every Run and every SaveAs start; `report_denial_refused` at the denial).
//! The checks no start form changes (a subscriber on the stack, an unknown verdict) and the shape check run in `report_admission`
//! before OnInitReport, so a CurrReport.Quit there cannot skip them.
//! A report without either property keeps the denial.

use super::*;
use crate::permissions::Verdict;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Born;

/// The shape of the probe's reports (ReportInherentObjects.al): an RDLC layout, a dataset of one data item with no trigger
/// of its own, no request page, no reportextension, OnPreReport the only trigger (OnInitReport, OnPostReport and
/// OnPreRendering are not measured) and no procedure.
fn measured_report(engine: &crate::Engine, object: usize) -> bool {
    let o = &engine.program.objects[object];
    let Some(report) = o.report.as_ref() else {
        return false;
    };
    let column_routines = report
        .items
        .iter()
        .flat_map(|i| &i.columns)
        .filter(|c| c.routine.is_some())
        .count();
    report.layout == ir::ReportLayout::Rdlc
        && !report.processing_only
        && report.use_request_page == Some(false)
        && !report.has_request_page
        && report.extensions.is_empty()
        && report.on_pre.is_some()
        && report.on_init.is_none()
        && report.on_post.is_none()
        && report.on_pre_rendering.is_none()
        && report.items.len() == 1
        && report
            .items
            .iter()
            .all(|i| i.on_pre.is_none() && i.on_after_get.is_none() && i.on_post.is_none())
        && o.routines.len() == 1 + column_routines
}

/// What a report's two properties decide for its Execute: this is the one owner of the rule. Only the texts `X` are measured
/// (corpus-pr2075:"LT RI Report Execute"); any other value of either property (`x`, `RX`, `R`, `RIMD`) is not.
#[derive(PartialEq)]
pub(crate) enum ReportInherent {
    /// Neither property: the plain Execute check decides.
    Absent,
    /// `InherentEntitlements = X` alone (ae_ of the probe): the plain denial, for the served starts only.
    Entitlements,
    /// `InherentPermissions = X` alone or with `InherentEntitlements = X` (ap_ and ab_): granted for the served starts only.
    X,
    /// Any other value or combination (`InherentPermissions = X` with another `InherentEntitlements`): not measured.
    Other,
}

/// Which kind of start asks: a Run (Run, RunModal, Execute, Print) raises the denial, a SaveAs answers false from the denial of
/// its OnPreReport call (an_save and ae_save of the probe).
#[derive(Clone, Copy, PartialEq)]
pub(super) enum StartKind {
    Run,
    Save,
}

/// How a start of a report was made: the facts `report_start_gate` compares with the probe's calls.
#[derive(Clone, Copy)]
pub(super) struct ReportStart {
    pub kind: StartKind,
    /// `Report.Run(Id)` or `Report.RunModal(Id)` with the id alone, or `Report.SaveAs(Id, '', Xml, OutStream)` with the
    /// result used.
    pub served: bool,
}

impl ReportStart {
    pub(super) fn run(served: bool) -> Self {
        Self {
            kind: StartKind::Run,
            served,
        }
    }

    pub(super) fn save(served: bool) -> Self {
        Self {
            kind: StartKind::Save,
            served,
        }
    }
}

impl Session {
    /// The properties of the report (`ReportInherent`).
    pub(crate) fn report_inherent(&self, object: usize) -> ReportInherent {
        let permissions = crate::platform::inherent_text(&self.engine, object, "InherentPermissions");
        let entitlements = crate::platform::inherent_text(&self.engine, object, "InherentEntitlements");
        match (permissions.as_deref(), entitlements.as_deref()) {
            (None, None) => ReportInherent::Absent,
            (None, Some("X")) => ReportInherent::Entitlements,
            (Some("X"), None | Some("X")) => ReportInherent::X,
            _ => ReportInherent::Other,
        }
    }

    /// The Execute denial on the report refuses instead of raising BC's denial: the report declares a property, and it is not
    /// an `Entitlements` report of the probe's shape. Such a report raises the denial, because every start of it passes
    /// `report_start_gate` before a routine of the report runs, and that gate refuses the starts the probe did not make.
    pub(crate) fn report_denial_refused(&self, object: usize) -> bool {
        match self.report_inherent(object) {
            ReportInherent::Absent => false,
            ReportInherent::Entitlements => !measured_report(&self.engine, object),
            ReportInherent::X | ReportInherent::Other => true,
        }
    }

    /// The one assigned set of the session grants no Execute on the report, and the report's `InherentPermissions = X`
    /// grants it (corpus-pr2075:"LT RI Report Execute"/Report_Run_ExactSetWithoutExecute, ap_run and ab_run). The calls of
    /// the report's own triggers are not checked again (OnPreReport ran in those cells), so the instance is marked unchecked.
    fn grant_execute_by_inherent_x(&mut self, inst: &Inst, object: usize) -> bool {
        let granted = self.permission_roles.len() == 1 && matches!(self.execute_verdict(object), Verdict::Deny { .. });
        if granted {
            assume(Assumption::ReportInherentPermissionsExecute);
            inst.borrow_mut().born = Born(false);
        }
        granted
    }

    /// The start of a Run, RunModal, Execute or Print (`static_by_id`: `Report.Run(Id)` or `Report.RunModal(Id)`, the id alone).
    pub(super) fn report_run_gate(&mut self, inst: &Inst, schema: &Schema, static_by_id: bool) -> Result<(), Signal> {
        self.report_start_gate(inst, schema, ReportStart::run(static_by_id))
    }

    /// The start of a SaveAs (`served`: `Report.SaveAs(Id, '', Xml, OutStream)` with the result used).
    pub(super) fn report_save_gate(&mut self, inst: &Inst, schema: &Schema, served: bool) -> Result<(), Signal> {
        self.report_start_gate(inst, schema, ReportStart::save(served))
    }

    /// A static SaveAs after a SubstituteReport that replaced report id `asked` by `replacement`: refused when either report declares
    /// InherentPermissions or InherentEntitlements, in a session whose permissions a test lowered. A SaveAs resolves the original before
    /// the substitution, so main refuses its property too; which report BC checks is not measured (corpus PR 2075 has no subscriber).
    /// Decided before the replacement runs a trigger, and not through the Execute check of either report, which lets a call of the same
    /// object through (`permission_caller_object`). Run, RunModal, Execute and the ID lookup do not come here: main keeps its answer.
    /// With the runner's shadow permissions the refusal is a diagnostic and the run goes on, as for every other gate (`shadow_unit`).
    pub(super) fn substituted_start_admitted(&mut self, asked: i32, replacement: i32) -> Result<(), Signal> {
        let r = self.substituted_start_decided(asked, replacement);
        self.shadow_unit("substituted start", r)
    }

    fn substituted_start_decided(&self, asked: i32, replacement: i32) -> Result<(), Signal> {
        if self.permissions.is_none() {
            return Ok(());
        }
        for id in [asked, replacement] {
            let Some(object) = report_numbered(&self.engine.program.objects, id) else {
                continue;
            };
            if self.report_inherent(object) != ReportInherent::Absent {
                let name = &self.engine.program.objects.heads()[object].name;
                return Err(Signal::unsupported(format!(
                    "a SubstituteReport start that involves report id {id} {name}, which declares InherentPermissions or InherentEntitlements: the probe measured starts with no substitution only; the test is not run"
                )));
            }
        }
        Ok(())
    }

    /// ADR-062 stage 3: Execute on a report made under restricted permissions (corpus:"LT Y24 Perm Execute" tdonly_report_run),
    /// decided at the start of every Run, RunModal, Execute, Print and SaveAs, before a routine of the report runs. Of a report
    /// that declares neither property it is main's: a Run raises the denial and a SaveAs goes on. Of a report that declares
    /// one, under one assigned set that grants no Execute on it (corpus-pr2075:"LT RI Report Execute"):
    /// - a served start (`ReportStart::served`, no SubstituteReport) of a report of the probe's shape (`measured_report`) with
    ///   `InherentPermissions = X` alone or with `InherentEntitlements = X` goes on, its triggers unchecked
    ///   (Report_Run_ExactSetWithoutExecute, Report_Modal_ExactSetWithoutExecute and Report_Save_ExactSetWithoutExecute: ap_ and ab_);
    /// - a served start of such a report with `InherentEntitlements = X` alone is main's (the Run raises the denial, the
    ///   SaveAs answers false: ae_run, ae_modal, ae_save);
    /// - every start with an event subscriber on the call stack, and every start whose Execute verdict is not known (sets not fully
    ///   composed) refuses, whichever arm, before the verdict is read;
    /// - every other start refuses: another start form, another value of either property, a report outside the probe's
    ///   shape, and a static SaveAs after a SubstituteReport when either the asked-for or the substituted report declares one (`substituted_start_admitted`).
    fn report_start_gate(&mut self, inst: &Inst, schema: &Schema, start: ReportStart) -> Result<(), Signal> {
        if self.permissions.is_none() || !inst.borrow().born.0 {
            return Ok(());
        }
        let object = schema.object;
        let inherent = self.report_inherent(object);
        if inherent == ReportInherent::Absent {
            return self.plain_start(start.kind, object);
        }
        self.admit_declaring(object)?;
        let served = start.served && measured_report(&self.engine, object);
        match inherent {
            ReportInherent::X if served && self.grant_execute_by_inherent_x(inst, object) => Ok(()),
            ReportInherent::Entitlements if served && self.entitlements_start_measured(object) => {
                self.plain_start(start.kind, object)
            }
            _ => self.permission_gate_execute_refusing(object),
        }
    }

    /// What no start form changes, for a report that declares either property: the probe started every report from test code, under a
    /// verdict it could read. A start with an event subscriber on the call stack (whose calls the routine check skips, so a trigger
    /// would run) and a start under a verdict that is not known (`Verdict::Refuse`) are not measured, whatever the arm.
    fn admit_declaring(&mut self, object: usize) -> Result<(), Signal> {
        if self.permission_stack_has_subscriber() {
            let o = &self.engine.program.objects.heads()[object];
            return Err(Signal::unsupported(format!(
                "a start of report id {} {} that declares InherentPermissions or InherentEntitlements, with an event subscriber on the call stack: the probe measured starts from test code only; the test is not run",
                o.id.unwrap_or_default(),
                o.name
            )));
        }
        // The Execute shortcut for the calls an object's own code makes is for routine calls: a start of a report by its own code
        // (a procedure of a variable made before the lowering) is a fresh start the probe did not make.
        if self.permission_caller_object() == Some(object) {
            let o = &self.engine.program.objects.heads()[object];
            return Err(Signal::unsupported(format!(
                "a start of report id {} {} that declares InherentPermissions or InherentEntitlements, made by the report's own code: the probe measured starts from test code only; the test is not run",
                o.id.unwrap_or_default(),
                o.name
            )));
        }
        match self.execute_verdict(object) {
            Verdict::Refuse(why) => Err(Signal::unsupported(why)),
            _ => Ok(()),
        }
    }

    /// The admission of a report before its first trigger, whichever start reaches it (`report_init_by`, before OnInitReport: a
    /// CurrReport.Quit there returns from the start without reaching `report_start_gate`): the checks of every start form, and
    /// the Execute denial of a report outside the probe's shape, which no start form serves (`measured_report` has no OnInitReport).
    pub(super) fn report_admission(&mut self, inst: &Inst, object: usize) -> Result<(), Signal> {
        if self.permissions.is_none() || !inst.borrow().born.0 || self.report_inherent(object) == ReportInherent::Absent
        {
            return Ok(());
        }
        self.admit_declaring(object)?;
        if measured_report(&self.engine, object) {
            return Ok(());
        }
        self.permission_gate_execute_refusing(object)
    }

    /// The measured calls of an `InherentEntitlements = X` start whose verdict is known: one assigned set where the set grants no
    /// Execute (ae_ of the probe assigns one). Where the set grants Execute nothing is decided here.
    fn entitlements_start_measured(&mut self, object: usize) -> bool {
        !matches!(self.execute_verdict(object), Verdict::Deny { .. }) || self.permission_roles.len() == 1
    }

    /// Main's start of a report: a Run raises the Execute denial, a SaveAs goes on (its OnPreReport call is denied).
    fn plain_start(&mut self, kind: StartKind, object: usize) -> Result<(), Signal> {
        match kind {
            StartKind::Run => self.permission_gate_execute(object),
            StartKind::Save => Ok(()),
        }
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
}

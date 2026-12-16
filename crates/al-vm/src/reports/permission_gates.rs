//! Execute on a report under lowered permissions, where a report declares `InherentPermissions` or `InherentEntitlements`.
//! Served, when no event subscriber is on the call stack (a boundary the probe did not cross), under an Execute verdict that is
//! known (not `Verdict::Refuse`) and under one assigned set: `Report.Run(Id)`, `Report.RunModal(Id)` and
//! `Report.SaveAs(Id, '', Xml, OutStream)` with the result used and no SubstituteReport, of a report of the probe's shape
//! (`measured_report`: an RDLC layout, one data item, no request page, no reportextension, OnPreReport its only trigger), whose
//! properties are exactly one of: `InherentPermissions = X` alone or with `InherentEntitlements = X`, or `InherentEntitlements = X`
//! alone. Where the set grants no Execute: the first two run (OnPreReport runs), the third is main's denial (Run and RunModal raise
//! it, SaveAs answers false). Where the set grants Execute (group C): the same three starts run. Measured by corpus PR 2075
//! (`corpus-pr2075:"LT RI Report Execute"`, three BC versions) under `SetExactPermissionSet`; every served start carries the
//! assumption `report-inherent-permissions-execute`. Everything else refuses, before any routine of the report runs: any other start
//! form (`report_start_gate` on every Run and every SaveAs start; `execute_declaring` under a set that grants Execute, whose reason
//! names the start; `report_denial_refused` where a denial would be raised), a start of a report that reads its own schema in its
//! code (`reads_schema_itself`), every use that is no start (a request page alone, `SetTableView`, `ObjectId`, `UseRequestPage`,
//! `Print`, `WordXmlPart`: `not_started_refused`) and a start after a SubstituteReport, all with `declaring_refused`, main's
//! reason, under any session and for any receiver.
//! The checks no start form changes (a subscriber on the stack, a start by the code of a report, an unknown verdict) and the shape
//! check run in `report_admission` before OnInitReport, so a CurrReport.Quit there cannot skip them.
//! In a session no test lowered, a start is served only as a form of the twin cells of corpus PR 2136 (`twin_forms::Twin`) on a report
//! of a kind whose cells ran it (`twin_forms::Kind`, `report_features`), in a test codeunit with `TestPermissions = Disabled`, on the
//! version those cells ran on. Everything else keeps main's refusal (`declaring_refused`).
//! A report without either property keeps the denial.

use super::*;
use crate::permissions::Verdict;
mod report_features;
mod twin_forms;
use crate::state::VariablePhase;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Born;
use twin_forms::Kind;
pub(super) use twin_forms::Twin;

/// The shape of the probe's reports (ReportInherentObjects.al): an RDLC layout, a dataset of one data item with no trigger
/// of its own, no request page, no reportextension, OnPreReport the only trigger (OnInitReport, OnPostReport and
/// OnPreRendering are not measured) and no procedure.
fn measured_report(engine: &crate::Engine, object: usize) -> bool {
    let o = &engine.program.objects[object];
    let Some(report) = o.report.as_ref() else {
        return false;
    };
    let column_routines = (report.items.iter())
        .flat_map(|i| &i.columns)
        .filter(|c| c.routine.is_some())
        .count();
    // The probe's reports state these report properties and no other, and no property of a data item or a column.
    let properties = o.properties.iter().all(|(n, _)| {
        matches!(
            n.to_ascii_lowercase().as_str(),
            "usagecategory"
                | "applicationarea"
                | "defaultrenderinglayout"
                | "userequestpage"
                | "inherentpermissions"
                | "inherententitlements"
        )
    });
    let bare_items = report
        .items
        .iter()
        .all(|i| i.stated_properties.is_empty() && i.columns.iter().all(|c| c.stated_properties.is_empty()));
    report.layout == ir::ReportLayout::Rdlc
        && properties
        && bare_items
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
        // The probe's columns are raw fields (`column(Id; Id)`): every column routine is the read of one field, a source that names
        // anything else (a call of a codeunit) has no field, and the report's other routine is its OnPreReport.
        && o.routines.len() == 1 + column_routines
        && report.items.iter().all(|i| i.columns.iter().all(|c| c.field.is_some() && c.unsupported.is_none()))
        && report.items.iter().all(|i| i.table.is_some_and(|t| is_row_table(engine, t)))
        && report.on_pre.is_some_and(|r| log_insert_only(engine, &o.routines[r]))
}

/// The types of the fields a table declares, in order (the system fields the runner adds, ids from 2000000000 on, left out).
fn declared_types(t: &ir::Table) -> Vec<&al_builtins::value::RtType> {
    t.fields
        .iter()
        .filter(|f| f.id < 2_000_000_000)
        .map(|f| &f.ty)
        .collect()
}

/// The probe's data item table (`RIP Row`: `Id` Integer, `Data` Blob, primary key `Id`) by its fields and key.
fn is_row_table(engine: &crate::Engine, table: usize) -> bool {
    use al_builtins::library_kind::LibraryKind;
    use al_builtins::value::RtType;
    engine.program.objects[table].table.as_ref().is_some_and(|t| {
        matches!(
            declared_types(t).as_slice(),
            [RtType::Integer, RtType::Library(LibraryKind::Blob)]
        ) && t.keys == [vec![0]]
    })
}

/// The probe log table (one field, a Text[50] name, and the primary key on it) by its field and key.
fn is_log_table(engine: &crate::Engine, table: usize) -> bool {
    use al_builtins::value::RtType;
    engine.program.objects[table]
        .table
        .as_ref()
        .is_some_and(|t| matches!(declared_types(t).as_slice(), [RtType::Text(Some(50))]) && t.keys == [vec![0]])
}

/// The OnPreReport of the probe: it assigns a text to the first field of a local record and inserts the record, nothing else
/// (ReportInherentObjects.al, corpus PR 2075). A body that differs in any statement is not the measured cell.
fn log_insert_only(engine: &crate::Engine, routine: &ir::Routine) -> bool {
    use al_builtins::builtin_id::ids;
    use ir::{Expr, Place, Stmt};
    let body: Vec<&Stmt> = routine
        .body
        .stmts()
        .iter()
        .filter(|s| !matches!(s, Stmt::Pos(_)))
        .collect();
    // The one local is the log record of the probe's table, not another table's.
    let log = matches!(
        routine.locals.as_slice(),
        [slot] if matches!(slot.ty, al_builtins::value::RtType::Record(t, false) if is_log_table(engine, t as usize))
    );
    log && matches!(
        body.as_slice(),
        [
            Stmt::Assign(Place::Field(rec, 0), Expr::Convert(_, text)),
            Stmt::Expr(Expr::Builtin { id, receiver: Some(recv), args, ret_used: false }),
        ] if matches!(**rec, Place::Local(0))
            && matches!(**text, Expr::Const(_))
            && *id == ids::RECORD_INSERT_1
            && matches!(**recv, ir::Arg::Ref(Place::Local(0)))
            && args.is_empty()
    )
}

/// Whether a routine of the report or of one of its reportextensions calls a use that is no start on its own report
/// (`CurrReport.ObjectId`, a bare `SetTableView`, `UseRequestPage`, `Print`, `WordXmlPart`, `RunRequestPage`): the bodies are read, so
/// a start never reaches `not_started_refused` in the middle of its run. The nine builtins are refused because they read the report's
/// schema, which main refused for a declaring report. The report's own OnPreReport must also equal the probe's (`log_insert_only`),
/// so no other statement of a served start is unmeasured.
fn reads_schema_itself(engine: &crate::Engine, object: usize) -> bool {
    let Some(report) = engine.program.objects[object].report.as_ref() else {
        return false;
    };
    *report
        .reads_own_schema
        .get_or_init(|| scan_for_schema_reads(engine, object))
}

fn scan_for_schema_reads(engine: &crate::Engine, object: usize) -> bool {
    use al_builtins::builtin_id::ids;
    let mut found = false;
    let extensions = engine.program.objects[object]
        .report
        .iter()
        .flat_map(|r| r.extensions.iter().copied());
    for r in std::iter::once(object)
        .chain(extensions)
        .flat_map(|o| &engine.program.objects[o].routines)
    {
        al_ir::types::for_each_expr_post(r.body.stmts(), &mut |e| {
            found |= matches!(e, ir::Expr::Builtin { id, .. } if [
                ids::REPORT_OBJECTID_1,
                ids::REPORT_SETTABLEVIEW_1,
                ids::REPORT_USEREQUESTPAGE_1,
                ids::REPORT_PRINT_1,
                ids::REPORT_PRINT_2,
                ids::REPORT_WORDXMLPART_1,
                ids::REPORT_WORDXMLPART_2,
                ids::REPORT_RUNREQUESTPAGE_1,
                ids::REPORT_RUNREQUESTPAGE_2,
                ids::REPORT_RDLCLAYOUT_1,
                ids::REPORT_RDLCLAYOUT_2,
                ids::REPORT_WORDLAYOUT_1,
                ids::REPORT_WORDLAYOUT_2,
                ids::REPORT_EXCELLAYOUT_1,
                ids::REPORT_EXCELLAYOUT_2,
                ids::REPORT_DEFAULTLAYOUT_1,
                ids::REPORT_DEFAULTLAYOUT_2,
                ids::REPORT_LAYOUTLISTEXPORTSTREAM_1,
                ids::REPORT_GETSUBSTITUTEREPORTID_1,
                ids::REPORT_LANGUAGE_1,
                ids::REPORT_FORMATREGION_1,
            ].contains(id));
        });
    }
    found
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

/// How a static `Report.Run` or `Report.RunModal` by id was called.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Call {
    /// `Report.Run(Id)` or `Report.RunModal(Id)`, the id alone: the one form a lowered session serves.
    IdAlone,
    /// `Report.Run(Id, false)`: the one form an unlowered session serves (`Twin::RunIdFalse`).
    RunIdFalse,
    /// Any other form; every Execute and Print.
    Other,
}

impl Call {
    /// `Report.Run` or `Report.RunModal` by id: `args` are the call's, `substituted` says a SubstituteReport subscriber chose the report.
    pub(super) fn of_run(modal: bool, args: &[Value], substituted: bool) -> Self {
        match args {
            [_] if !substituted => Call::IdAlone,
            [_, Value::Boolean(false)] if !modal && !substituted => Call::RunIdFalse,
            _ => Call::Other,
        }
    }

    /// The id alone, `Run` or `RunModal`.
    pub(super) fn is_id_alone(self) -> bool {
        self == Call::IdAlone
    }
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
    /// The measured call of an unlowered session this start is, if it is one (`Twin`).
    pub twin: Option<Twin>,
}

impl ReportStart {
    pub(super) fn run(served: bool, twin: Option<Twin>) -> Self {
        Self {
            kind: StartKind::Run,
            served,
            twin,
        }
    }

    pub(super) fn save(served: bool, twin: Option<Twin>) -> Self {
        Self {
            kind: StartKind::Save,
            served,
            twin,
        }
    }
}

impl Session {
    /// The texts of InherentPermissions and InherentEntitlements of a report (the one place both are read).
    fn inherent_texts(&self, object: usize) -> (Option<String>, Option<String>) {
        (
            crate::platform::inherent_text(&self.engine, object, "InherentPermissions"),
            crate::platform::inherent_text(&self.engine, object, "InherentEntitlements"),
        )
    }

    /// The properties of the report (`ReportInherent`).
    pub(crate) fn report_inherent(&self, object: usize) -> ReportInherent {
        let (permissions, entitlements) = self.inherent_texts(object);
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

    /// The start of a Run, RunModal, Execute or Print. Served in a lowered session: the id alone (`Call::IdAlone`). Measured in an
    /// unlowered session: `Report.Run(Id, false)` (`Twin::RunIdFalse`).
    pub(super) fn report_run_gate(&mut self, inst: &Inst, schema: &Schema, how: Call) -> Result<(), Signal> {
        let twin = (how == Call::RunIdFalse).then_some(Twin::RunIdFalse);
        self.report_start_gate(inst, schema, ReportStart::run(how.is_id_alone(), twin))
    }

    /// `report_init` of a static Run or RunModal. A declaring report in an unlowered session is passed through the start gate first (the
    /// features, the version, the assumption), so a `CurrReport.Quit` of a local procedure in its OnInitReport cannot return success past
    /// the gate, and the trigger runs only for a start a cell measured.
    pub(super) fn report_init_admitted(&mut self, inst: &Inst, schema: &Schema, how: Call) -> Result<bool, Signal> {
        if self.report_inherent(schema.object) != ReportInherent::Absent && !self.report_restricted() {
            self.report_run_gate(inst, schema, how)?;
            return self.report_init_with(inst, true);
        }
        self.report_init_with(inst, false)
    }

    /// `report_init` of a static SaveAs, whose start gate has passed (`report_start_gate`).
    pub(super) fn report_init_gated(&mut self, inst: &Inst) -> Result<bool, Signal> {
        self.report_init_with(inst, true)
    }

    /// `report_init`; `admitted`: the start gate of a declaring report has passed for this static start (so its trigger may run, a
    /// Quit in it included). The flag is set around the trigger only.
    fn report_init_with(&mut self, inst: &Inst, admitted: bool) -> Result<bool, Signal> {
        if admitted {
            self.report.admitted_twin = Some(inst.borrow().object as usize);
        }
        let quit = self.report_init(inst);
        self.report.admitted_twin = None;
        quit
    }

    /// The start of a variable `Run` or `RunModal`: the schema of `inst`, after the start gate of a declaring report (a variable run
    /// has no `report_run`). A report without either property is main's. Served only as `Twin::VariableRun`: the `Run()` of a
    /// variable whose `UseRequestPage(false)` followed a procedure of the report (`VariablePhase::Ready`), once.
    pub(super) fn report_variable_run_schema(&mut self, inst: &Inst, modal: bool) -> Result<Schema, Signal> {
        let schema = self.report_schema(inst)?;
        if self.report_inherent(schema.object) != ReportInherent::Absent {
            let ready = !modal && self.variable_phase(inst) == Some(VariablePhase::Ready);
            let twin = ready.then_some(Twin::VariableRun);
            self.report_start_gate(inst, &schema, ReportStart::run(false, twin))?;
            self.set_variable_phase(inst, VariablePhase::Started);
        }
        Ok(schema)
    }

    /// The phase a served variable start of `inst` is in.
    fn variable_phase(&self, inst: &Inst) -> Option<VariablePhase> {
        let phases = &self.report.variable_phases;
        phases
            .iter()
            .find(|(w, _)| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
            .map(|&(_, p)| p)
    }

    fn forget_variable_phase(&mut self, inst: &Inst) {
        let phases = &mut self.report.variable_phases;
        phases.retain(|(w, _)| w.upgrade().is_some_and(|i| !Rc::ptr_eq(&i, inst)));
    }

    fn set_variable_phase(&mut self, inst: &Inst, phase: VariablePhase) {
        self.forget_variable_phase(inst);
        self.report.variable_phases.push((Rc::downgrade(inst), phase));
    }

    /// The variable holds a new instance after its `Run` (`report_fresh_instance`): a start it was served keeps its mark, so a second
    /// start of the variable is not served.
    pub(super) fn variable_continues(&mut self, old: &Inst, fresh: &Inst) {
        if let Some(phase) = self.variable_phase(old) {
            self.set_variable_phase(fresh, phase);
        }
    }

    /// A procedure of the report ran on the variable: a `UseRequestPage(false)` before it no longer directly precedes the `Run()`.
    pub(super) fn variable_procedure_ran(&mut self, inst: &Inst) {
        if self.variable_phase(inst) == Some(VariablePhase::Ready) {
            self.forget_variable_phase(inst);
        }
    }

    /// The start of a SaveAs: `by_id` is `Report.SaveAs(Id, ...)`. Served in a lowered session: `Report.SaveAs(Id, '', Xml, OutStream)`
    /// with the result used. Measured in an unlowered session: the same, static, to a stream, with the result used (`Twin::SaveXml`),
    /// with a RecordRef (`Twin::SaveXmlRef`) or with a RecordRef and the result dropped (`Twin::SaveXmlRefDropped`).
    pub(super) fn report_save_start(
        &self,
        by_id: bool,
        result_used: bool,
        format: &str,
        parameters: &str,
        record_ref: Option<&Value>,
        target: &SaveTarget,
    ) -> ReportStart {
        let plain_xml = by_id && format == "Xml" && parameters.is_empty() && matches!(target, SaveTarget::Stream(_));
        let twin = match (plain_xml, result_used, record_ref.is_some()) {
            (true, true, false) => Some(Twin::SaveXml),
            (true, true, true) => Some(Twin::SaveXmlRef),
            (true, false, true) => Some(Twin::SaveXmlRefDropped),
            _ => None,
        };
        ReportStart::save(plain_xml && result_used && record_ref.is_none(), twin)
    }

    /// The report a SubstituteReport subscriber set for the static call on `n` (`new`; -1 or `n` itself: none), refused as
    /// `substituted_start_refused` says for every run mode but ParametersOnly (1); a SaveAs (4) also names the original.
    pub(super) fn substituted_choice(&self, n: i32, new: i32, run_mode: i32) -> Result<Option<Value>, Signal> {
        if new == -1 || new == n {
            return Ok(None);
        }
        if run_mode != 1 {
            self.substituted_start_refused((run_mode == 4).then_some(n), new)?;
        }
        Ok(Some(Value::Integer(new)))
    }

    /// A start after a SubstituteReport that selected another report keeps main's answer, whichever start (Run, RunModal, Execute,
    /// RunRequestPage, SaveAs) and whatever the session: a report that declares InherentPermissions or InherentEntitlements is
    /// refused with the reason of its schema on main. Not served in this PR (corpus PR 2136 measured Run, RunModal and Execute; a
    /// follow-up serves them). `original` is the report a SaveAs resolved before the substitution; Run, RunModal, Execute and
    /// RunRequestPage never resolve it. When both properties are declared the reason names the first in source order, as on main.
    pub(super) fn substituted_start_refused(&self, original: Option<i32>, replacement: i32) -> Result<(), Signal> {
        for id in original.into_iter().chain([replacement]) {
            if let Some(object) = report_numbered(&self.engine.program.objects, id) {
                self.declaring_refused(object)?;
            }
        }
        Ok(())
    }

    /// Main's refusal of the schema of a report that declares either property (`Report "X": report property ... is not supported yet`):
    /// the answer of every use of it that this PR does not serve (a use that is no start, a start after a SubstituteReport, a start
    /// of a report that reads its own schema), under any session. When both properties are declared the reason names the first in source order, as on main.
    pub(super) fn declaring_refused(&self, object: usize) -> Result<(), Signal> {
        if self.report_inherent(object) == ReportInherent::Absent {
            return Ok(());
        }
        let name = &self.engine.program.objects.heads()[object].name;
        let property = crate::platform::first_inherent_property(&self.engine, object).unwrap_or_default();
        Err(Signal::unsupported(format!(
            "Report \"{name}\": report property {property} is not supported yet"
        )))
    }

    /// Whether the session's permissions are lowered now. A declaring report is classified by this state, not by the stamp of the
    /// variable (`Born`): a variable made before `SetExactPermissionSet` meets the same gate as a fresh one.
    fn report_restricted(&self) -> bool {
        self.permissions.is_some()
    }

    /// A use that is no start (a getter, `SetTableView`, `UseRequestPage`, `Print`, `WordXmlPart`, `RunRequestPage`) of a report that
    /// declares either property is refused with main's text, in any session and for any receiver, before anything of it is noted or
    /// assumed: no probe measured one. The start gate refuses a start whose report reads its own schema this way (`reads_schema_itself`),
    /// so a served start never reaches this refusal in the middle of its run.
    fn not_started_refused(&self, inst: &Inst, twin: Option<Twin>) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        if self.report_restricted() {
            return self.declaring_refused(object);
        }
        self.twin_served(object, twin)
    }

    /// What an unlowered session does with a declaring report: a call of the twin cells (`Twin`) goes on as on the twin, under the
    /// assumption; every other call, and a report that is not of the twin cells' shape, keeps main's refusal. A report without either
    /// property is main's. The cells ran in a test codeunit with `TestPermissions = Disabled`, in each of the three letters.
    pub(super) fn twin_served(&self, object: usize, twin: Option<Twin>) -> Result<(), Signal> {
        // `X` alone, `E` alone or both with the text `X`: the three reports of every cell.
        if !matches!(
            self.report_inherent(object),
            ReportInherent::X | ReportInherent::Entitlements
        ) {
            return self.declaring_refused(object);
        }
        // A report is served only when every feature it has is one a cell measured, and only for the starts of those cells
        // (`report_features`).
        let Some(report) = self.engine.program.objects[object].report.as_ref() else {
            return self.declaring_refused(object);
        };
        let Ok(starts) = report_features::covered(&self.engine, object) else {
            return self.declaring_refused(object);
        };
        let kind = Kind::of(starts, report.processing_only, report.items.is_empty());
        let s1 = report_features::s1_shape(&self.engine.program.objects[object], report);
        let measured = twin.is_some_and(|t| kind.serves(t, s1));
        // The cells ran on BC 29: 27 and 28 keep main's refusal, a later major inherits them (flagged, read last).
        let target = self.engine.target.as_ref();
        let version =
            || al_builtins::assumptions::measured_in(target, al_version::report_inherent_twins_measured(target));
        if measured && self.test_permissions_disabled() && version() {
            assume(Assumption::ReportInherentPermissionsExecute);
            return Ok(());
        }
        self.declaring_refused(object)
    }

    /// The schema for `SetTableView`, `ObjectId` or `UseRequestPage` (`id`) on `inst`, `running` being the report whose code runs. The
    /// one use served is `UseRequestPage(false)` on a variable from outside the report, after a procedure of the report ran on it and
    /// before its first start (`Twin::VariableUseRequestPageFalse`); it makes the variable ready for its `Run()`.
    pub(super) fn report_getter_schema(
        &mut self,
        inst: &Inst,
        running: &Inst,
        id: al_ir::BuiltinId,
        args: &[Value],
    ) -> Result<Schema, Signal> {
        use al_builtins::builtin_id::ids;
        let prepared = (self.report.prepared.iter()).any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)));
        let step = id == ids::REPORT_USEREQUESTPAGE_1
            && matches!(args, [Value::Boolean(false)])
            && !Rc::ptr_eq(inst, running)
            && prepared
            && self.variable_phase(inst).is_none();
        let schema = self.report_schema_not_started(inst, step.then_some(Twin::VariableUseRequestPageFalse))?;
        if step && self.report_inherent(schema.object) != ReportInherent::Absent {
            self.set_variable_phase(inst, VariablePhase::Ready);
        }
        Ok(schema)
    }

    /// The schema of `inst`'s report for a use that is no start (`not_started_refused`). The starts the gate serves use `report_schema`.
    pub(super) fn report_schema_not_started(&self, inst: &Inst, twin: Option<Twin>) -> Result<Schema, Signal> {
        self.not_started_refused(inst, twin)?;
        self.report_schema(inst)
    }

    /// The report of a static call that is no start (`Print`, `WordXmlPart`, `RunRequestPage`): found as `report_by_number` finds it,
    /// then refused as `not_started_refused` says, so a step main takes before it (SubstituteReport, SetupPrinters) comes first.
    pub(super) fn report_by_number_not_started(
        &mut self,
        id: al_ir::BuiltinId,
        arg: Option<&Value>,
    ) -> Result<(Inst, Schema), Signal> {
        let found = self.report_by_number(id, arg)?;
        self.not_started_refused(&found.0, None)?;
        Ok(found)
    }

    /// The getters of a variable that read no schema of a report that declares either property (the layout getters, `DefaultLayout`,
    /// `LayoutListExportStream`, `Language`, `FormatRegion`): refused with main's text in any session, no cell measured one. The static
    /// forms by id (the layout readers, `DefaultLayout(Id)`, `GetSubstituteReportId`) read no schema on main and answer for a declaring
    /// report as for any: main's answer, whatever the session, nothing refused or marked. `CurrReport` (no receiver) is the report whose
    /// code runs: a served start reads none of these (`reads_schema_itself`).
    pub(super) fn layout_use_refused(&self, id: al_ir::BuiltinId, receiver: &Option<Value>) -> Result<(), Signal> {
        use al_builtins::builtin_id::ids;
        let variable_getter = [
            ids::REPORT_DEFAULTLAYOUT_1,
            ids::REPORT_RDLCLAYOUT_1,
            ids::REPORT_WORDLAYOUT_1,
            ids::REPORT_EXCELLAYOUT_1,
            ids::REPORT_LANGUAGE_1,
            ids::REPORT_FORMATREGION_1,
            ids::REPORT_LAYOUTLISTEXPORTSTREAM_1,
        ]
        .contains(&id);
        match receiver {
            Some(Value::Codeunit(inst)) if variable_getter => self.declaring_refused(inst.borrow().object as usize),
            _ => Ok(()),
        }
    }

    /// `raise_substitute_report` of an Xml SaveAs that goes on with the report a subscriber set: refused as `substituted_start_refused`.
    pub(super) fn raise_substitute_save(&mut self, schema: &Schema, xml: Value) -> Result<Option<i32>, Signal> {
        let original = self.object_id_of(schema.object as u32)? as i32;
        let new = self.raise_substitute_report(schema, xml)?;
        if let Some(n) = new {
            self.substituted_start_refused(Some(original), n)?;
        }
        Ok(new)
    }

    /// ADR-062 stage 3: Execute on a report made under restricted permissions (corpus:"LT Y24 Perm Execute" tdonly_report_run),
    /// decided at the start of every Run, RunModal, Execute, Print and SaveAs, before a routine of the report runs. Of a report
    /// that declares neither property it is main's: a Run raises the denial and a SaveAs goes on. Of a report that declares
    /// one, under one assigned set (corpus-pr2075:"LT RI Report Execute"; a set that grants Execute serves the same three starts,
    /// group C, and refuses every other form with its own reason, `execute_declaring`):
    /// - a served start (`ReportStart::served`, no SubstituteReport) of a report of the probe's shape (`measured_report`) with
    ///   `InherentPermissions = X` alone or with `InherentEntitlements = X` goes on, its triggers unchecked
    ///   (Report_Run_ExactSetWithoutExecute, Report_Modal_ExactSetWithoutExecute and Report_Save_ExactSetWithoutExecute: ap_ and ab_);
    /// - a served start of such a report with `InherentEntitlements = X` alone is main's (the Run raises the denial, the
    ///   SaveAs answers false: ae_run, ae_modal, ae_save);
    /// - every start with an event subscriber on the call stack, and every start whose Execute verdict is not known (sets not fully
    ///   composed) refuses, whichever arm, before the verdict is read;
    /// - every other start refuses: another start form, another value of either property, a report outside the probe's
    ///   shape, and a start after a SubstituteReport that selected another report is refused for a declaring report (`substituted_start_refused`).
    pub(super) fn report_start_gate(&mut self, inst: &Inst, schema: &Schema, start: ReportStart) -> Result<(), Signal> {
        let object = schema.object;
        let inherent = self.report_inherent(object);
        // A report that reads its own schema in its code (`ObjectId`, `SetTableView`, ...) is refused here, as main refuses it, before
        // anything of it runs or is noted: its start is no shape the probe measured.
        if inherent != ReportInherent::Absent && reads_schema_itself(&self.engine, object) {
            return self.declaring_refused(object);
        }
        if inherent == ReportInherent::Absent {
            // A report without either property keeps main's stamp test: a variable made before the lowering is unchecked.
            return if self.report_restricted() && inst.borrow().born.0 {
                self.plain_start(start.kind, object)
            } else {
                Ok(())
            };
        }
        if !self.report_restricted() {
            self.start_context_refused(object)?;
            return self.twin_served(object, start.twin);
        }
        self.admit_declaring(object)?;
        let served = start.served && measured_report(&self.engine, object);
        match inherent {
            ReportInherent::X if served && self.grant_execute_by_inherent_x(inst, object) => Ok(()),
            ReportInherent::Entitlements if served && self.permission_roles.len() == 1 => {
                assume(Assumption::ReportInherentPermissionsExecute);
                self.plain_start(start.kind, object)
            }
            _ => {
                let group_c = served
                    && self.permission_roles.len() == 1
                    && matches!(inherent, ReportInherent::X | ReportInherent::Entitlements);
                self.execute_declaring(object, group_c)
            }
        }
    }

    /// What no start form changes, for a report that declares either property, in any session: the probe started every report from test
    /// code. A start with an event subscriber on the call stack (whose calls the routine check skips, so a trigger would run) and a start
    /// by the code of a report, its own or another's, anywhere on the stack (a procedure of a variable, a trigger, a helper codeunit
    /// they call) are not measured. The Execute shortcut for the calls an object's own code makes is for routine calls: such a start
    /// is a fresh start.
    fn start_context_refused(&self, object: usize) -> Result<(), Signal> {
        let objects = &self.engine.program.objects;
        let refuse = |by: &str| {
            let o = &objects.heads()[object];
            Err(Signal::unsupported(format!(
                "a start of report id {} {} that declares InherentPermissions or InherentEntitlements, {by}: the probe measured starts from test code only; the test is not run",
                o.id.unwrap_or_default(),
                o.name
            )))
        };
        if self.permission_stack_has_subscriber() {
            return refuse("with an event subscriber on the call stack");
        }
        let by_report = (self.frames.iter().copied())
            .chain(self.permission_caller_object())
            .any(|f| objects[f].is_kind(ir::ObjKind::Report));
        if by_report {
            return refuse("made by the code of a report");
        }
        Ok(())
    }

    /// The lowered arm's admission: the start context, and a verdict that is known (`Verdict::Refuse` is not measured, whatever the arm).
    fn admit_declaring(&mut self, object: usize) -> Result<(), Signal> {
        self.start_context_refused(object)?;
        match self.execute_verdict(object) {
            Verdict::Refuse(why) => Err(Signal::unsupported(why)),
            _ => Ok(()),
        }
    }

    /// The admission of a report at its first use (`report_init_by`), before OnInitReport if it has one. A report without that trigger is
    /// admitted only for a procedure's first use (the one start that runs code of the report with no gate after it) and in an unlowered
    /// session (a lowered one decides at the start gate, which a report without the trigger always reaches).
    pub(super) fn report_admission_at(
        &mut self,
        object: usize,
        start: crate::state::ReportStart,
        has_init: bool,
    ) -> Result<(), Signal> {
        if !has_init && (self.report_restricted() || start != crate::state::ReportStart::FirstUse) {
            return Ok(());
        }
        self.report_admission(object)
    }

    /// The admission of a report before its first trigger, whichever start reaches it (`report_init_by`, before OnInitReport: a
    /// CurrReport.Quit there returns from the start without reaching `report_start_gate`). Lowered session: the checks of every
    /// start form, and the Execute denial of a report outside the probe's shape, which no start form serves (`measured_report` has no
    /// OnInitReport). Unlowered session: the twin cells' reports have no OnInitReport (`ReportInherentTwins.al`), so the OnInitReport of
    /// a declaring report that a start reaches (`ReportStart::Init`, not the first use by a procedure call) is main's refusal,
    /// before the trigger runs and before any assumption is recorded, so a CurrReport.Quit there cannot return past the gate.
    pub(super) fn report_admission(&mut self, object: usize) -> Result<(), Signal> {
        if self.report_inherent(object) == ReportInherent::Absent {
            return Ok(());
        }
        if !self.report_restricted() {
            // The trigger runs only for a start the gate has admitted. A static start was admitted by `report_init_admitted`. Any
            // other start (a variable's first use, which is the Run, SaveAs, getter or procedure that follows) passes the gate
            // here, as `Twin::FirstUse`, with the same mark.
            if self.report.admitted_twin == Some(object) {
                return Ok(());
            }
            if reads_schema_itself(&self.engine, object) {
                return self.declaring_refused(object);
            }
            self.start_context_refused(object)?;
            return self.twin_served(object, Some(Twin::FirstUse));
        }
        self.admit_declaring(object)?;
        if measured_report(&self.engine, object) {
            return Ok(());
        }
        self.execute_declaring(object, false)
    }

    /// The Execute check of a report that declares either property, refusing where the verdict is not BC's. `measured`: a start of
    /// group C of corpus PR 2075 (Run, RunModal, Xml SaveAs with the result used, the probe's shape, one assigned set); under a set that
    /// grants Execute any other start refuses, as main refuses every such report. A start it lets through runs a report that main
    /// refuses, so it carries the entry (not under the
    /// runner's shadow set, where a refusal is a note and the run is the unrestricted one).
    fn execute_declaring(&mut self, object: usize, measured: bool) -> Result<(), Signal> {
        self.permission_gate_execute_refusing(object)?;
        if !measured {
            return self.permission_gate_execute_unmeasured(object);
        }
        if !self.shadow_active {
            assume(Assumption::ReportInherentPermissionsExecute);
        }
        Ok(())
    }

    /// Main's start of a report: a Run raises the Execute denial, a SaveAs goes on (its OnPreReport call is denied).
    fn plain_start(&mut self, kind: StartKind, object: usize) -> Result<(), Signal> {
        match kind {
            StartKind::Run => self.permission_gate_execute(object),
            StartKind::Save => Ok(()),
        }
    }
}

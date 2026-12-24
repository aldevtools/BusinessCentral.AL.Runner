//! Starts of a report that declares `InherentPermissions` or `InherentEntitlements`. Everything else about such a report keeps main's
//! refusal (`declaring_refused`); `Session::report_schema` refuses every use that is no start, so only the starts below read the schema
//! through `report_schema_started`, after their gate.
//! - Lowered session, one assigned set (`SetExactPermissionSet`), test codeunit with `TestPermissions = Disabled`: `Report.Run(Id)`, `Report.RunModal(Id)` and `Report.SaveAs(Id, '', Xml,
//!   OutStream)` with the result used, of the 2075 report (`measured_report`), from test code with no subscriber on the stack
//!   (`corpus-pr2075:"LT RI Report Execute"`).
//! - Unlowered session: the start forms of the twin cells on a report of a kind whose cells ran them (`twin_forms`, `report_features`),
//!   in a test codeunit with `TestPermissions = Disabled`, on the newest supported major (corpus PR 2136); BC 27 and 28 keep main's
//!   refusal there. The lowered arm above serves on every supported major. Round 10 (`"LT RIT Twin10 Tests"`) widened the item
//!   structures, the request pages and the dropped result of an RDLC report, the ProcessingOnly report without an item, the first use of a
//!   variable by a procedure and the RecordRef's state. The method attribute of cell 28 is refused (`MethodState::Attribute`). The bodies of the
//!   triggers and procedures are not read except OnInitReport (`init_body`: empty or the logging call of the cells): an unlowered session has no permission check (the entry's third clause).
//!
//! Every served start carries the assumption `report-inherent-permissions-execute`. The checks no start form changes run in
//! `report_admission`, before OnInitReport, so a `CurrReport.Quit` there cannot skip them.

use super::*;
use crate::permissions::Verdict;
mod init_body;
mod report_features;
mod twin_forms;
use crate::state::VariablePhase;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Born;
use twin_forms::Kind;
pub(super) use twin_forms::Twin;

/// The 2075 report: RDLC, one item over `RIP Row`, no request page, OnPreReport (a log insert) its only trigger, no procedure, and only the
/// report properties of ReportInherentObjects.al (none on an item or column).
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
        && super::excel_sheets::extensions_of(&engine.program.objects, object).next().is_none()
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
        && report.items.iter().all(|i| i.table.is_some_and(|t| is_row_table(engine, t)) && !report_features::temporary_table(engine, i))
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

/// OnPreReport of the 2075 report: assigns a text to the first field of a local log record and inserts it, nothing else (no `with`
/// either: the lowering drops its record expression, `ir::Routine::has_with`). The text fits the field, so the assignment raises nothing;
/// that the insert runs no other code is `log_insert_heard`'s part.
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
    log && !routine.has_with
        && matches!(
            body.as_slice(),
            [
                Stmt::Assign(Place::Field(rec, 0), Expr::Convert(_, text)),
                Stmt::Expr(Expr::Builtin { id, receiver: Some(recv), args, ret_used: false }),
            ] if matches!(**rec, Place::Local(0))
                && matches!(&**text, Expr::Const(ir::Const::Text(t)) if t.encode_utf16().count() <= 50)
                && *id == ids::RECORD_INSERT_1
                && matches!(**recv, ir::Arg::Ref(Place::Local(0)))
                && args.is_empty()
        )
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
    /// `report_by_number` of a start (static Execute, SaveAs): see `report_schema_started`.
    pub(super) fn report_start_by_number(
        &mut self,
        id: al_ir::BuiltinId,
        arg: Option<&Value>,
    ) -> Result<(Inst, Schema), Signal> {
        self.report_of_run(id, arg, 0, true)
    }

    /// The texts of InherentPermissions and InherentEntitlements of a report (the one place both are read).
    fn inherent_texts(&self, object: usize) -> (Option<String>, Option<String>) {
        (
            crate::platform::inherent_text(&self.engine, object, "InherentPermissions"),
            crate::platform::inherent_text(&self.engine, object, "InherentEntitlements"),
        )
    }

    /// The refusals of a Report method on a variable that come before it runs: a declaring report's (below), and a variable that kept a
    /// `CurrReport.Quit` of its OnInitReport.
    pub(super) fn refuse_variable_method(
        &self,
        id: al_ir::BuiltinId,
        receiver: &Option<Value>,
        running: &Inst,
    ) -> Result<(), Signal> {
        self.refuse_declaring_variable_use(id, receiver, running)?;
        self.refuse_method_after_kept_quit(id, receiver)?;
        self.admit_variable_method(id, receiver)
    }

    /// Every builtin on a variable of a report that declares either property is refused with main's text, except the starts (`Run`,
    /// `RunModal`, which read their gate) and `UseRequestPage`, whose one served step reads its own. Main refused a routine with such
    /// a variable at lowering, so no builtin on it ran. The running report's own `CurrReport` is no variable. A routine that only
    /// declares or passes the variable, or calls its procedures, runs.
    fn refuse_declaring_variable_use(
        &self,
        id: al_ir::BuiltinId,
        receiver: &Option<Value>,
        running: &Inst,
    ) -> Result<(), Signal> {
        let Some(Value::Codeunit(inst)) = receiver else {
            return Ok(());
        };
        if Rc::ptr_eq(inst, running)
            || matches!(
                id,
                ids::REPORT_RUN_1 | ids::REPORT_RUNMODAL_1 | ids::REPORT_USEREQUESTPAGE_1
            )
        {
            return Ok(());
        }
        self.declaring_refused(inst.borrow().object as usize)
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

    /// Whether the Execute denial of the report refuses instead of raising: it declares a property and is no `Entitlements` report of the
    /// 2075 shape. Its starts pass `report_start_gate`, which refuses what the probe did not make.
    pub(crate) fn report_denial_refused(&self, object: usize) -> bool {
        match self.report_inherent(object) {
            ReportInherent::Absent => false,
            ReportInherent::Entitlements => !measured_report(&self.engine, object),
            ReportInherent::X | ReportInherent::Other => true,
        }
    }

    /// One assigned set without Execute, and `InherentPermissions = X` grants it (ap_run, ab_run of
    /// corpus-pr2075:"LT RI Report Execute"/Report_Run_ExactSetWithoutExecute); the report's own triggers are not checked again.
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

    /// `report_init` of a static start: a declaring report in an unlowered session passes the start gate first, so the trigger (and a
    /// `CurrReport.Quit` in it) runs only for a start a cell measured.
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

    /// `report_init`; `admitted`: the start gate has passed for this static start (set around the trigger only).
    fn report_init_with(&mut self, inst: &Inst, admitted: bool) -> Result<bool, Signal> {
        if admitted {
            self.report.admitted_twin = Some(inst.borrow().object as usize);
        }
        let quit = self.report_init(inst);
        self.report.admitted_twin = None;
        quit
    }

    /// The start of a variable `Run` or `RunModal`: served only as `Twin::VariableRun`, the `Run()` after a procedure and
    /// `UseRequestPage(false)` (`VariablePhase::Ready`), once.
    pub(super) fn report_variable_run_schema(&mut self, inst: &Inst, modal: bool) -> Result<Schema, Signal> {
        let schema = self.report_schema_started(inst)?;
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

    /// The variable holds a new instance after its `Run`: it keeps its phase, so a second start is not served.
    pub(super) fn variable_continues(&mut self, old: &Inst, fresh: &Inst) {
        if let Some(phase) = self.variable_phase(old) {
            self.set_variable_phase(fresh, phase);
        }
    }

    /// A procedure ran on the variable: a `UseRequestPage(false)` before it no longer directly precedes the `Run()`.
    pub(super) fn variable_procedure_ran(&mut self, inst: &Inst) {
        if self.variable_phase(inst) == Some(VariablePhase::Ready) {
            self.forget_variable_phase(inst);
        }
    }

    /// The start of a SaveAs. Lowered: `Report.SaveAs(Id, '', Xml, OutStream)`, result used. Unlowered: the same, static, to a stream:
    /// `Twin::SaveXml` (no RecordRef, result used), `SaveXmlDropped` (no RecordRef, result dropped, an RDLC report with an OnPreReport
    /// only), `SaveXmlRef` (with a RecordRef), `SaveXmlRefDropped` (RecordRef, result dropped).
    pub(super) fn report_save_start(
        &self,
        by_id: bool,
        result_used: bool,
        format: &str,
        parameters: &str,
        ref_of_item: Option<bool>,
        target: &SaveTarget,
    ) -> ReportStart {
        let plain_xml = by_id && format == "Xml" && parameters.is_empty() && matches!(target, SaveTarget::Stream(_));
        let twin = match (plain_xml, result_used, ref_of_item) {
            (true, true, None) => Some(Twin::SaveXml),
            (true, false, None) => Some(Twin::SaveXmlDropped),
            (true, true, Some(true)) => Some(Twin::SaveXmlRef),
            (true, false, Some(true)) => Some(Twin::SaveXmlRefDropped),
            _ => None,
        };
        ReportStart::save(plain_xml && result_used && ref_of_item.is_none(), twin)
    }

    /// Whether a SaveAs's RecordRef is of the table of a data item of the report: `None` without a RecordRef. The cells' RecordRef is the
    /// table of the report's data item.
    pub(super) fn ref_of_item(schema: &Schema, record_ref: Option<&Value>) -> Option<bool> {
        let v = record_ref?;
        Some(match v {
            Value::Library(_, h) => match &*h.borrow() {
                al_builtins::value::LibraryValue::RecordRef(rec) => {
                    let rec = rec.borrow();
                    // The RecordRef of the cells: a stored table's, no company, no marks, the table's own keys, ascending or descending
                    // as a whole (G5_21 :2813-:2933: a filter, the second key, descending, the last row; the others no state at all).
                    let plain = !rec.temporary
                        && rec.company.is_none()
                        && rec.marks.is_empty()
                        && !rec.marked_only
                        && rec.adhoc.is_none()
                        && rec.filter_group == 0
                        && rec.field_descending == 0
                        // The defaults of every fact the G5_21 cells did not vary.
                        && !rec.change_company_called
                        && !rec.crm
                        && rec.read_isolation.assigned() == 0
                        && rec.security_filtering == 0
                        && rec.auto_calc.is_empty()
                        && rec.load.list.request().is_none();
                    // A temporary item's table is no cell's RecordRef (R8's is the first item's).
                    plain
                        && (schema.report().items.iter())
                            .any(|i| i.table == Some(rec.table as usize) && !report_features::states_temporary(i))
                }
                _ => false,
            },
            _ => false,
        })
    }

    /// The report a SubstituteReport subscriber set for the static call on `n` (`new`; -1 or `n` itself: none), refused as
    /// `substituted_start_refused` says for every run mode but ParametersOnly (1); a SaveAs (4) also names the original.
    pub(super) fn substituted_choice(&self, n: i32, new: i32, run_mode: i32) -> Result<Option<Value>, Signal> {
        // A subscriber that leaves the id changes nothing of a served start: the Base Application's own subscriber to SubstituteReport
        // (codeunit "Report Management", it only raises OnAfterSubstituteReport) is bound in every session, so every cell ran with one;
        // a test app's that logs or assigns the id it was given was measured too (corpus PR 2136 round 9, ReportInherentTwins.al :14021-:14111).
        // What a subscriber reads from its RecordRef argument is not measured: this runtime passes an empty one.
        if new == -1 || new == n {
            return Ok(None);
        }
        if run_mode != 1 {
            self.substituted_start_refused((run_mode == 4).then_some(n), new)?;
        }
        Ok(Some(Value::Integer(new)))
    }

    /// A start after a SubstituteReport that selected another report keeps main's answer for a declaring report, whichever start and
    /// session (corpus PR 2136 measured it; a follow-up serves it). `original`: the report a SaveAs resolved before the substitution.
    pub(super) fn substituted_start_refused(&self, original: Option<i32>, replacement: i32) -> Result<(), Signal> {
        for id in original.into_iter().chain([replacement]) {
            if let Some(object) = report_numbered(&self.engine.program.objects, id) {
                self.declaring_refused(object)?;
            }
        }
        Ok(())
    }

    /// Main's refusal of a report that declares either property (`Report "X": report property ... is not supported yet`; the first in
    /// source order, as on main): the answer of every use this PR does not serve.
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

    /// The sites where the runner assigns or clears a permission set (`PermissionTestHelper`: `AddEffectivePermissionSet`, the constructor,
    /// `Clear` and `Dispose`, which "Permissions Mock" and "Library - Lower Permissions" reach) call this: a set assigned or cleared while a
    /// declaring report is on the stack is no cell's (X, E and B equal N in every Twin10 cell, none of which changes a set from a body), so
    /// it is refused, whatever code on the stack changes it.
    pub(crate) fn report_changes_sets_refused(&self) -> Result<(), Signal> {
        match self.frames.iter().find_map(|&o| self.declaring_report_of(o)) {
            Some(report) => Err(Signal::unsupported(format!(
                "Report \"{}\": a permission set is changed while the report runs, which no cell measured",
                self.engine.program.objects.heads()[report].name
            ))),
            None => Ok(()),
        }
    }

    /// The declaring report whose code `object` is: the report itself, or a reportextension of it. Another object kind with either
    /// property (a codeunit, a table, a page) is no report: main runs it, a set it changes included (`permission_writes.rs`,
    /// `ObjectAndIndirectInherentPermissions`).
    fn declaring_report_of(&self, object: usize) -> Option<usize> {
        let head = &self.engine.program.objects.heads()[object];
        let report = match head.kind {
            ir::ObjKind::Report => object,
            ir::ObjKind::ReportExtension => head.report_ext_base?,
            _ => return None,
        };
        (self.report_inherent(report) != ReportInherent::Absent).then_some(report)
    }

    /// Whether the session's permissions are lowered now (not the `Born` stamp of the variable). The runner's shadow set is not a
    /// lowering: no cell ran under it.
    fn report_restricted(&self) -> bool {
        self.permissions.is_some() && !self.shadow_active
    }

    /// Unlowered session: the twin call `twin` goes on as on the twin, under the assumption, when the letter is `X` or `E`, every feature of
    /// the report is measured (`report_features`), a cell ran this form on this kind (`Kind::serves`), the test codeunit has
    /// `TestPermissions = Disabled` and the version is measured. Anything else is main's refusal.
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
        let Ok(covered) = report_features::covered(&self.engine, object) else {
            return self.declaring_refused(object);
        };
        let kind = Kind::of(covered.starts, report.processing_only, report.items.is_empty());
        let pre = report.on_pre.is_some();
        // The test method's own TestPermissions: the property alone (every cell but 28) or the attribute of cell 28 (two shapes).
        let measured = twin.is_some_and(|t| {
            kind.serves(t, pre)
                && covered.serves(t)
                // Cell 28 (the method attribute): BC's answer differs by host (No on a local Windows BC 29.0 container, Yes on the Linux CI
                // container), so the shape is not measurable: refused, not served.
                && self.test_method_permissions_disabled()
        });
        // The unlowered cells ran on BC 29: there 27 and 28 keep main's refusal, a later major inherits them (flagged, read last). The
        // lowered arm serves on every supported version (the probe of PR 2075 measured each).
        let target = self.engine.target.as_ref();
        let version =
            || al_builtins::assumptions::measured_in(target, al_version::report_inherent_twins_measured(target));
        if measured && version() {
            assume(Assumption::ReportInherentPermissionsExecute);
            return Ok(());
        }
        self.declaring_refused(object)
    }

    /// The schema for `SetTableView`, `ObjectId` or `UseRequestPage` (`id`) on `inst`, `running` being the report whose code runs. The
    /// one use served is `UseRequestPage(false)` on a variable from outside the report, after a procedure of the report ran on it and
    /// before its first start (`Twin::VariableUseRequestPageFalse`); it makes the variable ready for its `Run()`.
    /// Every other use goes to `report_schema`, which refuses a declaring report with main's text: `UseRequestPage(true)`, the getter
    /// form `UseRequestPage()`, a call with no procedure before it, a second call, `SetTableView`, `ObjectId`.
    pub(super) fn report_getter_schema(
        &mut self,
        inst: &Inst,
        running: &Inst,
        id: al_ir::BuiltinId,
        args: &[Value],
    ) -> Result<Schema, Signal> {
        use al_builtins::builtin_id::ids;
        let object = inst.borrow().object as usize;
        let prepared = (self.report.prepared.iter()).any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)));
        let step = id == ids::REPORT_USEREQUESTPAGE_1
            && matches!(args, [Value::Boolean(false)])
            && !Rc::ptr_eq(inst, running)
            && prepared
            && self.variable_phase(inst).is_none();
        if !step || self.report_restricted() || self.report_inherent(object) == ReportInherent::Absent {
            return self.report_schema(inst);
        }
        self.start_context_refused(object)?;
        self.twin_served(object, Some(Twin::VariableUseRequestPageFalse))?;
        self.set_variable_phase(inst, VariablePhase::Ready);
        self.report_schema_started(inst)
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

    /// The Execute check of a start (ADR-062 stage 3; corpus:"LT Y24 Perm Execute" tdonly_report_run), before a routine of the report runs.
    /// A report with neither property: main's (a Run raises the denial, a SaveAs goes on). A declaring report, unlowered: `twin_served`.
    /// Lowered, one assigned set (corpus-pr2075:"LT RI Report Execute"): a served start of the 2075 report goes on, its triggers unchecked
    /// (ap_, ab_ with `X`; ae_ with `E` alone raises the denial in a Run and answers false in a SaveAs); every other start refuses, and so
    /// does every start with a subscriber on the stack, an unknown verdict or a SubstituteReport that chose another report.
    pub(super) fn report_start_gate(&mut self, inst: &Inst, schema: &Schema, start: ReportStart) -> Result<(), Signal> {
        let object = schema.object;
        let inherent = self.report_inherent(object);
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
        let served = start.served && self.measured_lowered(object);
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

    /// What no start form changes, in any session: the probe started every report from test code, so a start with an event subscriber on
    /// the call stack, or by the code of a report anywhere on it, is refused.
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

    /// The 2075 report under a lowered session of a test codeunit with `TestPermissions = Disabled`, as every cell of corpus PR 2075 ran
    /// (`corpus-pr2075:"LT RI Report Execute"`, `TestPermissions = Disabled`).
    fn measured_lowered(&self, object: usize) -> bool {
        measured_report(&self.engine, object)
            && !self.log_insert_heard(object)
            && self.test_method_permissions_disabled()
    }

    /// Whether the log insert of a `measured_report` can run other code: a subscriber to an event of the log table, or the global insert
    /// trigger of the table, unless it is known to be off (the cells' `Log.DeleteAll()` before the start asks for it, corpus PR 2075,
    /// ReportInherentExecute.al:254). No cell had either.
    fn log_insert_heard(&self, object: usize) -> bool {
        use al_builtins::value::RtType;
        let o = &self.engine.program.objects[object];
        let pre = o.report.as_ref().and_then(|r| r.on_pre);
        let log = pre.and_then(|r| match o.routines[r].locals.first().map(|l| &l.ty) {
            Some(&RtType::Record(t, _)) => Some(t as usize),
            _ => None,
        });
        let schema = log.and_then(|t| self.engine.tables.get(t).and_then(Option::as_ref));
        !schema.is_some_and(|t| {
            !self.engine.events.any_subscriber_of(t.object as usize)
                && self.global_known_off(t, crate::globaltriggers::GlobalOp::Insert)
        })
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
        routine: Option<usize>,
    ) -> Result<(), Signal> {
        if !has_init && (self.report_restricted() || start != crate::state::ReportStart::FirstUse) {
            return Ok(());
        }
        self.report_admission(object, routine)
    }

    /// The first use of a variable of a declaring report by a procedure, as cells 13 to 18 ran it (Twin10 :2513-:2663; P2 :10801, C1
    /// :12392 earlier): a public procedure of the report with one parameter by value, Text (`SetGlobal`, `Mark`) or Boolean (`SetGuard`),
    /// unbounded and without an attribute (a `[TryFunction]` hands the caller a Boolean), and no return value or an Integer (`Mark` returned 41), called by test code or by a codeunit it called (`G4_15`, the variable as a
    /// `var` parameter). Which procedure, how many variables of the report and in which order they go on to `UseRequestPage(false)` and
    /// `Run()` is not read: each variable has its own phase (`variable_phase`) and cells 16 and 17 ran two variables in both orders.
    /// A trigger, a local or internal procedure, other parameters or a caller that is no codeunit keep main's refusal.
    fn first_use_measured(&self, object: usize, routine: usize) -> Result<(), Signal> {
        use al_builtins::value::RtType;
        let objects = &self.engine.program.objects;
        let signature = objects[object].routines.get(routine).is_some_and(|r| {
            !r.is_trigger
                && !r.local
                && !r.internal
                && r.attributes.is_empty()
                && r.params == 1
                && r.by_var == [false]
                && matches!(
                    r.locals.first().map(|l| &l.ty),
                    Some(RtType::Text(None) | RtType::Boolean)
                )
                && matches!(r.ret, None | Some(RtType::Integer))
        });
        let by_codeunits = (self.frames.iter().copied())
            .chain(self.permission_caller_object())
            .all(|f| objects[f].is_kind(ir::ObjKind::Codeunit));
        if signature && by_codeunits {
            Ok(())
        } else {
            self.declaring_refused(object)
        }
    }

    /// The admission before the first trigger of the report, whichever start reaches it (`CurrReport.Quit` in OnInitReport returns before
    /// the start gate). Lowered: the checks of every start form, and the denial of a report outside the 2075 shape. Unlowered: the twin
    /// cells' reports have an OnInitReport that is empty or one logging call (`init_body`; `covered` refuses every other body, a `Quit` too), so an OnInitReport reached
    /// by a start no gate admitted is main's refusal.
    pub(super) fn report_admission(&mut self, object: usize, routine: Option<usize>) -> Result<(), Signal> {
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
            self.start_context_refused(object)?;
            // The first use by a procedure: its signature and caller are cells' (`first_use_measured`).
            if let Some(routine) = routine {
                self.first_use_measured(object, routine)?;
            }
            return self.twin_served(object, Some(Twin::FirstUse));
        }
        self.admit_declaring(object)?;
        if self.measured_lowered(object) {
            return Ok(());
        }
        self.execute_declaring(object, false)
    }

    /// The Execute check of a declaring report, refusing where the verdict is not BC's. `measured`: a start of group C of corpus PR 2075
    /// (a set that grants Execute): any other start refuses. A start it lets through carries the entry.
    fn execute_declaring(&mut self, object: usize, measured: bool) -> Result<(), Signal> {
        self.permission_gate_execute_refusing(object)?;
        if !measured {
            return self.declaring_refused(object);
        }
        assume(Assumption::ReportInherentPermissionsExecute);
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

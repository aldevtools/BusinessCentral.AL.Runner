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
        && report.on_pre.is_some_and(|r| log_insert_only(&o.routines[r]))
}

/// The OnPreReport of the probe: it assigns a text to the first field of a local record and inserts the record, nothing else
/// (ReportInherentObjects.al, corpus PR 2075). A body that differs in any statement is not the measured cell.
fn log_insert_only(routine: &ir::Routine) -> bool {
    use al_builtins::builtin_id::ids;
    use ir::{Expr, Place, Stmt};
    let body: Vec<&Stmt> = routine
        .body
        .stmts()
        .iter()
        .filter(|s| !matches!(s, Stmt::Pos(_)))
        .collect();
    matches!(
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

/// The calls corpus PR 2136 measured in an UNRESTRICTED session on a declaring report and on its twin without the property
/// (`corpus-pr2136:"LT RIT Twin Tests"`, tests/al-language/permissions/report-substitute/ReportInherentTwins.al; BC 29 only so far):
/// in every cell the declaring report equals its twin. A call with `All` letters was measured for `InherentPermissions = X` (X),
/// `InherentEntitlements = X` (E) and both (B); the others for X only.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Twin {
    /// Run and RunModal, static (id alone, handlers) and variable (:2602-2775).
    Run,
    /// `Report.Execute(Id, '')` static (:2785).
    Execute,
    /// `Report.Execute(Id, Params)` static (:4183; ProcessingOnly :5058-5078, every letter).
    ExecuteParams,
    /// `Execute(Params)` on a variable (:4193).
    ExecuteVariable,
    /// SaveAs to Xml or Pdf, static and variable (:2805-2915).
    SaveXmlOrPdf,
    /// SaveAs to Html, Word or Excel, static and variable (:2925-2975).
    SaveOther,
    /// SaveAs by id to a stream with parameters (Pdf) or a RecordRef (Xml), X alone (:4223-4243).
    SaveWithArgs,
    /// `SetTableView` and `UseRequestPage(Value)` on a variable, as the steps of the cells that run the variable after them, with
    /// every letter (:4133-4173; X alone :3018, :3028).
    ViewChain,
    /// `RunRequestPage` static, of a variable, of a variable with parameters (:2986-3008).
    RunRequestPage,
    /// `ObjectId` of a variable (:3038).
    ObjectId,
    /// `UseRequestPage` read and set on a variable (:3048).
    UseRequestPage,
    /// `WordXmlPart`, static and variable (:3058-3068).
    WordXmlPart,
    /// `RdlcLayout`, `WordLayout`, `ExcelLayout`, static and variable (:3078-3128).
    Layout,
    /// `DefaultLayout`, static (:3138).
    DefaultLayout,
    /// `GetSubstituteReportId`, static (:3148).
    GetSubstituteReportId,
    /// `Language` and `FormatRegion` of a variable (:3158).
    LanguageOrRegion,
}

impl Twin {
    fn all_letters(self) -> bool {
        matches!(self, Twin::Run | Twin::SaveXmlOrPdf | Twin::ViewChain)
    }
}

/// How the start of a Run, RunModal, Execute or Print was called.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Call {
    /// `Report.Run(Id)` or `Report.RunModal(Id)` with the id alone.
    StaticId,
    /// A static Run or RunModal with (Id, false), (Id, false, false) or (Id, false, false, Rec) (:3953-4123).
    Measured,
    /// A static `Execute(Id, '')` without a RecordRef (:2785).
    ExecuteStatic,
    /// A static `Execute(Id, Params)` without a RecordRef (:4183).
    ExecuteStaticParams,
    /// `Execute(Params)` on a variable (:4193).
    ExecuteVariable,
    /// Any other form, Print included.
    Other,
}

impl Call {
    /// `Report.Run` or `Report.RunModal` by id: `args` are the call's, `substituted` says a SubstituteReport subscriber chose the report.
    pub(super) fn of_run(args: &[Value], substituted: bool) -> Self {
        let no = |v: Option<&Value>| matches!(v, Some(Value::Boolean(false)));
        let measured = match args.len() {
            1 => return if substituted { Call::Other } else { Call::StaticId },
            2 => no(args.get(1)),
            3 => no(args.get(1)) && no(args.get(2)),
            4 => no(args.get(1)) && no(args.get(2)) && matches!(args.get(3), Some(Value::Record(_))),
            _ => false,
        };
        if measured && !substituted {
            Call::Measured
        } else {
            Call::Other
        }
    }

    /// An Execute without a RecordRef, static, or of a variable with parameters.
    pub(super) fn of_execute(static_form: bool, parameters: bool, record_ref: bool) -> Self {
        match (record_ref, static_form, parameters) {
            (true, ..) | (false, false, false) => Call::Other,
            (false, true, false) => Call::ExecuteStatic,
            (false, true, true) => Call::ExecuteStaticParams,
            (false, false, true) => Call::ExecuteVariable,
        }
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
    /// The measured call of an unrestricted session this start is, if it is one (`Twin`).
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

/// Which of the properties a report declares, as the twin cells name them.
#[derive(Clone, Copy, PartialEq)]
enum Letter {
    /// `InherentPermissions = X` alone.
    X,
    /// `InherentEntitlements = X` alone.
    E,
    /// Both, each `X`.
    B,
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

    /// The start of a Run, RunModal, Execute or Print. Served in a restricted session: `Call::StaticId` (`Report.Run(Id)` or
    /// `Report.RunModal(Id)`, the id alone). Measured in an unrestricted session: a Run or RunModal (`Twin::Run`) and a static Execute.
    pub(super) fn report_run_gate(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        entry: Entry,
        how: Call,
    ) -> Result<(), Signal> {
        // A ProcessingOnly report started with the id alone shows its request page: measured with a request page only (:4747-4868).
        let page_less = how == Call::StaticId && schema.report().processing_only && !schema.report().has_request_page;
        let twin = match (entry, how) {
            (Entry::Run, Call::StaticId) if page_less => None,
            (Entry::Run, Call::StaticId | Call::Measured) => Some(Twin::Run),
            (Entry::Execute, Call::ExecuteStatic) => Some(Twin::Execute),
            (Entry::Execute, Call::ExecuteStaticParams) => Some(Twin::ExecuteParams),
            (Entry::Execute, Call::ExecuteVariable) => Some(Twin::ExecuteVariable),
            _ => None,
        };
        self.report_start_gate(inst, schema, ReportStart::run(how == Call::StaticId, twin))
    }

    /// The start of a variable `Run` or `RunModal`: the schema of `inst`, after the start gate of a declaring report (a variable run
    /// has no `report_run`). A report without either property is main's.
    pub(super) fn report_variable_run_schema(&mut self, inst: &Inst) -> Result<Schema, Signal> {
        let schema = self.report_schema(inst)?;
        if self.report_inherent(schema.object) != ReportInherent::Absent {
            // A ProcessingOnly report is measured on a variable with its request page off (:4998-5048).
            if schema.report().processing_only && Self::report_shows_page(inst, &schema)? {
                return self.declaring_refused(schema.object).map(|()| schema);
            }
            self.report_start_gate(inst, &schema, ReportStart::run(false, Some(Twin::Run)))?;
        }
        Ok(schema)
    }

    /// The start of a SaveAs: `by_id` is `Report.SaveAs(Id, ...)`. Served in a restricted session: `Report.SaveAs(Id, '', Xml,
    /// OutStream)` with the result used. Measured in an unrestricted session: the result used, no parameters, no RecordRef, to a stream,
    /// in Xml, Pdf, Html, Word or Excel, static or on a variable.
    pub(super) fn report_save_start(
        &self,
        by_id: bool,
        result_used: bool,
        format: &str,
        parameters: &str,
        record_ref: Option<&Value>,
        target: &SaveTarget,
    ) -> ReportStart {
        let stream = result_used && matches!(target, SaveTarget::Stream(_));
        let plain = stream && parameters.is_empty() && record_ref.is_none();
        let twin = match format {
            "Xml" | "Pdf" if plain => Some(Twin::SaveXmlOrPdf),
            "Html" | "Word" | "Excel" if plain => Some(Twin::SaveOther),
            "Pdf" if by_id && stream && !parameters.is_empty() && record_ref.is_none() => Some(Twin::SaveWithArgs),
            "Xml" if by_id && stream && record_ref.is_some() => Some(Twin::SaveWithArgs),
            _ => None,
        };
        ReportStart::save(by_id && plain && format == "Xml", twin)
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

    /// Whether the permissions of `inst` are lowered: a session with a permission set, and an instance born under it. Only the start
    /// gate reads this fact; the non-start refusals (`not_started_refused`) do not, they refuse in any session.
    fn report_restricted(&self, inst: &Inst) -> bool {
        self.permissions.is_some() && inst.borrow().born.0
    }

    /// A use that is no start (a getter, `SetTableView`, `UseRequestPage`, `Print`, `WordXmlPart`, `RunRequestPage`) of a report that
    /// declares either property is refused with main's text, in any session and for any receiver, before anything of it is noted or
    /// assumed: no probe measured one. The start gate refuses a start whose report reads its own schema this way (`reads_schema_itself`),
    /// so a served start never reaches this refusal in the middle of its run.
    fn not_started_refused(&self, inst: &Inst, twin: Option<Twin>) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        if self.report_restricted(inst) {
            return self.declaring_refused(object);
        }
        self.twin_served(object, twin)
    }

    /// What an unrestricted session does with a declaring report: a call of the twin cells (`Twin`) goes on as on the twin, under the
    /// assumption; every other call, and a report that is not of the twin cells' shape (a report with a layout), keeps main's refusal.
    /// A report without either property is main's.
    pub(super) fn twin_served(&self, object: usize, twin: Option<Twin>) -> Result<(), Signal> {
        let Some(letter) = self.inherent_letter(object) else {
            return self.declaring_refused(object);
        };
        let processing_only = self.engine.program.objects[object]
            .report
            .as_ref()
            .is_none_or(|r| r.processing_only);
        // ProcessingOnly reports: only the starts of the cells :4747-5138, every letter; no getter, SaveAs, Print or variable Execute.
        let measured = match twin {
            Some(u) if processing_only => matches!(u, Twin::Run | Twin::ViewChain | Twin::ExecuteParams),
            Some(u) => u.all_letters() || letter == Letter::X,
            None => false,
        };
        match twin {
            Some(_) if measured => {
                assume(Assumption::ReportInherentPermissionsExecute);
                Ok(())
            }
            _ => self.declaring_refused(object),
        }
    }

    /// Which property a report declares, when it is one of the twin cells' reports: `X` alone, `E` alone, or both with the text `X`.
    fn inherent_letter(&self, object: usize) -> Option<Letter> {
        let (permissions, entitlements) = self.inherent_texts(object);
        match (permissions.as_deref(), entitlements.as_deref()) {
            (Some("X"), None) => Some(Letter::X),
            (None, Some("X")) => Some(Letter::E),
            (Some("X"), Some("X")) => Some(Letter::B),
            _ => None,
        }
    }

    /// The schema for `SetTableView`, `ObjectId` or `UseRequestPage` (`id`) on `inst`: measured on a variable from outside the report
    /// (`Twin`); a call on the report whose code runs (`CurrReport`, a bare call, a procedure of the variable) is not measured.
    pub(super) fn report_getter_schema(
        &self,
        inst: &Inst,
        running: &Inst,
        id: al_ir::BuiltinId,
        args: &[Value],
    ) -> Result<Schema, Signal> {
        use al_builtins::builtin_id::ids;
        let twin = match id {
            ids::REPORT_SETTABLEVIEW_1 => Twin::ViewChain,
            ids::REPORT_OBJECTID_1 => Twin::ObjectId,
            _ if args.is_empty() => Twin::UseRequestPage,
            _ => Twin::ViewChain,
        };
        self.report_schema_not_started(inst, (!Rc::ptr_eq(inst, running)).then_some(twin))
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
        twin: Option<Twin>,
    ) -> Result<(Inst, Schema), Signal> {
        let found = self.report_by_number(id, arg)?;
        self.not_started_refused(&found.0, twin)?;
        Ok(found)
    }

    /// The getters that read no schema of a report that declares either property (the layout getters, `DefaultLayout`,
    /// `LayoutListExportStream`, `GetSubstituteReportId`, `Language`, `FormatRegion`), variable or static. Restricted session: refused
    /// with main's text. Unrestricted session: the calls of the twin cells go on under the assumption (`Twin`); the others (a
    /// variable `DefaultLayout`, `LayoutListExportStream`) are refused. `CurrReport` (no receiver) is the report whose code runs: a
    /// served start reads none of these (`reads_schema_itself`).
    pub(super) fn layout_use_refused(
        &self,
        id: al_ir::BuiltinId,
        receiver: &Option<Value>,
        args: &[Value],
    ) -> Result<(), Signal> {
        use al_builtins::builtin_id::ids;
        let (twin, by_id) = match id {
            ids::REPORT_RDLCLAYOUT_2 | ids::REPORT_WORDLAYOUT_2 | ids::REPORT_EXCELLAYOUT_2 => {
                (Some(Twin::Layout), true)
            }
            ids::REPORT_DEFAULTLAYOUT_2 => (Some(Twin::DefaultLayout), true),
            ids::REPORT_DEFAULTLAYOUT_1 => (Some(Twin::DefaultLayout), false),
            ids::REPORT_GETSUBSTITUTEREPORTID_1 => (Some(Twin::GetSubstituteReportId), true),
            ids::REPORT_RDLCLAYOUT_1 | ids::REPORT_WORDLAYOUT_1 | ids::REPORT_EXCELLAYOUT_1 => {
                (Some(Twin::Layout), false)
            }
            ids::REPORT_LANGUAGE_1 | ids::REPORT_FORMATREGION_1 => (Some(Twin::LanguageOrRegion), false),
            ids::REPORT_LAYOUTLISTEXPORTSTREAM_1 => (None, false),
            _ => return Ok(()),
        };
        let (object, restricted) = if by_id {
            let Some(Value::Integer(n)) = args.first() else {
                return Ok(());
            };
            let heads = self.engine.program.objects.heads();
            let found = heads
                .iter()
                .position(|o| o.is_kind(ir::ObjKind::Report) && o.id == u32::try_from(*n).ok());
            (found, self.permissions.is_some())
        } else {
            match receiver {
                Some(Value::Codeunit(inst)) => (Some(inst.borrow().object as usize), self.report_restricted(inst)),
                _ => (None, false),
            }
        };
        match object {
            Some(o) if restricted => self.declaring_refused(o),
            Some(o) => self.twin_served(o, twin),
            None => Ok(()),
        }
    }

    /// The report lookup of a static `RunRequestPage` (`number`: the report a SubstituteReport subscriber set, which no cell measured: refused): a report that declares
    /// either property is refused at the lookup (`not_started_refused`), so a step main takes before it (the SetupPrinters) comes first.
    pub(super) fn request_page_lookup(
        &mut self,
        id: al_ir::BuiltinId,
        number: Option<&Value>,
        arg: Option<&Value>,
    ) -> Result<(Inst, Schema), Signal> {
        self.report_by_number_not_started(id, number.or(arg), number.is_none().then_some(Twin::RunRequestPage))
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
            return if self.report_restricted(inst) {
                self.plain_start(start.kind, object)
            } else {
                Ok(())
            };
        }
        if !self.report_restricted(inst) {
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

    /// The end of a request page handler for a ProcessingOnly report that declares either property (called by `open_request_page`
    /// for every handler end, an error included). Measured only when the handler ended by invoking OK or Cancel (`by_action`: the
    /// page was not left open, no `Close()`) on the cells' request page: one Text field, no trigger (:4747-4868, handlers
    /// `PoOk*` set the field to a text and invoke OK, `PoCan*` invoke Cancel). Every other ending refuses as main.
    pub(crate) fn po_handler_end(&self, object: usize, by_action: bool) -> Result<(), Signal> {
        let engine = &self.engine;
        let o = &engine.program.objects[object];
        if !o.report.as_ref().is_some_and(|r| r.processing_only) {
            return Ok(());
        }
        // The data items' own controls (their filter tabs) stand beside the one field.
        let page_measured = o.page.as_ref().is_some_and(|p| {
            let fields: Vec<_> = p
                .controls
                .iter()
                .filter(|c| c.kind != ir::ControlKind::DataItem)
                .collect();
            p.triggers.is_empty()
                && p.extensions.is_empty()
                && fields.len() == 1
                && fields[0].kind == ir::ControlKind::Field
                && fields[0].triggers.is_empty()
                && matches!(fields[0].binding, ir::Binding::Var(slot)
                    if matches!(o.globals.get(slot).map(|g| &g.ty), Some(al_builtins::value::RtType::Text(_))))
        });
        if by_action && page_measured {
            return Ok(());
        }
        self.declaring_refused(object)
    }

    /// A [ReportHandler] for a ProcessingOnly report that declares either property is not measured (the cells use request page
    /// handlers): refused as main.
    pub(crate) fn po_report_handler_refused(&self, schema: &Schema) -> Result<(), Signal> {
        if schema.report().processing_only {
            return self.declaring_refused(schema.object);
        }
        Ok(())
    }
}

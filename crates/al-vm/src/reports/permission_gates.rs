//! Reports that declare `InherentPermissions` or `InherentEntitlements`. A session without lowered permissions checks no permission, so
//! the two properties decide nothing there and the report runs as one without them, whatever starts it (`report_inherent_in_force`).
//!
//! In a lowered session with one assigned set (`SetExactPermissionSet`) and a test codeunit with `TestPermissions = Disabled` they decide
//! the Execute check. Served: `Report.Run(Id)`, `Report.RunModal(Id)` and `Report.SaveAs(Id, '', Xml, OutStream)` with the result used,
//! of the 2075 report (`measured_report`), from test code with no subscriber on the stack (`corpus-pr2075:"LT RI Report Execute"`).
//! `Session::report_schema` refuses every use there that is no start (`declaring_refused`, main's text), so only the starts read the
//! schema through `report_schema_started`, before their gate.
//!
//! Every served path carries the assumption `report-inherent-permissions-execute`. The checks no start form changes run in
//! `report_admission`, before OnInitReport, so a `CurrReport.Quit` there cannot skip them.

use super::*;
use crate::permissions::Verdict;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Born;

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
        && report.items.iter().all(|i| i.table.is_some_and(|t| is_row_table(engine, t)) && !temporary_table(engine, i))
        && report.on_pre.is_some_and(|r| log_insert_only(engine, &o.routines[r]))
}

/// The table of the item has `TableType = Temporary`.
fn temporary_table(engine: &crate::Engine, i: &ir::ReportItem) -> bool {
    i.table
        .is_some_and(|t| engine.object_facts[t].table_type == Some(ir::TableType::Temporary))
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

/// Which kind of start asks: a Run (Run, RunModal, Execute, Print) raises the denial, a SaveAs answers false from the denial of
/// its OnPreReport call (an_save and ae_save of the probe).
#[derive(Clone, Copy, PartialEq)]
pub(super) enum StartKind {
    Run,
    Save,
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
        self.refuse_method_after_kept_quit(id, receiver)
    }

    /// Where the properties are in force, every builtin on a variable of such a report is refused with main's text, except the starts
    /// (`Run`, `RunModal`, which read their gate). Main refused a routine with such a variable at lowering, so no builtin on it ran.
    /// The running report's own `CurrReport` is no variable. A routine that only declares or passes the variable, or calls its
    /// procedures, runs.
    fn refuse_declaring_variable_use(
        &self,
        id: al_ir::BuiltinId,
        receiver: &Option<Value>,
        running: &Inst,
    ) -> Result<(), Signal> {
        let Some(Value::Codeunit(inst)) = receiver else {
            return Ok(());
        };
        if Rc::ptr_eq(inst, running) || matches!(id, ids::REPORT_RUN_1 | ids::REPORT_RUNMODAL_1) {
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

    /// What the properties of the report decide in the session as it is now, for a use or a start of it. Nothing (`Absent`) without
    /// lowered permissions: the session checks no permission of any object, so a report with the text `X` in either property runs as
    /// its twin without them (corpus PR 2136 and PR 2582: X, E and B equal N in every start form, test codeunit and trigger body).
    /// A method whose own `[TestPermissions]` changes the codeunit's keeps the refusal (`test_method_adds_no_permissions`).
    /// The one site of the assumption for a session without lowered permissions.
    pub(super) fn report_inherent_in_force(&self, object: usize) -> ReportInherent {
        let inherent = self.report_inherent(object);
        let decides_nothing = matches!(inherent, ReportInherent::X | ReportInherent::Entitlements)
            && !self.report_restricted()
            && self.test_method_adds_no_permissions();
        if !decides_nothing {
            return inherent;
        }
        assume(Assumption::ReportInherentPermissionsExecute);
        ReportInherent::Absent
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

    /// The start of a variable `Run` or `RunModal`: no form a lowered session serves.
    pub(super) fn report_variable_run_schema(&mut self, inst: &Inst) -> Result<Schema, Signal> {
        let schema = self.report_schema_started(inst)?;
        if self.report_inherent_in_force(schema.object) != ReportInherent::Absent {
            self.report_start_gate(inst, &schema, StartKind::Run, false)?;
        }
        Ok(schema)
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

    /// A start after a SubstituteReport that selected another report keeps main's answer for a declaring report where its properties are
    /// in force. `original`: the report a SaveAs resolved before the substitution.
    pub(super) fn substituted_start_refused(&self, original: Option<i32>, replacement: i32) -> Result<(), Signal> {
        for id in original.into_iter().chain([replacement]) {
            if let Some(object) = report_numbered(&self.engine.program.objects, id) {
                self.declaring_refused(object)?;
            }
        }
        Ok(())
    }

    /// Main's refusal of a report whose properties are in force (`Report "X": report property ... is not supported yet`; the first in
    /// source order, as on main): the answer of every use no gate serves.
    pub(super) fn declaring_refused(&self, object: usize) -> Result<(), Signal> {
        if self.report_inherent_in_force(object) == ReportInherent::Absent {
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
    /// A report whose properties are not in force: main's (a Run raises the denial, a SaveAs goes on). In force without lowered
    /// permissions (a property text or a test method the entry leaves out): main's refusal.
    /// Lowered, one assigned set (corpus-pr2075:"LT RI Report Execute"): a served start of the 2075 report goes on, its triggers unchecked
    /// (ap_, ab_ with `X`; ae_ with `E` alone raises the denial in a Run and answers false in a SaveAs); every other start refuses, and so
    /// does every start with a subscriber on the stack, an unknown verdict or a SubstituteReport that chose another report. `served`:
    /// the form is `Report.Run(Id)` or `Report.RunModal(Id)` with the id alone, or `Report.SaveAs(Id, '', Xml, OutStream)` with the
    /// result used.
    pub(super) fn report_start_gate(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        kind: StartKind,
        served: bool,
    ) -> Result<(), Signal> {
        let object = schema.object;
        let inherent = self.report_inherent_in_force(object);
        if inherent == ReportInherent::Absent {
            // A report without either property keeps main's stamp test: a variable made before the lowering is unchecked.
            return if self.report_restricted() && inst.borrow().born.0 {
                self.plain_start(kind, object)
            } else {
                Ok(())
            };
        }
        if !self.report_restricted() {
            return self.declaring_refused(object);
        }
        self.admit_declaring(object)?;
        let served = served && self.measured_lowered(object);
        match inherent {
            ReportInherent::X if served && self.grant_execute_by_inherent_x(inst, object) => Ok(()),
            ReportInherent::Entitlements if served && self.permission_roles.len() == 1 => {
                assume(Assumption::ReportInherentPermissionsExecute);
                self.plain_start(kind, object)
            }
            _ => {
                let group_c = served
                    && self.permission_roles.len() == 1
                    && matches!(inherent, ReportInherent::X | ReportInherent::Entitlements);
                self.execute_declaring(object, group_c)
            }
        }
    }

    /// What no start form changes in a lowered session: the probe started every report from test code, so a start with an event subscriber on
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
    ) -> Result<(), Signal> {
        if !has_init && (self.report_restricted() || start != crate::state::ReportStart::FirstUse) {
            return Ok(());
        }
        self.report_admission(object)
    }

    /// The admission before the first trigger of the report, whichever start reaches it (`CurrReport.Quit` in OnInitReport returns before
    /// the start gate). Lowered: the checks of every start form, and the denial of a report outside the 2075 shape.
    pub(super) fn report_admission(&mut self, object: usize) -> Result<(), Signal> {
        if self.report_inherent_in_force(object) == ReportInherent::Absent {
            return Ok(());
        }
        if !self.report_restricted() {
            return self.declaring_refused(object);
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

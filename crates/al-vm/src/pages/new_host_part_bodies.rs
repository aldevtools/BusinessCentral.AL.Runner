//! The bodies of the page triggers that `new_host_part_access.rs` admits by name on a new host and its part without a link
//! (`unlinked_first_call_measured`): each trigger runs one of the bodies the probes measure, compared line for line
//! (`pinned_body::routine_text`), and its one callee is the log codeunit's Add (recurring finding 25). The pages are corpus PR 2048 pages/parts/NewHostUnlinkedPartShapes.al "LT NX Traced ListPlus",
//! "LT NX Traced Document" and "LT NX Traced Lines", and corpus PR 2062 pages/parts/NewHostUnlinkedPartRoutes.al
//! "LT NHR Traced ListPlus", "LT NHR Traced Lines", "LT NHR Veto ListPlus", "LT NHR Veto Document", "LT NHR Page Error
//! ListPlus", "LT NHR Page Error Document", "LT NHR Modify Trigger ListPlus" and "LT NHR Close Trigger ListPlus". `«V»` is
//! the page's log variable, `«L»` the log codeunit, `«E»` the text of the error. Entry point: `unlinked_trigger_bodies_are`.
//!
//! Also the host tables the probes insert into, line for line with their fields, key and triggers, by route
//! (`unlinked_host_table_is`), and the plain controls of the host and part pages (`unlinked_controls_plain`).

use super::pinned_body::{Names, callees_are_or_trace, routine_text};

/// The bodies the host page's triggers may run, by trigger.
const HOST_BODIES: &[(&str, &str)] = &[
    ("onopenpage", "begin «V».Add('P.OnOpenPage'); end"),
    ("onnewrecord", "begin «V».Add('P.OnNewRecord'); end"),
    // The traced pages.
    (
        "oninsertrecord",
        "begin «V».Add(('P.OnInsertRecord:' + Rec.\"No.\")); exit(true); end",
    ),
    // The Veto pages: the insert is vetoed.
    ("oninsertrecord", "begin «V».Add('P.OnInsertRecord'); exit(false); end"),
    // The Page Error pages: the insert fails.
    ("oninsertrecord", "begin «V».Add('P.OnInsertRecord'); Error('«E»'); end"),
    (
        "onaftergetrecord",
        "begin «V».Add(('P.OnAfterGetRecord:' + Rec.\"No.\")); end",
    ),
    (
        "onaftergetcurrrecord",
        "begin «V».Add(('P.OnAfterGetCurrRecord:' + Rec.\"No.\")); end",
    ),
    ("onmodifyrecord", "begin «V».Add('P.OnModifyRecord'); exit(true); end"),
    (
        "onqueryclosepage",
        "begin «V».Add('P.OnQueryClosePage'); exit(true); exit(true); end",
    ),
];

/// The bodies the part page's triggers may run, by trigger.
const PART_BODIES: &[(&str, &str)] = &[
    ("onopenpage", "begin «V».Add('L.OnOpenPage'); end"),
    ("onnewrecord", "begin «V».Add('L.OnNewRecord'); end"),
    (
        "onaftergetrecord",
        "begin «V».Add(('L.OnAfterGetRecord:' + Format(Rec.\"Line No.\"))); end",
    ),
    (
        "onaftergetcurrrecord",
        "begin «V».Add(('L.OnAfterGetCurrRecord:' + Format(Rec.\"Line No.\"))); end",
    ),
];

/// The log codeunit's Add, the one procedure the bodies call ("LT NX Log", "LT NHR Log"); corpus PR 2062's cells and
/// their successors call the shared trace's Add instead (`callees_are_or_trace`; tests/al-language/pages/parts/
/// NewHostUnlinkedPartRead.al:38 at corpus ae228e042).
pub(super) const LOG_ADD: [&str; 1] = ["\"«L»\".Add: begin Entries := (Entries + (Entry + ';')); end"];

/// Whether every trigger of host page `host` and of part page `part` (object indexes) runs one of the measured bodies of its
/// trigger, calling the log codeunit's Add alone.
pub(super) fn unlinked_trigger_bodies_are(engine: &crate::Engine, tables: &[usize], host: usize, part: usize) -> bool {
    page_bodies_are(engine, tables, host, HOST_BODIES) && page_bodies_are(engine, tables, part, PART_BODIES)
}

/// Whether every trigger of page `object` runs one of `bodies` for its name.
fn page_bodies_are(engine: &crate::Engine, tables: &[usize], object: usize, bodies: &[(&str, &str)]) -> bool {
    let Some(page) = engine.program.objects[object].page.as_ref() else {
        return false;
    };
    let mut names = Names::default();
    page.triggers.iter().all(|(name, r)| {
        let mut callees = Vec::new();
        routine_text(&engine.program, object, *r, &mut callees).is_some_and(|text| {
            bodies.iter().any(|(n, want)| n == name && names.line_is(&text, want))
                && callees_are_or_trace(engine, tables, &callees, &LOG_ADD, &mut names)
        })
    })
}

/// The lines every host table of the probes starts with (`pinned_body::table_lines`): "LT NU Host", "LT NX Host", and
/// "LT NHR Host", "LT NHR Error Host", "LT NHR Seed Host", "LT NHR Sub Host" and "LT NHR Key Host" of corpus PR 2062.
const HOST_TABLE_HEAD: [&str; 4] = [
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
];
/// "LT NU Host" (corpus PR 2042).
const NU_ON_INSERT: &str =
    "trigger OnInsert: var «V»: Codeunit \"«L»\"; begin «V».Add(('H.OnInsert:' + Rec.\"No.\")); end";
/// "LT NX Host", "LT NHR Host", "LT NHR Sub Host", "LT NHR Key Host".
const LOG_ON_INSERT: &str = "trigger OnInsert: var «V»: Codeunit \"«L»\"; begin «V».Add(((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\")); end";
const LOG_ON_MODIFY: &str = "trigger OnModify: var «V»: Codeunit \"«L»\"; begin «V».Add(((('H.OnModify:' + Rec.\"No.\") + '/') + Rec.\"Name\")); end";
/// "LT NHR Error Host": the insert fails.
const ERROR_ON_INSERT: &str = "trigger OnInsert: var «V»: Codeunit \"«L»\"; begin «V».Add(((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\")); Error('«e»'); end";
/// "LT NHR Seed Host": the insert writes a line of the part's table («P»).
const SEED_ON_INSERT: &str = "trigger OnInsert: var «V»: Codeunit \"«L»\"; Line: Record \"«P»\"; begin «V».Add(((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\")); Line.\"Line No.\" := 10000; Line.\"Note\" := 'S'; Line.Insert(); end";
/// "LT NHR Key Host": the insert gives a blank key one value.
const KEY_ON_INSERT: &str = "trigger OnInsert: var «V»: Codeunit \"«L»\"; begin «V».Add(((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\")); if (Rec.\"No.\" = '') then begin Rec.\"No.\" := '«k»'; end; end";
const KEY_ON_RENAME: &str = "trigger OnRename: var «V»: Codeunit \"«L»\"; begin «V».Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end";

/// Which insert the host table of a new host serves (`unlinked_host_table_is`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum HostTableRoute {
    /// A row New() started: the table the Route_* and RouteCall_ListPlus_* cells insert into ("LT NHR Host") alone.
    NewRow,
    /// The row OpenNew opened: also "LT NU Host" (corpus PR 2042) and "LT NX Host" (corpus PR 2048, every call).
    OpenNewRow,
    /// Visible() of the part on the row OpenNew opened: also the tables of corpus PR 2062's SubscriberError_*, Error_*,
    /// Seed_* and KeyAssigned_* cells.
    OpenNewRowPartVisible,
}

/// Whether host table `table` (object index) reads line for line as one of the host tables the probes insert into on
/// `route`, its fields declare no property but DataClassification (an InitValue, NotBlank or AutoIncrement changes the
/// stored row), and its triggers call the log codeunit's Add alone (an OnInsert that sets another field, a field default
/// or another key type is not measured).
pub(super) fn unlinked_host_table_is(engine: &crate::Engine, table: usize, route: HostTableRoute) -> bool {
    let head = HOST_TABLE_HEAD.to_vec();
    let with = |more: &[&'static str]| [head.clone(), more.to_vec()].concat();
    let mut shapes = vec![with(&[LOG_ON_INSERT, LOG_ON_MODIFY])];
    if route != HostTableRoute::NewRow {
        shapes.push(with(&[NU_ON_INSERT]));
    }
    if route == HostTableRoute::OpenNewRowPartVisible {
        shapes.extend([
            with(&[LOG_ON_INSERT]),
            with(&[ERROR_ON_INSERT]),
            with(&[SEED_ON_INSERT]),
            with(&[KEY_ON_INSERT, LOG_ON_MODIFY, KEY_ON_RENAME]),
        ]);
    }
    let program = &engine.program;
    let mut callees = Vec::new();
    let Some(have) = super::pinned_body::table_lines(program, table, &mut callees) else {
        return false;
    };
    fields_plain(program, table)
        && shapes.iter().any(|want| {
            let mut names = Names::default();
            names.lines_are(&have, want) && callees_are_or_trace(engine, &[table], &callees, &LOG_ADD, &mut names)
        })
}

/// The part table of every probe page ("LT NU Line", "LT NX Line", "LT NHR Line"): no trigger.
const LINE_TABLE: [&str; 4] = [
    "DataClassification = SystemMetadata",
    "field 1 \"Line No.\": Integer",
    "field 2 \"Note\": Text[30]",
    "key \"Line No.\" {Clustered=true}",
];

/// Whether part table `table` (object index) reads line for line as the probes' line table and its fields declare no
/// property but DataClassification (an Editable, an InitValue or a FlowField on
/// the field behind a column changes what a column call answers, and whether it inserts is not measured).
pub(super) fn unlinked_part_table_is(engine: &crate::Engine, table: usize) -> bool {
    let program = &engine.program;
    let mut callees = Vec::new();
    fields_plain(program, table)
        && super::pinned_body::table_lines(program, table, &mut callees)
            .is_some_and(|have| callees.is_empty() && Names::default().lines_are(&have, &LINE_TABLE))
}

/// Whether every field of table `table` (but the platform's own) declares no property but DataClassification.
pub(super) fn fields_plain(program: &al_ir::Program, table: usize) -> bool {
    program.objects[table].table.as_ref().is_some_and(|t| {
        t.fields.iter().filter(|f| f.id < 2_000_000_000).all(|f| {
            f.properties
                .iter()
                .all(|(k, _)| k.eq_ignore_ascii_case("DataClassification"))
        })
    })
}

/// Whether every control of page `object` but its parts declares no property but ApplicationArea: the controls of every
/// host and part page of the probes (an Editable, Visible or Enabled on a column
/// changes what the call answers, and whether it inserts is not measured).
pub(super) fn unlinked_controls_plain(engine: &crate::Engine, object: usize) -> bool {
    engine.program.objects[object].page.as_ref().is_some_and(|p| {
        p.controls.iter().all(|c| {
            c.kind == al_ir::ControlKind::Part || c.props.iter().all(|(k, _)| k.eq_ignore_ascii_case("applicationarea"))
        })
    })
}

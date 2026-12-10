//! The bodies of the page triggers that `new_host_part_access.rs` admits by name on a new host and its part without a link
//! (`unlinked_first_call_measured`): each trigger runs one of the bodies the probes measure, compared line for line
//! (`pinned_body::routine_text`), and its one callee is the log codeunit's Add (al-runner PR 10508 review round 3 H5;
//! recurring finding 25). The pages are corpus PR 2048 pages/parts/NewHostUnlinkedPartShapes.al "LT NX Traced ListPlus",
//! "LT NX Traced Document" and "LT NX Traced Lines", and corpus PR 2062 pages/parts/NewHostUnlinkedPartRoutes.al
//! "LT NHR Traced ListPlus", "LT NHR Traced Lines", "LT NHR Veto ListPlus", "LT NHR Veto Document", "LT NHR Page Error
//! ListPlus", "LT NHR Page Error Document", "LT NHR Modify Trigger ListPlus" and "LT NHR Close Trigger ListPlus". `«V»` is
//! the page's log variable, `«L»` the log codeunit, `«E»` the text of the error. Entry point: `unlinked_trigger_bodies_are`.

use super::pinned_body::{Names, callees_are, routine_text};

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

/// The log codeunit's Add, the one procedure the bodies call ("LT NX Log", "LT NHR Log").
const LOG_ADD: [&str; 1] = ["\"«L»\".Add: begin Entries := (Entries + (Entry + ';')); end"];

/// Whether every trigger of host page `host` and of part page `part` (object indexes) runs one of the measured bodies of its
/// trigger, calling the log codeunit's Add alone.
pub(super) fn unlinked_trigger_bodies_are(engine: &crate::Engine, host: usize, part: usize) -> bool {
    page_bodies_are(engine, host, HOST_BODIES) && page_bodies_are(engine, part, PART_BODIES)
}

/// Whether every trigger of page `object` runs one of `bodies` for its name.
fn page_bodies_are(engine: &crate::Engine, object: usize, bodies: &[(&str, &str)]) -> bool {
    let Some(page) = engine.program.objects[object].page.as_ref() else {
        return false;
    };
    let mut names = Names::default();
    page.triggers.iter().all(|(name, r)| {
        let mut callees = Vec::new();
        routine_text(&engine.program, object, *r, &mut callees).is_some_and(|text| {
            bodies.iter().any(|(n, want)| n == name && names.line_is(&text, want))
                && callees_are(engine, &callees, &LOG_ADD, &mut names)
        })
    })
}

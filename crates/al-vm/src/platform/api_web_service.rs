//! Api Web Service (2000000193): one row per value of APIVersion of each API page and API query.
//!
//! Every read rests on assumption `api-web-service-rows` (corpus PRs 2965 and 2974). A Card page, a Normal query and a codeunit have
//! no row. An API object whose rows nobody measured (one of Microsoft's apps, or one that declares no publisher, group or
//! version, or has an ObsoleteState that was not measured) is one row that refuses each read its known columns do not
//! exclude, and so is each page and query of a package without AL source (it can be an API object), and so are the pages
//! and queries of a dependency whose objects cannot be read. Install code is not served: there the table has no provider.
//!
//! Entry points: `rows`, `as_served`.

use super::mat::Entry;
use super::objects::{Catalog, api_versions, ident, package_ids, prop, string_lit};
use super::unsourced_reads::declared_in;
use super::{Blank, Providers, column, columns, option, set, unknown_unmeasured};
use al_builtins::platform::Virtual;
use al_builtins::value::{RtType, Value};
use al_data::{Row, TableDef};
use al_ir::{ObjKind, ObjectHead, UnsourcedObjects};

const OBJECT_TYPE: u32 = 3;
const OBJECT_ID: u32 = 6;
const SERVICE_NAME: u32 = 9;
const PUBLISHED: u32 = 12;
const PUBLISHER: u32 = 14;
const GROUP: u32 = 15;
const VERSION: u32 = 18;
const PACKAGE_ID: u32 = 21;
// Declared by newer builds only; on an older one `set!` and `columns` skip them.
const OBJECT_NAME: u32 = 22;
const AL_NAMESPACE: u32 = 23;
const INSERT_ALLOWED: u32 = 24;
const MODIFY_ALLOWED: u32 = 25;
const DELETE_ALLOWED: u32 = 26;

/// The columns the probes measured. A column a build declares beyond these reads as unknown.
const MEASURED: &[u32] = &[
    OBJECT_NAME,
    AL_NAMESPACE,
    INSERT_ALLOWED,
    MODIFY_ALLOWED,
    DELETE_ALLOWED,
    OBJECT_TYPE,
    OBJECT_ID,
    SERVICE_NAME,
    PUBLISHED,
    PUBLISHER,
    GROUP,
    VERSION,
    PACKAGE_ID,
];

/// The provider of a table of `kind` in a session that runs install code or not. Only the test session was measured
/// (assumption `api-web-service-rows`), so install code keeps the refusal of a table that nothing provides.
pub(super) fn as_served(kind: Virtual, install_code: bool) -> Virtual {
    match kind {
        Virtual::ApiWebService if install_code => Virtual::Unprovided,
        kind => kind,
    }
}

/// The value of "Object Type" for an API page or an API query; `None` for every other object.
fn api_type(o: &ObjectHead) -> Option<i32> {
    let (property, number) = match o.kind {
        ObjKind::Page => ("PageType", 8),
        ObjKind::Query => ("QueryType", 9),
        _ => return None,
    };
    let api = prop(o, property).is_some_and(|v| ident(v).eq_ignore_ascii_case("API"));
    api.then_some(number)
}

/// The text columns that come from a property of the object, with that property.
const FROM_PROPERTY: [(u32, &str); 3] = [
    (SERVICE_NAME, "EntitySetName"),
    (PUBLISHER, "APIPublisher"),
    (GROUP, "APIGroup"),
];

/// The write columns, with the page property each follows (true when the page does not declare it). A query has all
/// three false; `Editable` changes none (corpus PR 2974, "TBL AWF Tests").
const WRITE_ALLOWED: [(u32, &str); 3] = [
    (INSERT_ALLOWED, "InsertAllowed"),
    (MODIFY_ALLOWED, "ModifyAllowed"),
    (DELETE_ALLOWED, "DeleteAllowed"),
];

/// Writes `text` into column `id`; answers false when it is longer than the column (what BC holds then is not measured).
fn put_text(t: &TableDef, r: &mut Row, id: u32, text: &str) -> bool {
    let fits = match column(t, id).map(|at| &t.fields[at].ty) {
        Some(RtType::Text(Some(max))) => text.chars().count() <= *max as usize,
        _ => true,
    };
    if fits {
        set!(r, t, id, Value::Text(text.into()));
    }
    fits
}

/// The rows of API object `o`, or the one row that stands for its unmeasured ones.
fn rows_of(c: &Catalog, t: &TableDef, o: &ObjectHead, mut row: Row, target: Option<&al_version::Target>) -> Vec<Entry> {
    let mut known = vec![OBJECT_TYPE, OBJECT_ID, PACKAGE_ID];
    let mut missing = None;
    for (id, property) in FROM_PROPERTY {
        match prop(o, property).and_then(string_lit).filter(|v| !v.is_empty()) {
            Some(text) if put_text(t, &mut row, id, &text) => known.push(id),
            _ => missing = Some(property),
        }
    }
    // Facts of the object, the same in each of its rows: its name without the namespace, its full namespace (blank
    // without one) and the write columns (corpus PR 2974, "TBL AWF Tests"). They are never in `known`: of an object
    // whose rows are not measured, a filter on them cannot leave the row out.
    let namespace = o.namespace.as_deref().unwrap_or_default();
    for (id, column, text) in [
        (OBJECT_NAME, "Object Name", o.name.as_str()),
        (AL_NAMESPACE, "AL Namespace", namespace),
    ] {
        if !put_text(t, &mut row, id, text) {
            missing = Some(column);
        }
    }
    for (id, property) in WRITE_ALLOWED {
        let denied = prop(o, property).is_some_and(|v| ident(v).eq_ignore_ascii_case("false"));
        set!(row, t, id, Value::Boolean(o.kind == ObjKind::Page && !denied));
    }
    // Not set was measured by corpus PR 2965; Pending on one major alone (corpus PR 3006); No was not measured.
    let obsolete = prop(o, "ObsoleteState")
        .map(ident)
        .filter(|state| !(state.eq_ignore_ascii_case("Pending") && al_version::api_obsolete_pending_measured(target)));
    let versions = prop(o, "APIVersion").and_then(|_| api_versions(o));
    let microsoft = (c.apps.get(o.app as usize)).is_some_and(|a| a.publisher.eq_ignore_ascii_case("Microsoft"));
    let why = match (microsoft, missing, &versions) {
        (true, ..) => "it belongs to an app of Microsoft".to_string(),
        (_, Some(property), _) => format!("its {property} is not declared, or is longer than the column"),
        (_, _, None) => "its APIVersion is not declared".to_string(),
        _ if obsolete.is_some() => format!(
            "its ObsoleteState = {} is not measured here",
            obsolete.unwrap_or_default()
        ),
        (false, None, Some(versions)) => {
            let rows: Option<Vec<Entry>> = (versions.iter())
                .map(|version| {
                    let mut r = row.clone();
                    put_text(t, &mut r, VERSION, version).then(|| Entry::ok(r))
                })
                .collect();
            match rows {
                Some(rows) => return rows,
                None => "a value of its APIVersion is longer than the column".to_string(),
            }
        }
    };
    let why = format!("the rows of API {} '{}' are not measured: {why}", o.kind, o.name);
    vec![unmeasured(row, 2, why, columns(t, &known))]
}

/// The one row for rows nobody measured: the first `prefix` key columns and the columns `known` are real, and its other
/// key columns can hold anything, so each search that passes a key with this prefix refuses.
fn unmeasured(row: Row, prefix: usize, why: String, known: Vec<usize>) -> Entry {
    Entry::poisoned_prefix(row, prefix, why)
        .with_known_cols(known)
        .anywhere_in_prefix()
}

/// The rows of table `t`, in no order (the listing sorts them by the primary key).
pub(super) fn rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    let engine = p.engine();
    let c = Catalog::new(&engine);
    let blank = Blank::new(t);
    let mut out = Vec::new();
    for o in c.objects {
        let (Some(id), Some(object_type)) = (o.id, api_type(o)) else {
            continue;
        };
        let mut row = blank.row();
        unknown_unmeasured(t, &mut row, MEASURED, "an API page or an API query");
        set!(row, t, OBJECT_TYPE, option(t, OBJECT_TYPE, object_type));
        set!(row, t, OBJECT_ID, Value::Integer(id as i32));
        set!(row, t, PUBLISHED, Value::Boolean(true));
        set!(row, t, PACKAGE_ID, Value::Guid(package_ids(&c, o).0));
        out.extend(rows_of(&c, t, o, row, engine.target.as_ref()));
    }
    out.extend(unsourced_rows(&engine.unsourced_objects, t, &blank));
    out
}

/// One row per page and query of a package without AL source, which refuses each read that can reach it: the package's
/// symbol file is not read for PageType or QueryType (ADR-013, amendment 2026-12-26), so any of them can be an API object.
fn unsourced_rows(unsourced: &UnsourcedObjects, t: &TableDef, blank: &Blank) -> Vec<Entry> {
    let mut out = Vec::new();
    for package in &unsourced.packages {
        for o in &package.objects {
            let object_type = match o.kind {
                ObjKind::Page => 8,
                ObjKind::Query => 9,
                _ => continue,
            };
            let mut row = blank.row();
            set!(row, t, OBJECT_TYPE, option(t, OBJECT_TYPE, object_type));
            set!(row, t, OBJECT_ID, Value::Integer(o.id));
            let why = format!("its rows are not measured: {}", declared_in(package, o));
            let known = columns(t, &[OBJECT_TYPE, OBJECT_ID]);
            out.push(unmeasured(row, 2, why, known));
        }
    }
    // A dependency whose objects nobody can list: any id, as a page or as a query.
    if !unsourced.unlisted.is_empty() {
        let names = unsourced.unlisted.join(" and ");
        for object_type in [8, 9] {
            let mut row = blank.row();
            set!(row, t, OBJECT_TYPE, option(t, OBJECT_TYPE, object_type));
            let why = format!("its rows are not measured: the objects of the dependency {names} cannot be read");
            out.push(unmeasured(row, 1, why, columns(t, &[OBJECT_TYPE])));
        }
    }
    out
}

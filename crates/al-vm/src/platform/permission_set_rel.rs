//! The Metadata Permission Set Rel. table (2000000252): one row per include and per exclude of a permission set object.
//!
//! Pinned by corpus:"LT Y59 Perm Set Rel" (corpus master 9cf26907) and
//! corpus:"LT X Object Props Tests"/PermissionSet_ExcludedPermissionSets_RemovedFromEffectiveSet:
//! - a row per `IncludedPermissionSets` entry (Type Include) and per `ExcludedPermissionSets` entry (Type Exclude), keyed
//!   (App ID, Role ID, Related App ID, Related Role ID), Role IDs upper case (corpus:query:"LT X Api Plain");
//! - an include that a permission set extension adds is a row of the extended set (corpus:query:"LT X Api Plain"); a set with no includes has no rows,
//!   a set that is only excluded elsewhere has none either, a non-assignable set has its rows (corpus:query:"LT X Api Plain");
//! - "Related App ID" is the id of the app that declares the related set (System Application for "Company - Read", corpus:query:"LT X Api Plain");
//! - every write ends in "The Metadata Permission Set Rel. table is read-only." (corpus:"LT X Object Props Tests"/ControlAddIn_MaximumHeightAndWidth_PageOpens, corpus:"LT X Object Props Tests"/Enum_AssignmentCompatibilityReason_AssignmentWorks): the computed tables' write rule.
//!
//! Not pinned, so the row is refused when read: an entry that names no set or more than one set, a name twice in one list or a
//! set both included and excluded by one set (BC does not compile it, corpus PR 2029, must-not-compile 4020-4027; `GetPermissionSetRelations` only), an exclude added by an
//! extension, an extension of a set of another app.
//!
//! `NavUserAccountHelper.GetPermissionSetRelations` reads the same rows with [`Extensions::OtherApps`]: it measured that the
//! includes of every extension of other apps are listed with the set's own, merged by Role ID (assumption
//! `permission-set-relations`, corpus-pr2029:"LT PS Other App Extensions"). The table itself is not read for such a set in any
//! corpus case, so a read of the table keeps refusing it.

use super::mat::Entry;
use super::objects::{Catalog, prop};
use super::permissions::name_list;
use super::{Providers, blank, option, pos};
use al_builtins::value::Value;
use al_data::TableDef;
use al_ir::{ObjKind, ObjectHead};
use std::collections::{HashMap, HashSet};

fn role_id(name: &str) -> Value {
    Value::Code(name.to_uppercase().chars().take(30).collect())
}

/// Which extensions of a set that sit in another app than the set are served.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum Extensions {
    /// None: the row of such a set is refused when read (a read of the table).
    SameApp,
    /// Their includes join the set's own (`GetPermissionSetRelations`, corpus-pr2029:"LT PS Other App Extensions").
    OtherApps,
}

pub(super) fn metadata_permission_set_rel_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    metadata_rel_entries(&p.engine(), t, Extensions::SameApp)
}

fn repeats(names: &[String]) -> bool {
    names.iter().enumerate().any(|(i, n)| names[..i].contains(n))
}

fn not_compilable(set: &str) -> String {
    format!(
        "Metadata Permission Set Rel.: permission set '{set}' (or an extension) names a set twice in one list, or includes and excludes one set (BC does not compile it; not pinned)"
    )
}

/// The rows of the table, with the refusals of a row the pins do not cover as poisoned entries.
pub(crate) fn metadata_rel_entries(engine: &crate::Engine, t: &TableDef, extensions: Extensions) -> Vec<Entry> {
    let c = Catalog::new(engine);
    let sets: Vec<&ObjectHead> = c
        .objects
        .iter()
        .filter(|o| o.kind == ObjKind::PermissionSet && o.id.is_some())
        .collect();
    // SUPER and SECURITY carry the null App ID (permissions.rs, corpus:"Test Metadata Perm. Set").
    let app_of = |o: &ObjectHead| {
        let role = o.name.to_uppercase();
        if role == "SUPER" || role == "SECURITY" {
            [0; 16]
        } else {
            c.owner(o)
        }
    };
    let mut by_name: HashMap<String, Vec<&ObjectHead>> = HashMap::new();
    for o in &sets {
        by_name.entry(o.name.to_lowercase()).or_default().push(o);
    }
    let mut out = Vec::new();
    for o in &sets {
        let app = app_of(o);
        let key = |related_app: [u8; 16], related: Value| {
            let mut r = blank(t);
            r[pos(t, 1)] = Value::Guid(app);
            r[pos(t, 2)] = role_id(&o.name);
            r[pos(t, 3)] = Value::Guid(related_app);
            r[pos(t, 4)] = related;
            r
        };
        let mut includes = name_list(*o, "IncludedPermissionSets");
        let excludes = name_list(*o, "ExcludedPermissionSets");
        // BC does not compile a name twice in one list, or a set both included and excluded in one object (AL0261, AL0740:
        // corpus PR 2029, must-not-compile 4020-4027), so no measured answer exists for it: refuse (the sema check
        // `alcodes/permission_set_lists.rs` rejects the measured shapes of a workspace app before the run).
        let mut unpinned = (extensions == Extensions::OtherApps
            && (repeats(&includes) || repeats(&excludes) || includes.iter().any(|n| excludes.contains(n))))
        .then(|| not_compilable(&o.name));
        for e in c
            .objects
            .iter()
            .filter(|e| e.kind == ObjKind::PermissionSetExtension && e.extends_id == o.id)
        {
            if prop(e, "ExcludedPermissionSets").is_some() {
                unpinned = Some(format!(
                    "Metadata Permission Set Rel.: permission set '{}' has an extension that excludes sets (not pinned)",
                    o.name
                ));
            } else if extensions == Extensions::SameApp && c.owner(e) != c.owner(*o) {
                unpinned = Some(format!(
                    "Metadata Permission Set Rel.: permission set '{}' has an extension in another app (not pinned)",
                    o.name
                ));
            }
            let added = name_list(e, "IncludedPermissionSets");
            if extensions == Extensions::OtherApps && repeats(&added) {
                unpinned = Some(not_compilable(&o.name));
            }
            includes.extend(added);
        }
        if let Some(why) = unpinned {
            out.push(Entry::poisoned(key([0; 16], Value::Code(Default::default())), why));
            continue;
        }
        // For `GetPermissionSetRelations` one row per key (corpus-pr2029:"LT PS Other App Extensions"/X_Dup_*, 27.5, 28.5 and 29.0): an include that the set's extension
        // names again, that two extensions both name, or that an extension of another app adds to an excluded set is one row, and
        // the set's own exclude stays (the exclude is listed first).
        let mut seen = HashSet::new();
        for (ty, names) in [(1, excludes), (0, includes)] {
            for n in names {
                if extensions == Extensions::OtherApps && !seen.insert(n.clone()) {
                    continue;
                }
                match by_name.get(&n).map(Vec::as_slice) {
                    Some([target]) => {
                        let mut r = key(app_of(target), role_id(&target.name));
                        r[pos(t, 5)] = option(t, 5, ty);
                        out.push(Entry::ok(r));
                    }
                    _ => out.push(Entry::poisoned(
                        key([0; 16], role_id(&n)),
                        format!(
                            "Metadata Permission Set Rel.: permission set '{}' names `{n}`, which is not one set (not pinned)",
                            o.name
                        ),
                    )),
                }
            }
        }
    }
    out
}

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
//! Not pinned, so the row is refused when read: an entry that names no set or more than one set, an exclude added by an
//! extension, an extension of a set of another app, and a name twice in one list or a set both included and excluded (BC
//! does not compile it, corpus PR 2029 must-not-compile 4020-4027) beside a name that reaches both.
//!
//! `NavUserAccountHelper.GetPermissionSetRelations` reads the same rows with [`Extensions::OtherApps`]: the includes of every
//! extension of another app are listed with the set's own, merged by Role ID, one item per include
//! (`permission-set-relations`, corpus-pr2029:"LT PS Other App Extensions"). An extension is matched by the resolved base
//! object (its id and app, `Object::extends_app`), not by its numeric id alone, so a sibling app's set of the same id never
//! picks up the include (review of PR 10443). The table itself is not read for such a set in any corpus case, so a direct
//! read of the table keeps refusing it.

use super::mat::Entry;
use super::objects::{Catalog, prop};
use super::permissions::name_list;
use super::{Providers, blank, option, pos};
use al_builtins::value::Value;
use al_data::TableDef;
use al_ir::{ObjKind, ObjectHead};
use std::collections::{HashMap, HashSet};

fn role_string(name: &str) -> String {
    name.to_uppercase().chars().take(30).collect()
}

/// Which extensions of a set that sit in another app than the set are served.
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum Extensions {
    /// None: the row of such a set is refused when read (a read of the table).
    SameApp,
    /// Their includes join the set's own (corpus-pr2029:"LT PS Other App Extensions").
    OtherApps,
}

/// One relation the relation table holds, without the table's row layout: what `GetPermissionSetRelations` walks and what
/// [`metadata_rel_entries`] lays out per the table definition. `unserved` names why the set's relations are not served: the
/// walk refuses when it reaches the set, and the table read refuses a row of it.
#[derive(Clone)]
pub(crate) struct Relation {
    pub role: String,
    pub app: [u8; 16],
    pub related_app: [u8; 16],
    pub related_role: String,
    /// 0 Include, 1 Exclude.
    pub kind: i32,
    pub unserved: Option<String>,
}

pub(super) fn metadata_permission_set_rel_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    metadata_rel_entries(&p.engine(), t, Extensions::SameApp)
}

fn repeats(names: &[String]) -> bool {
    names.iter().enumerate().any(|(i, n)| names[..i].contains(n))
}

fn not_compilable(set: &str) -> String {
    format!(
        "Metadata Permission Set Rel.: permission set '{set}' (or an extension) names a set twice in one list, or includes \
         and excludes one set, which BC does not compile (not pinned)"
    )
}

/// The relation rows the set objects declare, with the includes of extensions of another app merged for [`Extensions::OtherApps`].
/// This builds the rows from the catalog alone, so the member serves them without the table's compiled definition (review of
/// PR 10443, HIGH 1).
pub(crate) fn metadata_relations(engine: &crate::Engine, extensions: Extensions) -> Vec<Relation> {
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
        let base_owner = c.owner(*o);
        let mut includes = name_list(*o, "IncludedPermissionSets");
        let excludes = name_list(*o, "ExcludedPermissionSets");
        // BC does not compile a name twice in one list, or a set both included and excluded in one object (AL0261, AL0740:
        // corpus PR 2029 must-not-compile 4020-4027), so no measured answer exists for it: refuse (the sema check for the
        // measured shapes is a later change, corpus PR 2029).
        let mut unpinned = (extensions == Extensions::OtherApps
            && (repeats(&includes) || repeats(&excludes) || includes.iter().any(|n| excludes.contains(n))))
        .then(|| not_compilable(&o.name));
        // The extensions of this set, by the resolved base identity (id and app), not the numeric id alone (review of PR
        // 10443, HIGH 2): a sibling app's set of the same id never picks up another app's extension.
        let exts: Vec<&ObjectHead> = c
            .objects
            .iter()
            .filter(|e| {
                e.kind == ObjKind::PermissionSetExtension && e.extends_id == o.id && e.extends_app == Some(o.app)
            })
            .collect();
        // The measured extension shapes are none, one (its own app or another), and two of two other apps
        // (corpus-pr2029:"LT PS Other App Extensions" X_NoExtension, X_OneExtension, X_TwoExtensions). Every other
        // layout refuses by its own shape: two in one other app, two in the base app, three or more extensions, and an
        // own-app extension beside another app's (review of PR 10443, HIGH 5).
        if extensions == Extensions::OtherApps {
            let owners: Vec<[u8; 16]> = exts.iter().map(|e| c.owner(*e)).collect();
            let own = owners.iter().filter(|&&owner| owner == base_owner).count();
            let other: Vec<[u8; 16]> = owners.into_iter().filter(|&owner| owner != base_owner).collect();
            let other_apps: HashSet<[u8; 16]> = other.iter().copied().collect();
            let shape = if exts.len() <= 1 {
                None
            } else if own > 0 && !other.is_empty() {
                Some("an extension of the set's own app and one of another app".to_string())
            } else if exts.len() == 2 {
                match (own, other_apps.len()) {
                    (2, _) => Some("two extensions of the set's own app".to_string()),
                    (_, 1) => Some("two extensions in one other app".to_string()),
                    _ => None,
                }
            } else if own > 0 {
                Some(format!("{} extensions of the set's own app", exts.len()))
            } else {
                let apps = other_apps.len();
                Some(format!(
                    "{} extensions in {apps} other app{}",
                    exts.len(),
                    if apps == 1 { "" } else { "s" }
                ))
            };
            if let Some(shape) = shape {
                unpinned = Some(format!(
                    "Metadata Permission Set Rel.: permission set '{}' is extended by {shape}, a shape the probe did not \
                     measure (not pinned)",
                    o.name
                ));
            }
        }
        for e in &exts {
            if prop(*e, "ExcludedPermissionSets").is_some() {
                unpinned = Some(format!(
                    "Metadata Permission Set Rel.: permission set '{}' has an extension that excludes sets (not pinned)",
                    o.name
                ));
            } else if extensions == Extensions::SameApp && c.owner(*e) != c.owner(*o) {
                unpinned = Some(format!(
                    "Metadata Permission Set Rel.: permission set '{}' has an extension in another app (not pinned)",
                    o.name
                ));
            }
            let added = name_list(*e, "IncludedPermissionSets");
            if extensions == Extensions::OtherApps && repeats(&added) {
                unpinned = Some(not_compilable(&o.name));
            }
            includes.extend(added);
        }
        if let Some(why) = unpinned {
            out.push(Relation {
                role: role_string(&o.name),
                app,
                related_app: [0; 16],
                related_role: String::new(),
                kind: 0,
                unserved: Some(why),
            });
            continue;
        }
        // For `GetPermissionSetRelations` one row per key (corpus-pr2029:"LT PS Other App Extensions", the same on the three
        // measured majors): an include that the set's extension names again, that two extensions both name, or an
        // extension of another app adds to an excluded set is one row, and the set's own exclude stays (the exclude is
        // listed first). A direct read of the table keeps main's include-first order: both rows go to the stable sort and
        // primary-key deduplication (`mat.rs`), which keeps the first, so include before exclude (review of PR 10443, HIGH 3).
        let mut seen = HashSet::new();
        let ordered: [(i32, &[String]); 2] = if extensions == Extensions::OtherApps {
            [(1, excludes.as_slice()), (0, includes.as_slice())]
        } else {
            [(0, includes.as_slice()), (1, excludes.as_slice())]
        };
        for (ty, names) in ordered {
            for n in names {
                if extensions == Extensions::OtherApps && !seen.insert(n.clone()) {
                    continue;
                }
                match by_name.get(n).map(Vec::as_slice) {
                    Some([target]) => out.push(Relation {
                        role: role_string(&o.name),
                        app,
                        related_app: app_of(target),
                        related_role: role_string(&target.name),
                        kind: ty,
                        unserved: None,
                    }),
                    _ => out.push(Relation {
                        role: role_string(&o.name),
                        app,
                        related_app: [0; 16],
                        related_role: role_string(n),
                        kind: ty,
                        unserved: Some(format!(
                            "Metadata Permission Set Rel.: permission set '{}' names `{n}`, which is not one set (not pinned)",
                            o.name
                        )),
                    }),
                }
            }
        }
    }
    out
}

/// The rows of the table, with the refusals of a row the pins do not cover as poisoned entries.
pub(crate) fn metadata_rel_entries(engine: &crate::Engine, t: &TableDef, extensions: Extensions) -> Vec<Entry> {
    metadata_relations(engine, extensions)
        .into_iter()
        .map(|r| {
            let mut row = blank(t);
            row[pos(t, 1)] = Value::Guid(r.app);
            row[pos(t, 2)] = Value::Code(r.role.into());
            row[pos(t, 3)] = Value::Guid(r.related_app);
            row[pos(t, 4)] = Value::Code(r.related_role.into());
            match r.unserved {
                Some(why) => Entry::poisoned(row, why),
                None => {
                    row[pos(t, 5)] = option(t, 5, r.kind);
                    Entry::ok(row)
                }
            }
        })
        .collect()
}

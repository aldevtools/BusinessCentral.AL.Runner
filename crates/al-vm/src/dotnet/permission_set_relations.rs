//! `NavUserAccountHelper.GetPermissionSetRelations(roleId, appId, scope, maxLevel)`: the include and exclude relations of a
//! permission set as a `NavPermissionSetRelation[]` (al-runner issue 10439). It reads the Metadata Permission Set Rel. rows
//! (scope System, 2000000252, `platform/permission_set_rel.rs`) and the Tenant Permission Set Rel. rows (scope Tenant,
//! 2000000253) of the session.
//!
//! Measured by corpus PR 2029 (merged) on the three measured majors (assumption `permission-set-relations`;
//! corpus-pr2029:"LT PS Perm Set Relations", corpus-pr2029:"LT PS Tenant Relations") and by the corpus PR 2423 cells
//! named below on 27.6 only:
//! - depth first walk; each node's relations are listed in the order of the related Role ID, then App ID, then scope; an item
//!   carries Indent = level (0 for the set's own relations) and is listed when Indent <= maxLevel, the walk descending along
//!   the chain until its end (chains of twelve sets, Indent 0 to 10, in both scopes are measured by the corpus PR 2423 cells
//!   S_DEPTH_* and T_DEPTH_* of LtPsR4Probe.al on 27.6 only; the corpus PR 2029 cells cover depth 0 to 4 on the three
//!   measured majors); a negative maxLevel, an unknown role and a set without
//!   relations answer an empty array; an excluded set's own relations are listed under it, and a set that two parents
//!   include is listed under both;
//! - an edge to a set on the path from the root (the root included) is left out in the Tenant rows; in the Metadata rows it
//!   refuses, because an extension of another app can include a set that includes the base set and form a cycle no probe
//!   measured;
//! - a Role ID argument that is not ASCII, has a leading or trailing blank, or is longer than 30 characters refuses: its
//!   Unicode case folding, Code comparison and truncation to the Role ID column were not measured (corpus PR 2029 cells
//!   for these shapes are proposed, not run);
//! - Scope System answers the Metadata rows, Scope Tenant the Tenant rows (a row needs no Tenant Permission Set row, a missing
//!   target is listed); scope 2 and -1 with a known Role ID, the null App ID and maxLevel 0 fail with
//!   `DotNetInvoke:NotImplemented`, message `Scope`; any other combination refuses naming the combination;
//! - punctuation sorts only in Tenant scope after a shared prefix and before a further character; other punctuation
//!   differences refuse naming the characters and position; a proper prefix over shared measured characters orders the
//!   shorter name first in both scopes (Tenant measured by corpus-pr2029:"LT PS Tenant Relations"/T_OrderPunctuation and
//!   corpus PR 2423 cell O_TEN_PFX; System measured by corpus PR 2423 cells O_SYS_PFX, next character letters, and
//!   O_SYS_PFX_* for space, `_`, `-`, `.`, `(`, a digit and the unmeasured `+`, `!`, `@`); equal Role IDs order the null
//!   App ID before a non-null App ID in Tenant scope for every storable scope pair: null Tenant beside own System
//!   (corpus-pr2029:"LT PS Tenant Relations"/T_Order and corpus PR 2423 cell O_TEN_EQ1), and both Tenant (O_TEN_EQ_TEN_TEN,
//!   O_TEN_EQ_TEN_TEN_BASE; the corpus PR 2423 cells on 27.6 only). A Tenant row with Related Scope System and no Related App
//!   ID refuses the walk of its set: BC raises on the measured inserts of such a row (`records/tenant_relation_insert.rs`),
//!   and the runner still accepts others. Two non-null App IDs and equal Role IDs in System scope refuse;
//! - only an unrestricted TestPermissions = Disabled session with no set assigned is served; a Restrictive test codeunit,
//!   an active mock and any assigned set refuse;
//! - a Tenant row answers none when the App ID argument is not the null App ID (corpus-pr2029:"LT PS Tenant Relations");
//! - a Metadata set that extensions of other apps extend lists the includes of every extension with its own, merged and
//!   ordered by Role ID (corpus-pr2029:"LT PS Other App Extensions" measured on the three majors for zero, one and two
//!   extensions; corpus PR 2423 cells X_TWOONE, X_TWOOWN, X_MIX, X_THREE and X_MANY measured on 27.6 only for up to five
//!   extensions across one to three apps, own-app and other-app extensions alike); an include that the set and an extension,
//!   or two extensions, both name is one item, and an extension that includes a set the base set excludes leaves the
//!   exclude (corpus-pr2029:"LT PS Other App Extensions" cells X_Dup_*).
//!
//! Version difference: a Metadata set asked with an App ID that is not the set's app. 27.5 and 28.5 ignore the argument (the
//! root items echo it), 29.0 answers none (corpus-pr2029:"LT PS Perm Set Relations"/M_AppMismatch;
//! `al_version::permission_set_relations_ignore_app_id`, a major the probe did not measure inherits the nearest). A set of the
//! null App ID (SECURITY, SUPER) answers and echoes the App ID argument when it is null, System Application's or Base
//! Application's, on all three majors (corpus-pr2029:"LT PS Other App Extensions").
//!
//! Refused, with their reasons below: Status, ExcludedByParent and PartiallyIncluded (permission math, no probe), the order of
//! siblings whose names differ in a character the probe did not measure, whose names share an unmeasured character before the
//! difference, or whose app ids the probe did not compare, a relation to a role whose rows sit under another App ID, an
//! extension that excludes sets (BC does not compile it), and a name twice in one list or a set included and excluded by one
//! set (AL0261 and AL0740, corpus PR 2029 must-not-compile 4020-4027: the direct read of the table still refuses such a set,
//! and here the walk of that set refuses). A relation row the pins do not cover refuses only the walk that reaches its set; a
//! table the store refuses refuses instead of answering a guessed empty array (review of PR 10443).
//!
//! The Metadata rows are built from the catalog alone, so the member does not need the table's compiled definition (review of
//! PR 10443, HIGH 1). An extension is matched by the resolved base object, id and app, not by the numeric id alone, so a
//! sibling app's set of the same id never picks it up (HIGH 2). A permission session other than an unrestricted one (a
//! Restrictive test codeunit, an active mock, direct, indirect or missing grants) refuses (HIGH 2). A Tenant row whose stored
//! Type or Related Scope is outside the measured ordinals poisons its set (HIGH 5). A bad scope outside the measured
//! combination (scope 2 and -1, known Role ID, null App ID, maxLevel 0), or beside an empty or malformed role or a negative
//! maxLevel, refuses (HIGH 1 and HIGH 4), and a maxLevel of -2147483648 refuses (HIGH 8). An extension layout serves
//! every measured fan-out by the merge rule; the earlier shape gate refused counts and apps (review round 3, HIGH 2).
//! These cells are named for the corpus in the review answer.

use super::registry::{MemberKind, Pin, RegistryMember, RegistryType};
use crate::Session;
use crate::platform::permission_set_rel::{Extensions, metadata_relations};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::dotnet_sigs::{PERMISSION_SET_RELATION, PERMISSION_SET_RELATION_ARRAY, USER_ACCOUNT_HELPER};
use al_builtins::native::{Signal, raise, text_of, unsupported};
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use al_data::TableDef;
use std::cell::RefCell;
use std::cmp::Ordering;
use std::rc::Rc;

/// The pin every member names: the assumption and the corpus probes behind it.
pub(super) const PIN: &str = "assumption permission-set-relations: corpus PR 2029 (merged, not pinned yet), probe \
    tests/al-language-onprem-dotnet/dotnet/permission-set-relations/LtPsPermSetRelations.al, cells LT PS Perm Set Relations, \
    LT PS Tenant Relations and LT PS Other App Extensions on the three measured majors, and corpus PR 2423 (open) \
    tests/al-language-onprem-dotnet/dotnet/permission-set-relations/LtPsR4Probe.al (codeunit 99259 LT PS Probe R4), cells \
    S_DEPTH_*, T_DEPTH_*, O_SYS_PFX, O_SYS_PFX_*, O_TEN_EQ1, O_TEN_EQ_TEN_TEN, O_TEN_PFX, X_TWOONE, X_TWOOWN, X_MIX, X_THREE \
    and X_MANY, measured on 27.6 only";

const METADATA_REL: u32 = 2_000_000_252;
const TENANT_REL: u32 = 2_000_000_253;
const SYSTEM_APPLICATION_APP_ID: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";
const SYSTEM: i32 = 0;
const TENANT: i32 = 1;

/// One relation row.
struct Rel {
    role: String,
    app: [u8; 16],
    related_app: [u8; 16],
    related_role: String,
    related_scope: i32,
    kind: i32,
    /// Why the set's relations are not served (a poisoned row): the walk refuses when it reaches the set, no other.
    unserved: Option<String>,
}

/// A permission set as the walk addresses it.
#[derive(Clone, PartialEq)]
struct Node {
    role: String,
    app: [u8; 16],
    scope: i32,
}

fn refuse<T>(why: &str) -> Result<T, Signal> {
    // A reason of a poisoned table row already ends in " (not pinned)".
    let why = why.strip_suffix(" (not pinned)").unwrap_or(why);
    unsupported(format!(
        "DotNet {USER_ACCOUNT_HELPER}.GetPermissionSetRelations: {why} (not pinned, assumption permission-set-relations)"
    ))
}

const SHARED_UNMEASURED_WHY: &str =
    "two related sets whose Role IDs share a character whose sort position was not measured, then differ";
const UNMEASURED_DIFFERENCE_WHY: &str =
    "two related sets whose Role IDs differ in a character whose sort position was not measured";

fn text(v: &Value) -> Option<String> {
    text_of(v).map(|t| t.to_string())
}

fn ordinal(v: &Value) -> Option<i32> {
    match v {
        Value::Option(n, _) | Value::Integer(n) => Some(*n),
        _ => None,
    }
}

/// The Role ID argument the walk may compare with the stored keys, which the row builder upper-cases as Unicode
/// (`permission_set_rel.rs`). The ASCII-only fold is measured for an ASCII name (`M_Role_LowerCase`); any other shape was not
/// probed, so it refuses rather than answer a guessed empty array (corpus PR 2029 cells for these shapes are proposed).
fn role_argument(role: &str) -> Result<(), Signal> {
    if !role.is_ascii() {
        return refuse("a Role ID argument with a non-ASCII character: its case folding was not measured");
    }
    if role.trim() != role {
        return refuse("a Role ID argument with a leading or trailing blank: its Code comparison was not measured");
    }
    if role.len() > 30 {
        return refuse(
            "a Role ID argument longer than 30 characters: its truncation to the Role ID column was not measured",
        );
    }
    Ok(())
}

/// The rows of one relation table. The Metadata rows are built from the catalog alone, so the member serves them without the
/// table's compiled definition (review of PR 10443, HIGH 1). The Tenant table is stored (demand compiles every stored
/// platform table) and read through its rows; a row whose stored Type or Related Scope is outside the measured ordinals
/// poisons its set, so the walk refuses when it reaches it (review of PR 10443, HIGH 5).
fn rel_rows(s: &mut Session, table: u32) -> Result<Vec<Rel>, Signal> {
    if table == METADATA_REL {
        // The Metadata rows with the includes of extensions of other apps (corpus-pr2029:"LT PS Other App Extensions"). An
        // entry no pin covers is kept with its reason: the walk refuses when it reaches that set.
        return Ok(metadata_relations(&s.engine, Extensions::OtherApps)
            .into_iter()
            .map(|r| Rel {
                role: r.role,
                app: r.app,
                related_app: r.related_app,
                related_role: r.related_role,
                related_scope: SYSTEM,
                kind: r.kind,
                unserved: r.unserved,
            })
            .collect());
    }
    let Some(t) = s.table_def(table) else {
        return refuse("the Tenant Permission Set Rel. table is not compiled in this session");
    };
    let col = |t: &TableDef, n: &str| t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(n));
    let (Some(app), Some(role), Some(rapp), Some(rrole), Some(kind)) = (
        col(&t, "App ID"),
        col(&t, "Role ID"),
        col(&t, "Related App ID"),
        col(&t, "Related Role ID"),
        col(&t, "Type"),
    ) else {
        return refuse("a relation table column is missing");
    };
    let rscope = col(&t, "Related Scope");
    let cx = s.cx.clone();
    let rows = s.all_rows(&cx, &t)?;
    let guid = |v: &Value| match v {
        Value::Guid(g) => Some(*g),
        _ => None,
    };
    let mut out = Vec::new();
    for r in rows {
        let Some(role) = text(&r[role]) else {
            return refuse("a relation row has a value of an unexpected kind");
        };
        let poison = |why: String| Rel {
            role: role.clone(),
            app: [0; 16],
            related_app: [0; 16],
            related_role: String::new(),
            related_scope: SYSTEM,
            kind: 0,
            unserved: Some(why),
        };
        let (Some(app), Some(related_app), Some(related_role), Some(kind)) =
            (guid(&r[app]), guid(&r[rapp]), text(&r[rrole]), ordinal(&r[kind]))
        else {
            return refuse("a relation row has a value of an unexpected kind");
        };
        // Type 0 Include and 1 Exclude; Related Scope 0 System and 1 Tenant are the only ordinals the probe measured
        // (corpus-pr2029:"LT PS Tenant Relations" T_Chain_Depths, T_Order). A row outside them is not pinned: the walk
        // refuses when it reaches the set (review of PR 10443, HIGH 5).
        if !matches!(kind, 0 | 1) {
            out.push(poison(format!(
                "Tenant Permission Set Rel.: permission set '{role}' has a relation with Type {kind}, outside Include and \
                 Exclude (not pinned)"
            )));
            continue;
        }
        let related_scope = match rscope {
            Some(c) => ordinal(&r[c]),
            None => Some(SYSTEM),
        };
        let Some(related_scope) = related_scope else {
            return refuse("a relation row has a Related Scope of an unexpected kind");
        };
        if !matches!(related_scope, SYSTEM | TENANT) {
            out.push(poison(format!(
                "Tenant Permission Set Rel.: permission set '{role}' has a relation with Related Scope {related_scope}, \
                 outside System and Tenant (not pinned)"
            )));
            continue;
        }
        // BC does not store this row for the measured inserts (`records/tenant_relation_insert.rs`; SUPER and SECURITY:
        // corpus-pr2655:"LT TenantRel Super Write"/Insert_RelatedSuper_SystemScope). The runner still accepts some of them, so
        // the walk has no measured answer.
        if related_scope == SYSTEM && related_app == [0; 16] {
            out.push(poison(format!(
                "Tenant Permission Set Rel.: permission set '{role}' has a relation with Related Scope System and no Related \
                 App ID (not pinned)"
            )));
            continue;
        }
        out.push(Rel {
            role,
            app,
            related_app,
            related_role,
            related_scope,
            kind,
            unserved: None,
        });
    }
    Ok(out)
}

/// A rank per character of the sibling order the probe measured: space < `_` < `-` < `.` < `(` < digits < letters
/// (corpus-pr2029:"LT PS Tenant Relations"/T_OrderPunctuation); any other character is not measured.
fn rank(c: char) -> Option<u32> {
    match c.to_ascii_uppercase() {
        ' ' => Some(0),
        '_' => Some(1),
        '-' => Some(2),
        '.' => Some(3),
        '(' => Some(4),
        d @ '0'..='9' => Some(10 + d as u32 - '0' as u32),
        l @ 'A'..='Z' => Some(30 + l as u32 - 'A' as u32),
        _ => None,
    }
}

/// Whether `c` is one of the punctuation characters the measured rank covers (space, `_`, `-`, `.`, `(`); digits and
/// letters sort after them.
fn punctuation_rank(c: char) -> bool {
    matches!(rank(c), Some(r) if r < 10)
}

/// The order of two sibling nodes: Role ID, then App ID (a null App ID first), then scope. Two different non-null App IDs,
/// an unmeasured character at the first difference, and a difference after a shared character whose sort position was not
/// measured are refused (review of PR 10443, HIGH 7: the shared unmeasured character must not be skipped unranked).
/// Punctuation rank is used only at the measured position and scope: Tenant scope, after a shared prefix and before a
/// further character (review of PR 10443, HIGH 3). A proper prefix over shared measured characters orders the shorter
/// name first in both scopes (Tenant: corpus-pr2029:"LT PS Tenant Relations"/T_OrderPunctuation and O_TEN_PFX; System
/// next character letters: O_SYS_PFX, and space, `_`, `-`, `.`, `(`, a digit, `+`, `!`, `@`: O_SYS_PFX_*). Equal Role
/// IDs order the null App ID first only in Tenant scope (measured pairs O_TEN_EQ1 and O_TEN_EQ_TEN_TEN; a row with the
/// null App ID and Related Scope System is refused by the table, O_TEN_EQ_SYS_TEN); two non-null App IDs and one App ID in
/// two scopes refuse (review round 3, HIGH 3; round 4, HIGH 1 and HIGH 2).
fn order(a: &Node, b: &Node) -> Result<Ordering, Signal> {
    let (mut x, mut y) = (a.role.chars().peekable(), b.role.chars().peekable());
    let mut shared_unmeasured = false;
    let mut pos = 0usize;
    loop {
        match (x.next(), y.next()) {
            (None, None) => break,
            (None, Some(_)) => {
                if shared_unmeasured {
                    return refuse(SHARED_UNMEASURED_WHY);
                }
                return Ok(Ordering::Less);
            }
            (Some(_), None) => {
                if shared_unmeasured {
                    return refuse(SHARED_UNMEASURED_WHY);
                }
                return Ok(Ordering::Greater);
            }
            (Some(p), Some(q)) if p.eq_ignore_ascii_case(&q) => {
                if rank(p).is_none() {
                    shared_unmeasured = true;
                }
                pos += 1;
            }
            (Some(p), Some(q)) => {
                if shared_unmeasured {
                    return refuse(SHARED_UNMEASURED_WHY);
                }
                match (rank(p), rank(q)) {
                    (Some(pr), Some(qr)) => {
                        if punctuation_rank(p) || punctuation_rank(q) {
                            let more = x.peek().is_some() && y.peek().is_some();
                            let measured = a.scope == TENANT && b.scope == TENANT && pos > 0 && more;
                            if !measured {
                                let scope = match (a.scope, b.scope) {
                                    (SYSTEM, SYSTEM) => "System",
                                    (TENANT, TENANT) => "Tenant",
                                    _ => "mixed",
                                };
                                return refuse(&format!(
                                    "two related sets whose Role IDs differ by punctuation '{p}' and '{q}' at position \
                                     {pos} in {scope} scope: punctuation is measured only in the Tenant scope after a \
                                     shared prefix and before a further character"
                                ));
                            }
                        }
                        return Ok(pr.cmp(&qr));
                    }
                    _ => return refuse(UNMEASURED_DIFFERENCE_WHY),
                }
            }
        }
    }
    let null = [0u8; 16];
    if a.app != b.app {
        let one_null = a.app == null || b.app == null;
        if one_null {
            // Only the Metadata rows (SECURITY, SUPER) reach this with the null App ID in System scope: `rel_rows` refuses the
            // walk of a Tenant row like that.
            let null_scope = if a.app == null { a.scope } else { b.scope };
            if null_scope == SYSTEM {
                return refuse(
                    "two related sets of one Role ID, one of them with the null App ID in System scope: their order was not measured",
                );
            }
        }
        return match (a.app == null, b.app == null) {
            (true, _) => Ok(Ordering::Less),
            (_, true) => Ok(Ordering::Greater),
            _ => refuse("two related sets of one Role ID under two non-null App IDs: their order was not measured"),
        };
    }
    if a.scope != b.scope {
        return refuse("two related sets of one Role ID under one App ID in two scopes: their order was not measured");
    }
    Ok(Ordering::Equal)
}

/// The relation rows of the walk, per scope, read on first use.
struct Tables {
    system: Option<Vec<Rel>>,
    tenant: Option<Vec<Rel>>,
}

impl Tables {
    fn of(&mut self, s: &mut Session, scope: i32) -> Result<&[Rel], Signal> {
        let (slot, table) = if scope == TENANT {
            (&mut self.tenant, TENANT_REL)
        } else {
            (&mut self.system, METADATA_REL)
        };
        if slot.is_none() {
            *slot = Some(rel_rows(s, table)?);
        }
        Ok(slot.as_deref().unwrap_or_default())
    }

    /// The root of the walk: the set `role` (without case) of `scope`, if it has rows. A Metadata set asked with an App ID that
    /// is not its app is served by version: 27.5 and 28.5 ignore the argument, 29.0 answers none
    /// (corpus-pr2029:"LT PS Perm Set Relations"/M_AppMismatch; `al_version::permission_set_relations_ignore_app_id`). Rows of
    /// one role under two apps are refused.
    fn root(&mut self, s: &mut Session, role: &str, app: [u8; 16], scope: i32) -> Result<Option<Node>, Signal> {
        let rows = self.of(s, scope)?;
        let named: Vec<&Rel> = rows.iter().filter(|r| r.role.eq_ignore_ascii_case(role)).collect();
        let Some(first) = named.first() else {
            return Ok(None);
        };
        if let Some(why) = named.iter().find_map(|r| r.unserved.as_deref()) {
            return refuse(why);
        }
        if named.iter().any(|r| r.app != first.app) {
            return refuse("relation rows of the Role ID sit under two App IDs");
        }
        if first.app != app {
            if scope != SYSTEM {
                return refuse("relation rows of the Role ID sit under another App ID than the one asked for");
            }
            if first.app == [0; 16] {
                // SUPER and SECURITY (null App ID): asked with the null App ID, System Application's or Base Application's, they
                // answer and echo the argument on the three measured majors alike (corpus-pr2029:"LT PS Other App Extensions",
                // cells X_Security_SystemAppArgument, X_Security_BaseAppArgument and X_Super_SystemAppArgument). Another
                // App ID is not measured.
                if ![SYSTEM_APPLICATION_APP_ID, al_ir::BASE_APPLICATION_APP_ID]
                    .iter()
                    .any(|id| al_builtins::ops::parse_guid(id) == Some(app))
                {
                    return refuse(
                        "a set with the null App ID asked with an App ID other than null, System Application's or Base Application's",
                    );
                }
            } else {
                let target = s.engine.target.as_ref();
                if !al_builtins::assumptions::inherited_in(
                    target,
                    al_version::permission_set_relations_ignore_app_id(target),
                ) {
                    return Ok(None);
                }
            }
        }
        Ok(Some(Node {
            role: first.role.clone(),
            app: first.app,
            scope,
        }))
    }

    /// The rows of the set `role` (without case) of `scope` under `app`. Rows of that role under another App ID are refused:
    /// whether a relation to it reaches them is not measured.
    fn rows_of(&mut self, s: &mut Session, role: &str, app: [u8; 16], scope: i32) -> Result<Vec<usize>, Signal> {
        let rows = self.of(s, scope)?;
        let named: Vec<usize> = (0..rows.len())
            .filter(|&i| rows[i].role.eq_ignore_ascii_case(role))
            .collect();
        if let Some(why) = named.iter().find_map(|&i| rows[i].unserved.as_deref()) {
            return refuse(why);
        }
        if named.iter().any(|&i| rows[i].app != app) {
            return refuse("relation rows of the Role ID sit under another App ID than the one asked for");
        }
        Ok(named)
    }
}

/// Whether a relation to `child` is left out because `child` already sits on `path`: measured for a Tenant chain
/// (`TenantScope_ChainAndCycle`), but a Metadata edge can form a cycle only through an extension of another app, which no probe
/// measured, so such an edge refuses.
fn path_edge(child: &Node, path: &[Node]) -> Result<bool, Signal> {
    if !path.contains(child) {
        return Ok(false);
    }
    if path.iter().any(|n| n.scope == SYSTEM) {
        return refuse(
            "an edge back onto a set on the current path through a Metadata set: an extension can form a cycle no probe measured",
        );
    }
    Ok(true)
}

struct Walk {
    depth: i32,
    /// The App ID the root items carry: the argument (27.5 and 28.5 echo it for a Metadata set of another app).
    root_app: [u8; 16],
    items: Vec<Value>,
}

impl Walk {
    fn descend(
        &mut self,
        s: &mut Session,
        tables: &mut Tables,
        node: &Node,
        path: &mut Vec<Node>,
        indent: i32,
    ) -> Result<(), Signal> {
        let idx = tables.rows_of(s, &node.role, node.app, node.scope)?;
        let rows = tables.of(s, node.scope)?;
        let mut children: Vec<(Node, usize)> = idx
            .iter()
            .map(|&i| {
                let r = &rows[i];
                let child = Node {
                    role: r.related_role.clone(),
                    app: r.related_app,
                    scope: r.related_scope,
                };
                (child, i)
            })
            .collect();
        let mut failure = None;
        children.sort_by(|a, b| {
            order(&a.0, &b.0).unwrap_or_else(|e| {
                failure.get_or_insert(e);
                Ordering::Equal
            })
        });
        if let Some(e) = failure {
            return Err(e);
        }
        for (child, i) in children {
            if path_edge(&child, path)? {
                continue;
            }
            let listed = item(&tables.of(s, node.scope)?[i], node.scope, indent, self.root_app);
            self.items.push(listed);
            if indent < self.depth {
                path.push(child.clone());
                self.descend(s, tables, &child, path, indent + 1)?;
                path.pop();
            }
        }
        Ok(())
    }
}

fn object(type_name: &str, state: Vec<Value>) -> Value {
    Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: type_name.into(),
        state: RefCell::new(state),
    })))
}

/// State of an item: RoleId, AppId, Scope, RelatedRoleId, RelatedAppId, RelatedScope, RelationType, Indent.
fn item(r: &Rel, scope: i32, indent: i32, root_app: [u8; 16]) -> Value {
    object(
        PERMISSION_SET_RELATION,
        vec![
            Value::Text(r.role.clone().into()),
            Value::Guid(if indent == 0 { root_app } else { r.app }),
            Value::Integer(scope),
            Value::Text(r.related_role.clone().into()),
            Value::Guid(r.related_app),
            Value::Integer(r.related_scope),
            Value::Integer(r.kind),
            Value::Integer(indent),
        ],
    )
}

/// The permission sessions the probe measured: only an unrestricted session (TestPermissions = Disabled with no set
/// assigned). A restricted or active mock session, a Restrictive test codeunit, runner permission sets, or any grant
/// shape (direct, indirect, missing) refuses until measured (review of PR 10443, HIGH 2).
fn permission_session_refusal(s: &Session) -> Option<String> {
    let restrictive_test = s
        .test_object()
        .is_some_and(|test| s.frames.get(s.test_frame_base()) == Some(&test) && !s.test_permissions_disabled());
    if s.permissions.is_none() && s.permission_roles.is_empty() && !s.runner_permission_sets && !restrictive_test {
        return None;
    }
    let mut states = Vec::new();
    if let Some(p) = s.permissions.as_ref() {
        let level = |id: u32| {
            p.level(crate::permissions::Access {
                kind: 0,
                id,
                op: crate::permissions::Op::Read,
            })
        };
        let word = |l: u8| match l {
            0 => "missing",
            1 => "direct",
            2 => "indirect",
            _ => "other",
        };
        states.push(format!(
            "the assigned sets give {} Read on Metadata Permission Set Rel. and {} Read on Tenant Permission Set Rel.",
            word(level(METADATA_REL)),
            word(level(TENANT_REL))
        ));
    }
    if !s.permission_roles.is_empty() {
        states.push(format!("an active mock assigned {}", s.permission_roles.join(", ")));
    }
    if s.runner_permission_sets {
        states.push("the test runner's permission sets are assigned".into());
    }
    if restrictive_test {
        states.push("the test codeunit's TestPermissions is not Disabled".into());
    }
    Some(format!(
        "a restricted permission session ({}): the probe measured only an unrestricted TestPermissions = Disabled \
         session with no set assigned",
        states.join("; ")
    ))
}

/// Whether `role` names a role the relation tables hold (Metadata catalog rows or stored Tenant rows).
fn scope_role_known(s: &mut Session, role: &str) -> Result<bool, Signal> {
    let meta = metadata_relations(&s.engine, Extensions::OtherApps);
    if meta.iter().any(|r| r.role.eq_ignore_ascii_case(role)) {
        return Ok(true);
    }
    if s.table_def(TENANT_REL).is_none() {
        return Ok(false);
    }
    let rows = rel_rows(s, TENANT_REL)?;
    Ok(rows.iter().any(|r| r.role.eq_ignore_ascii_case(role)))
}

/// `GetPermissionSetRelations(roleId, appId, scope, maxLevel)`.
pub(super) fn get_permission_set_relations(
    s: &mut Session,
    _: Option<&Rc<DotNetObject>>,
    args: &[Value],
) -> Result<Value, Signal> {
    let [role, Value::Guid(app), scope, Value::Integer(depth)] = args else {
        return refuse("takes (Text or Code, Guid, Integer or Option, Integer)");
    };
    let (Some(role), Some(scope)) = (text(role), ordinal(scope)) else {
        return refuse("takes (Text or Code, Guid, Integer or Option, Integer)");
    };
    assume(Assumption::PermissionSetRelations);
    if let Some(why) = permission_session_refusal(s) {
        return refuse(&why);
    }
    if scope != SYSTEM && scope != TENANT {
        // Measured with an ordinary known non-empty ASCII role, the null App ID and a depth of 0 (corpus PR 2029 cells
        // M_Scope_2, M_Scope_Minus1, T_Chain_Scope2, T_Chain_ScopeMinus1). Every other combination refuses until
        // measured (review of PR 10443, HIGH 1).
        if role.is_empty() {
            return refuse(
                "a scope other than System and Tenant beside an empty Role ID: their error precedence was not measured",
            );
        }
        role_argument(&role)?;
        if *depth < 0 {
            return refuse(
                "a scope other than System and Tenant beside a negative maxLevel: their error precedence was not measured",
            );
        }
        let role_known = scope_role_known(s, &role)?;
        let measured = matches!(scope, 2 | -1) && *depth == 0 && *app == [0; 16] && role_known;
        if !measured {
            let app_kind = if *app == [0; 16] {
                "the null App ID"
            } else {
                "a non-null App ID"
            };
            let role_kind = if role_known {
                "a known Role ID"
            } else {
                "an absent Role ID"
            };
            return refuse(&format!(
                "a scope error for scope {scope} at maxLevel {depth} with {role_kind} and {app_kind}: the measured \
                 cells name only scope 2 and -1 at maxLevel 0 with a known Role ID and the null App ID"
            ));
        }
        return raise(
            format!("A call to {USER_ACCOUNT_HELPER}.GetPermissionSetRelations failed with this message: Scope"),
            "DotNetInvoke:NotImplemented",
        );
    }
    role_argument(&role)?;
    // A negative maxLevel answers an empty array for every measured value (-1 and -2147483647); -2147483648 itself was not
    // run, so it refuses (review of PR 10443, HIGH 8).
    if *depth == i32::MIN {
        return refuse("a maxLevel of -2147483648: that boundary was not measured");
    }
    let mut tables = Tables {
        system: None,
        tenant: None,
    };
    let mut walk = Walk {
        depth: *depth,
        root_app: *app,
        items: Vec::new(),
    };
    // A Tenant row answers only for the null App ID (own and base app measured: corpus-pr2029:"LT PS Tenant Relations",
    // cell T_Chain_ArgumentMismatch).
    let asked = scope == SYSTEM || *app == [0; 16];
    if asked && *depth >= 0 {
        if let Some(node) = tables.root(s, &role, *app, scope)? {
            walk.descend(s, &mut tables, &node, &mut vec![node.clone()], 0)?;
        }
    }
    Ok(object(PERMISSION_SET_RELATION_ARRAY, walk.items))
}

/// The state a member of the array or of an item reads. Each read marks the assumption: the object can outlive the test that
/// called `GetPermissionSetRelations`.
fn this_state<'a>(this: Option<&'a Rc<DotNetObject>>, type_name: &str) -> Result<&'a RefCell<Vec<Value>>, Signal> {
    match this.map(|o| &o.kind) {
        Some(DotNetKind::Internal { type_name: t, state }) if t == type_name => {
            assume(Assumption::PermissionSetRelations);
            Ok(state)
        }
        _ => unsupported(format!("DotNet {type_name} member on something that is not one")),
    }
}

fn length(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    if !args.is_empty() {
        return unsupported(format!(
            "DotNet {PERMISSION_SET_RELATION_ARRAY}.Length takes no arguments"
        ));
    }
    let n = this_state(this, PERMISSION_SET_RELATION_ARRAY)?.borrow().len();
    Ok(Value::Integer(i32::try_from(n).unwrap_or(i32::MAX)))
}

fn get_value(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    let items = this_state(this, PERMISSION_SET_RELATION_ARRAY)?.borrow();
    match args {
        [Value::Integer(i)] => match usize::try_from(*i).ok().and_then(|i| items.get(i)) {
            Some(v) => Ok(v.clone()),
            None => unsupported(format!(
                "DotNet {PERMISSION_SET_RELATION_ARRAY}.GetValue out of range (not pinned)"
            )),
        },
        _ => unsupported(format!(
            "DotNet {PERMISSION_SET_RELATION_ARRAY}.GetValue takes one Integer index"
        )),
    }
}

/// The property at `at`, read from the item's state.
fn prop(this: Option<&Rc<DotNetObject>>, at: usize) -> Result<Value, Signal> {
    Ok(this_state(this, PERMISSION_SET_RELATION)?.borrow()[at].clone())
}

macro_rules! props {
    ($($f:ident => $i:expr),* $(,)?) => {
        $(fn $f(_: &mut Session, this: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
            prop(this, $i)
        })*
    };
}
props!(role_id => 0, app_id => 1, scope => 2, related_role_id => 3, related_app_id => 4, related_scope => 5,
    relation_type => 6, indent => 7);

fn status(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
    refuse(
        "Status, ExcludedByParent and PartiallyIncluded need the permission math of the set, which no probe measured",
    )
}

fn member(name: &str, kind: MemberKind, f: super::registry::MemberFn) -> RegistryMember {
    RegistryMember {
        name: name.into(),
        kind,
        pin: Pin::Probe(PIN.into()),
        call: f,
        call_ref: None,
    }
}

/// The member of `NavUserAccountHelper` (registered with the other members in `server_classes.rs`) and the two item types.
pub(super) fn helper_member() -> RegistryMember {
    member(
        "GetPermissionSetRelations",
        MemberKind::Call,
        get_permission_set_relations,
    )
}

pub fn types() -> Vec<RegistryType> {
    use MemberKind::Call;
    vec![
        RegistryType {
            clr_name: PERMISSION_SET_RELATION_ARRAY.into(),
            members: vec![member("Length", Call, length), member("GetValue", Call, get_value)],
        },
        RegistryType {
            clr_name: PERMISSION_SET_RELATION.into(),
            members: vec![
                member("RoleId", Call, role_id),
                member("AppId", Call, app_id),
                member("Scope", Call, scope),
                member("RelatedRoleId", Call, related_role_id),
                member("RelatedAppId", Call, related_app_id),
                member("RelatedScope", Call, related_scope),
                member("RelationType", Call, relation_type),
                member("Indent", Call, indent),
                member("Status", Call, status),
                member("ExcludedByParent", Call, status),
                member("PartiallyIncluded", Call, status),
            ],
        },
    ]
}

#[cfg(test)]
#[path = "permission_set_relations_tests.rs"]
mod tests;

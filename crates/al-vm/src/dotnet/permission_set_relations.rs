//! `NavUserAccountHelper.GetPermissionSetRelations(roleId, appId, scope, maxLevel)`: the include and exclude relations of a
//! permission set as a `NavPermissionSetRelation[]` (al-runner issue 10439). It reads the Metadata Permission Set Rel. rows
//! (scope System, 2000000252, `platform/permission_set_rel.rs`) and the Tenant Permission Set Rel. rows (scope Tenant,
//! 2000000253) of the session.
//!
//! Measured on 27.5, 28.5 and 29.0 (assumption `permission-set-relations`; corpus-pr2029:"LT PS Perm Set Relations",
//! corpus-pr2029:"LT PS Tenant Relations"):
//! - depth first walk; each node's relations are listed in the order of the related Role ID, then App ID, then scope; an item
//!   carries Indent = level (0 for the set's own relations) and is listed when Indent <= maxLevel; a negative maxLevel, an
//!   unknown role and a set without relations answer an empty array; an excluded set's own relations are listed under it, and
//!   a set that two parents include is listed under both;
//! - an edge to a set on the path from the root (the root included) is left out in the Tenant rows; in the Metadata rows it
//!   refuses, because an extension of another app can include a set that includes the base set and form a cycle no probe
//!   measured;
//! - a Role ID argument that is not ASCII, has a leading or trailing blank, or is longer than 30 characters refuses: its
//!   Unicode case folding, Code comparison and truncation to the Role ID column were not measured (corpus PR 2029 cells
//!   for these shapes are proposed, not run);
//! - Scope System answers the Metadata rows, Scope Tenant the Tenant rows (a row needs no Tenant Permission Set row, a missing
//!   target is listed); a scope other than 0 and 1 fails with `DotNetInvoke:NotImplemented`, message `Scope`;
//! - a Tenant row answers none when the App ID argument is not the null App ID (corpus-pr2029:"LT PS Tenant Relations");
//! - a Metadata set that extensions of other apps extend lists their includes with its own, merged and ordered by Role ID
//!   (corpus-pr2029:"LT PS Other App Extensions"); an include that the set and an extension, or two extensions, both name is
//!   one item, and an extension that includes a set the base set excludes leaves the exclude.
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
//! sibling app's set of the same id never picks it up (HIGH 2). A restricted permission session (a mock that assigns a set
//! lacking the grants behind these rows) refuses (HIGH 6). A Tenant row whose stored Type or Related Scope is outside the
//! measured ordinals poisons its set (HIGH 5). A bad scope beside an empty or malformed role, or a negative maxLevel, refuses
//! instead of raising `Scope` (the precedence was not measured, HIGH 4), and a maxLevel of -2147483648 refuses (HIGH 8). A
//! base set extended by its own app's extension beside another app's, or by more than two, refuses (HIGH 8). These cells are
//! named for the corpus in the review answer.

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

/// The pin every member names: the assumption and the open corpus probe behind it.
pub(super) const PIN: &str = "assumption permission-set-relations: corpus PR 2029 (open), probe \
    tests/al-language-onprem-dotnet/dotnet/permission-set-relations/LtPsPermSetRelations.al, LtPsTenantRelations.al, \
    LtPsOtherAppExtensions.al (cells LT PS Perm Set Relations, LT PS Tenant Relations, LT PS Other App Extensions; three \
    majors)";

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

/// The order of two sibling nodes: Role ID, then App ID (a null App ID first), then scope. Two different non-null App IDs,
/// an unmeasured character at the first difference, and a difference after a shared character whose sort position was not
/// measured are refused (review of PR 10443, HIGH 7: the shared unmeasured character must not be skipped unranked).
fn order(a: &Node, b: &Node) -> Result<Ordering, Signal> {
    let (mut x, mut y) = (a.role.chars(), b.role.chars());
    let mut shared_unmeasured = false;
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
            }
            (Some(p), Some(q)) => {
                if shared_unmeasured {
                    return refuse(SHARED_UNMEASURED_WHY);
                }
                match (rank(p), rank(q)) {
                    (Some(p), Some(q)) => return Ok(p.cmp(&q)),
                    _ => return refuse(UNMEASURED_DIFFERENCE_WHY),
                }
            }
        }
    }
    let null = [0u8; 16];
    if a.app != b.app {
        return match (a.app == null, b.app == null) {
            (true, _) => Ok(Ordering::Less),
            (_, true) => Ok(Ordering::Greater),
            _ => refuse("two related sets of one Role ID under two non-null App IDs: their order was not measured"),
        };
    }
    Ok(a.scope.cmp(&b.scope))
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
                // answer and echo the argument on 27.5, 28.5 and 29.0 alike (corpus-pr2029:"LT PS Other App Extensions",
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
    // The member reads the Metadata and Tenant relation tables. The probe cells ran as an unrestricted user
    // (`TestPermissions = Disabled`) and under a mock granting `All Objects` and SUPER; a session that a permission set
    // restricts and that cannot read both tables (a user whose access the probe did not measure) refuses rather than serve
    // the same answer (review of PR 10443, HIGH 6).
    if let Some(p) = s.permissions.as_ref() {
        let reads = |id: u32| {
            p.level(crate::permissions::Access {
                kind: 0,
                id,
                op: crate::permissions::Op::Read,
            }) > 0
        };
        if !reads(METADATA_REL) || !reads(TENANT_REL) {
            return refuse(
                "a restricted permission session that cannot read the relation tables: the member's result for such a \
                 user was not measured",
            );
        }
    }
    if scope != SYSTEM && scope != TENANT {
        // Measured with an ordinary non-empty ASCII role and a depth of 0 (corpus-pr2029 M_Scope_2, M_Scope_Minus1,
        // T_Chain_Scope2, T_Chain_ScopeMinus1). The error's precedence over the other argument checks was not measured, so a
        // malformed or empty role, or a negative depth, beside a bad scope refuses instead (review of PR 10443, HIGH 4).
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

fn this_state<'a>(this: Option<&'a Rc<DotNetObject>>, type_name: &str) -> Result<&'a RefCell<Vec<Value>>, Signal> {
    match this.map(|o| &o.kind) {
        Some(DotNetKind::Internal { type_name: t, state }) if t == type_name => Ok(state),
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

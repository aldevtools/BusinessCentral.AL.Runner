//! The in-memory Graph Microsoft's "MockGraphQuery Test Library" fills (ADR-014 section 1): the server class
//! `Microsoft.Dynamics.Nav.AzureADGraphClient.MockGraphQuery`, the model classes it holds (`UserInfo`, `GroupInfo`,
//! `RoleInfo`, `ServicePlanInfo`, `SkuInfo`, `LicenseUnitsInfo`) and the collections it answers. `GraphQuery(mock)`
//! reads it (`graph_query.rs` calls the lookups here). Everything is pinned by corpus Y58MockGraphQuery.al (codeunits
//! 61455 and 61456, BC 27.5, 28.5 and 29.0 alike), or runs through the assumption `mock-graph-query-sku-members` (the
//! SkuInfo members, `LicenseUnitsInfo`, `GetEnumerator` and the second SKU with a held SkuId: corpus PR 3041, not in
//! the pin); any other shape refuses.
//!
//! Served: the constructors, the settable scalar properties of the five classes, the mock's `Add*` members, the lookups
//! of a user by object id (also case-insensitive), principal name and authorization email, the current user, a user's
//! assigned plans, the directory roles, group lookups and members, the subscribed SKUs, the Microsoft 365 flag and the
//! environment security group. The mock keeps the instances it is given (a later change shows on the next read). A user,
//! group or plan an `Add*` call names must be one the mock holds. A collection of more than one item walks only where
//! the file shows the order (a user's assigned plans); a property no statement set reads only where the file shows its
//! default (a new UserInfo). Case-insensitive matches compare ASCII text; any other difference refuses.
//!
//! State: a class instance holds one slot per property of its [`Class`]; the mock holds the `M_*` slots; a collection
//! holds `[Integer(flags), Integer(version), Integer(stamp), deps, item...]` (see "Collections").
//!
//! Collections. The lists the mock and the class instances keep (roots) change only through [`add_item`], which moves
//! their version on. Every read hands out a view: a copy of the items that remembers the versions of the roots it was
//! copied from. [`fresh`] is the one check: a view whose roots changed since it was made refuses at its next use (a
//! `foreach` step, a walk's member or an `Add`), because whether BC's collection is live, a copy or fails with
//! "Collection was modified" is not measured; a view of roots that did not change stays served. A read never writes: the lists a new UserInfo does
//! not set (`Roles`, `Groups`) exist from the start, flagged [`UNSET`], and the property read refuses while it is set.

use super::registry::{MemberFn, MemberKind, Pin, RegistryMember, RegistryType};
use super::server_classes::{member, no_args};
use crate::Session;
use al_builtins::dotnet_sigs::{
    GRAPH_LIST, GRAPH_LIST_ENUMERATOR, GROUP_INFO, LICENSE_UNITS_INFO, MOCK_GRAPH_QUERY, ROLE_INFO, SERVICE_PLAN_INFO,
    SKU_INFO, USER_INFO,
};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, raise, unsupported};
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Args<'a> = &'a [Value];

const FILE: &str = "tests/al-language-onprem-dotnet/dotnet/graph-mock/Y58MockGraphQuery.al";

fn pin(lines: &str) -> Pin {
    Pin::Corpus(format!("{FILE}:{lines}"))
}

/// The pin of the members corpus PR 3041 measures.
fn sku_pin() -> Pin {
    Pin::Probe(
        "registered assumption mock-graph-query-sku-members: probe tests/al-language-onprem-dotnet/dotnet/general/\
         Y58MockGraphQuery.al (corpus PR 3041, not in the pin)"
            .into(),
    )
}

// The lines of Y58MockGraphQuery.al each part of the model is pinned at.
const USERS: &str = "133-224";
const CURRENT: &str = "226-246";
const PLANS: &str = "249-290";
const ROLES: &str = "293-328";
const GROUPS: &str = "331-371";
const SKUS: &str = "374-408";
const TENANT_FLAGS: &str = "411-440";

#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Text,
    Bool,
    Guid,
    Int,
    /// `SkuInfo.PrepaidUnits`: the LicenseUnitsInfo it was given, null until then.
    Units,
    /// A collection: not settable, walks in order only if `ORDERED`.
    List(i32),
}

/// Collection flags: `Add` is served / more than one item walks / the property was never set (a read refuses until the
/// first `Add`) / `GetEnumerator` is served / the mock's subscribed SKUs.
const ADDABLE: i32 = 1;
const ORDERED: i32 = 2;
const UNSET: i32 = 4;
const WALKABLE: i32 = 8;
const SKU_LIST: i32 = 16;

// The slots of a collection.
const L_FLAGS: usize = 0;
const L_VERSION: usize = 1;
/// The sum of the versions of the roots a view was copied from, when it was copied.
const L_STAMP: usize = 2;
/// The roots a view was copied from (a collection of them); null in a root.
const L_DEPS: usize = 3;
const L_ITEMS: usize = 4;

struct Prop {
    name: &'static str,
    kind: Kind,
    settable: bool,
    /// A new object holds the empty value of its kind; otherwise the property is unset until a statement sets it.
    empty_at_new: bool,
    pin: &'static str,
}

const fn prop(name: &'static str, kind: Kind, settable: bool, empty_at_new: bool, pin: &'static str) -> Prop {
    Prop {
        name,
        kind,
        settable,
        empty_at_new,
        pin,
    }
}

struct Class {
    clr: &'static str,
    props: &'static [Prop],
}

const USER: usize = 0;
const GROUP: usize = 1;
const ROLE: usize = 2;
const PLAN: usize = 3;
const SKU: usize = 4;
const UNITS: usize = 5;

/// The slots of a SkuInfo the mock reads: `ServicePlans` (the one member the pin covers) and `SkuId`.
const S_PLANS: usize = 0;
const S_ID: usize = 1;

/// The slots of a UserInfo the mock reads.
const U_OBJECT_ID: usize = 0;
const U_PRINCIPAL: usize = 1;
const U_MAIL: usize = 2;
const U_PLANS: usize = 8;
const U_ROLES: usize = 9;
const U_GROUPS: usize = 10;
const G_DISPLAY_NAME: usize = 0;
const G_OBJECT_ID: usize = 1;

static CLASSES: [Class; 6] = [
    Class {
        clr: USER_INFO,
        props: &[
            prop("ObjectId", Kind::Text, true, true, USERS),
            prop("UserPrincipalName", Kind::Text, true, true, USERS),
            prop("Mail", Kind::Text, true, true, USERS),
            prop("GivenName", Kind::Text, true, true, USERS),
            prop("Surname", Kind::Text, true, true, USERS),
            prop("DisplayName", Kind::Text, true, true, USERS),
            prop("PreferredLanguage", Kind::Text, true, true, USERS),
            prop("AccountEnabled", Kind::Bool, true, true, USERS),
            prop("AssignedPlans", Kind::List(ORDERED), false, true, PLANS),
            prop("Roles", Kind::List(0), false, false, ROLES),
            prop("Groups", Kind::List(0), false, false, GROUPS),
        ],
    },
    Class {
        clr: GROUP_INFO,
        props: &[
            prop("DisplayName", Kind::Text, true, false, GROUPS),
            prop("ObjectId", Kind::Text, true, false, GROUPS),
        ],
    },
    Class {
        clr: ROLE_INFO,
        props: &[
            prop("RoleTemplateId", Kind::Text, true, false, ROLES),
            prop("DisplayName", Kind::Text, true, false, ROLES),
            prop("Description", Kind::Text, true, false, ROLES),
            prop("IsSystem", Kind::Bool, true, false, ROLES),
        ],
    },
    Class {
        clr: SERVICE_PLAN_INFO,
        props: &[
            prop("ServicePlanId", Kind::Guid, true, false, PLANS),
            prop("ServicePlanName", Kind::Text, true, false, PLANS),
            prop("CapabilityStatus", Kind::Text, true, false, PLANS),
        ],
    },
    Class {
        clr: SKU_INFO,
        props: &[
            prop("ServicePlans", Kind::List(ADDABLE | WALKABLE), false, true, SKUS),
            prop("SkuId", Kind::Guid, true, true, ""),
            prop("SkuPartNumber", Kind::Text, true, true, ""),
            prop("CapabilityStatus", Kind::Text, true, true, ""),
            prop("ObjectId", Kind::Text, true, true, ""),
            prop("ConsumedUnits", Kind::Int, true, true, ""),
            prop("PrepaidUnits", Kind::Units, true, true, ""),
        ],
    },
    Class {
        clr: LICENSE_UNITS_INFO,
        props: &[
            prop("Enabled", Kind::Int, true, true, ""),
            prop("Suspended", Kind::Int, true, true, ""),
            prop("Warning", Kind::Int, true, true, ""),
        ],
    },
];

/// The two SkuInfo reads whose next step needs to know where the value came from: a Guid stored into a Text, and a
/// member call on a null `PrepaidUnits` (`Session::dotnet_coerce`, `not_created`).
#[derive(Clone, Copy, PartialEq)]
pub(crate) enum SkuRead {
    Id,
    NullUnits,
}

/// Whether member `i` of class `c` is one corpus PR 3041 measures (assumed, not in the pin). `i` is the slot.
fn assumed(c: usize, i: usize) -> bool {
    c == UNITS || (c == SKU && i != S_PLANS)
}

fn mark() {
    assume(Assumption::MockGraphQuerySkuMembers);
}

fn object(type_name: &str, state: Vec<Value>) -> Value {
    Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: type_name.into(),
        state: RefCell::new(state),
    })))
}

/// The state of `o` when it is a runtime object of `ty`.
fn internal<'a>(o: &'a DotNetObject, ty: &str) -> Option<&'a RefCell<Vec<Value>>> {
    match &o.kind {
        DotNetKind::Internal { type_name, state } if type_name == ty => Some(state),
        _ => None,
    }
}

/// The object `v` is, when it is a runtime object of `ty`.
fn object_of<'a>(v: &'a Value, ty: &str) -> Option<&'a Rc<DotNetObject>> {
    match v {
        Value::DotNet(o) if internal(o, ty).is_some() => Some(o),
        _ => None,
    }
}

fn state<'a>(o: &'a Rc<DotNetObject>, ty: &str) -> &'a RefCell<Vec<Value>> {
    internal(o, ty).expect("checked by the caller")
}

fn this_object<'a>(this: Option<&'a Rc<DotNetObject>>, ty: &str, what: &str) -> Result<&'a Rc<DotNetObject>, Signal> {
    match this {
        Some(o) if internal(o, ty).is_some() => Ok(o),
        _ => unsupported(format!(
            "DotNet {ty}.{what} on a variable that holds no {ty} the runtime made (not pinned)"
        )),
    }
}

fn same(a: &Value, b: &Value) -> bool {
    matches!((a, b), (Value::DotNet(x), Value::DotNet(y)) if Rc::ptr_eq(x, y))
}

/// A root: a list that holds its items.
fn new_list(items: Vec<Value>, flags: i32) -> Value {
    list_object(flags, Value::Null, 0, items)
}

fn list_object(flags: i32, deps: Value, stamp: i32, items: Vec<Value>) -> Value {
    let mut st = vec![Value::Integer(flags), Value::Integer(0), Value::Integer(stamp), deps];
    st.extend(items);
    object(GRAPH_LIST, st)
}

fn slot_of(list: &Value, i: usize) -> Option<Value> {
    match list {
        Value::DotNet(o) => internal(o, GRAPH_LIST).map(|s| s.borrow()[i].clone()),
        _ => None,
    }
}

fn int_of(list: &Value, i: usize) -> i32 {
    match slot_of(list, i) {
        Some(Value::Integer(n)) => n,
        _ => 0,
    }
}

fn items(list: &Value) -> Vec<Value> {
    match list {
        Value::DotNet(o) => internal(o, GRAPH_LIST).map_or_else(Vec::new, |s| s.borrow()[L_ITEMS..].to_vec()),
        _ => Vec::new(),
    }
}

/// A view: a copy of `items` that remembers the versions of the `roots` it was copied from.
fn view(roots: Vec<Value>, items: Vec<Value>, flags: i32) -> Value {
    let stamp = roots.iter().map(|r| int_of(r, L_VERSION)).sum();
    list_object(flags, new_list(roots, 0), stamp, items)
}

/// The view of one root that a read of it hands out.
fn view_of(root: &Value) -> Value {
    view(vec![root.clone()], items(root), int_of(root, L_FLAGS) & !UNSET)
}

/// The one staleness check: a view refuses once a root it was copied from changed (a root has none and always passes).
fn fresh(list: &Rc<DotNetObject>) -> Result<(), Signal> {
    let st = state(list, GRAPH_LIST).borrow();
    let now: i32 = items(&st[L_DEPS]).iter().map(|r| int_of(r, L_VERSION)).sum();
    if matches!(st[L_STAMP], Value::Integer(stamp) if stamp == now) {
        Ok(())
    } else {
        unsupported(
            "a collection of the in-memory Graph used after its source changed (live, copy or error is not pinned)",
        )
    }
}

/// `Add` to a root, the only write to a collection. The version moves on, which makes every view of it stale. An object
/// the list holds already refuses (not pinned).
fn add_item(root: &Value, item: Value) -> Result<(), Signal> {
    if items(root).iter().any(|i| same(i, &item)) {
        return unsupported("Add of an object the collection of the in-memory Graph already holds (not pinned)");
    }
    let Value::DotNet(o) = root else {
        unreachable!("a root is a collection")
    };
    let (version, flags) = (int_of(root, L_VERSION), int_of(root, L_FLAGS));
    let mut st = state(o, GRAPH_LIST).borrow_mut();
    st.push(item);
    st[L_VERSION] = Value::Integer(version + 1);
    st[L_FLAGS] = Value::Integer(flags & !UNSET);
    Ok(())
}

/// `foreach` over a collection of the mock: the walk steps through its items in order. More than one item walks only
/// where the order is pinned.
pub(super) fn foreach_start(o: &Rc<DotNetObject>) -> Option<Result<Value, Signal>> {
    internal(o, GRAPH_LIST)?;
    Some(walk_of(o))
}

fn walk_of(o: &Rc<DotNetObject>) -> Result<Value, Signal> {
    fresh(o)?;
    let list = Value::DotNet(o.clone());
    let flags = int_of(&list, L_FLAGS);
    if items(&list).len() > 1 {
        if flags & ORDERED == 0 {
            return unsupported(
                "a walk over a collection of the in-memory Graph with more than one item (the order is pinned only for a user's assigned plans and the subscribed SKUs)",
            );
        }
        if flags & SKU_LIST != 0 {
            mark();
        }
    }
    Ok(object(GRAPH_LIST_ENUMERATOR, vec![Value::Integer(0), list]))
}

/// The next item of a walk [`walk_of`] began: `None` if `o` is no such walk, `Some(Ok(None))` when it ends. Each step
/// checks the collection ([`fresh`]), the last one too. The position is one past the items once the walk has ended.
pub(crate) fn foreach_next(o: &DotNetObject) -> Option<Result<Option<Value>, Signal>> {
    let walk = internal(o, GRAPH_LIST_ENUMERATOR)?;
    let (Value::Integer(at), Value::DotNet(list)) = (walk.borrow()[0].clone(), walk.borrow()[1].clone()) else {
        return Some(Ok(None));
    };
    if let Err(e) = fresh(&list) {
        return Some(Err(e));
    }
    let held = items(&Value::DotNet(list));
    walk.borrow_mut()[0] = Value::Integer((at + 1).min(held.len() as i32 + 1));
    Some(Ok(held.get(at as usize).cloned()))
}

/// `GetEnumerator()` of the subscribed SKUs or of `SkuInfo.ServicePlans` (assumed, corpus PR 3041).
fn get_enumerator(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let this = this_object(this, GRAPH_LIST, "GetEnumerator")?;
    no_args(args, "GetEnumerator")?;
    if int_of(&Value::DotNet(this.clone()), L_FLAGS) & WALKABLE == 0 {
        return unsupported(
            "GetEnumerator on a collection of the in-memory Graph other than the subscribed SKUs or SkuInfo.ServicePlans (not pinned)",
        );
    }
    mark();
    walk_of(this)
}

fn walk_this<'a>(
    this: Option<&'a Rc<DotNetObject>>,
    args: Args,
    what: &str,
) -> Result<&'a Rc<DotNetObject>, Signal> {
    let this = this_object(this, GRAPH_LIST_ENUMERATOR, what)?;
    no_args(args, what)?;
    mark();
    Ok(this)
}

fn move_next(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let this = walk_this(this, args, "MoveNext")?;
    let next = foreach_next(this).expect("checked to be a walk")?;
    Ok(Value::Boolean(next.is_some()))
}

/// `Current` of a walk that stands on an item; before the first `MoveNext` and after the last one it is not pinned.
fn current(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let this = walk_this(this, args, "Current")?;
    let (at, list) = {
        let walk = state(this, GRAPH_LIST_ENUMERATOR).borrow();
        (walk[0].clone(), walk[1].clone())
    };
    if let Value::DotNet(o) = &list {
        fresh(o)?;
    }
    match at {
        Value::Integer(at) if at > 0 => items(&list).get(at as usize - 1).cloned(),
        _ => None,
    }
    .map_or_else(
        || unsupported("Current of a walk that stands on no item of the in-memory Graph (not pinned)"),
        Ok,
    )
}

fn reset(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let this = walk_this(this, args, "Reset")?;
    if let Value::DotNet(o) = state(this, GRAPH_LIST_ENUMERATOR).borrow()[1].clone() {
        fresh(&o)?;
    }
    state(this, GRAPH_LIST_ENUMERATOR).borrow_mut()[0] = Value::Integer(0);
    Ok(Value::Null)
}

/// `Add(plan)` of a SkuInfo's `ServicePlans` (corpus Y58MockGraphQuery.al:374-408), on the view `ServicePlans()` handed out.
fn list_add(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let this = this_object(this, GRAPH_LIST, "Add")?;
    fresh(this)?;
    let list = Value::DotNet(this.clone());
    let roots = items(&slot_of(&list, L_DEPS).expect("a collection"));
    match (args, roots.as_slice()) {
        ([plan], [root]) if int_of(&list, L_FLAGS) & ADDABLE != 0 && object_of(plan, SERVICE_PLAN_INFO).is_some() => {
            add_item(root, plan.clone())?;
            Ok(Value::Null)
        }
        _ => unsupported(
            "Add on a collection other than SkuInfo.ServicePlans, or of anything but a ServicePlanInfo (not pinned)",
        ),
    }
}

fn construct<const C: usize>(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let class = &CLASSES[C];
    no_args(args, class.clr)?;
    if C == UNITS {
        mark();
    }
    let slots = (class.props.iter())
        .map(|p| match (p.empty_at_new, p.kind) {
            (empty, Kind::List(flags)) => new_list(Vec::new(), if empty { flags } else { flags | UNSET }),
            (false, _) | (true, Kind::Units) => Value::Null,
            (true, Kind::Guid) => Value::Guid([0; 16]),
            (true, Kind::Int) => Value::Integer(0),
            (true, Kind::Text) => Value::Text(String::new().into()),
            (true, Kind::Bool) => Value::Boolean(false),
        })
        .collect();
    Ok(object(class.clr, slots))
}

fn unset(class: &Class, prop: &Prop) -> Result<Value, Signal> {
    unsupported(format!(
        "DotNet {}.{} read before any statement set it (only a new UserInfo's defaults are pinned)",
        class.clr, prop.name
    ))
}

fn prop_get<const C: usize, const I: usize>(
    session: &mut Session,
    this: Option<&Rc<DotNetObject>>,
    args: Args,
) -> Result<Value, Signal> {
    let (class, prop) = (&CLASSES[C], &CLASSES[C].props[I]);
    no_args(args, prop.name)?;
    let this = this_object(this, class.clr, prop.name)?;
    if assumed(C, I) {
        mark();
    }
    let v = state(this, class.clr).borrow()[I].clone();
    if C == SKU && I == S_ID {
        session.dotnet.sku_read = Some(SkuRead::Id);
    }
    match v {
        Value::Null if matches!(prop.kind, Kind::Units) => {
            session.dotnet.sku_read = Some(SkuRead::NullUnits);
            Ok(Value::Null)
        }
        Value::Null => unset(class, prop),
        list if matches!(prop.kind, Kind::List(_)) => {
            if int_of(&list, L_FLAGS) & UNSET != 0 {
                unset(class, prop)
            } else {
                Ok(view_of(&list))
            }
        }
        v => Ok(v),
    }
}

fn prop_set<const C: usize, const I: usize>(
    _: &mut Session,
    this: Option<&Rc<DotNetObject>>,
    args: Args,
) -> Result<Value, Signal> {
    let (class, prop) = (&CLASSES[C], &CLASSES[C].props[I]);
    let this = this_object(this, class.clr, prop.name)?;
    let v = match (prop.kind, args) {
        (Kind::Text, [Value::Text(t) | Value::Code(t)]) => Value::Text(t.clone()),
        (Kind::Bool, [v @ Value::Boolean(_)])
        | (Kind::Guid, [v @ Value::Guid(_)])
        | (Kind::Int, [v @ Value::Integer(_)]) => v.clone(),
        (Kind::Units, [v]) if object_of(v, LICENSE_UNITS_INFO).is_some() => v.clone(),
        _ => {
            return unsupported(format!(
                "DotNet {}.{} set from a value of another kind (not pinned)",
                class.clr, prop.name
            ));
        }
    };
    if assumed(C, I) {
        mark();
    }
    state(this, class.clr).borrow_mut()[I] = v;
    Ok(Value::Null)
}

macro_rules! accessors {
    ($c:expr; $($i:literal)*) => {
        vec![$((prop_get::<{ $c }, $i> as MemberFn, prop_set::<{ $c }, $i> as MemberFn)),*]
    };
}

fn class_type(c: usize, ctor: &str, ctor_lines: &str, access: Vec<(MemberFn, MemberFn)>) -> RegistryType {
    let class = &CLASSES[c];
    assert_eq!(class.props.len(), access.len(), "{}", class.clr);
    let construct: MemberFn = match c {
        USER => construct::<USER>,
        GROUP => construct::<GROUP>,
        ROLE => construct::<ROLE>,
        PLAN => construct::<PLAN>,
        SKU => construct::<SKU>,
        _ => construct::<UNITS>,
    };
    // A member with no lines of the pinned file is one corpus PR 3041 measures.
    let cited = |lines: &str| if lines.is_empty() { sku_pin() } else { pin(lines) };
    let mut members = vec![RegistryMember {
        kind: MemberKind::Construct,
        ..member(ctor, cited(ctor_lines), construct)
    }];
    for (p, (get, set)) in class.props.iter().zip(access) {
        members.push(member(p.name, cited(p.pin), get));
        if p.settable {
            members.push(RegistryMember {
                kind: MemberKind::Set,
                ..member(p.name, cited(p.pin), set)
            });
        }
    }
    RegistryType {
        clr_name: class.clr.into(),
        members,
    }
}

// The mock's slots.
const M_USERS: usize = 0;
const M_CURRENT: usize = 1;
const M_ROLES: usize = 2;
const M_GROUPS: usize = 3;
const M_SKUS: usize = 4;
const M_M365: usize = 5;
const M_ENV_GROUP: usize = 6;
/// The `SkuId` each subscribed SKU had when it was added, in the order of `M_SKUS`.
const M_SKU_IDS: usize = 7;

fn mock_new(session: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "MockGraphQuery constructor")?;
    session.dotnet.mocks_made += 1;
    let list = || new_list(Vec::new(), 0);
    Ok(object(
        MOCK_GRAPH_QUERY,
        vec![
            list(),
            Value::Null,
            list(),
            list(),
            new_list(Vec::new(), ORDERED | WALKABLE | SKU_LIST),
            Value::Boolean(false),
            Value::Null,
            list(),
        ],
    ))
}

/// Whether `v` is a mock.
pub(super) fn is_mock(v: &Value) -> bool {
    object_of(v, MOCK_GRAPH_QUERY).is_some()
}

/// The mock a `GraphQuery(mock)` wraps: the one object argument of its constructor.
pub(super) fn mock_argument(args: Args<'_>) -> Option<&Rc<DotNetObject>> {
    match args {
        [v] => object_of(v, MOCK_GRAPH_QUERY),
        _ => None,
    }
}

fn slot(mock: &Rc<DotNetObject>, i: usize) -> Value {
    state(mock, MOCK_GRAPH_QUERY).borrow()[i].clone()
}

fn text_arg<'a>(args: Args<'a>, what: &str) -> Result<&'a str, Signal> {
    match args {
        [Value::Text(t) | Value::Code(t)] => Ok(t.as_ref()),
        _ => unsupported(format!("{what} with arguments other than one Text (not pinned)")),
    }
}

/// The text property `i` of the class instance `v`.
fn text_of(v: &Value, ty: &str, i: usize) -> Result<String, Signal> {
    let Value::DotNet(o) = v else {
        return unsupported("a Graph lookup on a missing object");
    };
    match internal(o, ty).map(|s| s.borrow()[i].clone()) {
        Some(Value::Text(t)) => Ok(t.to_string()),
        _ => unsupported("a Graph lookup on an object whose property no statement set (not pinned)"),
    }
}

/// Whether two texts are equal ignoring case: ASCII only, any other difference refuses (not pinned).
fn ci_eq(a: &str, b: &str) -> Result<bool, Signal> {
    if a.is_ascii() && b.is_ascii() {
        Ok(a.eq_ignore_ascii_case(b))
    } else if a == b {
        Ok(true)
    } else {
        unsupported("a case-insensitive Graph lookup over text that is not ASCII (not pinned)")
    }
}

/// The user whose text property `i` equals `wanted` ignoring case. A match on the object id answers the first user (the file
/// holds two users with one object id, Y58MockGraphQuery.al:133-166). A match on any other property answers the one user that
/// has it: two users with the same principal name or mail refuse, as the group lookups do (which one BC answers is not
/// pinned; probe cells: handoff mock-graph-query-r3.md, section 6).
fn find_user(mock: &Rc<DotNetObject>, wanted: &str, i: usize) -> Result<Option<Value>, Signal> {
    let mut found: Option<Value> = None;
    for u in items(&slot(mock, M_USERS)) {
        if !ci_eq(&text_of(&u, USER_INFO, i)?, wanted)? {
            continue;
        }
        if i == U_OBJECT_ID {
            return Ok(Some(u));
        }
        if found.replace(u).is_some() {
            return unsupported("a Graph user lookup that more than one user matches (not pinned)");
        }
    }
    Ok(found)
}

fn no_element(who: &str, member: &str) -> Result<Value, Signal> {
    raise(
        format!("A call to {who}.{member} failed with this message: Sequence contains no matching element"),
        "DotNetInvoke:InvalidOperation",
    )
}

pub(super) fn user_by_object_id(mock: &Rc<DotNetObject>, who: &str, args: Args) -> Result<Value, Signal> {
    match find_user(mock, text_arg(args, "GetUserByObjectId")?, U_OBJECT_ID)? {
        Some(u) => Ok(u),
        None => no_element(who, "GetUserByObjectId"),
    }
}

pub(super) fn user_by_principal(mock: &Rc<DotNetObject>, who: &str, args: Args) -> Result<Value, Signal> {
    match find_user(mock, text_arg(args, "GetUser")?, U_PRINCIPAL)? {
        Some(u) => Ok(u),
        None => no_element(who, "GetUser"),
    }
}

/// `TryGetUserByObjectId(id, var user)`: a missing user answers false and leaves null in a variable that was null.
pub(super) fn try_user_by_object_id(mock: &Rc<DotNetObject>, args: &mut [Value]) -> Result<Value, Signal> {
    let [id, out] = args else {
        return unsupported("TryGetUserByObjectId with arguments other than a Text and a variable (not pinned)");
    };
    let id = text_arg(std::slice::from_ref(id), "TryGetUserByObjectId")?;
    match find_user(mock, id, U_OBJECT_ID)? {
        Some(u) => {
            *out = u;
            Ok(Value::Boolean(true))
        }
        None if matches!(out, Value::Null) => Ok(Value::Boolean(false)),
        None => unsupported("TryGetUserByObjectId of a missing user into a variable that holds a user (not pinned)"),
    }
}

/// `GetUserByAuthorizationEmail(email)`: null for a missing user. The file's users have the same mail and principal name, so
/// a user matched by only one of them refuses: which field the call compares is not pinned.
pub(super) fn user_by_email(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    let email = text_arg(args, "GetUserByAuthorizationEmail")?;
    match (find_user(mock, email, U_MAIL)?, find_user(mock, email, U_PRINCIPAL)?) {
        (None, None) => Ok(Value::Null),
        (Some(a), Some(b)) if same(&a, &b) => Ok(a),
        _ => unsupported(
            "GetUserByAuthorizationEmail where the mail and the principal name do not both match one user (the field it compares is not pinned)",
        ),
    }
}

pub(super) fn current_user(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GetCurrentUser")?;
    Ok(slot(mock, M_CURRENT))
}

fn held(list: &Value, v: &Value, what: &str) -> Result<(), Signal> {
    if items(list).iter().any(|i| same(i, v)) {
        Ok(())
    } else {
        unsupported(format!("{what} that the mock does not hold (not pinned)"))
    }
}

/// The root collection in slot `i` of a UserInfo the mock holds.
fn user_root(user: &Value, i: usize) -> Value {
    let Value::DotNet(o) = user else {
        unreachable!("held by the mock")
    };
    state(o, USER_INFO).borrow()[i].clone()
}

pub(super) fn assigned_plans(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    let [user] = args else {
        return unsupported("GetUserAssignedPlans with arguments other than one UserInfo (not pinned)");
    };
    held(&slot(mock, M_USERS), user, "GetUserAssignedPlans of a user")?;
    Ok(view_of(&user_root(user, U_PLANS)))
}

pub(super) fn directory_roles(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GetDirectoryRoles")?;
    Ok(view_of(&slot(mock, M_ROLES)))
}

pub(super) fn subscribed_skus(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GetDirectorySubscribedSkus")?;
    Ok(view_of(&slot(mock, M_SKUS)))
}

pub(super) fn m365_enabled(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    no_args(args, "IsM365CollaborationEnabled")?;
    Ok(slot(mock, M_M365))
}

/// The object id of the environment security group, '' while none is set (corpus Y58MockGraphQuery.al:411-440).
pub(super) fn environment_group(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GetEnvironmentDirectoryGroup")?;
    match slot(mock, M_ENV_GROUP) {
        Value::Null => Ok(Value::Text(String::new().into())),
        g => Ok(Value::Text(text_of(&g, GROUP_INFO, G_OBJECT_ID)?.into())),
    }
}

/// The groups of the mock whose text property `i` equals `wanted`, exactly; a group that equals it only ignoring case
/// refuses (the comparison is pinned for users only).
fn groups_where(mock: &Rc<DotNetObject>, wanted: &str, i: usize) -> Result<Vec<Value>, Signal> {
    let mut found = Vec::new();
    for g in items(&slot(mock, M_GROUPS)) {
        let t = text_of(&g, GROUP_INFO, i)?;
        if t == wanted {
            found.push(g);
        } else if ci_eq(&t, wanted)? {
            return unsupported("a group lookup that matches only ignoring case (not pinned)");
        }
    }
    Ok(found)
}

fn only_group(mut groups: Vec<Value>, what: &str) -> Result<Value, Signal> {
    match (groups.pop(), groups.is_empty()) {
        (Some(g), true) => Ok(g),
        _ => unsupported(format!("{what} that matches no group or more than one (not pinned)")),
    }
}

pub(super) fn group_info(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    let found = groups_where(mock, text_arg(args, "GetGroupInfo")?, G_OBJECT_ID)?;
    only_group(found, "GetGroupInfo")
}

pub(super) fn first_group(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    let found = groups_where(
        mock,
        text_arg(args, "FindFirstGroupInfoForDisplayName")?,
        G_DISPLAY_NAME,
    )?;
    only_group(found, "FindFirstGroupInfoForDisplayName")
}

pub(super) fn group_members(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    let group = only_group(
        groups_where(mock, text_arg(args, "GetGroupMembers")?, G_DISPLAY_NAME)?,
        "GetGroupMembers",
    )?;
    let users = slot(mock, M_USERS);
    let held = items(&users);
    let members = (held.iter())
        .filter(|u| items(&user_root(u, U_GROUPS)).iter().any(|g| same(g, &group)))
        .cloned()
        .collect();
    // A member is a user the mock holds that has the group: the lists of users, groups and each user's groups decide.
    let roots = [users, slot(mock, M_GROUPS)];
    let roots = (roots.into_iter())
        .chain(held.iter().map(|u| user_root(u, U_GROUPS)))
        .collect();
    Ok(view(roots, members, 0))
}

/// `IsGroupMember(userObjectId, groupObjectId)` of a user the mock holds (corpus Y58MockGraphQuery.al:331-371).
pub(super) fn is_group_member(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    let [
        Value::Text(user) | Value::Code(user),
        Value::Text(group) | Value::Code(group),
    ] = args
    else {
        return unsupported("IsGroupMember with arguments other than two Text (not pinned)");
    };
    let Some(user) = find_user(mock, user, U_OBJECT_ID)? else {
        return unsupported("IsGroupMember of a user the mock does not hold (not pinned)");
    };
    for g in items(&user_root(&user, U_GROUPS)) {
        let id = text_of(&g, GROUP_INFO, G_OBJECT_ID)?;
        if id == group.as_ref() {
            return Ok(Value::Boolean(true));
        }
        if ci_eq(&id, group)? {
            return unsupported("IsGroupMember that matches a group only ignoring case (not pinned)");
        }
    }
    Ok(Value::Boolean(false))
}

fn mock_this<'a>(this: Option<&'a Rc<DotNetObject>>, what: &str) -> Result<&'a Rc<DotNetObject>, Signal> {
    this_object(this, MOCK_GRAPH_QUERY, what)
}

fn arg_of<'a>(args: Args<'a>, ty: &str, what: &str) -> Result<&'a Value, Signal> {
    match args {
        [v] if object_of(v, ty).is_some() => Ok(v),
        _ => unsupported(format!("{what} with an argument other than one {ty} (not pinned)")),
    }
}

/// An `Add...(user, x)` call: the user and the `x` of kind `ty`.
fn user_and<'a>(
    mock: &Rc<DotNetObject>,
    args: Args<'a>,
    ty: &str,
    what: &str,
) -> Result<(&'a Value, &'a Value), Signal> {
    match args {
        [user, x] if object_of(user, USER_INFO).is_some() && object_of(x, ty).is_some() => {
            held(&slot(mock, M_USERS), user, what)?;
            Ok((user, x))
        }
        _ => unsupported(format!(
            "{what} with arguments other than a UserInfo and a {ty} (not pinned)"
        )),
    }
}

fn add_user(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddUser")?;
    add_item(&slot(mock, M_USERS), arg_of(args, USER_INFO, "AddUser")?.clone())?;
    Ok(Value::Null)
}

fn add_assigned_plan(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddAssignedPlanToUser")?;
    let (user, plan) = user_and(mock, args, SERVICE_PLAN_INFO, "AddAssignedPlanToUser")?;
    add_item(&user_root(user, U_PLANS), plan.clone())?;
    Ok(Value::Null)
}

fn add_user_role(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddUserRole")?;
    let (user, role) = user_and(mock, args, ROLE_INFO, "AddUserRole")?;
    add_item(&user_root(user, U_ROLES), role.clone())?;
    Ok(Value::Null)
}

fn add_directory_role(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddDirectoryRole")?;
    add_item(
        &slot(mock, M_ROLES),
        arg_of(args, ROLE_INFO, "AddDirectoryRole")?.clone(),
    )?;
    Ok(Value::Null)
}

fn add_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddGroup")?;
    add_item(&slot(mock, M_GROUPS), arg_of(args, GROUP_INFO, "AddGroup")?.clone())?;
    Ok(Value::Null)
}

fn add_user_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddUserGroup")?;
    let (user, group) = user_and(mock, args, GROUP_INFO, "AddUserGroup")?;
    held(&slot(mock, M_GROUPS), group, "AddUserGroup of a group")?;
    add_item(&user_root(user, U_GROUPS), group.clone())?;
    Ok(Value::Null)
}

fn add_sku(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddDirectorySubscribedSku")?;
    let sku = arg_of(args, SKU_INFO, "AddDirectorySubscribedSku")?;
    let sku_id = |v: &Value| {
        state(object_of(v, SKU_INFO).expect("a SkuInfo"), SKU_INFO).borrow()[S_ID].clone()
    };
    let id = sku_id(sku);
    let (skus, ids) = (slot(mock, M_SKUS), slot(mock, M_SKU_IDS));
    // A held SKU whose SkuId changed after the add is not measured: it does not count.
    let same_id = |v: Value| matches!((v, &id), (Value::Guid(a), Value::Guid(b)) if a == *b);
    let held = items(&skus)
        .iter()
        .zip(items(&ids))
        .any(|(s, added)| same_id(added) && same_id(sku_id(s)));
    if held {
        mark();
        return raise(
            format!(
                "A call to {MOCK_GRAPH_QUERY}.AddDirectorySubscribedSku failed with this message: SubscribedSku already exists."
            ),
            "DotNetInvoke:Argument",
        );
    }
    add_item(&skus, sku.clone())?;
    // `add_item` refuses a value the list holds, which two equal Guids never are to it: they are no objects.
    add_item(&ids, id)?;
    Ok(Value::Null)
}

fn set_slot(this: Option<&Rc<DotNetObject>>, what: &str, i: usize, v: Value) -> Result<Value, Signal> {
    state(mock_this(this, what)?, MOCK_GRAPH_QUERY).borrow_mut()[i] = v;
    Ok(Value::Null)
}

fn set_current_user(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    set_slot(
        this,
        "CurrentUserUserObject",
        M_CURRENT,
        arg_of(args, USER_INFO, "CurrentUserUserObject")?.clone(),
    )
}

fn set_m365(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    match args {
        [v @ Value::Boolean(_)] => set_slot(this, "M365CollaborationEnabled", M_M365, v.clone()),
        _ => unsupported("M365CollaborationEnabled set from a value that is not a Boolean (not pinned)"),
    }
}

fn set_environment_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let group = arg_of(args, GROUP_INFO, "CurrentEnvironmentSecurityGroup")?.clone();
    set_slot(this, "CurrentEnvironmentSecurityGroup", M_ENV_GROUP, group)
}

fn mock_get_user(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    user_by_object_id(mock_this(this, "GetUserByObjectId")?, MOCK_GRAPH_QUERY, args)
}

fn mock_skus(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    subscribed_skus(mock_this(this, "GetDirectorySubscribedSkus")?, args)
}

fn mock_m365(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    m365_enabled(mock_this(this, "IsM365CollaborationEnabled")?, args)
}

fn mock_environment_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    environment_group(mock_this(this, "GetEnvironmentDirectoryGroup")?, args)
}

pub fn types() -> Vec<RegistryType> {
    let mock = |name: &str, lines: &str, f: MemberFn| member(name, pin(lines), f);
    let set = |name: &str, lines: &str, f: MemberFn| RegistryMember {
        kind: MemberKind::Set,
        ..member(name, pin(lines), f)
    };
    vec![
        class_type(USER, "UserInfo", USERS, accessors!(USER; 0 1 2 3 4 5 6 7 8 9 10)),
        class_type(GROUP, "GroupInfo", GROUPS, accessors!(GROUP; 0 1)),
        class_type(ROLE, "RoleInfo", ROLES, accessors!(ROLE; 0 1 2 3)),
        class_type(PLAN, "ServicePlanInfo", PLANS, accessors!(PLAN; 0 1 2)),
        class_type(SKU, "SkuInfo", SKUS, accessors!(SKU; 0 1 2 3 4 5 6)),
        class_type(UNITS, "LicenseUnitsInfo", "", accessors!(UNITS; 0 1 2)),
        RegistryType {
            clr_name: GRAPH_LIST.into(),
            members: vec![
                mock("Add", SKUS, list_add),
                member("GetEnumerator", sku_pin(), get_enumerator),
            ],
        },
        RegistryType {
            clr_name: GRAPH_LIST_ENUMERATOR.into(),
            members: vec![
                member("MoveNext", sku_pin(), move_next),
                member("Current", sku_pin(), current),
                member("Reset", sku_pin(), reset),
            ],
        },
        RegistryType {
            clr_name: MOCK_GRAPH_QUERY.into(),
            members: vec![
                RegistryMember {
                    kind: MemberKind::Construct,
                    ..mock("MockGraphQuery", USERS, mock_new)
                },
                mock("AddUser", USERS, add_user),
                mock("GetUserByObjectId", USERS, mock_get_user),
                mock("AddAssignedPlanToUser", PLANS, add_assigned_plan),
                mock("AddUserRole", ROLES, add_user_role),
                mock("AddDirectoryRole", ROLES, add_directory_role),
                mock("AddGroup", GROUPS, add_group),
                mock("AddUserGroup", GROUPS, add_user_group),
                mock("GetDirectorySubscribedSkus", SKUS, mock_skus),
                mock("AddDirectorySubscribedSku", SKUS, add_sku),
                mock("IsM365CollaborationEnabled", TENANT_FLAGS, mock_m365),
                mock("GetEnvironmentDirectoryGroup", TENANT_FLAGS, mock_environment_group),
                set("CurrentUserUserObject", CURRENT, set_current_user),
                set("M365CollaborationEnabled", TENANT_FLAGS, set_m365),
                set("CurrentEnvironmentSecurityGroup", TENANT_FLAGS, set_environment_group),
            ],
        },
    ]
}

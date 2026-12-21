//! The in-memory Graph Microsoft's "MockGraphQuery Test Library" fills (ADR-014 section 1): the server class
//! `Microsoft.Dynamics.Nav.AzureADGraphClient.MockGraphQuery`, the model classes it holds (`UserInfo`, `GroupInfo`,
//! `RoleInfo`, `ServicePlanInfo`, `SkuInfo`) and the collections it answers. `GraphQuery(mock)` reads it
//! (`graph_query.rs` calls the lookups here). Everything is pinned by corpus Y58MockGraphQuery.al (codeunits 61455 and
//! 61456, BC 27.5, 28.5 and 29.0 alike); a shape that file does not show refuses.
//!
//! Served: the constructors, the settable scalar properties of the five classes, the mock's `Add*` members, the lookups
//! of a user by object id (also case-insensitive), principal name and authorization email, the current user, a user's
//! assigned plans, the directory roles, group lookups and members, the subscribed SKUs, the Microsoft 365 flag and the
//! environment security group. The mock keeps the instances it is given (a later change shows on the next read). A user,
//! group or plan an `Add*` call names must be one the mock holds. A collection of more than one item walks only where
//! the file shows the order (a user's assigned plans); a property no statement set reads only where the file shows its
//! default (a new UserInfo). Case-insensitive matches compare ASCII text; any other difference refuses.
//!
//! State: a class instance holds one slot per property of its [`Class`]; a collection holds `[Integer(flags), item...]`;
//! the mock holds the `M_*` slots.

use super::generic_dictionary::enumerator;
use super::registry::{MemberFn, MemberKind, Pin, RegistryMember, RegistryType};
use super::server_classes::{member, no_args};
use crate::Session;
use al_builtins::dotnet_sigs::{
    GRAPH_LIST, GROUP_INFO, MOCK_GRAPH_QUERY, ROLE_INFO, SERVICE_PLAN_INFO, SKU_INFO, USER_INFO,
};
use al_builtins::native::{Signal, raise, unsupported};
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Args<'a> = &'a [Value];

const FILE: &str = "tests/al-language-onprem-dotnet/dotnet/graph-mock/Y58MockGraphQuery.al";

fn pin(lines: &str) -> Pin {
    Pin::Corpus(format!("{FILE}:{lines}"))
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
    /// A collection: not settable, walks in order only if `ORDERED`.
    List(i32),
}

/// Collection flags: `Add` is served / more than one item walks.
const ADDABLE: i32 = 1;
const ORDERED: i32 = 2;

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

/// The slots of a UserInfo the mock reads.
const U_OBJECT_ID: usize = 0;
const U_PRINCIPAL: usize = 1;
const U_MAIL: usize = 2;
const U_PLANS: usize = 8;
const U_ROLES: usize = 9;
const U_GROUPS: usize = 10;
const G_DISPLAY_NAME: usize = 0;
const G_OBJECT_ID: usize = 1;

static CLASSES: [Class; 5] = [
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
        props: &[prop("ServicePlans", Kind::List(ADDABLE), false, true, SKUS)],
    },
];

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

fn new_list(items: Vec<Value>, flags: i32) -> Value {
    let mut st = vec![Value::Integer(flags)];
    st.extend(items);
    object(GRAPH_LIST, st)
}

fn items(list: &Value) -> Vec<Value> {
    match list {
        Value::DotNet(o) => internal(o, GRAPH_LIST).map_or_else(Vec::new, |s| s.borrow()[1..].to_vec()),
        _ => Vec::new(),
    }
}

fn push(list: &Value, item: Value) {
    if let Value::DotNet(o) = list {
        state(o, GRAPH_LIST).borrow_mut().push(item);
    }
}

/// `foreach` over a collection of the mock: a snapshot in order. More than one item walks only where the order is pinned.
pub(super) fn foreach_start(o: &DotNetObject) -> Option<Result<Value, Signal>> {
    let st = internal(o, GRAPH_LIST)?.borrow();
    let Value::Integer(flags) = st[0] else { return None };
    if st.len() > 2 && flags & ORDERED == 0 {
        return Some(unsupported(
            "foreach over a collection of the in-memory Graph with more than one item (the order is pinned only for a user's assigned plans)",
        ));
    }
    Some(Ok(enumerator(st[1..].to_vec())))
}

/// `Add(plan)` of a SkuInfo's `ServicePlans` (corpus Y58MockGraphQuery.al:374-408).
fn list_add(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let this = this_object(this, GRAPH_LIST, "Add")?;
    let flags = matches!(state(this, GRAPH_LIST).borrow()[0], Value::Integer(f) if f & ADDABLE != 0);
    match args {
        [plan] if flags && object_of(plan, SERVICE_PLAN_INFO).is_some() => {
            push(&Value::DotNet(this.clone()), plan.clone());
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
    let slots = (class.props.iter())
        .map(|p| match (p.empty_at_new, p.kind) {
            (false, _) => Value::Null,
            (true, Kind::Text) => Value::Text(String::new().into()),
            (true, Kind::Bool) => Value::Boolean(false),
            (true, Kind::List(flags)) => new_list(Vec::new(), flags),
            (true, Kind::Guid) => Value::Null,
        })
        .collect();
    Ok(object(class.clr, slots))
}

fn prop_get<const C: usize, const I: usize>(
    _: &mut Session,
    this: Option<&Rc<DotNetObject>>,
    args: Args,
) -> Result<Value, Signal> {
    let (class, prop) = (&CLASSES[C], &CLASSES[C].props[I]);
    no_args(args, prop.name)?;
    let this = this_object(this, class.clr, prop.name)?;
    match &state(this, class.clr).borrow()[I] {
        Value::Null => unsupported(format!(
            "DotNet {}.{} read before any statement set it (only a new UserInfo's defaults are pinned)",
            class.clr, prop.name
        )),
        v => Ok(v.clone()),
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
        (Kind::Bool, [v @ Value::Boolean(_)]) | (Kind::Guid, [v @ Value::Guid(_)]) => v.clone(),
        _ => {
            return unsupported(format!(
                "DotNet {}.{} set from a value of another kind (not pinned)",
                class.clr, prop.name
            ));
        }
    };
    state(this, class.clr).borrow_mut()[I] = v;
    Ok(Value::Null)
}

macro_rules! accessors {
    ($c:expr; $($i:literal)*) => {
        vec![$((prop_get::<{ $c }, $i> as MemberFn, prop_set::<{ $c }, $i> as MemberFn)),*]
    };
}

fn class_type(c: usize, ctor: &str, access: Vec<(MemberFn, MemberFn)>) -> RegistryType {
    let class = &CLASSES[c];
    assert_eq!(class.props.len(), access.len(), "{}", class.clr);
    let construct: MemberFn = match c {
        USER => construct::<USER>,
        GROUP => construct::<GROUP>,
        ROLE => construct::<ROLE>,
        PLAN => construct::<PLAN>,
        _ => construct::<SKU>,
    };
    let mut members = vec![RegistryMember {
        kind: MemberKind::Construct,
        ..member(ctor, pin(CURRENT), construct)
    }];
    for (p, (get, set)) in class.props.iter().zip(access) {
        members.push(member(p.name, pin(p.pin), get));
        if p.settable {
            members.push(RegistryMember {
                kind: MemberKind::Set,
                ..member(p.name, pin(p.pin), set)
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

fn mock_new(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "MockGraphQuery constructor")?;
    let list = || new_list(Vec::new(), 0);
    Ok(object(
        MOCK_GRAPH_QUERY,
        vec![
            list(),
            Value::Null,
            list(),
            list(),
            list(),
            Value::Boolean(false),
            Value::Null,
        ],
    ))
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

/// The first user whose text property `i` equals `wanted` ignoring case (corpus Y58MockGraphQuery.al:133-166).
fn find_user(mock: &Rc<DotNetObject>, wanted: &str, i: usize) -> Result<Option<Value>, Signal> {
    for u in items(&slot(mock, M_USERS)) {
        if ci_eq(&text_of(&u, USER_INFO, i)?, wanted)? {
            return Ok(Some(u));
        }
    }
    Ok(None)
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

fn user_list(user: &Value, i: usize, flags: i32) -> Value {
    let Value::DotNet(o) = user else {
        unreachable!("held by the mock")
    };
    let mut st = state(o, USER_INFO).borrow_mut();
    if matches!(st[i], Value::Null) {
        st[i] = new_list(Vec::new(), flags);
    }
    st[i].clone()
}

pub(super) fn assigned_plans(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    let [user] = args else {
        return unsupported("GetUserAssignedPlans with arguments other than one UserInfo (not pinned)");
    };
    held(&slot(mock, M_USERS), user, "GetUserAssignedPlans of a user")?;
    Ok(new_list(items(&user_list(user, U_PLANS, ORDERED)), ORDERED))
}

pub(super) fn directory_roles(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GetDirectoryRoles")?;
    Ok(new_list(items(&slot(mock, M_ROLES)), 0))
}

pub(super) fn subscribed_skus(mock: &Rc<DotNetObject>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GetDirectorySubscribedSkus")?;
    Ok(new_list(items(&slot(mock, M_SKUS)), 0))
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
    let members = (items(&slot(mock, M_USERS)).into_iter())
        .filter(|u| items(&user_list(u, U_GROUPS, 0)).iter().any(|g| same(g, &group)))
        .collect();
    Ok(new_list(members, 0))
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
    for g in items(&user_list(&user, U_GROUPS, 0)) {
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
    push(&slot(mock, M_USERS), arg_of(args, USER_INFO, "AddUser")?.clone());
    Ok(Value::Null)
}

fn add_assigned_plan(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddAssignedPlanToUser")?;
    let (user, plan) = user_and(mock, args, SERVICE_PLAN_INFO, "AddAssignedPlanToUser")?;
    push(&user_list(user, U_PLANS, ORDERED), plan.clone());
    Ok(Value::Null)
}

fn add_user_role(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddUserRole")?;
    let (user, role) = user_and(mock, args, ROLE_INFO, "AddUserRole")?;
    push(&user_list(user, U_ROLES, 0), role.clone());
    Ok(Value::Null)
}

fn add_directory_role(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddDirectoryRole")?;
    push(
        &slot(mock, M_ROLES),
        arg_of(args, ROLE_INFO, "AddDirectoryRole")?.clone(),
    );
    Ok(Value::Null)
}

fn add_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddGroup")?;
    push(&slot(mock, M_GROUPS), arg_of(args, GROUP_INFO, "AddGroup")?.clone());
    Ok(Value::Null)
}

fn add_user_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddUserGroup")?;
    let (user, group) = user_and(mock, args, GROUP_INFO, "AddUserGroup")?;
    held(&slot(mock, M_GROUPS), group, "AddUserGroup of a group")?;
    push(&user_list(user, U_GROUPS, 0), group.clone());
    Ok(Value::Null)
}

fn add_sku(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let mock = mock_this(this, "AddDirectorySubscribedSku")?;
    push(
        &slot(mock, M_SKUS),
        arg_of(args, SKU_INFO, "AddDirectorySubscribedSku")?.clone(),
    );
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
        class_type(USER, "UserInfo", accessors!(USER; 0 1 2 3 4 5 6 7 8 9 10)),
        class_type(GROUP, "GroupInfo", accessors!(GROUP; 0 1)),
        class_type(ROLE, "RoleInfo", accessors!(ROLE; 0 1 2 3)),
        class_type(PLAN, "ServicePlanInfo", accessors!(PLAN; 0 1 2)),
        class_type(SKU, "SkuInfo", accessors!(SKU; 0)),
        RegistryType {
            clr_name: GRAPH_LIST.into(),
            members: vec![mock("Add", SKUS, list_add)],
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

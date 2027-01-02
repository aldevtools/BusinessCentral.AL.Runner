//! `Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery` (ADR-014 section 1), the Graph object System Application's
//! "Azure AD Graph Impl." calls, and the `TenantInfo` it answers. Two kinds of object:
//!
//! - The one `GraphQuery()` builds, on a tier without Microsoft Entra ID: its members answer a constant or null or raise a
//!   NullReference (probed on BC 27.5, PXAzureAdGraph.al; corpus PR 1612, Y93GraphNoDirectory.al).
//! - The one `GraphQuery(mock)` builds: it reads the in-memory Graph `graph_mock.rs` serves (corpus Y58MockGraphQuery.al).
//!   Its state is `[mock]`; the other has none. A member the file does not show on it refuses.

use super::graph_mock;
use super::registry::{MemberKind, Pin, RegistryMember, RegistryType};
use super::server_classes::{member, member_ref, no_args};
use crate::Session;
use al_builtins::dotnet_sigs::{GRAPH_QUERY, TENANT_INFO};
use al_builtins::native::Signal;
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Args<'a> = &'a [Value];

/// Azure AD Graph on a tier without Microsoft Entra ID, probed on BC 27.5 (corpus branch
/// al-runtime-rs-staging, tests/al-language-onprem/session-system/PXAzureAdGraph.al:1-12, 86-109).
const GRAPH_PIN: &str =
    "probe tests/al-language-onprem/session-system/PXAzureAdGraph.al:1-12,86-109 (corpus branch al-runtime-rs-staging)";

/// The cells of corpus PR 1612 (merged on corpus master, not in the pin): every run marks the assumption `graph-no-directory-members`.
const GRAPH_1612_PIN: &str = "probe tests/al-language-onprem-dotnet/dotnet/graph-mock/Y93GraphNoDirectory.al (corpus PR 1612, merged, not in the pin; assumption graph-no-directory-members)";

/// `GraphQuery()`: an object that holds nothing; `GraphQuery(mock)`: one that reads the mock (corpus Y58MockGraphQuery.al:133-441).
fn graph_query_new(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let state = match args {
        [] => Vec::new(),
        _ => match graph_mock::mock_argument(args) {
            Some(mock) => vec![Value::DotNet(mock.clone())],
            None => {
                return Err(Signal::unsupported(
                    "DotNet GraphQuery constructor with arguments other than one MockGraphQuery (not pinned)",
                ));
            }
        },
    };
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: GRAPH_QUERY.into(),
        state: RefCell::new(state),
    }))))
}

/// The mock `this` reads, when it is a `GraphQuery(mock)`.
fn wrapped(this: Option<&Rc<DotNetObject>>) -> Option<Rc<DotNetObject>> {
    match this.map(|o| &o.kind) {
        Some(DotNetKind::Internal { type_name, state }) if type_name == GRAPH_QUERY => match state.borrow().first() {
            Some(Value::DotNet(mock)) => Some(mock.clone()),
            _ => None,
        },
        _ => None,
    }
}

/// A member only a `GraphQuery(mock)` serves (corpus Y58MockGraphQuery.al): `read` on its mock; any other receiver refuses.
fn on_mock(
    this: Option<&Rc<DotNetObject>>,
    member: &str,
    read: impl FnOnce(&Rc<DotNetObject>) -> Result<Value, Signal>,
) -> Result<Value, Signal> {
    match wrapped(this) {
        Some(mock) => read(&mock),
        None => Err(Signal::unsupported(format!(
            "GraphQuery.{member} on a GraphQuery that wraps no MockGraphQuery (not pinned)"
        ))),
    }
}

fn graph_collaboration(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::m365_enabled(&mock, args);
    }
    no_args(args, "GraphQuery.IsM365CollaborationEnabled")?;
    Ok(Value::Boolean(false))
}

fn graph_directory_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::environment_group(&mock, args);
    }
    no_args(args, "GraphQuery.GetEnvironmentDirectoryGroup")?;
    Ok(Value::Text(String::new().into()))
}

/// A call that needs the directory: the tier has none, the client object inside is null.
fn graph_null_reference(member: &str) -> Result<Value, Signal> {
    al_builtins::native::raise(
        format!(
            "A call to {GRAPH_QUERY}.{member} failed with this message: Object reference not set to an instance of an object."
        ),
        "DotNetInvoke:NullReference",
    )
}

fn graph_group_page(_: &mut Session, this: Option<&Rc<DotNetObject>>, _: Args) -> Result<Value, Signal> {
    if wrapped(this).is_some() {
        return Err(Signal::unsupported(
            "GraphQuery.GetGroupPage on a GraphQuery(mock) (not pinned)",
        ));
    }
    graph_null_reference("GetGroupPage")
}

fn graph_group_info(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::group_info(&mock, args);
    }
    graph_null_reference("GetGroupInfo")
}

fn graph_first_group(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::first_group(&mock, args);
    }
    graph_null_reference("FindFirstGroupInfoForDisplayName")
}

/// `GetCurrentUser()` on a tier without Entra ID returns without an error and leaves the UserInfo null (probe agent,
/// OnPrem codeunit 61296 of the newest major, corpus:"PZ Azure AD User"): Microsoft's
/// `InitializeGraphUser` then asks for the authentication object id of the session user.
fn graph_current_user(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::current_user(&mock, args);
    }
    no_args(args, "GraphQuery.GetCurrentUser")?;
    Ok(Value::Null)
}

/// `GetTenantDetail()` answers a TenantInfo whose three strings are empty (see `TENANT_INFO_PIN`).
/// On a `GraphQuery(mock)` it answers a TenantInfo (not null: Y58MockGraphQuery.al:411-440) whose members refuse, marked by its state.
fn graph_tenant_detail(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GraphQuery.GetTenantDetail")?;
    let from_mock = wrapped(this).is_some();
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: TENANT_INFO.into(),
        state: RefCell::new(if from_mock {
            vec![Value::Boolean(true)]
        } else {
            Vec::new()
        }),
    }))))
}

/// Microsoft's Azure AD Tenant Impl. raises "Failed to retrieve ..." for a null TenantInfo, and the corpus test
/// expects '' from `GetAadTenantDomainName`, `GetCountryLetterCode` and `GetPreferredLanguage`.
const TENANT_INFO_PIN: &str = "session-system/TestEnvironmentUserTenantContracts.al:210-229 (GetAadTenantDomainName, GetCountryLetterCode and GetPreferredLanguage answer '' without an error)";

// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn tenant_info_empty_text(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "TenantInfo member")?;
    if let Some(DotNetKind::Internal { state, .. }) = this.map(|o| &o.kind)
        && !state.borrow().is_empty()
    {
        return Err(Signal::unsupported(
            "TenantInfo member on the TenantInfo of a GraphQuery(mock) (only that it is not null is pinned)",
        ));
    }
    Ok(Value::Text(String::new().into()))
}

/// Whether `this` is a GraphQuery that [`graph_query_new`] built: corpus PR 1612 measures its members only on such a
/// receiver (Y93GraphNoDirectory.al, GraphQuery_Direct_WithoutDirectory calls `GraphQuery.GraphQuery()` first). A null
/// receiver is not measured and refuses. `GraphQuery(mock)` builds the same type; no other GraphQuery constructor is served, so the type name names that object.
fn built_graph_query(this: Option<&Rc<DotNetObject>>, member: &str) -> Result<(), Signal> {
    match this.map(|o| &o.kind) {
        Some(DotNetKind::Internal { type_name, .. }) if type_name == GRAPH_QUERY => Ok(()),
        _ => Err(Signal::unsupported(format!(
            "GraphQuery.{member} on a GraphQuery the no-argument constructor did not build (corpus PR 1612 measures only that receiver)"
        ))),
    }
}

/// Corpus PR 1612 (merged, not in the pin), Y93GraphNoDirectory.al cells get_user_by_object_id and get_user_by_object_id_empty: one Text
/// argument (a guid, or '') on a GraphQuery [`graph_query_new`] built; other shapes refuse.
fn graph_user_by_object_id(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::user_by_object_id(&mock, GRAPH_QUERY, args);
    }
    built_graph_query(this, "GetUserByObjectId")?;
    let [Value::Text(_)] = args else {
        return Err(Signal::unsupported(
            "GraphQuery.GetUserByObjectId with arguments other than one Text (corpus PR 1612 measures one Text)",
        ));
    };
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GraphNoDirectoryMembers);
    graph_null_reference("GetUserByObjectId")
}

/// Corpus PR 1612 (merged, not in the pin), Y93GraphNoDirectory.al cell is_group_member: two Text arguments on a GraphQuery
/// [`graph_query_new`] built; other shapes refuse.
fn graph_is_group_member(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::is_group_member(&mock, args);
    }
    built_graph_query(this, "IsGroupMember")?;
    let [Value::Text(_), Value::Text(_)] = args else {
        return Err(Signal::unsupported(
            "GraphQuery.IsGroupMember with arguments other than two Text (corpus PR 1612 measures two Text)",
        ));
    };
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GraphNoDirectoryMembers);
    graph_null_reference("IsGroupMember")
}

fn graph_user(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if let Some(mock) = wrapped(this) {
        return graph_mock::user_by_principal(&mock, GRAPH_QUERY, args);
    }
    graph_null_reference("GetUser")
}

fn graph_try_user_by_object_id(
    _: &mut Session,
    this: Option<&Rc<DotNetObject>>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    on_mock(this, "TryGetUserByObjectId", |mock| {
        graph_mock::try_user_by_object_id(mock, args)
    })
}

fn graph_user_by_email(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    on_mock(this, "GetUserByAuthorizationEmail", |mock| {
        graph_mock::user_by_email(mock, args)
    })
}

fn graph_assigned_plans(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    on_mock(this, "GetUserAssignedPlans", |mock| {
        graph_mock::assigned_plans(mock, args)
    })
}

fn graph_directory_roles(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    on_mock(this, "GetDirectoryRoles", |mock| {
        graph_mock::directory_roles(mock, args)
    })
}

fn graph_group_members(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    on_mock(this, "GetGroupMembers", |mock| graph_mock::group_members(mock, args))
}

fn graph_subscribed_skus(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    on_mock(this, "GetDirectorySubscribedSkus", |mock| {
        graph_mock::subscribed_skus(mock, args)
    })
}

const MOCK_PIN: &str = "tests/al-language-onprem-dotnet/dotnet/graph-mock/Y58MockGraphQuery.al:133-441";

pub fn types() -> Vec<RegistryType> {
    let on_mock = |name: &str, f| member(name, Pin::Corpus(MOCK_PIN.into()), f);
    vec![
        RegistryType {
            clr_name: GRAPH_QUERY.into(),
            members: {
                let g = |name: &str, f| member(name, Pin::Probe(GRAPH_PIN.into()), f);
                vec![
                    RegistryMember {
                        kind: MemberKind::Construct,
                        ..g("GraphQuery", graph_query_new)
                    },
                    g("IsM365CollaborationEnabled", graph_collaboration),
                    g("GetEnvironmentDirectoryGroup", graph_directory_group),
                    g("GetGroupPage", graph_group_page),
                    g("GetGroupInfo", graph_group_info),
                    g("FindFirstGroupInfoForDisplayName", graph_first_group),
                    g("GetUser", graph_user),
                    member(
                        "GetUserByObjectId",
                        Pin::Probe(GRAPH_1612_PIN.into()),
                        graph_user_by_object_id,
                    ),
                    member("IsGroupMember", Pin::Probe(GRAPH_1612_PIN.into()), graph_is_group_member),
                    member(
                        "GetTenantDetail",
                        Pin::Corpus(TENANT_INFO_PIN.into()),
                        graph_tenant_detail,
                    ),
                    member(
                        "GetCurrentUser",
                        Pin::Probe(
                            "probe tests/al-language-onprem/session-system/PZAzureAdUser.al (corpus branch al-runtime-rs-staging, OnPrem codeunit 61296)"
                                .into(),
                        ),
                        graph_current_user,
                    ),
                    member_ref("TryGetUserByObjectId", Pin::Corpus(MOCK_PIN.into()), graph_try_user_by_object_id),
                    on_mock("GetUserByAuthorizationEmail", graph_user_by_email),
                    on_mock("GetUserAssignedPlans", graph_assigned_plans),
                    on_mock("GetDirectoryRoles", graph_directory_roles),
                    on_mock("GetGroupMembers", graph_group_members),
                    on_mock("GetDirectorySubscribedSkus", graph_subscribed_skus),
                ]
            },
        },
        RegistryType {
            clr_name: TENANT_INFO.into(),
            members: ["InitialDomain", "CountryLetterCode", "PreferredLanguage"]
                .into_iter()
                .map(|n| member(n, Pin::Corpus(TENANT_INFO_PIN.into()), tenant_info_empty_text))
                .collect(),
        },
    ]
}

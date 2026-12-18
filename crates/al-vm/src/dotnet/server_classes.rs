//! The BC server classes Microsoft's AL reaches through `DotNet` (ADR-014 decision 2, owner
//! decision 2026-10-14). They cannot work outside a service tier: they read the session, the
//! tenant or the service configuration. The runtime provides them itself, so they are never
//! forwarded to the sidecar.
//!
//! A value measured on real BC is pinned by a probe test of the corpus (`Pin::Probe`, a path under
//! `tests/` with its line). The rest mirrors AL Runner v2 until a probe covers it (`Pin::AlRunner`, with the
//! AL Runner file and line). AL Runner runs BC's real classes on a faked session, so a value is
//! what the real class answers on that session. Where the probe and AL Runner differ, the probe
//! wins: the oracle tenant is a sandbox on Azure-like topology, AL Runner's is Production on
//! premises.
//!
//! The result type of each member is declared in `al_builtins::dotnet_sigs`; a test in
//! `tests/dotnet.rs` checks that both lists name the same members.

use super::registry::{MemberFn, MemberKind, MemberRefFn, Pin, RegistryMember, RegistryType};
use crate::Session;
use al_builtins::describe::Describe;
use al_builtins::dotnet_sigs::{
    AKV_PROVIDER, AL_CONFIG_SETTINGS, COPILOT_FUNCTIONS, ENVIRONMENT, GRAPH_QUERY, PERMISSION_TEST_HELPER, TENANT_INFO,
    TENANT_SETTINGS_HELPER, TEST_EXECUTION, USER_ACCOUNT_HELPER, USER_INFO,
};
use al_builtins::native::Signal;
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Args<'a> = &'a [Value];

/// The members, (CLR type, member), whose implementation here only answers: from the session's host identity or a
/// constant, or with a new object of its own type that holds nothing ([`is_sandbox`], [`al_config_instance`], the
/// `ALConfigSettings.IsSaaS` flag). A call of one leaves nothing in the session, the store or another object, so the
/// static reach analysis (al-testrun `written.rs`) counts it apart from code it does not follow. These are the members
/// System Application's login memos call (Environment Information Impl.`IsSandbox`, Server Setting
/// Impl.`GetEnableMembershipEntitlement`), and the Graph members System Application's Azure AD Plan Impl. reaches on a
/// tier without Entra ID (corpus PR 1612, Y93GraphNoDirectory.al): the GraphQuery constructor (a new object that holds
/// nothing, [`graph_query_new`]), its members that answer a constant or null or raise ([`graph_current_user`],
/// [`graph_directory_group`], [`graph_user`], [`graph_user_by_object_id`], [`graph_is_group_member`]), and the UserInfo
/// members that raise on the null UserInfo (`not_created.rs`). A member is added only with the same reading of its
/// implementation.
pub const ANSWERS_ONLY: &[(&str, &str)] = &[
    (TENANT_SETTINGS_HELPER, "IsSandbox"),
    (AL_CONFIG_SETTINGS, "Instance"),
    (AL_CONFIG_SETTINGS, "IsSaaS"),
    (GRAPH_QUERY, "GraphQuery"),
    (GRAPH_QUERY, "GetCurrentUser"),
    (GRAPH_QUERY, "GetUserByObjectId"),
    (GRAPH_QUERY, "GetUser"),
    (GRAPH_QUERY, "IsGroupMember"),
    (GRAPH_QUERY, "GetEnvironmentDirectoryGroup"),
    (USER_INFO, "ObjectId"),
    (USER_INFO, "AssignedPlans"),
    (USER_INFO, "Roles"),
    (USER_INFO, "Groups"),
];

/// The members, (CLR type, member), whose implementation here answers with a constant or the host identity and keeps
/// nothing, besides [`ANSWERS_ONLY`]: the getters of the environment, the server settings and the tenant that System
/// Application's Environment Information, Server Setting and Tenant Information wrappers call (al-runner issue 8954:
/// partner install code reaches them through Upgrade Tag and Retention Policy). `TryGetStringTenantSetting` also writes
/// its answer into its `var` argument, a variable of the caller. Read only by the stop of install code
/// (al-vm `dotnet/mod.rs` `member_kept_at_stop`, through [`keeps_nothing`]); the readers of [`ANSWERS_ONLY`] do not take these. A member is added only with the same
/// reading of its implementation, which carries the comment that it is listed.
pub const CONSTANT_ANSWERS: &[(&str, &str)] = &[
    (TENANT_SETTINGS_HELPER, "IsProduction"),
    (TENANT_SETTINGS_HELPER, "IsWSKeyAllowed"),
    (TENANT_SETTINGS_HELPER, "GetEnvironmentName"),
    (TENANT_SETTINGS_HELPER, "GetApplicationFamily"),
    (TENANT_SETTINGS_HELPER, "GetRingName"),
    (TENANT_SETTINGS_HELPER, "GetLinkedPowerPlatformEnvironmentId"),
    (TENANT_SETTINGS_HELPER, "GetEnvironmentApplicationSetting"),
    (TENANT_SETTINGS_HELPER, "TryGetStringTenantSetting"),
    (USER_ACCOUNT_HELPER, "IsAzure"),
    (TENANT_INFO, "InitialDomain"),
    (TENANT_INFO, "CountryLetterCode"),
    (TENANT_INFO, "PreferredLanguage"),
    (AL_CONFIG_SETTINGS, "EnableSaasExtensionInstallConfigSetting"),
    (AL_CONFIG_SETTINGS, "IsSaasExcelAddinEnabled"),
    (AL_CONFIG_SETTINGS, "EnableEntraGroupsOnPrem"),
    (AL_CONFIG_SETTINGS, "ApiServicesEnabled"),
    (AL_CONFIG_SETTINGS, "ApiSubscriptionsEnabled"),
    (AL_CONFIG_SETTINGS, "ApiSubscriptionSendingNotificationTimeout"),
    (AL_CONFIG_SETTINGS, "ApiSubscriptionMaxNumberOfNotifications"),
    (AL_CONFIG_SETTINGS, "ApiSubscriptionDelayTime"),
    (AL_CONFIG_SETTINGS, "TestAutomationEnabled"),
    (AL_CONFIG_SETTINGS, "UsePermissionsFromExtensions"),
];

/// Whether `member` of the declared CLR type `clr_type` is one of [`ANSWERS_ONLY`] (both without regard to case, as the
/// registry matches them).
pub fn answers_only(clr_type: &str, member: &str) -> bool {
    listed(ANSWERS_ONLY, clr_type, member)
}

/// Whether the constructor of `clr_type` is one of [`ANSWERS_ONLY`]: the registry names a constructor by the class's
/// short name (`GraphQuery`).
pub fn constructor_answers_only(clr_type: &str) -> bool {
    answers_only(clr_type, clr_type.rsplit('.').next().unwrap_or(clr_type))
}

/// The UserInfo collections (member, CLR type of an item) whose read raises on a tier without Entra ID: the UserInfo
/// is null there (`GetCurrentUser` answers null, `GetUser` and `GetUserByObjectId` raise), so reading one raises
/// DotNetVariableNotCreated (`not_created.rs`) and the body of a `foreach` over it never runs (corpus PR 1612, merged, not in the pin,
/// Y93GraphNoDirectory.al header "Facts" line "ServicePlanInfo / RoleInfo / GroupInfo members cannot be reached on this
/// tier", cells foreach_assigned_plans, foreach_roles, foreach_groups; assumption graph-no-directory-members). No item
/// member is served: a body that runs anyway raises `Signal::Unsupported`.
const UNRUN_ITEMS: &[(&str, &str)] = &[
    (
        "AssignedPlans",
        "Microsoft.Dynamics.Nav.LicensingService.Model.ServicePlanInfo",
    ),
    ("Roles", "Microsoft.Dynamics.Nav.LicensingService.Model.RoleInfo"),
    ("Groups", "Microsoft.Dynamics.Nav.LicensingService.Model.GroupInfo"),
];

/// The CLR type of an item of `member` of `clr_type` when that member is one of [`UNRUN_ITEMS`] of [`USER_INFO`]
/// (both without regard to case): the body of a `foreach` over it never runs on this tier.
pub fn unrun_item_type(clr_type: &str, member: &str) -> Option<&'static str> {
    let item = (UNRUN_ITEMS.iter()).find(|(m, _)| m.eq_ignore_ascii_case(member));
    item.filter(|_| clr_type.eq_ignore_ascii_case(USER_INFO))
        .map(|(_, t)| *t)
}

/// The GraphQuery members whose UserInfo is null on this tier, on a GraphQuery the no-argument constructor built:
/// `GetCurrentUser` answers null, `GetUser` and `GetUserByObjectId` raise (corpus PR 1612, Y93GraphNoDirectory.al cells
/// get_user_by_object_id, UserInfo_FromGetCurrentUser_Members; assumption graph-no-directory-members).
const NULL_USER_MEMBERS: &[(&str, &str)] = &[
    (GRAPH_QUERY, "GetCurrentUser"),
    (GRAPH_QUERY, "GetUser"),
    (GRAPH_QUERY, "GetUserByObjectId"),
];

/// Whether `member` of `clr_type` (both without regard to case) is one of [`NULL_USER_MEMBERS`].
pub fn null_user_member(clr_type: &str, member: &str) -> bool {
    listed(NULL_USER_MEMBERS, clr_type, member)
}

/// Whether `list` holds (`clr_type`, `member`), both without regard to case.
fn listed(list: &[(&str, &str)], clr_type: &str, member: &str) -> bool {
    (list.iter()).any(|(t, m)| t.eq_ignore_ascii_case(clr_type) && m.eq_ignore_ascii_case(member))
}

/// Whether `member` of `clr_type` is one of [`ANSWERS_ONLY`] or [`CONSTANT_ANSWERS`] (both without regard to case): its
/// implementation here keeps nothing (al-vm `dotnet/mod.rs` `member_kept_at_stop`).
pub fn keeps_nothing(clr_type: &str, member: &str) -> bool {
    answers_only(clr_type, member) || listed(CONSTANT_ANSWERS, clr_type, member)
}

fn no_args(args: Args, what: &str) -> Result<(), Signal> {
    if args.is_empty() {
        Ok(())
    } else {
        Err(Signal::unsupported(format!(
            "DotNet {what} takes no arguments here; the call has {}",
            args.len()
        )))
    }
}

/// The `ALConfigSettings` flags are measured on real BC 27.5. They equal the `ConfigSetting`
/// attribute defaults of `ServerUserSettings` (Nav.Types 27.5), which AL Runner v2 answers.
const CFG_PIN: &str = "probe tests/al-language-onprem/session-system/TestServerSettingContracts.al:31-48; \
    AL Runner v2 agrees: it patches nothing here (no ALConfigSettings in AlRunner/), \
    so the real ServerUserSettings answers its attribute default, and AlRunner/Patches/\
    RecordPatches.AggregatePermissionSetVirtualTable.cs:9 states UsePermissionSetsFromExtensions is true";

macro_rules! config_flag {
    ($name:ident, $what:literal, $value:expr) => {
        fn $name(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
            no_args(args, $what)?;
            Ok($value)
        }
    };
}

// Listed in ANSWERS_ONLY: must stay read-only; a write here must remove it from the list.
fn al_config_instance(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "ALConfigSettings.Instance")?;
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: AL_CONFIG_SETTINGS.into(),
        state: RefCell::new(Vec::new()),
    }))))
}

// The flags below are listed in ANSWERS_ONLY or CONSTANT_ANSWERS: each must stay a constant; a write here must remove it
// from the list.
// ServerUserSettings attribute defaults (Nav.Types 27.5): EnableSaasExtensionInstall false,
// ExcelAddInAzureActiveDirectoryClientId "" (no Guid, so false), EnableEntraGroupsOnPrem false,
// ApiServicesEnabled true, ApiSubscriptionsEnabled true, ApiSubscriptionSendingNotificationTimeout
// 30000, ApiSubscriptionMaxNumberOfNotifications 1000, ApiSubscriptionDelayTime 30000,
// TestAutomationEnabled true, UsePermissionSetsFromExtensions true (also stated in AL Runner's
// RecordPatches.AggregatePermissionSetVirtualTable.cs:9), EnableMembershipEntitlement false.
config_flag!(
    save_ext_install,
    "ALConfigSettings.EnableSaasExtensionInstallConfigSetting",
    Value::Boolean(false)
);
config_flag!(
    excel_addin,
    "ALConfigSettings.IsSaasExcelAddinEnabled",
    Value::Boolean(false)
);
config_flag!(
    entra_groups,
    "ALConfigSettings.EnableEntraGroupsOnPrem",
    Value::Boolean(false)
);
config_flag!(
    api_services,
    "ALConfigSettings.ApiServicesEnabled",
    Value::Boolean(true)
);
config_flag!(
    api_subscriptions,
    "ALConfigSettings.ApiSubscriptionsEnabled",
    Value::Boolean(true)
);
config_flag!(
    api_sending_timeout,
    "ALConfigSettings.ApiSubscriptionSendingNotificationTimeout",
    Value::Integer(30000)
);
config_flag!(
    api_max_notifications,
    "ALConfigSettings.ApiSubscriptionMaxNumberOfNotifications",
    Value::Integer(1000)
);
config_flag!(
    api_delay,
    "ALConfigSettings.ApiSubscriptionDelayTime",
    Value::Integer(30000)
);
config_flag!(
    test_automation,
    "ALConfigSettings.TestAutomationEnabled",
    Value::Boolean(true)
);
config_flag!(
    permission_sets_from_extensions,
    "ALConfigSettings.UsePermissionsFromExtensions",
    Value::Boolean(true)
);
config_flag!(membership_entitlement, "ALConfigSettings.IsSaaS", Value::Boolean(false));

/// Whether the tenant is a sandbox. The SaaS environment is the oracle tier (probe: `IsSandbox`
/// true, `IsProduction` false, `IsSaaS` true, no testability flag set). AL Runner's skeleton tenant
/// is Production; the probe wins. The on-prem environment (`--environment onprem`, owner decision
/// 2026-10-15) is not a sandbox: Microsoft's codeunit 134614 "Test App Permissions" deletes all
/// users before it sets `SetTestabilitySoftwareAsAService(true)`, which passes only when `IsSaaS`
/// is false until then. UNPROBED ASSUMPTION (docs/probes-needed.md "Environment Information on an
/// on-prem server"); the OnPrem suite probe, when it lands, wins.
fn tenant_is_sandbox(s: &Session) -> bool {
    s.host.identity.environment() == al_host::Environment::Saas
}

// Listed in ANSWERS_ONLY: must stay read-only; a write here must remove it from the list.
fn is_sandbox(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavTenantSettingsHelper.IsSandbox")?;
    Ok(Value::Boolean(tenant_is_sandbox(s)))
}

/// BC's body is `!IsSandbox()`.
// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn is_production(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavTenantSettingsHelper.IsProduction")?;
    Ok(Value::Boolean(!tenant_is_sandbox(s)))
}

/// `IsWSKeyAllowed()`, which Base Application's User Card reads when it opens in SaaS (AL Runner issue 7447). Measured Yes,
/// also as a condition, on BC 27.5, 28.5 and 29.0 (corpus PR 1330, corpus:"LT WS Key Allowed"/IsWSKeyAllowed_Value).
// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn is_ws_key_allowed(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavTenantSettingsHelper.IsWSKeyAllowed")?;
    Ok(Value::Boolean(true))
}

fn text(what: &str, args: Args, want: usize, v: &str) -> Result<Value, Signal> {
    if args.len() != want {
        return Err(Signal::unsupported(format!(
            "DotNet {what} takes {want} argument(s) here; the call has {}",
            args.len()
        )));
    }
    Ok(Value::Text(v.into()))
}

/// `SetTestTenantEnvironmentType(Boolean)`: what the test library's `SetTestabilitySandbox` /
/// `SetTestabilitySoftwareAsAService` reach changes nothing a test can see on the probe tier
/// (corpus:"PV Environment Testability", staging 8217373: after
/// SetTestabilitySandbox(false) the session still reads IsSandbox Yes, IsProduction No and the name
/// "Sandbox"). So the setter is accepted and does nothing.
fn set_test_tenant_environment_type(
    _: &mut Session,
    _: Option<&Rc<DotNetObject>>,
    args: Args,
) -> Result<Value, Signal> {
    match args {
        [Value::Boolean(_)] => Ok(Value::Null),
        _ => Err(Signal::Unsupported(
            "DotNet NavTenantSettingsHelper.SetTestTenantEnvironmentType takes one Boolean here".into(),
        )),
    }
}

/// The wrapper answers 'Sandbox' (probe). Whether the helper returns that or an empty name that
/// the wrapper turns into 'Sandbox' is not observable through the wrapper; the empty name is the
/// default of an unset `NavTenantSettings.EnvironmentName`.
// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn environment_name(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    text("NavTenantSettingsHelper.GetEnvironmentName", args, 0, "")
}

/// `TryGetStringTenantSetting(name, out value)`: the three settings System Application reads, with
/// the values the oracle tenant answers through the wrappers `Tenant Information.GetTenantId` and
/// `GetTenantDisplayName` and `Azure AD Tenant.GetAadTenantId`
/// (session-system/TestEnvironmentUserTenantContracts.al:TenantAndAzureAd_Answers, :206-209). The
/// wrappers return the out value as it is; `GetAadTenantId` returns it when it is not a Guid, so
/// the setting itself is `common`. The names are matched without regard to case. Any other name (`DatabaseServer`,
/// `DatabaseName`, `DefaultCompany`, the other Mount-NAVTenant settings, the empty name, an unknown one) is not found: false,
/// and the out value is cleared (al-language-onprem-dotnet/dotnet/dotnet/BbNavHelpers.al:127
/// TenantSettings_TryGetStringTenantSetting `LTBBNOSUCHSETTING`, and TenantSettings_TryGetStringTenantSetting_SettingNames
/// at :185; al-runner issue 6925).
// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn try_get_string_tenant_setting(
    s: &mut Session,
    _: Option<&Rc<DotNetObject>>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let [Value::Text(name) | Value::Code(name), out] = args else {
        return Err(Signal::Unsupported(
            "DotNet NavTenantSettingsHelper.TryGetStringTenantSetting takes (Text, var Text)".into(),
        ));
    };
    let value = match name.to_ascii_uppercase().as_str() {
        "TENANTID" => s.host.identity.tenant_id(),
        "DISPLAYNAME" => String::new(),
        "AADTENANTID" => "common".to_string(),
        _ => {
            *out = Value::Text(String::new().into());
            return Ok(Value::Boolean(false));
        }
    };
    *out = Value::Text(value.into());
    Ok(Value::Boolean(true))
}

/// `GetPlatformVersion()`: the platform file version as a `System.Version`. Its ToString equals Base Application's
/// `"Application System Constants".PlatformFileVersion()` on 27.5, 28.5 and 29.0 (corpus master
/// corpus:"LT Y35 Platform Version" C304_GetPlatformVersion), so the runtime
/// asks codeunit 9015 of the loaded Base Application and parses the text with `System.Version.Parse` on the host. Without
/// that codeunit, or when the demand-driven compile left it out, the value is not known: refused.
fn platform_version(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavTenantSettingsHelper.GetPlatformVersion")?;
    let program = s.engine.program.clone();
    let found = program.objects.iter().enumerate().find_map(|(oi, o)| {
        if o.kind != al_ir::ObjKind::Codeunit
            || o.id != Some(al_builtins::dotnet_sigs::APPLICATION_SYSTEM_CONSTANTS)
            || !o.name.eq_ignore_ascii_case("Application System Constants")
            || o.uncompiled
        {
            return None;
        }
        let ri = o.routines.iter().position(|r| {
            !r.is_trigger
                && r.name
                    .eq_ignore_ascii_case(al_builtins::dotnet_sigs::PLATFORM_FILE_VERSION)
                && r.params == 0
        })?;
        Some((oi, ri))
    });
    let Some((oi, ri)) = found else {
        return Err(Signal::Unsupported(
            "DotNet NavTenantSettingsHelper.GetPlatformVersion: the platform file version comes from codeunit 9015 \
             \"Application System Constants\".PlatformFileVersion, which this compile does not hold"
                .into(),
        ));
    };
    let inst = s.instance(oi);
    let (text, _) = s.call(oi, ri, inst, Vec::new())?;
    let text = match text {
        Value::Text(t) | Value::Code(t) => t.to_string(),
        other => {
            return Err(Signal::unsupported(format!(
                "DotNet NavTenantSettingsHelper.GetPlatformVersion: PlatformFileVersion gave {}",
                other.describe()
            )));
        }
    };
    let ty = al_host::dotnet::DotNetType {
        assembly: "mscorlib".into(),
        name: "System.Version".into(),
        ..Default::default()
    };
    s.host_static_call(ty, "Parse", &[&text])
}

// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn application_family(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    text("NavTenantSettingsHelper.GetApplicationFamily", args, 0, "W1")
}

/// `GetRingName()`: an empty text, so `"Environment Information".IsPreview` and `IsEarlyPreview` answer false
/// (corpus:"LT BB Nav Helpers"/TenantSettings_GetRingName `[]`, corpus:"PV Environment Probe"/EnvironmentInformation_PreviewRings;
/// issue 6675).
// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn ring_name(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    text("NavTenantSettingsHelper.GetRingName", args, 0, "")
}

// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn power_platform_environment_id(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    text(
        "NavTenantSettingsHelper.GetLinkedPowerPlatformEnvironmentId",
        args,
        0,
        "",
    )
}

/// Every name maps to `GetEnvironmentSetting`, which reads the empty `EnvironmentSettings`.
// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn environment_application_setting(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    text("NavTenantSettingsHelper.GetEnvironmentApplicationSetting", args, 1, "")
}

/// `!NavEnvironment.Topology.IsServiceRunningInLocalEnvironment`, which is
/// `Environment Information.IsSaaSInfrastructure`: false on every supported major (corpus
/// `corpus:"Probe Environment Contracts"/EnvironmentInformation_IsSaaSInfrastructure_DiffersBetween28And29`).
// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn is_azure(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavUserAccountHelper.IsAzure")?;
    Ok(Value::Boolean(false))
}

/// `NavUserAccountHelper.IsUserDelegatedAdmin()`: false in a test session on every supported major (corpus
/// `corpus:"LT AL UserAccountHelper"/ALUserAccountHelper_Delegated`; through `Azure AD Graph User`:
/// `corpus:"LT AE UserAccountHelper"/Codeunit_AzureADGraphUser_Delegated`).
fn is_user_delegated_admin(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavUserAccountHelper.IsUserDelegatedAdmin")?;
    Ok(Value::Boolean(false))
}

/// `NavUserAccountHelper.IsDelegatedUser()`: false in a test session on every supported major (corpus
/// `corpus:"LT AL UserAccountHelper"/ALUserAccountHelper_Delegated`).
fn is_delegated_user(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavUserAccountHelper.IsDelegatedUser")?;
    Ok(Value::Boolean(false))
}

/// `NavUserAccountHelper.IsUserDelegatedHelpdesk()`: false in a test session on every supported major (corpus
/// `corpus:"LT AL UserAccountHelper"/ALUserAccountHelper_Delegated`; through `Azure AD Graph User`:
/// `corpus:"LT AE UserAccountHelper"/Codeunit_AzureADGraphUser_Delegated`). System Application's `Azure AD User Mgmt. Impl.` calls it on company open.
fn is_user_delegated_helpdesk(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavUserAccountHelper.IsUserDelegatedHelpdesk")?;
    Ok(Value::Boolean(false))
}

/// The service tier's credential type, which System Application `Identity Management.IsWindowsAuthentication`,
/// `IsUserNamePasswordAuthentication` and `IsAccessControlServiceAuthentication` read (al-runner issue 6380). Measured on the
/// corpus CI containers by corpus writer Y5 (branch al-runtime-rs-staging-y5): user name and password, so Windows No, user
/// name and password Yes, Access Control Service No (corpus:"LT Y5 Auth OnPrem Tests"/Y5_AuthOnPrem_CredentialTypeMembers, an OnPrem
/// app; corpus:"LT Y5 Auth Tests"/Y5_Auth_IsUserNamePasswordAuthentication, a Cloud app). Both of the runner's environments are such a
/// container (the SaaS-like sandbox is the corpus CI tier). A real SaaS sandbox answers No for user name and password
/// (the file header of corpus:"LT Y5 Auth Tests", measured, not asserted); the runner has no environment for it.
fn credential_type_is(_: &mut Session, args: Args, member: &str, user_password: bool) -> Result<Value, Signal> {
    no_args(args, member)?;
    Ok(Value::Boolean(user_password))
}

/// `IsPasswordSet(UserSecurityId)`: Base Application's "Identity Management".IsUserPasswordSet, which the User Card reaches
/// (AL Runner issue 7447). The rule and its citation live in `user_password.rs` (`user_password_is_set`).
fn is_password_set(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    match args {
        [Value::Guid(sid)] => s.user_password_is_set(*sid).map(Value::Boolean),
        _ => al_builtins::native::unsupported("NavUserAccountHelper.IsPasswordSet with an argument that is not a Guid"),
    }
}

/// The account keys the User Card reads; the rule and its citation live in `user_account_keys.rs`.
fn try_get_authentication_key(
    s: &mut Session,
    _: Option<&Rc<DotNetObject>>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    s.try_get_authentication_key(args)
}

fn try_get_name_identifier(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: &mut [Value]) -> Result<Value, Signal> {
    s.try_get_name_identifier(args)
}

fn try_get_web_services_key(
    s: &mut Session,
    _: Option<&Rc<DotNetObject>>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    s.try_get_web_services_key(args)
}

fn get_authentication_status(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    s.get_authentication_status(args)
}

fn is_windows_authentication(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    credential_type_is(s, args, "NavUserAccountHelper.IsWindowsAuthentication", false)
}

fn is_user_name_password_authentication(
    s: &mut Session,
    _: Option<&Rc<DotNetObject>>,
    args: Args,
) -> Result<Value, Signal> {
    credential_type_is(s, args, "NavUserAccountHelper.IsUserNamePasswordAuthentication", true)
}

fn is_access_control_service_authentication(
    s: &mut Session,
    _: Option<&Rc<DotNetObject>>,
    args: Args,
) -> Result<Value, Signal> {
    credential_type_is(
        s,
        args,
        "NavUserAccountHelper.IsAccessControlServiceAuthentication",
        false,
    )
}

/// `NavUserAccountHelper.GetEffectivePermissionForObject(user, company, objectType, objectId)`:
/// five comma-separated Permission ordinals (Read, Insert, Modify, Delete, Execute) of the
/// session user. A test session is SUPER; on table data it holds the four data rights and no
/// Execute (corpus:"Test Session Comp Info Close"/EffectivePermissions_SuperSession_HoldsTheFourDataRightsButNotExecute, measured on real BC).
/// Other object kinds and other users are not pinned and are refused.
fn effective_permission(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let [
        Value::Guid(user),
        Value::Text(_) | Value::Code(_),
        kind,
        Value::Integer(object_id),
    ] = args
    else {
        return Err(Signal::Unsupported(
            "DotNet NavUserAccountHelper.GetEffectivePermissionForObject takes (Guid, Text, Option, Integer)".into(),
        ));
    };
    if *user != s.host.identity.user_security_id() {
        return Err(Signal::Unsupported(
            "DotNet NavUserAccountHelper.GetEffectivePermissionForObject for another user: no per-user \
             permission state is held"
                .into(),
        ));
    }
    let kind = match kind {
        Value::Option(n, _) | Value::Integer(n) => *n,
        _ => -1,
    };
    // A restricted session answers from the sets the test assigned (ADR-062 stage 3, corpus:"LT Y24 Perm Execute" Y24_P22).
    if let Some(levels) = s.effective_permission_levels(kind, *object_id as u32)? {
        let text: Vec<String> = levels.iter().map(|l| l.to_string()).collect();
        return Ok(Value::Text(text.join(",").into()));
    }
    match kind {
        0 => Ok(Value::Text("1,1,1,1,0".into())),
        // No set assigned: the test user is SUPER, Execute on every object and no data right on the object itself
        // (corpus:"LT Y24 Perm Execute" Y24_P22_EffectivePermission `noset table|codeunit|page|report`, BC 27.5, 28.5, 29.0).
        // Query and XmlPort too (corpus:"LT Y84 Perm Effective" Y84_Eff_ObjectKinds `noset`).
        1 | 3 | 5 | 6 | 8 | 9 if !s.runner_permission_sets => Ok(Value::Text("0,0,0,0,1".into())),
        // System objects: X on the measured ones (corpus:"LT Y90 Perm System"/Y90_Sys_Effective `noset`), nothing on id 0 (corpus:"W6 Environment Helpers"/EffectivePermission_SystemObjectType).
        10 if !s.runner_permission_sets && *object_id == 0 => Ok(Value::Text("0,0,0,0,0".into())),
        10 if !s.runner_permission_sets
            && crate::permissions::SYSTEM_OBJECTS_MEASURED.contains(&(*object_id as u32)) =>
        {
            Ok(Value::Text("0,0,0,0,1".into()))
        }
        _ => Err(Signal::Unsupported(
            "DotNet NavUserAccountHelper.GetEffectivePermissionForObject on an object kind other than table \
             data: the rights of a SUPER session are not pinned (docs/probes-needed.md)"
                .into(),
        )),
    }
}

/// `NavUserAccountHelper.IsPermissionSetAssigned(user, company, roleId, appId, scope)`: false when no Access Control row of that
/// user and role is for that company or all companies with that app id (corpus:"LT RV Permission Set Assigned":
/// 74-200, through "User Permissions".HasUserPermissionSetAssigned, AL Runner issue 5796: a set not held, a row for another company,
/// a row with another app id). "User Permissions" finds a matching row itself before it asks, so what the member answers for one
/// is not pinned and is refused; so are a row with another scope, a company that differs only in case, and an assignment
/// through a security group (the corpus CI has none; the runtime holds none either).
fn is_permission_set_assigned(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let text = |v: &Value| al_builtins::native::text_of(v).map(|t| t.to_string());
    let ordinal = |v: &Value| match v {
        Value::Option(n, _) | Value::Integer(n) => Some(*n),
        _ => None,
    };
    let [Value::Guid(user), company, role, Value::Guid(app), scope] = args else {
        return Err(Signal::Unsupported(
            "DotNet NavUserAccountHelper.IsPermissionSetAssigned takes (Guid, Text, Code, Guid, Option)".into(),
        ));
    };
    let (Some(company), Some(role), Some(scope)) = (text(company), text(role), ordinal(scope)) else {
        return Err(Signal::Unsupported(
            "DotNet NavUserAccountHelper.IsPermissionSetAssigned takes (Guid, Text, Code, Guid, Option)".into(),
        ));
    };
    let Some(ac) = s.table_def(2_000_000_053) else {
        return Err(Signal::Unsupported(
            "DotNet NavUserAccountHelper.IsPermissionSetAssigned: no Access Control table".into(),
        ));
    };
    let col = |name: &str| ac.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name));
    let (Some(c_user), Some(c_role), Some(c_company), Some(c_scope), Some(c_app)) = (
        col("User Security ID"),
        col("Role ID"),
        col("Company Name"),
        col("Scope"),
        col("App ID"),
    ) else {
        return Err(Signal::Unsupported(
            "DotNet NavUserAccountHelper.IsPermissionSetAssigned: an Access Control column is missing".into(),
        ));
    };
    let cx = s.cx.clone();
    for r in s.all_rows(&cx, &ac)? {
        let same_guid = |i: usize, g: &[u8; 16]| matches!(&r[i], Value::Guid(x) if x == g);
        if !same_guid(c_user, user) || !text(&r[c_role]).is_some_and(|x| x.eq_ignore_ascii_case(&role)) {
            continue;
        }
        if ordinal(&r[c_scope]) != Some(scope) {
            return Err(Signal::Unsupported(
                "DotNet NavUserAccountHelper.IsPermissionSetAssigned with a row of another scope (not pinned)".into(),
            ));
        }
        let row_company = text(&r[c_company]).unwrap_or_default();
        if same_guid(c_app, app) && (row_company.is_empty() || row_company.eq_ignore_ascii_case(&company)) {
            return Err(Signal::Unsupported(
                "DotNet NavUserAccountHelper.IsPermissionSetAssigned for a set an Access Control row assigns (what it answers is not pinned)"
                    .into(),
            ));
        }
    }
    Ok(Value::Boolean(false))
}

/// `NavTestExecution.IsInTestMode()`: true while a test codeunit runs. The probe's
/// `Environment Information.CanStartSession` is false, which is `TaskScheduler.CanCreateTask`
/// (false, also probed) behind this being true.
fn is_in_test_mode(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "NavTestExecution.IsInTestMode")?;
    Ok(Value::Boolean(s.in_test_codeunit))
}

/// `ALCopilotFunctions.IsPlatformAuthorizationConfigured(callerPublisher, systemApplicationPublisher)`, which System Application's
/// "AOAI Authorization".IsConfigured asks for First Party authorization: false, with no error, for a caller published by
/// 'AL Language' and the System Application published by 'Microsoft' (corpus metadata/session-system/RiAoaiAuthorization.al:44-94,
/// BC 27, 28 and 29; al-runner issue 5693). A Microsoft caller is not pinned: whether the platform authorizes its own
/// publisher's Copilot features on the test tier is refused.
fn copilot_platform_authorization(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    let publisher = |v: &Value| al_builtins::native::text_of(v).map(|t| t.to_string());
    match args {
        [caller, current]
            if publisher(current).as_deref() == Some("Microsoft")
                && publisher(caller).is_some_and(|c| !c.trim().eq_ignore_ascii_case("microsoft")) =>
        {
            Ok(Value::Boolean(false))
        }
        _ => Err(Signal::Unsupported(
            "DotNet ALCopilotFunctions.IsPlatformAuthorizationConfigured for a Microsoft caller or other arguments (not pinned)"
                .into(),
        )),
    }
}

const AKV_PIN: &str = "onprem-dotnet/lt-ty-dotnet/TyAkvProvider.al:84-104 (construct, initialize), :108-120 (TryGetAzureKeyVaultSecret \
    raises \"Not initialized.\" before and after a failed initialize); registered assumption akv-provider-no-key-vault";

/// `new AzureKeyVaultAppSecretProvider()`: an object (corpus:"LT TY Akv App Secret Provider"/TY_Akv_TryGetSecret_NoInitialize, corpus:"LT TY Akv App Secret Provider"/TY_Akv_TryGetSecret_AfterFailedInitialize, 'construct' gives isnull=No).
fn akv_new(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "AzureKeyVaultAppSecretProvider constructor")?;
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: AKV_PROVIDER.into(),
        state: RefCell::new(Vec::new()),
    }))))
}

/// `InitializeFromCallingAppExceptSystemApplication()`: no app has a key vault here, so it raises
/// `No key vaults specified for extension '<name> by <publisher> <version>'.` (corpus:"LT TY Akv App Secret Provider"/TY_Akv_TryGetSecret_NoInitialize, corpus:"LT TY Akv App Secret Provider"/TY_Akv_TryGetSecret_AfterFailedInitialize; code
/// AzureKeyVaultAppSecretProvider). The app is the first one on the call stack that is not the System Application.
fn akv_initialize(s: &mut Session, this: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(
        args,
        "AzureKeyVaultAppSecretProvider.InitializeFromCallingAppExceptSystemApplication",
    )?;
    if this.is_none() {
        return Err(Signal::Unsupported(
            "DotNet AzureKeyVaultAppSecretProvider.InitializeFromCallingAppExceptSystemApplication on a variable never constructed (not pinned; only TryGetAzureKeyVaultSecret is)"
                .into(),
        ));
    }
    // Pinned by corpus:"LT TY Akv App Secret Provider" TY_Akv_Construct_Initialize, TY_Akv_TryGetSecret_NoInitialize (was assumption `akv-provider-no-key-vault`).
    let program = &s.engine.program;
    let app = s
        .frames
        .iter()
        .rev()
        .filter_map(|o| program.apps.get(program.objects[*o].app as usize))
        .find(|a| !a.name.eq_ignore_ascii_case("System Application"));
    let Some(app) = app else {
        return Err(Signal::Unsupported(
            "DotNet AzureKeyVaultAppSecretProvider.InitializeFromCallingAppExceptSystemApplication: no app other than the System Application on the call stack"
                .into(),
        ));
    };
    al_builtins::native::raise(
        format!(
            "No key vaults specified for extension '{} by {} {}'.",
            app.name, app.publisher, app.version
        ),
        "AzureKeyVaultAppSecretProvider",
    )
}

/// `TryGetAzureKeyVaultSecret(name, var value)`: the provider never initializes, so it raises `Not initialized.`
/// and leaves the out value as it was (corpus:"LT TY Akv App Secret Provider"/TY_Akv_TryGetSecret_AfterFailedInitialize, corpus:"LT TY Akv App Secret Provider"/TY_Akv_TryGetSecret_NotConstructed).
fn akv_try_get(s: &mut Session, this: Option<&Rc<DotNetObject>>, _: Args) -> Result<Value, Signal> {
    // Pinned by corpus:"LT TY Akv App Secret Provider" TY_Akv_Construct_Initialize, TY_Akv_TryGetSecret_NoInitialize (was assumption `akv-provider-no-key-vault`).
    if this.is_none() {
        // A variable never constructed (TyAkvProvider.al:140-152, TY_Akv_TryGetSecret_NotConstructed): the error names the
        // routine of the codeunit that made the call.
        let Some((&object, &frame)) = s.frames.last().zip(s.call_stack.last()) else {
            return Err(Signal::Unsupported(
                "DotNet AzureKeyVaultAppSecretProvider.TryGetAzureKeyVaultSecret on a variable never constructed, outside a routine"
                    .into(),
            ));
        };
        let o = &s.engine.program.objects[object];
        if o.kind != al_ir::ObjKind::Codeunit || o.uncompiled {
            return Err(Signal::Unsupported(
                "DotNet AzureKeyVaultAppSecretProvider.TryGetAzureKeyVaultSecret on a variable never constructed, outside a codeunit (the object kind's spelling in the error is not pinned)"
                    .into(),
            ));
        }
        let routine = o.routines.get(frame.routine).map_or("", |r| r.name.as_str());
        return al_builtins::native::raise(
            format!(
                "A DotNet variable has not been instantiated. Attempting to call {AKV_PROVIDER}.TryGetAzureKeyVaultSecret in CodeUnit {}: {routine}",
                o.name
            ),
            "DotNetVariableNotCreated",
        );
    }
    al_builtins::native::raise("Not initialized.", "AzureKeyVaultAppSecretProvider")
}

const ENV_PROBE: &str = "probe tests/al-language/session-system/TestEnvironmentUserTenantContracts.al";

fn member(name: &str, pin: Pin, f: MemberFn) -> RegistryMember {
    RegistryMember {
        name: name.into(),
        kind: MemberKind::Call,
        pin,
        call: f,
        call_ref: None,
    }
}

/// A member with `var`/`out` arguments (see [`MemberRefFn`]).
fn member_ref(name: &str, pin: Pin, f: MemberRefFn) -> RegistryMember {
    fn unused(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
        Err(Signal::Unsupported(
            "a member with var arguments called without them".into(),
        ))
    }
    RegistryMember {
        call_ref: Some(f),
        ..member(name, pin, unused)
    }
}

/// Azure AD Graph on a tier without Microsoft Entra ID, probed on BC 27.5 (corpus branch
/// al-runtime-rs-staging, tests/al-language-onprem/session-system/PXAzureAdGraph.al:1-12, 86-109).
const GRAPH_PIN: &str =
    "probe tests/al-language-onprem/session-system/PXAzureAdGraph.al:1-12,86-109 (corpus branch al-runtime-rs-staging)";

/// The cells of corpus PR 1612 (merged on corpus master, not in the pin): every run marks the assumption `graph-no-directory-members`.
const GRAPH_1612_PIN: &str = "probe tests/al-language-onprem-dotnet/dotnet/graph-mock/Y93GraphNoDirectory.al (corpus PR 1612, merged, not in the pin; assumption graph-no-directory-members)";

fn graph_query_new(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GraphQuery constructor")?;
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: GRAPH_QUERY.into(),
        state: RefCell::new(Vec::new()),
    }))))
}

fn graph_collaboration(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GraphQuery.IsM365CollaborationEnabled")?;
    Ok(Value::Boolean(false))
}

fn graph_directory_group(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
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

fn graph_group_page(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: Args) -> Result<Value, Signal> {
    graph_null_reference("GetGroupPage")
}

fn graph_group_info(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: Args) -> Result<Value, Signal> {
    graph_null_reference("GetGroupInfo")
}

fn graph_first_group(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: Args) -> Result<Value, Signal> {
    graph_null_reference("FindFirstGroupInfoForDisplayName")
}

/// `GetCurrentUser()` on a tier without Entra ID returns without an error and leaves the UserInfo null (probe agent,
/// OnPrem codeunit 61296 of the newest major, corpus:"PZ Azure AD User"): Microsoft's
/// `InitializeGraphUser` then asks for the authentication object id of the session user.
fn graph_current_user(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GraphQuery.GetCurrentUser")?;
    Ok(Value::Null)
}

/// `GetTenantDetail()` answers a TenantInfo whose three strings are empty (see `TENANT_INFO_PIN`).
fn graph_tenant_detail(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "GraphQuery.GetTenantDetail")?;
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: TENANT_INFO.into(),
        state: RefCell::new(Vec::new()),
    }))))
}

/// Microsoft's Azure AD Tenant Impl. raises "Failed to retrieve ..." for a null TenantInfo, and the corpus test
/// expects '' from `GetAadTenantDomainName`, `GetCountryLetterCode` and `GetPreferredLanguage`.
const TENANT_INFO_PIN: &str = "session-system/TestEnvironmentUserTenantContracts.al:210-229 (GetAadTenantDomainName, GetCountryLetterCode and GetPreferredLanguage answer '' without an error)";

// Listed in CONSTANT_ANSWERS: must stay read-only; a write here must remove it from the list.
fn tenant_info_empty_text(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "TenantInfo member")?;
    Ok(Value::Text(String::new().into()))
}

/// Whether `this` is a GraphQuery that [`graph_query_new`] built: corpus PR 1612 measures its members only on such a
/// receiver (Y93GraphNoDirectory.al, GraphQuery_Direct_WithoutDirectory calls `GraphQuery.GraphQuery()` first). A null
/// receiver is not measured and refuses. No other GraphQuery constructor is served, so the type name names that object.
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
    built_graph_query(this, "IsGroupMember")?;
    let [Value::Text(_), Value::Text(_)] = args else {
        return Err(Signal::unsupported(
            "GraphQuery.IsGroupMember with arguments other than two Text (corpus PR 1612 measures two Text)",
        ));
    };
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GraphNoDirectoryMembers);
    graph_null_reference("IsGroupMember")
}

fn graph_user(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: Args) -> Result<Value, Signal> {
    graph_null_reference("GetUser")
}

/// Evidence for the members of `PermissionTestHelper` (the platform object behind codeunit 131006 "Permissions Mock").
const MOCK_LIFECYCLE_PIN: &str = "permissions/TestPermissionsMockLifecycle.al:29-82 (Start, ClearAssignments and Stop are \
    accepted); permissions/TestPermissionsMockEnforcement.al:74-97 (with no set assigned, the user's own permissions \
    apply: the insert goes through)";

/// `PermissionTestHelper()`: starts the mock with no set assigned. The user's own permissions apply then
/// (`MOCK_LIFECYCLE_PIN`): the session is unrestricted (ADR-062, `permissions.rs`). The object holds nothing; the
/// assigned sets are the session's.
fn permission_helper_new(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "PermissionTestHelper constructor")?;
    s.report_changes_sets_refused()?;
    s.clear_permission_sets();
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: PERMISSION_TEST_HELPER.into(),
        state: RefCell::new(Vec::new()),
    }))))
}

/// `Clear()` and `Dispose()`: back to no assigned set, the user's own permissions (`MOCK_LIFECYCLE_PIN`).
fn permission_helper_clear(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "PermissionTestHelper.Clear")?;
    s.report_changes_sets_refused()?;
    s.clear_permission_sets();
    Ok(Value::Null)
}

fn permission_helper_dispose(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    no_args(args, "PermissionTestHelper.Dispose")?;
    s.report_changes_sets_refused()?;
    s.clear_permission_sets();
    Ok(Value::Null)
}

/// `AddEffectivePermissionSet(RoleId)` narrows the session to the union of the assigned sets (enforced on BC: corpus
/// corpus:"Test Perm Mock Enforcement"/MockedSet_WithoutTheGrant_RefusesInsert). The session composes the sets from their source (ADR-062,
/// `permissions.rs`): a list that grants everything (SUPER) leaves it unrestricted; any other list makes it restricted,
/// and since no access kind is enforced yet, its next access outside the mock's code refuses the test, unless
/// `--ignore-permission-mock` asks to run it anyway (flagged `permissions-not-enforced`).
///
/// The sets BC's test runner assigns before each test method (Tests-TestLibraries codeunit 130302 "Set State Test
/// Run", every Microsoft test that does not disable TestPermissions) are not recorded: they are assumed to grant all
/// the test does (`runner-permission-sets-grant-all`); those tests pass in Microsoft's CI under them. On BC they do not
/// grant everything: they grant what D365 Full Access, D365 Basic and LOCAL name, plus Execute on every object (All
/// Objects); a test app table no set names reads as ReadPermission false and fails with DB:ClientReadDenied, and Tenant
/// Media has only indirect write (the file header of corpus:"LT QC Runner Sets Tests", corpus:"LT QC Runner Sets Tests"/RunnerSets_SystemTable, corpus:"LT QC Runner Sets Tests"/RunnerSets_TestAppTable).
fn permission_helper_add_set(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if s.runner_permission_step {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RunnerPermissionSetsGrantAll);
        s.runner_permission_sets = true;
        if let [Value::Text(role) | Value::Code(role)] = args {
            s.shadow_add_role(role.as_ref());
        }
        return Ok(Value::Null);
    }
    let [Value::Text(role) | Value::Code(role)] = args else {
        return Err(Signal::Unsupported(
            "DotNet PermissionTestHelper.AddEffectivePermissionSet takes one Text or Code".into(),
        ));
    };
    s.report_changes_sets_refused()?;
    let role = role.to_string();
    s.assign_permission_set(&role);
    Ok(Value::Null)
}

/// How AL reads an unset environment variable: a null string (tests/al-language-onprem-dotnet/
/// corpus:"Test DotNet Value Kinds"/ClrResults_ReadAsTheirAlKind, corpus:"Test DotNet Value Kinds"/NullStringResult_IsEmptyInExpressions, corpus:"Test DotNet Value Kinds"/QaTrySecret, all with a variable no host sets).
const UNSET_VARIABLE_PIN: &str = "tests/al-language-onprem-dotnet/TestDotNetValueKindsContracts.al:130-131, :181-190, :438 \
    (an unset variable is a null string); owner decision 2026-10-30 (issue 6222): every variable reads as not set";

/// `System.Environment.GetEnvironmentVariable(name)` and `(name, target)`: every variable reads as not set, as on a BC
/// container that sets none (owner decision 2026-10-30, issue 6222). The host's environment is never read, so a run
/// gives the same answer on every machine. The answer is a null string (`UNSET_VARIABLE_PIN`): `= ''` is true, a Text
/// gets '' and a Variant stays empty. Every other member of System.Environment is refused (a registry type serves only
/// its listed members).
fn environment_variable(s: &mut Session, _: Option<&Rc<DotNetObject>>, args: Args) -> Result<Value, Signal> {
    if !matches!(
        args,
        [Value::Text(_) | Value::Code(_)] | [Value::Text(_) | Value::Code(_), _]
    ) {
        return Err(Signal::unsupported(format!(
            "DotNet System.Environment.GetEnvironmentVariable with {} arguments (only (name) and (name, target) are served)",
            args.len()
        )));
    }
    s.dotnet.null_string = true;
    Ok(Value::Null)
}

/// The OnPrem probe of SetUserPassword and the User Card's identity helpers.
const SUP_STATEMENT: &str =
    "al-language-onprem/session-system/database-and-blob-operations/SetUserPasswordStatement.al";

/// The credential-type members, measured on the corpus CI containers (`credential_type_is`).
const CREDENTIAL_PIN: &str = "probe tests/al-language/permissions/Y5AuthenticationType.al (corpus branch al-runtime-rs-staging-y5, codeunit 90987)";

fn probe(what: &str) -> Pin {
    Pin::Probe(format!("{ENV_PROBE}:{what}"))
}

fn al_runner(what: &str) -> Pin {
    Pin::AlRunner(format!("AL Runner v2 {what}"))
}

/// The shipped types.
pub fn types() -> Vec<RegistryType> {
    let mut all = super::compression::types();
    all.extend(super::last_error::types());
    all.extend(super::blob_stream::types());
    all.extend(super::drawing::types());
    all.extend(super::staged_dir::types());
    all.extend(super::query_metadata::types());
    all.extend(super::business_chart_data::types());
    all.extend(super::key_vault::types());
    all.extend(super::server_helpers::types());
    all.extend(super::image_handler::types());
    all.extend(super::system_environment::types());
    all.extend(super::generic_dictionary::types());
    all.extend(own_types());
    all.push(camera_provider());
    all
}

/// Microsoft's client camera on the service tier (a variable without `[RunOnClient]`, or a by-value parameter that got the
/// Camera page's provider): the static `IsAvailable()` answers No and `Create()` gives null with no error (corpus master
/// 92fdde19, tests/al-language-onprem-dotnet/dotnet/runonclient/BgRunOnClient.al:244-262 and :304-326, with Y16RunOnClientShapes.al
/// codeunit 99476). On a `[RunOnClient]` variable the calls run on the client instead (`dotnet/mod.rs` `run_on_client_call`).
fn camera_provider() -> RegistryType {
    const PIN: &str =
        "tests/al-language-onprem-dotnet/dotnet/runonclient/BgRunOnClient.al:304-326 (corpus master 92fdde19)";
    RegistryType {
        clr_name: al_builtins::dotnet_sigs::CAMERA_PROVIDER.into(),
        members: vec![
            member("IsAvailable", Pin::Corpus(PIN.into()), |_, _, _| {
                Ok(Value::Boolean(false))
            }),
            member("Create", Pin::Corpus(PIN.into()), |_, _, _| Ok(Value::Null)),
        ],
    }
}

fn own_types() -> Vec<RegistryType> {
    let cfg = |name: &str, f: MemberFn| member(name, Pin::Probe(CFG_PIN.into()), f);
    vec![
        RegistryType {
            clr_name: AL_CONFIG_SETTINGS.into(),
            members: vec![
                member(
                    "Instance",
                    al_runner(
                        "unpatched in AlRunner/ (ALConfigSettings.Instance() is a plain constructor call in the \
                         Nav.Types of the oracle build; the settings it reads are the members below)",
                    ),
                    al_config_instance,
                ),
                cfg("EnableSaasExtensionInstallConfigSetting", save_ext_install),
                cfg("IsSaasExcelAddinEnabled", excel_addin),
                cfg("EnableEntraGroupsOnPrem", entra_groups),
                cfg("ApiServicesEnabled", api_services),
                cfg("ApiSubscriptionsEnabled", api_subscriptions),
                cfg("ApiSubscriptionSendingNotificationTimeout", api_sending_timeout),
                cfg("ApiSubscriptionMaxNumberOfNotifications", api_max_notifications),
                cfg("ApiSubscriptionDelayTime", api_delay),
                cfg("TestAutomationEnabled", test_automation),
                cfg("UsePermissionsFromExtensions", permission_sets_from_extensions),
                cfg("IsSaaS", membership_entitlement),
            ],
        },
        RegistryType {
            clr_name: ENVIRONMENT.into(),
            members: vec![member(
                "GetEnvironmentVariable",
                Pin::Corpus(UNSET_VARIABLE_PIN.into()),
                environment_variable,
            )],
        },
        RegistryType {
            clr_name: TENANT_SETTINGS_HELPER.into(),
            members: vec![
                member("IsSandbox", probe("156 (IsSandbox true, IsSaaS true)"), is_sandbox),
                member("IsProduction", probe("157 (IsProduction false)"), is_production),
                member(
                    "SetTestTenantEnvironmentType",
                    Pin::Corpus(
                        "tests/al-language-onprem/session-system/PVEnvironmentTestability.al:25-60 (staging 8217373)".into(),
                    ),
                    set_test_tenant_environment_type,
                ),
                member(
                    "GetEnvironmentName",
                    probe("180 ('Sandbox' through the wrapper; the raw name is not observable)"),
                    environment_name,
                ),
                member("GetApplicationFamily", probe("181 ('W1')"), application_family),
                member(
                    "IsWSKeyAllowed",
                    Pin::Corpus("al-language-onprem-dotnet/dotnet/dotnet/IsWSKeyAllowed.al:34 (corpus PR 1330)".into()),
                    is_ws_key_allowed,
                ),
                member(
                    "GetRingName",
                    Pin::Corpus(
                        "tests/al-language-onprem-dotnet/dotnet/dotnet/BbNavHelpers.al:111-120 (corpus master, PR 1211)".into(),
                    ),
                    ring_name,
                ),
                member(
                    "GetPlatformVersion",
                    Pin::Corpus(
                        "tests/al-language-onprem-dotnet/dotnet/platform-version/Y35PlatformVersion.al:41-110 (corpus master, PR 948)"
                            .into(),
                    ),
                    platform_version,
                ),
                member_ref(
                    "TryGetStringTenantSetting",
                    probe("209-212 (TENANTID 'default', DISPLAYNAME '', AADTENANTID 'common')"),
                    try_get_string_tenant_setting,
                ),
                member(
                    "GetLinkedPowerPlatformEnvironmentId",
                    probe("190 ('')"),
                    power_platform_environment_id,
                ),
                member(
                    "GetEnvironmentApplicationSetting",
                    al_runner(
                        "AlRunner/Patches/MetadataPatches.cs:778-835 (empty EnvironmentSettings: every name gives '')",
                    ),
                    environment_application_setting,
                ),
            ],
        },
        user_account_helper(),
        RegistryType {
            clr_name: GRAPH_QUERY.into(),
            members: {
                let g = |name: &str, f: MemberFn| member(name, Pin::Probe(GRAPH_PIN.into()), f);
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
        RegistryType {
            clr_name: PERMISSION_TEST_HELPER.into(),
            members: {
                let m = |name: &str, f: MemberFn| member(name, Pin::Corpus(MOCK_LIFECYCLE_PIN.into()), f);
                vec![
                    RegistryMember {
                        kind: MemberKind::Construct,
                        ..m("PermissionTestHelper", permission_helper_new)
                    },
                    m("Clear", permission_helper_clear),
                    m("Dispose", permission_helper_dispose),
                    member(
                        "AddEffectivePermissionSet",
                        Pin::Corpus(
                            "permissions/TestPermissionsMockEnforcement.al:28-47 (the assigned set is enforced)".into(),
                        ),
                        permission_helper_add_set,
                    ),
                ]
            },
        },
        RegistryType {
            clr_name: COPILOT_FUNCTIONS.into(),
            members: vec![member(
                "IsPlatformAuthorizationConfigured",
                Pin::Corpus(
                    "metadata/session-system/RiAoaiAuthorization.al:44-94 (false for the caller publisher 'AL Language')"
                        .into(),
                ),
                copilot_platform_authorization,
            )],
        },
        RegistryType {
            clr_name: AKV_PROVIDER.into(),
            members: vec![
                RegistryMember {
                    kind: MemberKind::Construct,
                    ..member("AzureKeyVaultAppSecretProvider", Pin::Corpus(AKV_PIN.into()), akv_new)
                },
                member(
                    "InitializeFromCallingAppExceptSystemApplication",
                    Pin::Corpus(AKV_PIN.into()),
                    akv_initialize,
                ),
                member("TryGetAzureKeyVaultSecret", Pin::Corpus(AKV_PIN.into()), akv_try_get),
            ],
        },
        RegistryType {
            clr_name: TEST_EXECUTION.into(),
            members: vec![member(
                "IsInTestMode",
                probe("189 (CanStartSession false behind IsInTestMode true)"),
                is_in_test_mode,
            )],
        },
    ]
}

/// `NavUserAccountHelper`: the identity and permission answers of the service tier.
fn user_account_helper() -> RegistryType {
    RegistryType {
        clr_name: USER_ACCOUNT_HELPER.into(),
        members: vec![
            member(
                "IsAzure",
                probe("185 (IsSaaSInfrastructure false on every major)"),
                is_azure,
            ),
            member(
                "IsUserDelegatedAdmin",
                Pin::Corpus("al-language-onprem-dotnet/dotnet/dotnet/AlUserAccountHelper.al:62".into()),
                is_user_delegated_admin,
            ),
            member(
                "IsDelegatedUser",
                Pin::Corpus("al-language-onprem-dotnet/dotnet/dotnet/AlUserAccountHelper.al:61".into()),
                is_delegated_user,
            ),
            member(
                "IsUserDelegatedHelpdesk",
                Pin::Corpus("al-language-onprem-dotnet/dotnet/dotnet/AlUserAccountHelper.al:63".into()),
                is_user_delegated_helpdesk,
            ),
            member(
                "IsPasswordSet",
                Pin::Corpus(format!("{SUP_STATEMENT}:284 (corpus PR 1330)")),
                is_password_set,
            ),
            member_ref(
                "TryGetAuthenticationKey",
                Pin::Corpus(format!("{SUP_STATEMENT}:323 (corpus PR 1330)")),
                try_get_authentication_key,
            ),
            member_ref(
                "TryGetNameIdentifier",
                Pin::Corpus(format!("{SUP_STATEMENT}:323 (corpus PR 1330)")),
                try_get_name_identifier,
            ),
            member_ref(
                "TryGetWebServicesKey",
                Pin::Corpus(format!("{SUP_STATEMENT}:323 (corpus PR 1330)")),
                try_get_web_services_key,
            ),
            member(
                "GetAuthenticationStatus",
                Pin::Corpus(format!("{SUP_STATEMENT}:323 (corpus PR 1330)")),
                get_authentication_status,
            ),
            member(
                "IsWindowsAuthentication",
                Pin::Probe(CREDENTIAL_PIN.into()),
                is_windows_authentication,
            ),
            member(
                "IsUserNamePasswordAuthentication",
                Pin::Probe(CREDENTIAL_PIN.into()),
                is_user_name_password_authentication,
            ),
            member(
                "IsAccessControlServiceAuthentication",
                Pin::Probe(CREDENTIAL_PIN.into()),
                is_access_control_service_authentication,
            ),
            member(
                "IsPermissionSetAssigned",
                Pin::Corpus("session-system/RvPermissionSetAssigned.al:74-200".into()),
                is_permission_set_assigned,
            ),
            member(
                "GetEffectivePermissionForObject",
                Pin::Corpus("session-system/TestSessionCompanyInfoExperienceClose.al:62-90".into()),
                effective_permission,
            ),
        ],
    }
}

//! The AL result types of the `DotNet` members the runtime provides itself (ADR-014 section 1,
//! the registry in `al-vm/src/dotnet/`).
//!
//! A member of a .NET type is normally untyped at compile time: BC types it from the assembly,
//! which lowering never opens. A registry member is different. The runtime implements it, so it
//! knows what the member returns, and a result of a known scalar type is an ordinary operand
//! (`if Helper.IsAzure() then`, `Settings.ApiSubscriptionDelayTime() > 0`).
//!
//! This table is read by `al-sema` (typing) and checked against the registry by a test in `al-vm`
//! (every registry member has a row here and every row has a member), so the two cannot drift.
//! Types and members compare ignoring ASCII case, as AL does.

/// What a registry member returns, as far as AL's type checker is concerned.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Ret {
    Boolean,
    Integer,
    Text,
    /// A `DotNet` object (for example `Instance()`), or any result whose kind is known only at run time (a null string).
    Object,
    /// No result (a setter): the call is a statement.
    Void,
}

/// `Microsoft.Dynamics.Nav.Types.ALConfigSettings`.
pub const AL_CONFIG_SETTINGS: &str = "Microsoft.Dynamics.Nav.Types.ALConfigSettings";
/// `Microsoft.Dynamics.Nav.NavUserAccount.NavTenantSettingsHelper`.
pub const TENANT_SETTINGS_HELPER: &str = "Microsoft.Dynamics.Nav.NavUserAccount.NavTenantSettingsHelper";
/// Base Application's codeunit "Application System Constants": its [`PLATFORM_FILE_VERSION`] is the text the runtime's
/// `NavTenantSettingsHelper.GetPlatformVersion` parses (al-vm `dotnet/server_classes.rs` `platform_version`), and the
/// demand-driven compile reaches it for such a call (al-sema `check/demand.rs` `reach_platform_file_version`).
pub const APPLICATION_SYSTEM_CONSTANTS: u32 = 9015;
/// The procedure of [`APPLICATION_SYSTEM_CONSTANTS`] that `GetPlatformVersion` calls.
pub const PLATFORM_FILE_VERSION: &str = "PlatformFileVersion";
/// `Microsoft.Dynamics.Nav.Service.CopilotApi.AL.ALCopilotFunctions`, behind System Application's "AOAI Authorization".
pub const COPILOT_FUNCTIONS: &str = "Microsoft.Dynamics.Nav.Service.CopilotApi.AL.ALCopilotFunctions";
/// `Microsoft.Dynamics.Nav.Runtime.NavTestExecution`.
pub const TEST_EXECUTION: &str = "Microsoft.Dynamics.Nav.Runtime.NavTestExecution";
/// `Microsoft.Dynamics.Nav.AzureKeyVaultClient.AzureKeyVaultAppSecretProvider`, behind System Application "App Key Vault Secret Pr. Impl.".
pub const AKV_PROVIDER: &str = "Microsoft.Dynamics.Nav.AzureKeyVaultClient.AzureKeyVaultAppSecretProvider";
/// `Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper`, which codeunit 131006 "Permissions Mock" constructs.
pub const PERMISSION_TEST_HELPER: &str = "Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper";
/// `Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper`.
/// Azure AD Graph's query object (System Application "Azure AD Graph Impl.").
pub const GRAPH_QUERY: &str = "Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery";
/// `Microsoft.Dynamics.Nav.LicensingService.Model.TenantInfo` (the answer of `GraphQuery.GetTenantDetail`).
/// `Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo` (the answer of `GraphQuery.GetCurrentUser`, null on a tier
/// without Entra ID).
pub const USER_INFO: &str = "Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo";
pub const TENANT_INFO: &str = "Microsoft.Dynamics.Nav.LicensingService.Model.TenantInfo";
/// The in-memory Graph Microsoft's "MockGraphQuery Test Library" fills, and the model classes it holds (al-vm
/// `dotnet/graph_mock.rs`; corpus Y58MockGraphQuery.al). [`GRAPH_LIST`] is no real CLR type name: the collections the
/// mock answers, which `foreach` walks.
pub const MOCK_GRAPH_QUERY: &str = "Microsoft.Dynamics.Nav.AzureADGraphClient.MockGraphQuery";
pub const GROUP_INFO: &str = "Microsoft.Dynamics.Nav.LicensingService.Model.GroupInfo";
pub const ROLE_INFO: &str = "Microsoft.Dynamics.Nav.LicensingService.Model.RoleInfo";
pub const SERVICE_PLAN_INFO: &str = "Microsoft.Dynamics.Nav.LicensingService.Model.ServicePlanInfo";
pub const SKU_INFO: &str = "Microsoft.Dynamics.Nav.LicensingService.Model.SkuInfo";
/// The type of `SkuInfo.PrepaidUnits`.
pub const LICENSE_UNITS_INFO: &str = "Microsoft.Dynamics.Nav.LicensingService.Model.LicenseUnitsInfo";
pub const GRAPH_LIST: &str = "<collection of the in-memory Graph>";
/// The walk of a `foreach` or `GetEnumerator` over a [`GRAPH_LIST`].
pub const GRAPH_LIST_ENUMERATOR: &str = "<walk over a collection of the in-memory Graph>";
pub const USER_ACCOUNT_HELPER: &str = "Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper";
/// The array `NavUserAccountHelper.GetPermissionSetRelations` answers and one of its items (System Application
/// `dotnet.al`, assembly `Microsoft.Dynamics.Nav.NavUserAccount`; al-vm `dotnet/permission_set_relations.rs`).
pub const PERMISSION_SET_RELATION_ARRAY: &str = "Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]";
pub const PERMISSION_SET_RELATION: &str = "Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation";
/// `System.Environment`: only `GetEnvironmentVariable` is served, and it answers "not set" for every variable (owner
/// decision 2026-10-30, issue 6222). Its result is a null string, so it is typed as a value known at run time (`Object`).
pub const ENVIRONMENT: &str = "System.Environment";

/// `System.IO.Compression.GZipStream`, behind System Application's "Data Compression".
/// The exceptions `GetLastErrorObject` answers and the `System.Type` of `GetType()` on them
/// (corpus:"LT LEO Tests").
pub const NCL_DIALOG_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException";
pub const RECORD_NOT_FOUND_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.Exceptions.NavCSideRecordNotFoundException";
pub const AL_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.Exceptions.NavALException";
/// A failing `TestField`, an `Evaluate` without a return value, and the base exception of a division by zero
/// (corpus:"LT LEK Tests").
pub const TEST_FIELD_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.NavTestFieldException";
pub const NCL_EVALUATE_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLEvaluateException";
pub const DIVIDE_BY_ZERO_EXCEPTION: &str = "System.DivideByZeroException";
/// The exception of a failed `BindSubscription` or `UnbindSubscription` (`ExceptionKind::EventBinding`).
pub const NCL_EVENT_BINDING_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLEventBindingException";
/// The exception `GetLastErrorObject` answers after a .NET exception of a DotNet call, and its inner exception, the .NET
/// exception (al-vm `dotnet/invoke_exception.rs`; corpus PR 1365, onprem-dotnet corpus:"DnExc Outcome").
/// The inner one is no real CLR type name: a registry type of the .NET exception's own name would take the members of the host's
/// objects of that type.
pub const NCL_DOTNET_INVOKE_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDotNetInvokeException";
pub const DOTNET_INVOKE_INNER_EXCEPTION: &str = "<inner exception of NavNCLDotNetInvokeException>";
/// The exception of `RecordRef.Get` of a RecordId of no table with the result used (`ExceptionKind::MetadataNotFound`).
pub const METADATA_NOT_FOUND_EXCEPTION: &str = "Microsoft.Dynamics.Nav.Types.NavMetadataNotFoundException";
/// The NavALException of that Get as a statement (`ExceptionKind::MissingObject`): no real CLR type name, so that it has only
/// the members measured for it (`Message`, `GetType`, whose FullName is [`AL_EXCEPTION`]).
pub const MISSING_OBJECT_EXCEPTION: &str = "<NavALException of RecordRef.Get of a RecordId of no table>";
/// The inner exception of a `NavALException`: only that it is not null is pinned, so it has no member.
pub const AL_INNER_EXCEPTION: &str = "<inner exception of NavALException (type not pinned)>";
/// What `GetLastErrorObject` answers when there is no last error (after `ClearLastError`): `IsNull` is true and
/// `Format` is 'null' (corpus:"LT LEO Tests"/GetLastErrorObject_AfterClearLastError_EachFieldGuarded), but a member raises the not-instantiated error, as for an
/// unassigned variable. It is not `Value::Null`, because `Format` of an unassigned variable is not 'null'
/// (the file header of corpus:"Test DotNet Value Kinds").
pub const NULL_EXCEPTION: &str = "<no last error>";
/// What a `var` parameter holds while it stands for a `[RunOnClient]` variable: the null of a client-side variable. A test
/// session has no client, so the variable never holds an object; the marker only tells the calls on the parameter that
/// they run on the client (corpus master 92fdde19, onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:282-302,
/// Y16_RunOnClient_CreateThroughVarParameter). `IsNull` is true.
pub const RUN_ON_CLIENT_NULL: &str = "<null of a [RunOnClient] variable>";
/// The error of a `[RunOnClient]` call in a test session (corpus:"LT BG RunOnClient"/BG_RunOnClient_OtherType_Constructor).
pub const DOTNET_FROM_AL_NOT_SUPPORTED_TEXT: &str =
    "The operation cannot complete because it uses a feature that is not supported (.NET Framework Interoperability.)";
pub const DOTNET_FROM_AL_NOT_SUPPORTED_CODE: &str = "DotNetFromAlNotSupported:DotNetFromAlNotSupported";

/// The client feature types whose static `IsAvailable()` answers No in a test session, on a `[RunOnClient]` variable
/// (corpus:"LT BG RunOnClient"/BG_RunOnClient_ClientFeatures_IsAvailable, the seven types of the probe).
pub fn is_client_capability(clr_type: &str) -> bool {
    [
        "Microsoft.Dynamics.Nav.Client.Capabilities.CameraProvider",
        "Microsoft.Dynamics.Nav.Client.Capabilities.LocationProvider",
        "Microsoft.Dynamics.Nav.Client.Capabilities.BarcodeScannerProvider",
        "Microsoft.Dynamics.Nav.Client.Capabilities.CameraBarcodeScannerProvider",
        "Microsoft.Dynamics.Nav.Client.Capabilities.DeviceContactProvider",
        "Microsoft.Dynamics.Nav.Client.Capabilities.UserTours",
        "Microsoft.Dynamics.Nav.Client.PageNotifier",
    ]
    .contains(&clr_type)
}

/// System Application's page 1990 "Checklist Banner" asks it in OnOpenPage (al-runner issue 12430). Its static
/// `IsAvailable()` answers No like the types of [`is_client_capability`], but only for the declarations of the assumption
/// `run-on-client-tour-is-available`, until corpus PR 3036 is pinned.
pub const CLIENT_TOUR: &str = "Microsoft.Dynamics.Nav.Client.Capabilities.Tour";

/// The members of a `[RunOnClient]` variable whose call raises DotNetFromAlNotSupported in a test session (besides the
/// constructor): `Create` (onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:186-209, :282-302), Environment.MachineName (:138-150)
/// and System.IO.Directory's Exists and GetFiles (:363-391, Y16_RunOnClient_FileManagementDirectory). Others are not pinned.
pub fn run_on_client_fails(member: &str) -> bool {
    ["Create", "MachineName", "Exists", "GetFiles"]
        .iter()
        .any(|m| m.eq_ignore_ascii_case(member))
}

/// Microsoft's client camera (System Application Camera Impl.): on the service tier a registry type (`server_classes.rs`).
pub const CAMERA_PROVIDER: &str = "Microsoft.Dynamics.Nav.Client.Capabilities.CameraProvider";
/// What `GetType()` of a last-error exception answers. The name must not be a real CLR type name: the host
/// reports `System.RuntimeType` for the `System.Type` objects it holds (GetDotNetType), and a registry type of
/// that name would take their members.
pub const RUNTIME_TYPE: &str = "<Type of a last-error exception>";

/// What an AL `OutStream` or `InStream` is when a `DotNet` System.IO.Stream variable holds it: its run-time type name
/// (corpus:"LT SG DotNet Streams"/SG_OutStreamToStream_Describe, corpus:"LT SG DotNet Streams"/SG_InStreamToStream_DescribeAndRead), served by al-vm `dotnet/blob_stream.rs`.
pub const NAV_BLOB_STREAM: &str = "Microsoft.Dynamics.Nav.Runtime.NavBLOB+InternalStream";
/// What `GetType()` of that stream answers (only `FullName` is pinned). Not a real CLR type name, as for [`RUNTIME_TYPE`].
pub const NAV_BLOB_STREAM_TYPE: &str = "<Type of NavBLOB+InternalStream>";

/// The `System.Drawing` types `O365 Brand Color`.MakePicture uses (ADR-044).
pub const BITMAP: &str = "System.Drawing.Bitmap";
pub const GRAPHICS: &str = "System.Drawing.Graphics";
pub const COLOR_TRANSLATOR: &str = "System.Drawing.ColorTranslator";
pub const COLOR: &str = "System.Drawing.Color";
pub const SOLID_BRUSH: &str = "System.Drawing.SolidBrush";
pub const IMAGE_FORMAT: &str = "System.Drawing.Imaging.ImageFormat";

pub const GZIP_STREAM: &str = "System.IO.Compression.GZipStream";
/// `System.IO.Compression.CompressionMode`.
pub const COMPRESSION_MODE: &str = "System.IO.Compression.CompressionMode";

/// (CLR type, member, result). One row per registry member that returns a value.
/// `System.IO.DirectoryInfo`, served only for a folder AL Runner staged for the company build (al-vm dotnet/staged_dir.rs).
pub const DIRECTORY_INFO: &str = "System.IO.DirectoryInfo";
/// What `GetFiles` of such a folder answers, its enumerator, and one file of it. The names are no real CLR type names, so
/// no object of the .NET host takes their members.
pub const STAGED_FILE_ARRAY: &str = "<FileInfo[] of a staged folder>";
pub const STAGED_FILE_ENUMERATOR: &str = "<enumerator of a staged folder listing>";
pub const STAGED_FILE_INFO: &str = "<FileInfo of a staged folder>";

/// Microsoft's reader of a query's metadata (al-vm dotnet/query_metadata.rs), the list its `Fields()` answers (no real CLR
/// type name, so no object of the .NET host takes its members), and one entry of it.
/// AL declares it without type arguments (Base Application's ODataUtility, al-vm `dotnet/generic_dictionary.rs`).
pub const GENERIC_DICTIONARY: &str = "System.Collections.Generic.Dictionary`2";
pub const GENERIC_DICTIONARY_ENUMERATOR: &str = "<enumerator of a runtime-made Dictionary`2>";
/// What `Values` of such a dictionary answers (no member of it is served; `foreach` walks it).
pub const GENERIC_DICTIONARY_VALUES: &str = "<Values of a runtime-made Dictionary`2>";
/// What `foreach` over such a dictionary yields.
pub const GENERIC_KEY_VALUE_PAIR: &str = "System.Collections.Generic.KeyValuePair`2";
pub const QUERY_METADATA_READER: &str = "Microsoft.Dynamics.Nav.Client.BusinessChart.QueryMetadataReader";
pub const QUERY_FIELDS_LIST: &str = "<fields of a query metadata reader>";
pub const QUERY_FIELDS: &str = "Microsoft.Dynamics.Nav.Client.BusinessChart.QueryFields";
/// The chart model behind System Application's "Business Chart Impl." (al-vm `dotnet/business_chart_data.rs`).
pub const BUSINESS_CHART_DATA: &str = "Microsoft.Dynamics.Nav.Client.BusinessChart.BusinessChartData";
/// The Key Vault client behind System Application's "Azure Key Vault Impl." and Microsoft's test provider for it (al-vm
/// `dotnet/key_vault.rs`).
pub const KEY_VAULT_HELPER: &str = "Microsoft.Dynamics.Nav.AzureKeyVaultClient.AzureKeyVaultClientHelper";
pub const KEY_VAULT_MOCK_PROVIDER: &str = "MockTest.MockAzureKeyVaultSecret.MockAzureKeyVaultSecretProvider";
/// Server classes with no state of their own (al-vm `dotnet/server_helpers.rs`).
pub const PASSWORD_GENERATOR: &str = "Microsoft.Dynamics.Nav.PasswordGenerator.PasswordGenerator";
pub const VSCODE_REQUEST_HELPER: &str = "Microsoft.Dynamics.Nav.Runtime.VSCodeRequestHelper";
pub const AL_SEARCH: &str = "Microsoft.Dynamics.Nav.DataSearch.AL.ALSearch";
/// The server class behind System Application's "Type Helper".NewLine (al-vm `dotnet/system_environment.rs`).
pub const SYSTEM_ENVIRONMENT: &str = "Microsoft.Dynamics.Nav.SystemEnvironment.SystemEnvironment";
/// The server class behind Base Application's "Image Handler Management" (al-vm `dotnet/image_handler.rs`).
pub const IMAGE_HANDLER: &str = "Microsoft.Dynamics.Nav.ImageProcessing.ImageHandler";

pub const SIGS: &[(&str, &str, Ret)] = &[
    (GRAPH_QUERY, "GraphQuery", Ret::Object),
    (GRAPH_QUERY, "IsM365CollaborationEnabled", Ret::Boolean),
    (GRAPH_QUERY, "GetEnvironmentDirectoryGroup", Ret::Text),
    (GRAPH_QUERY, "GetGroupPage", Ret::Object),
    (GRAPH_QUERY, "GetGroupInfo", Ret::Object),
    (GRAPH_QUERY, "FindFirstGroupInfoForDisplayName", Ret::Object),
    (GRAPH_QUERY, "GetUser", Ret::Object),
    (GRAPH_QUERY, "GetUserByObjectId", Ret::Object),
    (GRAPH_QUERY, "IsGroupMember", Ret::Boolean),
    (GRAPH_QUERY, "GetCurrentUser", Ret::Object),
    (GRAPH_QUERY, "GetTenantDetail", Ret::Object),
    (GRAPH_QUERY, "TryGetUserByObjectId", Ret::Boolean),
    (GRAPH_QUERY, "GetUserByAuthorizationEmail", Ret::Object),
    (GRAPH_QUERY, "GetUserAssignedPlans", Ret::Object),
    (GRAPH_QUERY, "GetDirectoryRoles", Ret::Object),
    (GRAPH_QUERY, "GetGroupMembers", Ret::Object),
    (GRAPH_QUERY, "GetDirectorySubscribedSkus", Ret::Object),
    (MOCK_GRAPH_QUERY, "MockGraphQuery", Ret::Object),
    (MOCK_GRAPH_QUERY, "AddUser", Ret::Void),
    (MOCK_GRAPH_QUERY, "GetUserByObjectId", Ret::Object),
    (MOCK_GRAPH_QUERY, "AddAssignedPlanToUser", Ret::Void),
    (MOCK_GRAPH_QUERY, "AddUserRole", Ret::Void),
    (MOCK_GRAPH_QUERY, "AddDirectoryRole", Ret::Void),
    (MOCK_GRAPH_QUERY, "AddGroup", Ret::Void),
    (MOCK_GRAPH_QUERY, "AddUserGroup", Ret::Void),
    (MOCK_GRAPH_QUERY, "GetDirectorySubscribedSkus", Ret::Object),
    (MOCK_GRAPH_QUERY, "AddDirectorySubscribedSku", Ret::Void),
    (MOCK_GRAPH_QUERY, "IsM365CollaborationEnabled", Ret::Boolean),
    (MOCK_GRAPH_QUERY, "GetEnvironmentDirectoryGroup", Ret::Text),
    (MOCK_GRAPH_QUERY, "CurrentUserUserObject", Ret::Void),
    (MOCK_GRAPH_QUERY, "M365CollaborationEnabled", Ret::Void),
    (MOCK_GRAPH_QUERY, "CurrentEnvironmentSecurityGroup", Ret::Void),
    (GRAPH_LIST, "Add", Ret::Void),
    (USER_INFO, "UserInfo", Ret::Object),
    (USER_INFO, "ObjectId", Ret::Text),
    (USER_INFO, "UserPrincipalName", Ret::Text),
    (USER_INFO, "Mail", Ret::Text),
    (USER_INFO, "GivenName", Ret::Text),
    (USER_INFO, "Surname", Ret::Text),
    (USER_INFO, "DisplayName", Ret::Text),
    (USER_INFO, "PreferredLanguage", Ret::Text),
    (USER_INFO, "AccountEnabled", Ret::Boolean),
    (USER_INFO, "AssignedPlans", Ret::Object),
    (USER_INFO, "Roles", Ret::Object),
    (USER_INFO, "Groups", Ret::Object),
    (GROUP_INFO, "GroupInfo", Ret::Object),
    (GROUP_INFO, "DisplayName", Ret::Text),
    (GROUP_INFO, "ObjectId", Ret::Text),
    (ROLE_INFO, "RoleInfo", Ret::Object),
    (ROLE_INFO, "RoleTemplateId", Ret::Text),
    (ROLE_INFO, "DisplayName", Ret::Text),
    (ROLE_INFO, "Description", Ret::Text),
    (ROLE_INFO, "IsSystem", Ret::Object),
    (SERVICE_PLAN_INFO, "ServicePlanInfo", Ret::Object),
    (SERVICE_PLAN_INFO, "ServicePlanId", Ret::Object),
    (SERVICE_PLAN_INFO, "ServicePlanName", Ret::Text),
    (SERVICE_PLAN_INFO, "CapabilityStatus", Ret::Text),
    (SKU_INFO, "SkuInfo", Ret::Object),
    (SKU_INFO, "ServicePlans", Ret::Object),
    (SKU_INFO, "SkuId", Ret::Object),
    (SKU_INFO, "SkuPartNumber", Ret::Text),
    (SKU_INFO, "CapabilityStatus", Ret::Text),
    (SKU_INFO, "ObjectId", Ret::Text),
    (SKU_INFO, "ConsumedUnits", Ret::Integer),
    (SKU_INFO, "PrepaidUnits", Ret::Object),
    (LICENSE_UNITS_INFO, "LicenseUnitsInfo", Ret::Object),
    (LICENSE_UNITS_INFO, "Enabled", Ret::Integer),
    (LICENSE_UNITS_INFO, "Suspended", Ret::Integer),
    (LICENSE_UNITS_INFO, "Warning", Ret::Integer),
    (GRAPH_LIST, "GetEnumerator", Ret::Object),
    (GRAPH_LIST_ENUMERATOR, "MoveNext", Ret::Boolean),
    (GRAPH_LIST_ENUMERATOR, "Current", Ret::Object),
    (GRAPH_LIST_ENUMERATOR, "Reset", Ret::Void),
    (TENANT_INFO, "InitialDomain", Ret::Text),
    (TENANT_INFO, "CountryLetterCode", Ret::Text),
    (TENANT_INFO, "PreferredLanguage", Ret::Text),
    (AL_CONFIG_SETTINGS, "Instance", Ret::Object),
    (
        AL_CONFIG_SETTINGS,
        "EnableSaasExtensionInstallConfigSetting",
        Ret::Boolean,
    ),
    (AL_CONFIG_SETTINGS, "IsSaasExcelAddinEnabled", Ret::Boolean),
    (AL_CONFIG_SETTINGS, "EnableEntraGroupsOnPrem", Ret::Boolean),
    (AL_CONFIG_SETTINGS, "ApiServicesEnabled", Ret::Boolean),
    (AL_CONFIG_SETTINGS, "ApiSubscriptionsEnabled", Ret::Boolean),
    (
        AL_CONFIG_SETTINGS,
        "ApiSubscriptionSendingNotificationTimeout",
        Ret::Integer,
    ),
    (
        AL_CONFIG_SETTINGS,
        "ApiSubscriptionMaxNumberOfNotifications",
        Ret::Integer,
    ),
    (AL_CONFIG_SETTINGS, "ApiSubscriptionDelayTime", Ret::Integer),
    (AL_CONFIG_SETTINGS, "TestAutomationEnabled", Ret::Boolean),
    (AL_CONFIG_SETTINGS, "UsePermissionsFromExtensions", Ret::Boolean),
    (AL_CONFIG_SETTINGS, "IsSaaS", Ret::Boolean),
    (TENANT_SETTINGS_HELPER, "IsSandbox", Ret::Boolean),
    (TENANT_SETTINGS_HELPER, "IsProduction", Ret::Boolean),
    (TENANT_SETTINGS_HELPER, "SetTestTenantEnvironmentType", Ret::Void),
    (TENANT_SETTINGS_HELPER, "GetEnvironmentName", Ret::Text),
    (TENANT_SETTINGS_HELPER, "GetLinkedPowerPlatformEnvironmentId", Ret::Text),
    (TENANT_SETTINGS_HELPER, "GetEnvironmentApplicationSetting", Ret::Text),
    (TENANT_SETTINGS_HELPER, "GetApplicationFamily", Ret::Text),
    (TENANT_SETTINGS_HELPER, "GetRingName", Ret::Text),
    (TENANT_SETTINGS_HELPER, "IsWSKeyAllowed", Ret::Boolean),
    (TENANT_SETTINGS_HELPER, "GetPlatformVersion", Ret::Object),
    (TENANT_SETTINGS_HELPER, "TryGetStringTenantSetting", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "IsAzure", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "IsUserDelegatedAdmin", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "IsDelegatedUser", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "IsUserDelegatedHelpdesk", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "IsPasswordSet", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "TryGetAuthenticationKey", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "TryGetNameIdentifier", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "TryGetWebServicesKey", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "GetAuthenticationStatus", Ret::Integer),
    (USER_ACCOUNT_HELPER, "IsWindowsAuthentication", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "IsUserNamePasswordAuthentication", Ret::Boolean),
    (
        USER_ACCOUNT_HELPER,
        "IsAccessControlServiceAuthentication",
        Ret::Boolean,
    ),
    (USER_ACCOUNT_HELPER, "GetEffectivePermissionForObject", Ret::Text),
    (USER_ACCOUNT_HELPER, "IsPermissionSetAssigned", Ret::Boolean),
    (USER_ACCOUNT_HELPER, "GetPermissionSetRelations", Ret::Object),
    (PERMISSION_SET_RELATION_ARRAY, "Length", Ret::Integer),
    (PERMISSION_SET_RELATION_ARRAY, "GetValue", Ret::Object),
    (PERMISSION_SET_RELATION, "RoleId", Ret::Text),
    (PERMISSION_SET_RELATION, "AppId", Ret::Object),
    (PERMISSION_SET_RELATION, "Scope", Ret::Integer),
    (PERMISSION_SET_RELATION, "RelatedRoleId", Ret::Text),
    (PERMISSION_SET_RELATION, "RelatedAppId", Ret::Object),
    (PERMISSION_SET_RELATION, "RelatedScope", Ret::Integer),
    (PERMISSION_SET_RELATION, "RelationType", Ret::Integer),
    (PERMISSION_SET_RELATION, "Indent", Ret::Integer),
    (PERMISSION_SET_RELATION, "Status", Ret::Integer),
    (PERMISSION_SET_RELATION, "ExcludedByParent", Ret::Boolean),
    (PERMISSION_SET_RELATION, "PartiallyIncluded", Ret::Boolean),
    (AKV_PROVIDER, "AzureKeyVaultAppSecretProvider", Ret::Object),
    (
        AKV_PROVIDER,
        "InitializeFromCallingAppExceptSystemApplication",
        Ret::Void,
    ),
    (AKV_PROVIDER, "TryGetAzureKeyVaultSecret", Ret::Boolean),
    (TEST_EXECUTION, "IsInTestMode", Ret::Boolean),
    (COPILOT_FUNCTIONS, "IsPlatformAuthorizationConfigured", Ret::Boolean),
    (COPILOT_FUNCTIONS, "IsWithinGeo", Ret::Boolean),
    (COPILOT_FUNCTIONS, "IsWithinEUDB", Ret::Boolean),
    (ENVIRONMENT, "GetEnvironmentVariable", Ret::Object),
    (PERMISSION_TEST_HELPER, "PermissionTestHelper", Ret::Object),
    (PERMISSION_TEST_HELPER, "Clear", Ret::Void),
    (PERMISSION_TEST_HELPER, "Dispose", Ret::Void),
    (PERMISSION_TEST_HELPER, "AddEffectivePermissionSet", Ret::Void),
    (NCL_DIALOG_EXCEPTION, "Message", Ret::Text),
    (NCL_DIALOG_EXCEPTION, "GetType", Ret::Object),
    (NCL_DIALOG_EXCEPTION, "InnerException", Ret::Object),
    (NCL_DIALOG_EXCEPTION, "ToString", Ret::Text),
    (RECORD_NOT_FOUND_EXCEPTION, "Message", Ret::Text),
    (RECORD_NOT_FOUND_EXCEPTION, "GetType", Ret::Object),
    (RECORD_NOT_FOUND_EXCEPTION, "InnerException", Ret::Object),
    (RECORD_NOT_FOUND_EXCEPTION, "ToString", Ret::Text),
    (AL_EXCEPTION, "Message", Ret::Text),
    (AL_EXCEPTION, "GetType", Ret::Object),
    (AL_EXCEPTION, "InnerException", Ret::Object),
    (AL_EXCEPTION, "ToString", Ret::Text),
    (TEST_FIELD_EXCEPTION, "Message", Ret::Text),
    (TEST_FIELD_EXCEPTION, "GetType", Ret::Object),
    (TEST_FIELD_EXCEPTION, "InnerException", Ret::Object),
    (TEST_FIELD_EXCEPTION, "ToString", Ret::Text),
    (NCL_EVALUATE_EXCEPTION, "Message", Ret::Text),
    (NCL_EVALUATE_EXCEPTION, "GetType", Ret::Object),
    (NCL_EVALUATE_EXCEPTION, "InnerException", Ret::Object),
    (NCL_EVALUATE_EXCEPTION, "ToString", Ret::Text),
    (METADATA_NOT_FOUND_EXCEPTION, "Message", Ret::Text),
    (METADATA_NOT_FOUND_EXCEPTION, "GetType", Ret::Object),
    (MISSING_OBJECT_EXCEPTION, "Message", Ret::Text),
    (MISSING_OBJECT_EXCEPTION, "GetType", Ret::Object),
    (DIVIDE_BY_ZERO_EXCEPTION, "Message", Ret::Text),
    (DIVIDE_BY_ZERO_EXCEPTION, "GetType", Ret::Object),
    (NCL_DOTNET_INVOKE_EXCEPTION, "Message", Ret::Text),
    (NCL_DOTNET_INVOKE_EXCEPTION, "GetType", Ret::Object),
    (NCL_DOTNET_INVOKE_EXCEPTION, "InnerException", Ret::Object),
    (DOTNET_INVOKE_INNER_EXCEPTION, "Message", Ret::Text),
    (DOTNET_INVOKE_INNER_EXCEPTION, "GetType", Ret::Object),
    (NCL_DIALOG_EXCEPTION, "GetBaseException", Ret::Object),
    (NCL_DIALOG_EXCEPTION, "Equals", Ret::Boolean),
    (RECORD_NOT_FOUND_EXCEPTION, "GetBaseException", Ret::Object),
    (RECORD_NOT_FOUND_EXCEPTION, "Equals", Ret::Boolean),
    (AL_EXCEPTION, "GetBaseException", Ret::Object),
    (AL_EXCEPTION, "Equals", Ret::Boolean),
    (TEST_FIELD_EXCEPTION, "GetBaseException", Ret::Object),
    (TEST_FIELD_EXCEPTION, "Equals", Ret::Boolean),
    (NCL_EVALUATE_EXCEPTION, "GetBaseException", Ret::Object),
    (NCL_EVALUATE_EXCEPTION, "Equals", Ret::Boolean),
    (NCL_EVENT_BINDING_EXCEPTION, "Message", Ret::Text),
    (NCL_EVENT_BINDING_EXCEPTION, "GetType", Ret::Object),
    (NCL_EVENT_BINDING_EXCEPTION, "InnerException", Ret::Object),
    (NCL_EVENT_BINDING_EXCEPTION, "ToString", Ret::Text),
    (NCL_EVENT_BINDING_EXCEPTION, "GetBaseException", Ret::Object),
    (NCL_EVENT_BINDING_EXCEPTION, "Equals", Ret::Boolean),
    (RUNTIME_TYPE, "Equals", Ret::Boolean),
    (RUNTIME_TYPE, "FullName", Ret::Text),
    (CAMERA_PROVIDER, "IsAvailable", Ret::Boolean),
    (CAMERA_PROVIDER, "Create", Ret::Object),
    (NULL_EXCEPTION, "Message", Ret::Text),
    (NULL_EXCEPTION, "GetType", Ret::Object),
    (NULL_EXCEPTION, "ToString", Ret::Text),
    (NAV_BLOB_STREAM, "GetType", Ret::Object),
    (NAV_BLOB_STREAM, "CanRead", Ret::Boolean),
    (NAV_BLOB_STREAM, "CanWrite", Ret::Boolean),
    (NAV_BLOB_STREAM, "CanSeek", Ret::Boolean),
    (NAV_BLOB_STREAM, "Length", Ret::Object),
    (NAV_BLOB_STREAM, "Position", Ret::Object),
    (NAV_BLOB_STREAM, "ReadByte", Ret::Integer),
    (NAV_BLOB_STREAM, "WriteByte", Ret::Void),
    (NAV_BLOB_STREAM, "Write", Ret::Void),
    (NAV_BLOB_STREAM, "Flush", Ret::Void),
    (NAV_BLOB_STREAM, "Close", Ret::Void),
    (NAV_BLOB_STREAM, "Dispose", Ret::Void),
    (NAV_BLOB_STREAM_TYPE, "FullName", Ret::Text),
    (GZIP_STREAM, "GZipStream", Ret::Object),
    (GZIP_STREAM, "CopyTo", Ret::Void),
    (GZIP_STREAM, "Read", Ret::Integer),
    (GZIP_STREAM, "Dispose", Ret::Void),
    (GZIP_STREAM, "Close", Ret::Void),
    (COMPRESSION_MODE, "Compress", Ret::Object),
    (COMPRESSION_MODE, "Decompress", Ret::Object),
    (BITMAP, "Bitmap", Ret::Object),
    (BITMAP, "Save", Ret::Void),
    (BITMAP, "Dispose", Ret::Void),
    (GRAPHICS, "FromImage", Ret::Object),
    (GRAPHICS, "FillEllipse", Ret::Void),
    (GRAPHICS, "Dispose", Ret::Void),
    (COLOR_TRANSLATOR, "FromHtml", Ret::Object),
    (SOLID_BRUSH, "SolidBrush", Ret::Object),
    (IMAGE_FORMAT, "Png", Ret::Object),
    (DIRECTORY_INFO, "DirectoryInfo", Ret::Object),
    (DIRECTORY_INFO, "Exists", Ret::Boolean),
    (DIRECTORY_INFO, "GetFiles", Ret::Object),
    (STAGED_FILE_ARRAY, "GetEnumerator", Ret::Object),
    (STAGED_FILE_ENUMERATOR, "MoveNext", Ret::Boolean),
    (STAGED_FILE_ENUMERATOR, "Current", Ret::Object),
    (STAGED_FILE_INFO, "FullName", Ret::Text),
    (STAGED_FILE_INFO, "Length", Ret::Object),
    (GENERIC_DICTIONARY, "Dictionary", Ret::Object),
    (GENERIC_DICTIONARY, "Add", Ret::Void),
    (GENERIC_DICTIONARY, "ContainsKey", Ret::Boolean),
    (GENERIC_DICTIONARY, "Count", Ret::Integer),
    (GENERIC_DICTIONARY, "Item", Ret::Object),
    (GENERIC_DICTIONARY, "Remove", Ret::Boolean),
    (GENERIC_DICTIONARY, "TryGetValue", Ret::Boolean),
    (GENERIC_DICTIONARY, "Values", Ret::Object),
    (GENERIC_KEY_VALUE_PAIR, "Key", Ret::Object),
    (GENERIC_KEY_VALUE_PAIR, "Value", Ret::Object),
    (QUERY_METADATA_READER, "FromStream", Ret::Object),
    (QUERY_METADATA_READER, "Fields", Ret::Object),
    (QUERY_FIELDS_LIST, "Count", Ret::Integer),
    (QUERY_FIELDS_LIST, "Item", Ret::Object),
    (QUERY_FIELDS, "FieldNo", Ret::Integer),
    (QUERY_FIELDS, "TableNo", Ret::Integer),
    (QUERY_FIELDS, "FieldName", Ret::Text),
    (BUSINESS_CHART_DATA, "BusinessChartData", Ret::Object),
    (BUSINESS_CHART_DATA, "ClearMeasures", Ret::Void),
    (BUSINESS_CHART_DATA, "AddMeasure", Ret::Void),
    (BUSINESS_CHART_DATA, "XDimension", Ret::Text),
    (KEY_VAULT_MOCK_PROVIDER, "MockAzureKeyVaultSecretProvider", Ret::Object),
    (KEY_VAULT_MOCK_PROVIDER, "AddSecretMapping", Ret::Void),
    (KEY_VAULT_MOCK_PROVIDER, "AddCertificateMapping", Ret::Void),
    (KEY_VAULT_HELPER, "AzureKeyVaultClientHelper", Ret::Object),
    (KEY_VAULT_HELPER, "SetAzureKeyVaultProvider", Ret::Void),
    (KEY_VAULT_HELPER, "GetAzureKeyVaultSecret", Ret::Text),
    (KEY_VAULT_HELPER, "GetAzureKeyVaultCertificate", Ret::Text),
    (PASSWORD_GENERATOR, "GeneratePassword", Ret::Text),
    (VSCODE_REQUEST_HELPER, "GetLaunchInformationQueryPart", Ret::Text),
    (AL_SEARCH, "IsItemSearchReady", Ret::Boolean),
    (SYSTEM_ENVIRONMENT, "SystemEnvironment", Ret::Object),
    (SYSTEM_ENVIRONMENT, "NewLine", Ret::Text),
    (SYSTEM_ENVIRONMENT, "ToString", Ret::Text),
    (SYSTEM_ENVIRONMENT, "Equals", Ret::Boolean),
    (IMAGE_HANDLER, "ImageHandler", Ret::Object),
    (IMAGE_HANDLER, "Width", Ret::Integer),
    (IMAGE_HANDLER, "Height", Ret::Integer),
    (IMAGE_HANDLER, "ResizeImage", Ret::Object),
];

/// The declared result of `member` on `clr_type`, if the runtime provides that member.
pub fn lookup(clr_type: &str, member: &str) -> Option<Ret> {
    SIGS.iter()
        .find(|(t, m, _)| t.eq_ignore_ascii_case(clr_type) && m.eq_ignore_ascii_case(member))
        .map(|(_, _, r)| *r)
}

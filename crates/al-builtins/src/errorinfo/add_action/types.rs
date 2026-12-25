//! What AddAction does with a procedure that has one parameter, by the type the source names. One row for each type the compiler
//! takes for a parameter, so no declared type is left out. Measured in corpus PR 2753 and corpus PR 9999.

use crate::native::DeclaredParameter;

/// What BC does with a procedure that has one parameter of a type.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Parameter {
    /// It can handle the error: the action is taken.
    Handles,
    /// BC raises an error that names the type.
    Unknown,
    /// The next procedure is tried.
    PassedOver,
}
use Parameter::{Handles, PassedOver, Unknown};

/// The type as AL names it, what a parameter of it does, and the .NET type of it in the error for an array and for `Unknown`.
///
/// Corpus PR 2753: the types of the codeunits "ERR AddAct Run Others" and "ERR AddAct Run More Others" (`PassedOver`),
/// ErrorInfo_AddAction_OptionTypeParameter_RefusesWithTheTypeName_1 and _2 (`Unknown`). Corpus PR 9999: Action and TransactionModel
/// (ErrorInfo_AddAction_OtherNameEveryType_*), ControlAddIn (ErrorInfo_AddAction_OwnRunWithControlAddIn_TakesTheAction), DotNet
/// (ErrorInfo_AddAction_DotNetParameter_TakesTheAction), the array of each (ErrorInfo_AddAction_ArrayOfEveryType_*).
const TYPES: [(&str, Parameter, &str); 107] = [
    ("Action", Unknown, "Microsoft.Dynamics.Nav.Types.FormResult"),
    (
        "AuditCategory",
        Unknown,
        "Microsoft.Dynamics.Nav.Runtime.ALAuditCategory",
    ),
    ("BigInteger", PassedOver, "System.Int64"),
    ("BigText", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavBigText"),
    ("Boolean", PassedOver, "System.Boolean"),
    ("Byte", PassedOver, "System.Byte"),
    ("Char", PassedOver, "System.Char"),
    ("ClientType", Unknown, "Microsoft.Dynamics.Nav.Types.NavClientType"),
    ("Code", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavCode"),
    (
        "Codeunit",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavCodeunitHandle",
    ),
    ("ControlAddIn", Handles, "Microsoft.Dynamics.Nav.Runtime.NavDotNet"),
    ("Cookie", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavCookie"),
    (
        "DataClassification",
        PassedOver,
        "Microsoft.Dynamics.Nav.Types.DataClassification",
    ),
    ("DataScope", PassedOver, "Microsoft.Dynamics.Nav.Runtime.DataScope"),
    (
        "DataTransfer",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavDataTransfer",
    ),
    ("Date", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavDate"),
    (
        "DateFormula",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavDateFormula",
    ),
    ("DateTime", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavDateTime"),
    ("Decimal", PassedOver, "Microsoft.Dynamics.Nav.Runtime.Decimal18"),
    (
        "DefaultLayout",
        Unknown,
        "Microsoft.Dynamics.Nav.Runtime.NavDefaultLayout",
    ),
    ("Dialog", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavDialog"),
    ("DotNet", Handles, "Microsoft.Dynamics.Nav.Runtime.NavDotNet"),
    ("Duration", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavDuration"),
    ("Enum", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavOption"),
    ("ErrorInfo", Handles, "Microsoft.Dynamics.Nav.Runtime.NavALErrorInfo"),
    ("ErrorType", PassedOver, "Microsoft.Dynamics.Nav.Types.ALErrorType"),
    (
        "ExecutionContext",
        Unknown,
        "Microsoft.Dynamics.Nav.Types.ExecutionContext",
    ),
    ("ExecutionMode", Unknown, "Microsoft.Dynamics.Nav.Types.ExecutionMode"),
    (
        "FieldClass",
        Unknown,
        "Microsoft.Dynamics.Nav.Types.Metadata.FieldClass",
    ),
    ("FieldRef", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavFieldRef"),
    ("FieldType", Unknown, "Microsoft.Dynamics.Nav.Types.NavType"),
    ("File", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavFile"),
    ("FileUpload", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavFileUpload"),
    (
        "FilterPageBuilder",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavFilterPageBuilder",
    ),
    ("Guid", PassedOver, "System.Guid"),
    ("HttpClient", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavHttpClient"),
    (
        "HttpContent",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavHttpContent",
    ),
    (
        "HttpHeaders",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavHttpHeaders",
    ),
    (
        "HttpRequestMessage",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavHttpRequestMessage",
    ),
    (
        "HttpRequestType",
        Unknown,
        "Microsoft.Dynamics.Nav.Types.HttpRequestType",
    ),
    (
        "HttpResponseMessage",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavHttpResponseMessage",
    ),
    ("InStream", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavInStream"),
    ("Integer", PassedOver, "System.Int32"),
    (
        "Interface",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle",
    ),
    (
        "IsolationLevel",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.ALIsolationLevel",
    ),
    ("JsonArray", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavJsonArray"),
    ("JsonObject", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavJsonObject"),
    ("JsonToken", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavJsonToken"),
    ("JsonValue", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavJsonValue"),
    ("KeyRef", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavKeyRef"),
    (
        "ModuleDependencyInfo",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavModuleDependencyInfo",
    ),
    ("ModuleInfo", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavModuleInfo"),
    (
        "Notification",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavNotification",
    ),
    (
        "NotificationScope",
        Unknown,
        "Microsoft.Dynamics.Nav.Types.NotificationScope",
    ),
    ("ObjectType", Unknown, "Microsoft.Dynamics.Nav.Types.NavObjectType"),
    ("Option", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavOption"),
    ("OutStream", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavOutStream"),
    ("Page", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavFormHandle"),
    (
        "PageBackgroundTaskErrorLevel",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.PageBackgroundTaskErrorLevel",
    ),
    ("PageStyle", Unknown, "Microsoft.Dynamics.Nav.Types.ALPageStyle"),
    (
        "PromptMode",
        Unknown,
        "Microsoft.Dynamics.Nav.Types.Metadata.PromptMode",
    ),
    ("Query", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavQueryHandle"),
    ("Record", PassedOver, "Microsoft.Dynamics.Nav.Runtime.INavRecordHandle"),
    ("RecordId", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavRecordId"),
    ("RecordRef", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavRecordRef"),
    ("Report", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavReportHandle"),
    (
        "ReportFormat",
        Unknown,
        "Microsoft.Dynamics.Nav.Runtime.NavReportFormat",
    ),
    (
        "ReportLayoutType",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavReportLayoutType",
    ),
    ("SecretText", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavSecretText"),
    (
        "SecurityFilter",
        Unknown,
        "Microsoft.Dynamics.Nav.Runtime.SecurityFiltering",
    ),
    (
        "SecurityOperationResult",
        Unknown,
        "Microsoft.Dynamics.Nav.Runtime.ALSecurityOperationResult",
    ),
    (
        "SessionSettings",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavSessionSettings",
    ),
    (
        "TableConnectionType",
        Unknown,
        "Microsoft.Dynamics.Nav.Types.TableConnectionType",
    ),
    (
        "TelemetryScope",
        Unknown,
        "Microsoft.Dynamics.Nav.Runtime.ALTelemetryScope",
    ),
    (
        "TestHttpRequestMessage",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavTestHttpRequestMessage",
    ),
    (
        "TestHttpResponseMessage",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavTestHttpResponseMessage",
    ),
    (
        "TestPage",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavTestPageHandle",
    ),
    (
        "TestPermissions",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavTestPermissions",
    ),
    (
        "TestRequestPage",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavTestPageHandle",
    ),
    ("Text", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavText"),
    (
        "TextBuilder",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavTextBuilder",
    ),
    ("TextEncoding", Unknown, "Microsoft.Dynamics.Nav.Runtime.TextEncoding"),
    ("Time", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavTime"),
    (
        "TransactionModel",
        Unknown,
        "Microsoft.Dynamics.Nav.Runtime.TestTransactionModel",
    ),
    (
        "TransactionType",
        Unknown,
        "Microsoft.Dynamics.Nav.Types.TransactionType",
    ),
    ("Variant", Handles, "Microsoft.Dynamics.Nav.Runtime.NavVariant"),
    ("Verbosity", Unknown, "Microsoft.Dynamics.Nav.Types.ALVerbosity"),
    ("Version", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavVersion"),
    (
        "WebServiceActionContext",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavWebServiceActionContext",
    ),
    (
        "WebServiceActionResultCode",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.WebServiceActionResultCode",
    ),
    (
        "XmlAttribute",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlAttribute",
    ),
    (
        "XmlAttributeCollection",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlAttributeCollection",
    ),
    ("XmlCData", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavXmlCData"),
    ("XmlComment", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavXmlComment"),
    (
        "XmlDeclaration",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlDeclaration",
    ),
    (
        "XmlDocument",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlDocument",
    ),
    (
        "XmlDocumentType",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlDocumentType",
    ),
    ("XmlElement", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavXmlElement"),
    (
        "XmlNamespaceManager",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlNamespaceManager",
    ),
    (
        "XmlNameTable",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlNameTable",
    ),
    ("XmlNode", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavXmlNode"),
    (
        "XmlNodeList",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlNodeList",
    ),
    ("XmlPort", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavXmlPortHandle"),
    (
        "XmlProcessingInstruction",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlProcessingInstruction",
    ),
    (
        "XmlReadOptions",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlReadOptions",
    ),
    ("XmlText", PassedOver, "Microsoft.Dynamics.Nav.Runtime.NavXmlText"),
    (
        "XmlWriteOptions",
        PassedOver,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlWriteOptions",
    ),
];

/// What a procedure does, with the name in the error.
#[derive(Clone, PartialEq, Eq, Debug)]
pub(super) enum Answer {
    Handles,
    PassedOver,
    Raises(String),
}

/// What BC does with a procedure whose one parameter is declared so; `None` for a type without a row. The compiler takes no such
/// type today.
pub(super) fn answer(declared: &DeclaredParameter) -> Option<Answer> {
    let name = &declared.type_name;
    let (_, does, dotnet) = TYPES.iter().find(|(n, ..)| n.eq_ignore_ascii_case(name)).or_else(|| {
        // Neither can be the element type of an array (AL0408).
        const COLLECTIONS: [(&str, Parameter, &str); 2] = [("List", PassedOver, ""), ("Dictionary", PassedOver, "")];
        COLLECTIONS
            .iter()
            .find(|(n, ..)| !declared.array && n.eq_ignore_ascii_case(name))
    })?;
    Some(if declared.array {
        // Any number of elements and dimensions: ErrorInfo_AddAction_ArrayOfOtherShape_RefusesWithTheTypeName.
        Answer::Raises(format!("Microsoft.Dynamics.Nav.Runtime.NavArray`1[{dotnet}]"))
    } else {
        match does {
            Handles => Answer::Handles,
            PassedOver => Answer::PassedOver,
            Unknown => Answer::Raises((*dotnet).into()),
        }
    })
}

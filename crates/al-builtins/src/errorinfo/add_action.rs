//! `ErrorInfo.AddAction`: which codeunit and method it takes. The actions are for the client, and a test has none: a taken
//! action only counts (corpus:"Test ErrorInfo Type"/AddAction_WithRealTarget_NoThrow_AndLeavesStateIntact).
//!
//! BC looks for a procedure of the codeunit that can handle the error. Not `local`, exactly one parameter, and a name that
//! [`names`] matches; tried in ordinal order of the names, overloads in source order. An ErrorInfo or Variant parameter takes the
//! action, an array and some platform option types raise an error that names the type, every other type is passed over. With none left, `Run` and five
//! more names reach a member of the platform's own codeunit class ([`PLATFORM_MEMBERS`]) and are refused; any other name is
//! taken. A codeunit that declares no such procedure is pinned by corpus:"LT EnT ErrorInfo Run Action" and
//! corpus:"LT EnT ErrorInfo Raise"/AddAction_Invalid; the rest is the assumption `errorinfo-add-action-own-procedure`.

use crate::assumptions::{Assumption, assume};
use crate::library_kind::LibraryKind;
use crate::native::{
    CodeunitShape, Ctx, DeclaredParameter, DeclaredProcedure, ProcedureLookup, Signal, raise, unsupported,
};
use crate::value::RtType;

/// The names that reach a public member of the class BC generates for a codeunit, each with the type its error names
/// (corpus:"LT EnT ErrorInfo Run Action"/RunAction_NoTableNo_AssertError, RunCell_DotNetToString,
/// RunCell_PlatformMemberNames_1, RunCell_PlatformMemberNames_2).
const PLATFORM_MEMBERS: [(&str, &str); 6] = [
    ("Run", "Microsoft.Dynamics.Nav.Types.DataError"),
    ("ToString", "Microsoft.Dynamics.Nav.Runtime.NavSession"),
    ("RunAsync", "Microsoft.Dynamics.Nav.Types.DataError"),
    ("CreateHandle", "Microsoft.Dynamics.Nav.Runtime.ITreeObject"),
    ("CompareTo", "Microsoft.Dynamics.Nav.Runtime.NavValue"),
    ("StoreToBytes", "System.IO.BinaryWriter"),
];

/// The option types of the platform that BC does not take as a parameter, each with the type its error names (corpus PR 2753,
/// ErrorInfo_AddAction_OptionTypeParameter_RefusesWithTheTypeName_1 and _2).
const UNKNOWN_OPTION_TYPES: [(&str, &str); 20] = [
    ("AuditCategory", "Microsoft.Dynamics.Nav.Runtime.ALAuditCategory"),
    ("ClientType", "Microsoft.Dynamics.Nav.Types.NavClientType"),
    ("DefaultLayout", "Microsoft.Dynamics.Nav.Runtime.NavDefaultLayout"),
    ("ExecutionContext", "Microsoft.Dynamics.Nav.Types.ExecutionContext"),
    ("ExecutionMode", "Microsoft.Dynamics.Nav.Types.ExecutionMode"),
    ("FieldClass", "Microsoft.Dynamics.Nav.Types.Metadata.FieldClass"),
    ("FieldType", "Microsoft.Dynamics.Nav.Types.NavType"),
    ("HttpRequestType", "Microsoft.Dynamics.Nav.Types.HttpRequestType"),
    ("NotificationScope", "Microsoft.Dynamics.Nav.Types.NotificationScope"),
    ("ObjectType", "Microsoft.Dynamics.Nav.Types.NavObjectType"),
    ("PageStyle", "Microsoft.Dynamics.Nav.Types.ALPageStyle"),
    ("PromptMode", "Microsoft.Dynamics.Nav.Types.Metadata.PromptMode"),
    ("ReportFormat", "Microsoft.Dynamics.Nav.Runtime.NavReportFormat"),
    ("SecurityFilter", "Microsoft.Dynamics.Nav.Runtime.SecurityFiltering"),
    (
        "SecurityOperationResult",
        "Microsoft.Dynamics.Nav.Runtime.ALSecurityOperationResult",
    ),
    (
        "TableConnectionType",
        "Microsoft.Dynamics.Nav.Types.TableConnectionType",
    ),
    ("TelemetryScope", "Microsoft.Dynamics.Nav.Runtime.ALTelemetryScope"),
    ("TextEncoding", "Microsoft.Dynamics.Nav.Runtime.TextEncoding"),
    ("TransactionType", "Microsoft.Dynamics.Nav.Types.TransactionType"),
    ("Verbosity", "Microsoft.Dynamics.Nav.Types.ALVerbosity"),
];

/// The option types of the platform that BC passes over (corpus PR 2753, codeunit "ERR AddAct Run Others").
const PASSED_OVER_OPTION_TYPES: [&str; 10] = [
    "DataClassification",
    "DataScope",
    "ErrorType",
    "IsolationLevel",
    "PageBackgroundTaskErrorLevel",
    "ReportLayoutType",
    "TestPermissions",
    "WebServiceActionResultCode",
    "XmlReadOptions",
    "XmlWriteOptions",
];

/// What BC does with a procedure that has one parameter of a type.
#[derive(Clone, PartialEq, Eq, Debug)]
enum Parameter {
    /// It can handle the error: the action is taken.
    Handles,
    /// BC raises an error that names this type.
    Unknown(String),
    /// An array no cell has. BC raises an error for every measured one, and the runner does not know the name in it.
    UnmeasuredArray,
    /// The next procedure is tried.
    PassedOver,
    /// No cell has the type.
    NotMeasured,
}

fn parameter(DeclaredParameter { ty, platform_option }: &DeclaredParameter) -> Parameter {
    if let Some(name) = platform_option {
        return platform_option_type(name);
    }
    match ty {
        RtType::Variant | RtType::Library(LibraryKind::ErrorInfo) => Parameter::Handles,
        RtType::Array(dims, element) => {
            // ErrorInfo_AddAction_ArrayParameter_RefusesWithTheTypeName.
            let element = match &**element {
                _ if dims.len() != 1 => None,
                RtType::Integer => Some("System.Int32"),
                RtType::Text(None) => Some("Microsoft.Dynamics.Nav.Runtime.NavText"),
                RtType::Record(_, false) => Some("Microsoft.Dynamics.Nav.Runtime.INavRecordHandle"),
                RtType::Variant => Some("Microsoft.Dynamics.Nav.Runtime.NavVariant"),
                RtType::Library(LibraryKind::ErrorInfo) => Some("Microsoft.Dynamics.Nav.Runtime.NavALErrorInfo"),
                _ => None,
            };
            element.map_or(Parameter::UnmeasuredArray, |e| {
                Parameter::Unknown(format!("Microsoft.Dynamics.Nav.Runtime.NavArray`1[{e}]"))
            })
        }
        RtType::Library(kind) => library_type(kind),
        RtType::DotNet(_) => Parameter::NotMeasured,
        // The codeunits "ERR AddAct Run Others" and "ERR AddAct Run More Others" have each of these.
        RtType::Boolean
        | RtType::Integer
        | RtType::BigInteger
        | RtType::Decimal
        | RtType::Byte
        | RtType::Char
        | RtType::Text(_)
        | RtType::Code(_)
        | RtType::Date
        | RtType::Time
        | RtType::DateTime
        | RtType::Duration
        | RtType::Guid
        | RtType::DateFormula
        | RtType::Option(_)
        | RtType::Enum(_)
        | RtType::List(_)
        | RtType::Dictionary(..)
        | RtType::Record(..)
        | RtType::Codeunit(_)
        | RtType::TestPage(_)
        | RtType::Page(_)
        | RtType::Query(_)
        | RtType::Interface(_) => Parameter::PassedOver,
    }
}

fn platform_option_type(name: &str) -> Parameter {
    if let Some((_, ty)) = UNKNOWN_OPTION_TYPES.iter().find(|(n, _)| n.eq_ignore_ascii_case(name)) {
        Parameter::Unknown((*ty).into())
    } else if PASSED_OVER_OPTION_TYPES.iter().any(|n| n.eq_ignore_ascii_case(name)) {
        Parameter::PassedOver
    } else {
        Parameter::NotMeasured
    }
}

/// The library types of the codeunits "ERR AddAct Run Others" and "ERR AddAct Run More Others" are passed over. The list is closed, so a new type has to be placed.
fn library_type(kind: &LibraryKind) -> Parameter {
    use LibraryKind as K;
    match kind {
        K::ErrorInfo => Parameter::Handles,
        K::Other(name) => platform_option_type(name),
        K::Blob
        | K::CompanyProperty
        | K::Debugger
        | K::IsolatedStorage
        | K::Media
        | K::MediaSet
        | K::NavApp
        | K::NumberSequence
        | K::SessionInformation
        | K::TaskScheduler => Parameter::NotMeasured,
        K::BigText
        | K::Cookie
        | K::DataTransfer
        | K::Dialog
        | K::FieldRef
        | K::File
        | K::FileUpload
        | K::FilterPageBuilder
        | K::HttpClient
        | K::HttpContent
        | K::HttpHeaders
        | K::HttpRequestMessage
        | K::HttpResponseMessage
        | K::InStream
        | K::JsonArray
        | K::JsonObject
        | K::JsonToken
        | K::JsonValue
        | K::KeyRef
        | K::ModuleDependencyInfo
        | K::ModuleInfo
        | K::Notification
        | K::OutStream
        | K::RecordId
        | K::RecordRef
        | K::SecretText
        | K::SessionSettings
        | K::TestHttpRequestMessage
        | K::TestHttpResponseMessage
        | K::TextBuilder
        | K::Version
        | K::WebServiceActionContext
        | K::XmlAttribute
        | K::XmlAttributeCollection
        | K::XmlCData
        | K::XmlComment
        | K::XmlDeclaration
        | K::XmlDocument
        | K::XmlDocumentType
        | K::XmlElement
        | K::XmlNamespaceManager
        | K::XmlNameTable
        | K::XmlNode
        | K::XmlNodeList
        | K::XmlProcessingInstruction
        | K::XmlText => Parameter::PassedOver,
    }
}

/// Whether BC finds the procedure `declared` under the method name `method`: the name itself, or a longer one that goes on with
/// a space, an underscore or a double quote. BC compares a generated name, in which a space and a double quote are an
/// underscore; `method` is taken as written. A name with another special character in the compared part, one that begins with a
/// digit and an empty `method` find nothing.
fn names(declared: &str, method: &str) -> bool {
    let mut rest = declared.chars();
    for (i, m) in method.chars().enumerate() {
        let same = match rest.next() {
            Some(' ' | '"' | '_') => m == '_',
            Some(d) => (d.is_alphabetic() || (i > 0 && d.is_ascii_digit())) && same_letter(d, m),
            None => false,
        };
        if !same {
            return false;
        }
    }
    !method.is_empty() && matches!(rest.next(), None | Some(' ' | '"' | '_'))
}

fn same_letter(a: char, b: char) -> bool {
    a.to_lowercase().eq(b.to_lowercase())
}

/// Whether the name `declared` begins with `method`, in any letter case.
fn begins_with(declared: &str, method: &str) -> bool {
    let mut rest = declared.chars();
    method.chars().all(|m| rest.next().is_some_and(|d| same_letter(d, m)))
}

/// Whether AddAction takes method `method` of codeunit `codeunit`; `with_description`: the call has four arguments.
pub(super) fn check(c: &dyn Ctx, codeunit: i32, method: &str, with_description: bool) -> Result<(), Signal> {
    let member = PLATFORM_MEMBERS.iter().find(|(m, _)| m.eq_ignore_ascii_case(method));
    // Codeunit 0 and an id no codeunit has (RunAction_CodeunitZero, RunAction_CodeunitMissing) take every name, a negative id too.
    let Some(id) = u32::try_from(codeunit).ok().filter(|&id| id > 0) else {
        if codeunit < 0 && member.is_some() {
            assume(Assumption::ErrorInfoAddActionOwnProcedure);
        }
        return Ok(());
    };
    let shape = c.codeunit_shape(id);
    if shape == CodeunitShape::Missing {
        return Ok(());
    }
    let not_measured = |why: &str| match member {
        Some(_) => unsupported(format!(
            "ErrorInfo.AddAction with the method '{method}' on codeunit {codeunit}, {why} (not measured)"
        )),
        // Every other name keeps the answer it has without such a procedure.
        None => Ok(()),
    };
    let Some(near) = c.procedures_named(id, &|d| names(d, method) || begins_with(d, method)) else {
        return not_measured("which was not compiled");
    };
    // A longer name with no parameter changes nothing: codeunit 75842 has some (RunCell_TestSubtypeCodeunit).
    let could_count = |p: &DeclaredProcedure| !p.local && p.parameters.as_ref().is_none_or(|l| l.len() == 1);
    let declares_near = near.iter().any(|p| names(&p.name, method) || could_count(p));
    let mut own: Vec<DeclaredProcedure> = near.into_iter().filter(|p| names(&p.name, method)).collect();
    own.sort_by(|a, b| a.name.cmp(&b.name));
    for DeclaredProcedure { name, parameters, .. } in own.iter().filter(|p| !p.local) {
        let handles = match parameters.as_deref() {
            None => None,
            Some([one]) => Some(parameter(one)),
            Some(_) => Some(Parameter::PassedOver),
        };
        match handles {
            Some(Parameter::PassedOver) => {}
            Some(Parameter::Handles) => {
                // Another name with one such procedure is taken with and without it (corpus:"LT EnT ErrorInfo Run Action"/
                // RunAction_AfterProperAction).
                if member.is_some() || own.len() > 1 {
                    assume(Assumption::ErrorInfoAddActionOwnProcedure);
                }
                return Ok(());
            }
            Some(Parameter::Unknown(ty)) => {
                assume(Assumption::ErrorInfoAddActionOwnProcedure);
                return unknown_type(&ty);
            }
            Some(Parameter::UnmeasuredArray) => {
                return unsupported(format!(
                    "ErrorInfo.AddAction with the method '{method}' on codeunit {codeunit}, whose procedure '{name}' has an array \
                     parameter (BC names the array type in an error, and the name of this one is not measured)"
                ));
            }
            Some(Parameter::NotMeasured) => {
                return not_measured(&format!(
                    "whose procedure '{name}' has a parameter of a type no cell has"
                ));
            }
            None => return not_measured(&format!("whose procedure '{name}' was not compiled")),
        }
    }
    let Some((spelled, ty)) = member else {
        return Ok(());
    };
    // Pinned, all on codeunits without a procedure of the name or one with one parameter whose name begins so: Run as spelled here on each of these shapes; Run in
    // another letter case or with a description, on a codeunit with none of OnRun, TableNo and Subtype; the other five names as
    // spelled here and without a description, on such a codeunit of the app under test.
    let as_declared = *spelled == method && !with_description;
    let pinned = !declares_near
        && match shape {
            CodeunitShape::Normal { on_run: false } if *spelled == "Run" => true,
            CodeunitShape::Normal { on_run: false } => {
                as_declared && c.codeunit_procedure(id, method) == ProcedureLookup::NotDeclared { own_app: true }
            }
            CodeunitShape::Normal { on_run: true } | CodeunitShape::Test | CodeunitShape::OnRunOrTableNo => {
                as_declared && *spelled == "Run"
            }
            CodeunitShape::Other(_) | CodeunitShape::Missing => false,
        };
    if !pinned {
        assume(Assumption::ErrorInfoAddActionOwnProcedure);
    }
    unknown_type(ty)
}

fn unknown_type(ty: &str) -> Result<(), Signal> {
    raise(format!("The type {ty} is unknown."), "NotSupportedType")
}

#[cfg(test)]
mod tests;

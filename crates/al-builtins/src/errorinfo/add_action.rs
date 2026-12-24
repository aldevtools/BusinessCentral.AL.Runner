//! `ErrorInfo.AddAction`: which codeunit and method it takes. The actions are for the client, and a test has none: a taken
//! action only counts (corpus:"Test ErrorInfo Type"/AddAction_WithRealTarget_NoThrow_AndLeavesStateIntact).
//!
//! BC looks for a procedure of the codeunit that can handle the error. Not `local`, exactly one parameter, and a name that
//! [`names`] matches; tried in ordinal order of the names, overloads in source order. An ErrorInfo or Variant parameter takes the
//! action, an array and some platform option types are refused, every other type is passed over. With none left, `Run` and five
//! more names reach a member of the platform's own codeunit class ([`PLATFORM_MEMBERS`]) and are refused; any other name is
//! taken. A codeunit that declares no such procedure is pinned by corpus:"LT EnT ErrorInfo Run Action" and
//! corpus:"LT EnT ErrorInfo Raise"/AddAction_Invalid; the rest is the assumption `errorinfo-add-action-own-procedure`.

use crate::assumptions::{Assumption, assume};
use crate::library_kind::LibraryKind;
use crate::native::{CodeunitShape, Ctx, DeclaredProcedure, Signal, raise, unsupported};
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

/// The platform option types BC refuses as a parameter, with an error that names the type (corpus PR 2753,
/// ErrorInfo_AddAction_OptionTypeParameter_RefusesWithTheTypeName_1 and _2). The runner refuses them: a user Option with the
/// same members looks the same here, and BC passes over that one.
const REFUSED_OPTION_TYPES: [&str; 20] = [
    "AuditCategory",
    "ClientType",
    "DefaultLayout",
    "ExecutionContext",
    "ExecutionMode",
    "FieldClass",
    "FieldType",
    "HttpRequestType",
    "NotificationScope",
    "ObjectType",
    "PageStyle",
    "PromptMode",
    "ReportFormat",
    "SecurityFilter",
    "SecurityOperationResult",
    "TableConnectionType",
    "TelemetryScope",
    "TextEncoding",
    "TransactionType",
    "Verbosity",
];

/// What BC does with a procedure that has one parameter of a type.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Parameter {
    /// It can handle the error: the action is taken.
    Handles,
    /// An array of this element type: BC raises an error that names the array type
    /// (ErrorInfo_AddAction_ArrayParameter_RefusesWithTheTypeName).
    UnknownArrayOf(&'static str),
    /// BC raises an error that names the type, and the runner does not know the name for certain.
    Refused,
    /// The next procedure is tried.
    PassedOver,
    /// No cell has the type.
    NotMeasured,
}

fn parameter(ty: &RtType) -> Parameter {
    match ty {
        RtType::Variant | RtType::Library(LibraryKind::ErrorInfo) => Parameter::Handles,
        RtType::Array(dims, element) if dims.len() == 1 => match &**element {
            RtType::Integer => Parameter::UnknownArrayOf("System.Int32"),
            RtType::Text(None) => Parameter::UnknownArrayOf("Microsoft.Dynamics.Nav.Runtime.NavText"),
            RtType::Record(_, false) => Parameter::UnknownArrayOf("Microsoft.Dynamics.Nav.Runtime.INavRecordHandle"),
            RtType::Variant => Parameter::UnknownArrayOf("Microsoft.Dynamics.Nav.Runtime.NavVariant"),
            RtType::Library(LibraryKind::ErrorInfo) => {
                Parameter::UnknownArrayOf("Microsoft.Dynamics.Nav.Runtime.NavALErrorInfo")
            }
            _ => Parameter::Refused,
        },
        RtType::Array(..) => Parameter::Refused,
        RtType::Option(members)
            if REFUSED_OPTION_TYPES
                .iter()
                .any(|t| crate::sysenum::is_named(members, t)) =>
        {
            Parameter::Refused
        }
        RtType::Library(LibraryKind::Other(name)) => {
            let is = |t: &&str| t.eq_ignore_ascii_case(name);
            if REFUSED_OPTION_TYPES.iter().any(is) {
                Parameter::Refused
            } else if ["XmlReadOptions", "XmlWriteOptions"].iter().any(is) {
                Parameter::PassedOver
            } else {
                Parameter::NotMeasured
            }
        }
        RtType::DotNet(_) => Parameter::NotMeasured,
        _ => Parameter::PassedOver,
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
            Some(d) => (d.is_alphabetic() || (i > 0 && d.is_ascii_digit())) && d.eq_ignore_ascii_case(&m),
            None => false,
        };
        if !same {
            return false;
        }
    }
    !method.is_empty() && matches!(rest.next(), None | Some(' ' | '"' | '_'))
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
    let Some(mut own) = c.procedures_named(id, &|declared| names(declared, method)) else {
        return not_measured("which was not compiled");
    };
    own.sort_by(|a, b| a.name.cmp(&b.name));
    let declares = !own.is_empty();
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
            Some(Parameter::UnknownArrayOf(element)) => {
                assume(Assumption::ErrorInfoAddActionOwnProcedure);
                return unknown_type(&format!("Microsoft.Dynamics.Nav.Runtime.NavArray`1[{element}]"));
            }
            Some(Parameter::Refused) => {
                return unsupported(format!(
                    "ErrorInfo.AddAction with the method '{method}' on codeunit {codeunit}, whose procedure '{name}' has a \
                     parameter type that BC refuses with an error naming it (the error is not implemented)"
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
    // Pinned: Run on these shapes, and the other five spelled so, in the call without a description, on a codeunit with none of
    // OnRun, TableNo and Subtype.
    let pinned = !declares
        && match shape {
            CodeunitShape::Normal { on_run: false } => *spelled == "Run" || (*spelled == method && !with_description),
            CodeunitShape::Normal { on_run: true } | CodeunitShape::Test | CodeunitShape::OnRunOrTableNo => {
                *spelled == "Run"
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

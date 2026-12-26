//! `ErrorInfo.AddAction`: which codeunit and method it takes. The actions are for the client, and a test has none: a taken
//! action only counts (corpus:"Test ErrorInfo Type"/AddAction_WithRealTarget_NoThrow_AndLeavesStateIntact).
//!
//! BC looks for a procedure of the codeunit that can handle the error. Not `local`, exactly one parameter, and a name that
//! [`names`] matches; tried in ordinal order of the names, overloads in source order. The type of the parameter decides (`types`):
//! it takes the action, raises an error that names the type, or is passed over. With none left, `Run` and five
//! more names reach a member of the platform's own codeunit class ([`PLATFORM_MEMBERS`]) and are refused; any other name is
//! taken. A codeunit that declares no such procedure is pinned by corpus:"LT EnT ErrorInfo Run Action" and
//! corpus:"LT EnT ErrorInfo Raise"/AddAction_Invalid; the rest is the assumption `errorinfo-add-action-own-procedure`.

use crate::assumptions::{Assumption, assume};
use crate::native::{CodeunitShape, Ctx, DeclaredProcedure, ProcedureLookup, Signal, Signature, raise, unsupported};
use types::Answer;

mod types;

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
    let flagged = || assume(Assumption::ErrorInfoAddActionOwnProcedure);
    let not_measured = |why: &str| match member {
        Some(_) => unsupported(format!(
            "ErrorInfo.AddAction with the method '{method}' on codeunit {codeunit}, {why} (not measured)"
        )),
        None => {
            flagged();
            Ok(())
        }
    };
    let Some(near) = c.procedures_named(id, &|d| names(d, method) || begins_with(d, method)) else {
        return not_measured("which was not compiled");
    };
    // A longer name with no parameter changes nothing: codeunit 75842 has some (RunCell_TestSubtypeCodeunit).
    let declares_near = near
        .iter()
        .any(|p| names(&p.name, method) || matches!(p.signature, Signature::One(_)));
    let mut own: Vec<DeclaredProcedure> = near.into_iter().filter(|p| names(&p.name, method)).collect();
    own.sort_by(|a, b| a.name.cmp(&b.name));
    // A name that is no platform member is taken with and without one procedure that has no parameter, an ErrorInfo or a Record:
    // corpus:"LT EnT ErrorInfo Run Action"/RunAction_NoParameterMethod
    // corpus:"LT EnT ErrorInfo Run Action"/RunAction_AfterProperAction
    // corpus:"LT EnT ErrorInfo Run Action"/RunAction_RecordParameterMethod
    let taken_as_pinned = match own.as_slice() {
        [] => true,
        [one] => match &one.signature {
            Signature::NoParameter => true,
            Signature::One(p) => {
                !p.array
                    && ["ErrorInfo", "Record"]
                        .iter()
                        .any(|n| p.type_name.eq_ignore_ascii_case(n))
            }
            Signature::Other => false,
        },
        _ => false,
    };
    if member.is_none() && !taken_as_pinned {
        flagged();
    }
    for DeclaredProcedure { name, signature } in &own {
        let Signature::One(declared) = signature else {
            continue;
        };
        match types::answer(declared) {
            Some(Answer::PassedOver) => {}
            Some(Answer::Handles) => {
                if member.is_some() {
                    flagged();
                }
                return Ok(());
            }
            Some(Answer::Raises(ty)) => {
                flagged();
                return unknown_type(&ty);
            }
            None => {
                let ty = &declared.type_name;
                return not_measured(&format!(
                    "whose procedure '{name}' has a parameter of the type {ty} no cell has"
                ));
            }
        }
    }
    let Some((spelled, ty)) = member else {
        return Ok(());
    };
    // Pinned, all on codeunits without a procedure of the name and without one with one parameter whose name begins so: Run as
    // spelled here on each of these shapes; Run in another letter case or with a description, on a codeunit with none of OnRun,
    // TableNo and Subtype; the other five names as spelled here and without a description, on such a codeunit of the app under test.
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
        flagged();
    }
    unknown_type(ty)
}

fn unknown_type(ty: &str) -> Result<(), Signal> {
    raise(format!("The type {ty} is unknown."), "NotSupportedType")
}

#[cfg(test)]
mod tests;

//! `Evaluate` into an Option: a variable (`variable`), a `var` parameter declared without members
//! (`memberless_var_parameter`, `memberless_var_array_element`) and a field (`field`), and the measured shapes of a field whose
//! OptionCaption repeats its member names (`same_as_names_measured`).

use super::{Parsed, unsupported};
use crate::native::{Ctx, Signal};
use crate::value::Value;
use std::sync::Arc;

/// An Option reads an ordinal or a member name (corpus:"PR Option Integer Probe"/Option_InCaseAndLoopBounds: `1` is B, `C` is C).
/// A variable: an ordinal past the members is kept (`3` of three members formats as `3`, corpus:"LT P86 Eval Option"/Dflt1_Return_FNone)
/// and one above i32 refuses; a text that is neither an ordinal nor a member name is rejected, and the error names
/// the members (corpus:"LT P86 Eval Option").
pub(super) fn variable(c: &mut dyn Ctx, members: &Arc<[String]>, text: &crate::text::Txt) -> Result<Parsed, Signal> {
    let t = trimmed(text);
    // The empty text, a blank text and NUL name the member declared as " " at any place (format-evaluate/format-matrix/
    // corpus:"LT OB Var", corpus:"LT FM Eval Option"/Evaluate_Option_1, corpus:"LT FM Eval Option"/Evaluate_Option_de_1), and no member declared as "" or left empty (corpus:"LT ScT Option":
    // Option_EvaluateByName `empty`): that member has no name. Names are read in any case.
    let by_name = if t.is_empty() {
        members.iter().position(|m| m == " ")
    } else {
        members.iter().position(|m| m.eq_ignore_ascii_case(t))
    };
    Ok(match (ordinal(t), by_name) {
        (Some(n), _) => match i32::try_from(n) {
            Ok(n) => Parsed::Value(Value::Option(n, members.clone())),
            Err(_) => {
                return unsupported(format!("Evaluate of the ordinal `{text}` into an Option (not pinned)"));
            }
        },
        (None, Some(n)) => Parsed::Value(Value::Option(n as i32, members.clone())),
        _ if c.ret_used() => return Ok(Parsed::Rejected),
        // A TAB shows as `\t` in the error (corpus:"LT Option Evaluate Captions"/ResultUnused_Errors
        // ResultUnused_Errors `var tab`), a lone NUL as `\u0000` (corpus:"LT OB Var" st_nul_text); the other
        // control characters are not pinned.
        _ if text.as_str() != "\0" && text.chars().any(|ch| ch.is_control() && ch != '\t') => {
            return unsupported(
                "Evaluate into an Option variable failing with the result unused, of a text with a control character other than TAB (not pinned)",
            );
        }
        _ => {
            return crate::native::raise(
                format!(
                    "'{}' is not an option. The existing options are: {}",
                    text.replace('\t', "\\t").replace('\0', "\\u0000"),
                    members.join(",")
                ),
                "InvalidOptionString",
            );
        }
    })
}

/// The text a variable reads: NUL alone reads as the empty text (corpus:"LT FM Eval Option"/Evaluate_Option_3,
/// corpus PR 1256), any other text without its blanks.
fn trimmed(text: &crate::text::Txt) -> &str {
    if text.as_str() == "\0" { "" } else { text.trim() }
}

/// The ordinal a trimmed text gives a variable: digits after an optional `+` that fit a u64 (`3` of three members,
/// corpus:"LT P86 Eval Option"/Dflt1_Return_FNone; `00`, `+1` and ` 1 `, corpus:"LT P86 Eval Option"/Dflt2_Error_FNone). A longer text is no ordinal;
/// `variable` refuses one above i32.
fn ordinal(t: &str) -> Option<u64> {
    if t.starts_with(|ch: char| ch.is_ascii_digit() || ch == '+') {
        t.parse::<u64>().ok()
    } else {
        None
    }
}

/// `Evaluate` into a `var` Option parameter declared without members (the lowering's `memberless_var_option_parameter`), or
/// into an element of a `var` array parameter of such Options: the parameter holds the caller's members (al-vm
/// `var_option::var_binding`), and the text is read against them as by any Option variable (`variable`): a name in any case
/// and without its blanks, an ordinal past the members kept, a rejected text false with the result used and the value kept,
/// as a statement the error that lists the caller's members, also for the empty text
/// (corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Name, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_NameLowerCase, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_NameBlanks, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Ordinal1, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Ordinal7, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Unknown, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Empty, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateResult_Names, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateResult_Others, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateThenCalleeFormat), also after the routine stored into the
/// parameter (corpus:"OVN Memberless Writes Tests"/MemberlessVar_AssignThenEvaluate_Result, corpus:"OVN Memberless Writes Tests"/MemberlessVar_AssignThenEvaluate_TryStatement, corpus:"OVN Memberless Writes Tests"/MemberlessVar_AssignThenEvaluate_Statement). A blank text is measured from callers whose members all have a name
/// (First,Second,Third, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_Empty; " ",First, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateResult_BlankFirstMember, corpus:"OVM Memberless Eval Tests"/MemberlessVar_EvaluateStatement_BlankFirstMember); from a
/// caller with an empty member (`,A,B`, or a caller without members) it refuses.
pub(super) fn memberless_var_parameter(a: &[Value]) -> Result<(), Signal> {
    let Value::Option(_, members) = &a[0] else {
        return Ok(());
    };
    let blank = crate::native::text_of(&a[1]).is_some_and(|t| trimmed(&t).is_empty());
    if blank && members.iter().any(String::is_empty) {
        return unsupported(
            "Evaluate of a blank text into a `var` Option parameter declared without members, from a caller with an empty member or without members (not pinned)",
        );
    }
    Ok(())
}

/// `Evaluate` into an element of a `var` array parameter of Options declared without members: the element holds the caller's
/// members and keeps them when it is stored (al-vm `var_option::element_store`). Measured for a member name with the result used
/// (corpus:"OVM Memberless Eval Tests"/MemberlessVarArray_EvaluateResult); a text read as an ordinal or a name is stored the
/// same way. A rejected text is not measured: `parsed` false or an error refuses.
pub(super) fn memberless_var_array_element(parsed: Result<Value, Signal>) -> Result<Value, Signal> {
    match parsed {
        Ok(Value::Boolean(false)) | Err(Signal::Error(_)) => unsupported(
            "Evaluate of a text that names no member into an element of a `var` array of Options declared without members (not pinned)",
        ),
        other => other,
    }
}

/// An Option field reads a member name and an ordinal below the member count.
pub(super) fn field(c: &mut dyn Ctx, members: &Arc<[String]>, text: &crate::text::Txt) -> Result<Parsed, Signal> {
    // Blank, empty and NUL texts name the member declared as " " (an Option field, format-evaluate/format-matrix/
    // corpus:"LT OB Field", Observe `ev_empty`/`ev_sp`: `Yes|<ordinal>`), else read false; as a statement not pinned.
    let blank = text.trim().is_empty() || text.as_str() == "\0";
    let t = if blank { "" } else { text.trim() };
    if blank && !members.iter().any(|m| m == " ") {
        if c.ret_used() {
            return Ok(Parsed::Rejected);
        }
        return unsupported(
            "Evaluate of a blank text into an Option field without a member named \" \" as a statement (not pinned)",
        );
    }
    let by_name = if blank {
        members.iter().position(|m| m == " ")
    } else {
        members.iter().position(|m| m.eq_ignore_ascii_case(t))
    };
    Ok(
        match (t.parse::<usize>().ok().filter(|n| *n < members.len()), by_name) {
            (Some(n), _) | (None, Some(n)) => Parsed::Value(Value::Option(n as i32, members.clone())),
            // A local IsolationLevel variable (the declared type, `sysenum::is_declared_isolation_level`, which al-sema
            // `evaluate_id` gives through `System.EvaluateIsolationLevelVariable#1`) as a statement rejects the numbers 5 to 10
            // with this text (corpus:"W4 Platform Option Tests"/IsolationLevel_OrdinalsByEvaluate, corpus:"W4 Platform Option Tests"/IsolationLevel_OrdinalsByEvaluate, read
            // with GetLastErrorText in a TryFunction). Its code is not pinned; with the result used nothing is measured, and both
            // refuse here, as does an Option with the same members of another declared type.
            _ if crate::sysenum::is_declared_isolation_level(members)
                && !c.ret_used()
                && matches!(text.as_str(), "5" | "6" | "7" | "8" | "9" | "10") =>
            {
                Parsed::RejectedLastError(
                    format!(
                        "'{t}' is not an option. The existing options are: {}",
                        members.join(", ")
                    ),
                    crate::native::UNPINNED_ERROR,
                )
            }
            // A platform option without an OptionCaption rejects a number past its members, as far as measured:
            // TableConnectionType 5 to 10 (corpus:"W5 TableConn Tests"/TableConnectionType_Members, TableConnectionType_Members), ExecutionMode
            // 2 to 12 (corpus:"LT PnC System Enums"/ExecutionMode_Members, ExecutionMode_Members). Larger numbers are not pinned.
            _ if crate::sysenum::rejected_number_past_members(members)
                .is_some_and(|last| t.parse::<usize>().is_ok_and(|n| (members.len()..=last).contains(&n))) =>
            {
                Parsed::Rejected
            }
            // An OptionCaption may name it (corpus:"Precompiled Field Opt Caption"/Evaluate_Caption_SelectsThatMember);
            // the value does not carry the captions.
            _ => {
                return unsupported(format!(
                    "Evaluate of `{text}` into an Option: neither an ordinal nor a member name (an OptionCaption could name it, not pinned)"
                ));
            }
        },
    )
}

/// The shapes measured for `Evaluate` into an Option field whose OptionCaption repeats its member names entry by entry (the
/// lowering's fifth argument 3): corpus PR 1577 (format-evaluate/EvalOptionBlankCaptions.al OBC_Option_PairOrdinals) and the
/// reporter's repro of al-runner issue 8355. What every piece of evidence shares: the field named directly, the members `Alpha`
/// and `Beta` (OBC_Option_PairOrdinals and the reporter's repro both declare these), no format number, GlobalLanguage
/// 1033, with the result used the texts
/// `2`, `99`, `+2`, `2147483647`, `-1` and `2147483648`, as a statement `99` and `-1`. On these the field reads as one with
/// other captions (`evaluate::option_field`), on the assumption [`Assumption::OptionCaptionSameAsNamesOrdinal`]. Every other
/// shape reads as a field without these captions ([`field`]), as before.
pub(super) fn same_as_names_measured(c: &dyn Ctx, a: &[Value], direct: bool) -> bool {
    let Some(text) = crate::native::text_of(&a[1]) else {
        return false;
    };
    let members = matches!(&a[0], Value::Option(_, m) if m[..] == ["Alpha", "Beta"]);
    let text_measured = if c.ret_used() {
        matches!(text.as_str(), "2" | "99" | "+2" | "2147483647" | "-1" | "2147483648")
    } else {
        matches!(text.as_str(), "99" | "-1")
    };
    let measured =
        direct && members && matches!(a.get(2), Some(Value::Integer(0))) && c.language() == 1033 && text_measured;
    if measured {
        crate::assumptions::assume(crate::assumptions::Assumption::OptionCaptionSameAsNamesOrdinal);
    }
    measured
}

//! `Evaluate` into an Option: a variable (`variable`), a `var` parameter declared without members
//! (`memberless_var_parameter`, `memberless_var_array_element`) and a field (`field`), and the numbers a field whose OptionCaption
//! repeats its member names reads (`same_as_names_number`).

use super::{Parsed, unsupported};
use crate::assumptions::{Assumption, assume};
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
    let behind = c.option_names_behind(members);
    let by_name = if t.is_empty() {
        members.iter().position(|m| m == " ")
    } else {
        let named = |list: &[String]| list.iter().position(|m| m.eq_ignore_ascii_case(t));
        // A subscriber's parameter that shows a field's captions reads the member names as well.
        named(members).or_else(|| named(behind.as_deref()?))
    };
    // There a caption comes before the number it spells (`2,Third,Cap` reads `2` as the first member; corpus PR NUMBER).
    let number = ordinal(t).filter(|_| behind.is_none() || by_name.is_none());
    Ok(match (number, by_name) {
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
            // with this text (corpus:"W4 Platform Option Tests"/IsolationLevel_OrdinalsByEvaluate, W4PlatformOptions.al:44, read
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

/// Whether an Option field whose OptionCaption repeats its member names entry by entry (the lowering's fifth argument 3) reads
/// this text as a field with other captions does (`evaluate::option_field`): an integer that is a member name, or that is past
/// the members or below 0, into the field named directly, without a format number, under GlobalLanguage 1033. A member name
/// names its member, any other number from 0 to 2147483647, and `-0`, is stored, every other one is rejected. What [`pinned_number`] says is
/// pinned, the rest runs on the assumption `option-caption-same-as-names-ordinal`. Every other text and call reads as a field
/// without these captions ([`field`]).
pub(super) fn same_as_names_number(c: &dyn Ctx, a: &[Value], direct: bool) -> bool {
    let (Some(text), Value::Option(_, members)) = (crate::native::text_of(&a[1]), &a[0]) else {
        return false;
    };
    let t = text.trim_matches(' ');
    let digits = t.strip_prefix(['+', '-']).unwrap_or(t);
    let integer = !digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit());
    // `-0` stores 0; the same with more zeros is not measured.
    let minus_zeros = t.starts_with('-') && t != "-0" && digits.bytes().all(|b| b == b'0');
    let call = direct && matches!(a.get(2), Some(Value::Integer(0))) && c.language() == 1033;
    // A number that is rejected is measured without blanks around it only.
    let rejected = (t.starts_with('-') && t != "-0") || digits.parse::<i32>().is_err();
    if !call || !integer || minus_zeros || (rejected && text.as_str() != t) {
        return false;
    }
    let below_count = t.parse::<usize>().is_ok_and(|n| n < members.len());
    if below_count && !members.iter().any(|m| m.trim() == t) {
        return false;
    }
    if !pinned_number(members, text.as_str(), c.ret_used()) {
        assume(Assumption::OptionCaptionSameAsNamesOrdinal);
    }
    true
}

/// Two or three members named by letters only, with the result used the texts `2`, `3`, `99`, `+2`, `2147483647`, `-1` and
/// `2147483648`, as a statement `99` and `-1` (corpus:"LT OBC Evaluate"/OBC_Option_PairOrdinals `Alpha,Beta`,
/// corpus:"LT OBC Evaluate More"/OBC_More_OneTwoOrdinals, corpus:"LT OBC Evaluate More"/OBC_More_ABOrdinals,
/// corpus:"LT OBC Evaluate More"/OBC_More_TrioOrdinals `Alpha,Beta,Gamma`).
fn pinned_number(members: &[String], text: &str, ret_used: bool) -> bool {
    let letters = |m: &String| !m.is_empty() && m.bytes().all(|b| b.is_ascii_alphabetic());
    let texts: &[&str] = if ret_used {
        &["2", "3", "99", "+2", "2147483647", "-1", "2147483648"]
    } else {
        &["99", "-1"]
    };
    matches!(members.len(), 2 | 3) && members.iter().all(letters) && texts.contains(&text)
}

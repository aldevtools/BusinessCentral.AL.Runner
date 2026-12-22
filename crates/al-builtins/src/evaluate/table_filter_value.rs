//! One filter value of a TableFilter condition as `Evaluate` stores it, by field type (Code, Text, Integer, Decimal, Option and
//! Enum), or the error text BC gives, or a refusal for a form no test pins. The caller, `evaluate::into_table_filter`, splits
//! the conditions and stores the result. Entry point: [`table_filter_value`].

use crate::native::{Signal, unsupported};
use rust_decimal::Decimal;

/// The filter `value` of a TableFilter condition on field `f` as the stored text gives it back, `Ok(Err(text))` with the error
/// text after `can't be evaluated into type TableFilter.`, or a refusal for a form no test pins (corpus:"W4 Platform Tests"):
/// - a value starting `'`: a comma inside cut it at the split, `An single quote (') is missing.` (`single_quoted_comma`); a Code
///   value in quotes is unquoted, kept in quotes when it holds `|` (`single_quoted_space`, `single_quoted_pipe`); a Code value in
///   double quotes is unquoted (`double_quoted_value`);
/// - Code: trimmed and in capitals, of letters, digits and inner spaces, with `<>` before one value, `|` and `..` between values
///   (`range_space_values`, `or_space_values`, `not_equal_value`) or `@` and `*` (`code_wildcard`); one value too long gives the
///   length error (`value_too_long`); the empty value is kept (`empty_value`);
/// - Text: letters, digits and spaces kept as written (`text_space_value`);
/// - Integer: numbers with `<>` before one, `..` and `|` (`integer_expression`, `integer_not_zero`); letters give the Integer
///   error (`ret_bad_integer`);
/// - Option: one member by name in any casing, caption or ordinal, stored as its caption (`name_form`, `option_caption_value`,
///   `option_number_value`); letters that are none give `'X' is not an option` (`ret_bad_option`); `FILTER(` or `CONST(` gives
///   the `(` error (`filter_wrapper`, `const_wrapper`).
pub(super) fn table_filter_value(
    f: &crate::native::TableFilterField,
    value: &str,
) -> Result<Result<String, String>, Signal> {
    use crate::value::RtType;
    let refuse = || {
        unsupported(format!(
            "Evaluate into TableFilter of the filter `{value}` on field {} (not pinned by the corpus)",
            f.name
        ))
    };
    let v = value.trim();
    // Chains of values with spaces on a Code or Text field, `''|A` too (crate::evaluate_table_filter_forms::spaced_chain_form).
    if v == value {
        if let Some(stored) = crate::evaluate_table_filter_forms::spaced_chain_form(&f.ty, v) {
            return Ok(Ok(stored));
        }
    }
    if v.starts_with('\'') && (v.len() < 2 || !v.ends_with('\'')) {
        return Ok(Err("An single quote (') is missing.".into()));
    }
    let words = |s: &str| {
        !s.is_empty()
            && s.split(' ')
                .all(|w| !w.is_empty() && w.chars().all(|ch| ch.is_ascii_alphanumeric()))
    };
    // Forms stored as pinned by corpus:"LT TF Stored Test" (al-runner issues 7188 and 7190).
    let ordinals: Option<Vec<i32>> = match &f.options {
        Ok(Some(m)) => Some(m.iter().map(|x| x.0).collect()),
        _ => None,
    };
    if let Some(r) = crate::evaluate_table_filter_forms::kept_form(&f.ty, v, ordinals.as_deref()) {
        return Ok(r.map(|(text, assumed)| {
            if assumed {
                crate::assumptions::assume(crate::assumptions::Assumption::TablefilterQuotedCommaTextKept);
            }
            text
        }));
    }
    match &f.ty {
        RtType::Code(len) => {
            if v.is_empty() {
                return Ok(Ok(String::new()));
            }
            // `<>''`: the nonempty codes (format-evaluate/tablefilter-neutral/TableFilterEnumForms.al:485
            // TableFilter_Evaluate_NotEqualQuotedBlankCode_SelectsNonemptyCode, pinned by corpus pull request 1152). The text is
            // kept as written; that stored form is an assumption.
            // `''` alone and in a compound condition: the blank codes (TableFilterEnumForms.al:579
            // TableFilter_Evaluate_QuotedBlankCode10_SelectsBlankService and :587 _CompoundQuotedBlankCode10_SelectsBlankService,
            // pinned by corpus pull request 1157). Kept as written too.
            if v == "<>''" || v == "''" {
                crate::assumptions::assume(crate::assumptions::Assumption::TablefilterQuotedBlankKept);
                return Ok(Ok(v.to_string()));
            }
            if let Some(inner) = v.strip_prefix('\'').and_then(|s| s.strip_suffix('\'')) {
                if inner.contains('\'') {
                    return refuse();
                }
                if inner.contains('|') && inner.split('|').all(words) {
                    return Ok(Ok(format!("'{}'", inner.to_uppercase())));
                }
                if words(inner) {
                    return Ok(Ok(inner.to_uppercase()));
                }
                return refuse();
            }
            if let Some(inner) = v.strip_prefix('"').and_then(|s| s.strip_suffix('"')) {
                if words(inner) && !inner.contains(' ') {
                    return Ok(Ok(inner.to_uppercase()));
                }
                return refuse();
            }
            if words(v) {
                if let Some(n) = len.filter(|n| v.chars().count() > *n as usize) {
                    // The error shows the value as given: pinned for a value in capitals (`value_too_long`).
                    if v.chars().any(|ch| ch.is_ascii_lowercase()) {
                        return refuse();
                    }
                    return Ok(Err(format!(
                        "The length of the string is {}, but it must be less than or equal to {n} characters. Value: {v}",
                        v.chars().count()
                    )));
                }
                return Ok(Ok(v.to_uppercase()));
            }
            let fits = |w: &str| words(w) && len.is_none_or(|n| w.chars().count() <= n as usize);
            if let Some(w) = v.strip_prefix("<>").filter(|w| fits(w)) {
                return Ok(Ok(format!("<>{}", w.to_uppercase())));
            }
            if let Some((x, y)) = v.split_once("..").filter(|(x, y)| fits(x) && fits(y)) {
                return Ok(Ok(format!("{}..{}", x.to_uppercase(), y.to_uppercase())));
            }
            if v.contains('|') && v.split('|').all(fits) {
                return Ok(Ok(v.to_uppercase()));
            }
            if let Some(w) = v.strip_prefix('@').and_then(|w| w.strip_suffix('*')) {
                if !w.is_empty() && w.chars().all(|ch| ch.is_ascii_alphanumeric()) {
                    return Ok(Ok(format!("@{}*", w.to_uppercase())));
                }
            }
            if crate::evaluate_table_filter_forms::code_chained_form(v, *len) {
                crate::assumptions::assume(crate::assumptions::Assumption::TablefilterCodeChainedKept);
                return Ok(Ok(v.to_string()));
            }
            refuse()
        }
        // Words joined by `|` are kept as written too (xmlports/shapes-properties/Y67XpTableFilter.al:52 `Note=a|b`).
        // A word in double quotes is stored without them (corpus PR 1947, TableFilterBlankAndQuoted.al:117 `"A"` gives `A`).
        RtType::Text(len)
            if v.strip_prefix('"').and_then(|w| w.strip_suffix('"')).is_some_and(|w| {
                words(w) && !w.contains(' ') && len.is_none_or(|n| w.chars().count() <= n as usize)
            }) && v == value =>
        {
            crate::assumptions::assume(crate::assumptions::Assumption::TablefilterQuotedCommaTextKept);
            Ok(Ok(v[1..v.len() - 1].to_string()))
        }
        RtType::Text(len)
            if (words(v) || (v.contains('|') && v.split('|').all(words)))
                && v == value
                && len.is_none_or(|n| v.chars().count() <= n as usize) =>
        {
            Ok(Ok(v.to_string()))
        }
        RtType::Integer => {
            let int = |s: &str| {
                let d = s.strip_prefix('-').unwrap_or(s);
                !d.is_empty() && d.chars().all(|ch| ch.is_ascii_digit()) && s.parse::<i32>().is_ok()
            };
            let range = |s: &str| int(s) || s.split_once("..").is_some_and(|(x, y)| int(x) && int(y));
            if v.strip_prefix("<>").is_some_and(int) || v.split('|').all(range) {
                return Ok(Ok(v.to_string()));
            }
            // `>=40` and `>=1` are kept as written (corpus PR 1947, TableFilterBlankAndQuoted.al:134 and :137-138).
            if v.strip_prefix(">=")
                .is_some_and(|d| !d.starts_with('0') && d.chars().all(|ch| ch.is_ascii_digit()) && int(d))
            {
                crate::assumptions::assume(crate::assumptions::Assumption::TablefilterDecimalAtLeastKept);
                return Ok(Ok(v.to_string()));
            }
            // A number in quotes is stored without them (corpus:"LT Y67 TF Tests"/TableFilterField_Evaluate_Forms `Id='1'` gives `Id=1`).
            if let Some(n) = v
                .strip_prefix('\'')
                .and_then(|w| w.strip_suffix('\''))
                .filter(|w| int(w))
            {
                return Ok(Ok(n.to_string()));
            }
            // An alternative after `|` that reads as another condition, `<name>=...`: the name is the bad Integer
            // (corpus:"LT Y67 TF Tests"/TableFilterField_Evaluate_Forms `Id=1..5|Note=a`, `The value "Note" can't be evaluated into type Integer.`).
            let (first, rest) = v.split_once('|').unwrap_or((v, ""));
            if range(first) {
                if let Some((name, _)) = rest
                    .split_once('=')
                    .filter(|(n, _)| !n.is_empty() && n.chars().all(|ch| ch.is_ascii_alphabetic()))
                {
                    return Ok(Err(format!(
                        "The value \"{name}\" can't be evaluated into type Integer."
                    )));
                }
            }
            if !v.is_empty() && v.chars().all(|ch| ch.is_ascii_alphabetic()) {
                return Ok(Err(format!("The value \"{v}\" can't be evaluated into type Integer.")));
            }
            refuse()
        }
        // Decimal `>=<digits>`: the rows at or above it (format-evaluate/tablefilter-neutral/TableFilterEnumForms.al:539
        // TableFilter_Evaluate_CaptionClassFieldName_SelectsPricedRow, pinned by corpus pull request 1157: `Nominal Price=>=40`
        // selects 42.5, not 17.5, through page Table Filter). Kept as written; that stored form is an assumption. Every other
        // Decimal filter is not pinned.
        // `>=40.5`, a number with a fraction in the form BC stores it, is kept as written too (corpus PR 1947,
        // format-evaluate/tablefilter-neutral/TableFilterBlankAndQuoted.al:103), with a minus sign and with the integer part 0
        // too (`>=-4.5`, `>=0.5`, `>=-0.5`: corpus PR 1947 TableFilterBlankAndQuoted.al:205-207).
        RtType::Decimal
            if v.strip_prefix(">=").is_some_and(|d| {
                (!d.is_empty() && d.len() <= 9 && d.chars().all(|ch| ch.is_ascii_digit()))
                    || (d.contains('.') && table_filter_decimal(d).as_deref() == Some(d))
            }) =>
        {
            crate::assumptions::assume(crate::assumptions::Assumption::TablefilterDecimalAtLeastKept);
            Ok(Ok(v.to_string()))
        }
        // Decimal values the probe measured (corpus PR 1890, format-evaluate/tablefilter-neutral/TableFilterNameResolveR1.al:864
        // Decimal_Digits and :903 Decimal_Digits_Format9; TableFilterNameResolve.al:348 FieldName_Caption_Forms `Amount=5`), under
        // the assumption tablefilter-name-forms ([`table_filter_decimal`]).
        // `40..50`, two whole numbers of two digits, is kept as written (corpus PR 1947, TableFilterBlankAndQuoted.al:104).
        RtType::Decimal
            if v.split_once("..").is_some_and(|(l, r)| {
                let two = |d: &str| d.len() == 2 && !d.starts_with('0') && d.bytes().all(|b| b.is_ascii_digit());
                two(l) && two(r)
            }) =>
        {
            crate::assumptions::assume(crate::assumptions::Assumption::TablefilterDecimalAtLeastKept);
            Ok(Ok(v.to_string()))
        }
        // A whole number in quotes is stored without them (corpus PR 1947, TableFilterBlankAndQuoted.al:105 `'40'` gives `40`).
        RtType::Decimal if quoted_whole_number(v).is_some() => {
            crate::assumptions::assume(crate::assumptions::Assumption::TablefilterDecimalAtLeastKept);
            Ok(Ok(quoted_whole_number(v).unwrap_or_default().to_string()))
        }
        RtType::Decimal if table_filter_decimal(v).is_some() => {
            crate::assumptions::assume(crate::assumptions::Assumption::TablefilterNameForms);
            Ok(Ok(table_filter_decimal(v).unwrap_or_default()))
        }
        // Option and Enum members, one or in a list, `<>` or a range (crate::evaluate_table_filter_member).
        RtType::Option(_) | RtType::Enum(_) => {
            let members = match &f.options {
                Ok(Some(m)) => m,
                Ok(None) => return refuse(),
                Err(why) => return unsupported(why.clone()),
            };
            // `''` on an Enum with a blank member: that member (TableFilterEnumForms.al:468
            // TableFilter_Evaluate_QuotedBlankEnum_SelectsBlankMember, pinned by corpus pull request 1152). Kept as written; that
            // stored form is an assumption. An Option, or an Enum without a blank member, is not pinned. The first member
            // (0, " ", " ") stores `' '` before this point (`evaluate_table_filter_member::quoted_blank_of`, corpus PR 1947).
            if v == "''" && matches!(f.ty, RtType::Enum(_)) && members.iter().any(|m| m.1.trim().is_empty()) {
                crate::assumptions::assume(crate::assumptions::Assumption::TablefilterQuotedBlankKept);
                return Ok(Ok(v.to_string()));
            }
            match crate::evaluate_table_filter_member::member_filter(members, v) {
                // One Option member: corpus:"W4 Platform Tests". Enum members by name, caption or ordinal, lists, `<>` and ranges of
                // Option and Enum members: corpus:"LT R6951 Tests"/TableFilterEvaluate_EnumMemberForms
                // TableFilterEvaluate_EnumMemberForms, corpus:"LT R6951 Tests"/TableFilterEvaluate_EnumExpressions _EnumExpressions, corpus:"LT R6951 Tests"/TableFilterEvaluate_OptionExpressions _OptionExpressions, corpus:"LT R6951 Tests"/TableFilterEvaluate_EnumRoundTrip _EnumRoundTrip.
                Some(r) => Ok(r),
                None => refuse(),
            }
        }
        _ => refuse(),
    }
}

/// A Decimal TableFilter value as BC stores it: one number of at most two digits before and two after the point, with an
/// optional minus, normalized (`00` gives `0`, `09` gives `9`, `9.90` gives `9.9`, `-9`, `0.5`, `10`); or one digit after `<>`
/// or `>`, or two one-digit numbers around `..` or `|`, as written (`0..9`, `<>0`, `0|9`, `>9`). Longer numbers may be grouped
/// and other forms are not measured: `None`.
fn table_filter_decimal(v: &str) -> Option<String> {
    let digit = |d: &str| d.len() == 1 && d.bytes().all(|b| b.is_ascii_digit());
    let as_written = v.strip_prefix("<>").or_else(|| v.strip_prefix('>')).is_some_and(digit)
        || v.split_once("..")
            .or_else(|| v.split_once('|'))
            .is_some_and(|(l, r)| digit(l) && digit(r));
    if as_written {
        return Some(v.to_string());
    }
    let unsigned = v.strip_prefix('-').unwrap_or(v);
    let (int, frac) = unsigned.split_once('.').unwrap_or((unsigned, ""));
    let digits = |d: &str, min: usize| (min..=2).contains(&d.len()) && d.bytes().all(|b| b.is_ascii_digit());
    if !digits(int, 1) || !(digits(frac, 1) || !unsigned.contains('.')) {
        return None;
    }
    // `-0` is not measured.
    v.parse::<Decimal>()
        .ok()
        .filter(|d| !(d.is_zero() && v.starts_with('-')))
        .map(|d| d.normalize().to_string())
}

/// The number of `'40'`: one or two digits in single quotes, no leading zero (corpus PR 1947, TableFilterBlankAndQuoted.al:105).
fn quoted_whole_number(v: &str) -> Option<&str> {
    v.strip_prefix('\'').and_then(|w| w.strip_suffix('\'')).filter(|w| {
        (1..=2).contains(&w.len()) && !(w.len() == 2 && w.starts_with('0')) && w.bytes().all(|b| b.is_ascii_digit())
    })
}

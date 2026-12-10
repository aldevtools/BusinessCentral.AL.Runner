//! The filter of a TableFilter condition on an Option or Enum field, as `Evaluate` stores it: every member by its caption.
//!
//! Pinned by corpus:"W4 Platform Tests" (TableFilterEvaluate_AcceptedForms, _RejectedForms: one Option member) and, for
//! Enum fields, lists, `<>` and ranges, by corpus branch al-runtime-rs-staging-r6951
//! corpus:"LT R6951 Tests" (TableFilterEvaluate_EnumMemberForms, _EnumExpressions,
//! _OptionExpressions; al-runner issue 6951):
//! - one member by its name in any casing, its caption or its ordinal (`5` is the member with ordinal 5);
//! - members joined by `|`, given by name or caption: the captions joined by `|`;
//! - `<>` before one member, `..` between two: the captions with the same operator;
//! - a word of letters that is no member, alone or in a list: `'X' is not an option. The existing options are: <captions>`;
//! - `FILTER(` or `CONST(`: `An error occurred while interpreting the filter: Did not expect '('.`
//!
//! Any other form is `None` (refused by the caller).

/// The stored filter text, `Some(Err(text))` with the error text after `can't be evaluated into type TableFilter.`, or `None` for
/// a form no test pins. `members` are (ordinal, name, caption).
pub(crate) fn member_filter(members: &[(i32, String, String)], v: &str) -> Option<Result<String, String>> {
    let upper = v.to_ascii_uppercase();
    if upper.starts_with("FILTER(") || upper.starts_with("CONST(") {
        return Some(Err(
            "An error occurred while interpreting the filter: Did not expect '('.".into(),
        ));
    }
    let one = |t: &str| -> Option<&str> {
        let by_ordinal = t
            .parse::<i32>()
            .ok()
            .filter(|_| !t.is_empty() && t.chars().all(|ch| ch.is_ascii_digit()))
            .and_then(|o| members.iter().find(|m| m.0 == o));
        by_ordinal
            .or_else(|| members.iter().find(|m| m.1.eq_ignore_ascii_case(t)))
            .or_else(|| members.iter().find(|m| m.2 == t))
            .map(|m| m.2.as_str())
    };
    let not_a_member = |t: &str| -> Option<Result<String, String>> {
        if t.is_empty() || !t.chars().all(|ch| ch.is_ascii_alphabetic()) {
            return None;
        }
        Some(Err(not_an_option(t, members)))
    };
    if v.contains('|') {
        let mut captions = Vec::new();
        for part in v.split('|') {
            match one(part) {
                Some(c) => captions.push(c),
                None => return not_a_member(part),
            }
        }
        return Some(Ok(captions.join("|")));
    }
    if let Some(rest) = v.strip_prefix("<>") {
        return one(rest).map(|c| Ok(format!("<>{c}")));
    }
    if let Some((a, b)) = v.split_once("..") {
        return Some(Ok(format!("{}..{}", one(a)?, one(b)?)));
    }
    match one(v) {
        Some(c) => Some(Ok(c.to_string())),
        None => not_a_member(v),
    }
}

/// The error text after `can't be evaluated into type TableFilter.` for the value `t` that names no member of `members`
/// (ordinal, name, caption): `'<t>' is not an option. The existing options are: <captions joined by ,>`.
pub(crate) fn not_an_option(t: &str, members: &[(i32, String, String)]) -> String {
    let list = members.iter().map(|m| m.2.as_str()).collect::<Vec<_>>().join(",");
    format!("'{t}' is not an option. The existing options are: {list}")
}

/// What `Evaluate` does with the condition value `''` on an Option or Enum field, for the member lists corpus PR 1947 measured
/// (format-evaluate/tablefilter-neutral/TableFilterBlankAndQuoted.al:82-84, assumption tablefilter-quoted-blank-kept).
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum QuotedBlank {
    /// The first member is `(0, " ", " ")`: the stored filter is `' '` (an Enum and an Option, :82 and :84).
    BlankMember,
    /// An Enum none of whose members has a blank name or caption: the value is rejected with this error text after
    /// `can't be evaluated into type TableFilter.` (:83 with the result used; the last error, a field that holds a filter and
    /// Evaluate as a statement, captions, a second condition: corpus PR 1947 TableFilterBlankAndQuoted.al:179-193).
    NoBlankEnum(String),
}

/// The measured [`QuotedBlank`] cell of the value `''` (exactly) on an Option or Enum field `f`, `None` for every other value
/// and field.
pub(crate) fn quoted_blank_of(f: &crate::native::TableFilterField, value: &str) -> Option<QuotedBlank> {
    use crate::value::RtType;
    let is_enum = match f.ty {
        RtType::Enum(_) => true,
        RtType::Option(_) => false,
        _ => return None,
    };
    match (&f.options, value) {
        (Ok(Some(members)), "''") => quoted_blank(members, is_enum),
        _ => None,
    }
}

/// The measured [`QuotedBlank`] cell of `members` (ordinal, name, caption) on an Enum (`is_enum`) or Option field, `None` for
/// every other list (the caller keeps the result it had before).
fn quoted_blank(members: &[(i32, String, String)], is_enum: bool) -> Option<QuotedBlank> {
    let first = members.first()?;
    if first.0 == 0 && first.1 == " " && first.2 == " " {
        return Some(QuotedBlank::BlankMember);
    }
    let blank = |m: &(i32, String, String)| m.1.trim().is_empty() || m.2.trim().is_empty();
    (is_enum && !members.iter().any(blank)).then(|| QuotedBlank::NoBlankEnum(not_an_option("", members)))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn members() -> Vec<(i32, String, String)> {
        [
            (0, "Labor", "Labor Cap"),
            (1, "Setting", "Setting Cap"),
            (5, "Travel", "Travel Cap"),
        ]
        .iter()
        .map(|(o, n, c)| (*o, n.to_string(), c.to_string()))
        .collect()
    }

    #[test]
    fn unpinned_forms_are_none() {
        let m = members();
        assert_eq!(member_filter(&m, "<>Nope"), None);
        assert_eq!(member_filter(&m, "Labor..Nope"), None);
        assert_eq!(member_filter(&m, "Labor|<>Travel"), None);
        assert_eq!(member_filter(&m, "2"), None);
        assert_eq!(member_filter(&m, "Labor*"), None);
    }

    fn list(m: &[(i32, &str, &str)]) -> Vec<(i32, String, String)> {
        m.iter().map(|(o, n, c)| (*o, n.to_string(), c.to_string())).collect()
    }

    #[test]
    fn quoted_blank_serves_the_measured_member_lists_only() {
        let blank_first = list(&[(0, " ", " "), (1, "Alpha", "Alpha")]);
        assert_eq!(quoted_blank(&blank_first, true), Some(QuotedBlank::BlankMember));
        assert_eq!(quoted_blank(&blank_first, false), Some(QuotedBlank::BlankMember));
        assert_eq!(
            quoted_blank(&members(), true),
            Some(QuotedBlank::NoBlankEnum(
                "'' is not an option. The existing options are: Labor Cap,Setting Cap,Travel Cap".into()
            ))
        );
        assert_eq!(
            quoted_blank(&members(), false),
            None,
            "an Option without a blank member is not measured"
        );
        let blank_second = list(&[(0, "Alpha", "Alpha"), (1, " ", " ")]);
        assert_eq!(quoted_blank(&blank_second, true), None);
        let empty_caption = list(&[(0, " ", ""), (1, "Alpha", "Alpha")]);
        assert_eq!(quoted_blank(&empty_caption, true), None);
    }
}

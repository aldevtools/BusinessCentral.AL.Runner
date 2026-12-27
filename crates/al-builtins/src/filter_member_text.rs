//! The filter texts with an open parenthesis that `Record.SetFilter` rejects on an Enum or Option field before it looks for a
//! member (corpus PR 2963, FilterTextEnumWays.al, SetFilter_UnquotedParen_Refused, SetFilter_UnquotedParenOr_Refused and
//! SetFilter_QuotedWithAt_Refused; assumption `filter-text-member-captions`).
//!
//! Entry point: `member_text_error`.

use crate::filter::{did_not_expect, missing_quote};
use crate::value::RtType;

/// The parse error (with the prefix `filter::FILTER_SYNTAX`) of the measured texts: a term of ASCII letters, digits and blanks,
/// `(...)` behind it, and nothing or a `|` list after that (`Paren (x)`, `Paren (x)|Plain`), and one term in single quotes with
/// `(` in it after `@` (`@'paren (x)'`). `None` for every other text and type, which keep the answer of the parser.
pub fn member_text_error(text: &str, ty: &RtType) -> Option<String> {
    if !matches!(ty, RtType::Enum(_) | RtType::Option(_)) {
        return None;
    }
    if let Some(quoted) = text.strip_prefix("@'").and_then(|t| t.strip_suffix('\'')) {
        return (quoted.contains('(') && !quoted.contains('\'')).then(missing_quote);
    }
    let word = |t: &str| !t.trim().is_empty() && t.bytes().all(|b| b.is_ascii_alphanumeric() || b == b' ');
    let (before, inside) = text.split_once('(')?;
    let (inside, after) = inside.split_once(')')?;
    let list_after = after.is_empty() || after.strip_prefix('|').is_some_and(|rest| rest.split('|').all(word));
    (word(before) && word(inside) && list_after).then(|| did_not_expect("("))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_measured_texts_of_a_member_field_have_an_error() {
        let ty = RtType::Enum(1);
        for text in ["Paren (x)", "Ext (x)", "Paren (x)|Plain"] {
            let error = member_text_error(text, &ty).expect(text);
            assert!(error.contains("Did not expect '('."), "{error}");
        }
        assert_eq!(member_text_error("@'paren (x)'", &ty), Some(missing_quote()));
        for text in [
            "'Paren (x)'",
            "(Plain)",
            "Plain",
            "@'plain'",
            "<>Paren (x)",
            "Paren (x",
            "@'a (x)'|'b'",
        ] {
            assert_eq!(member_text_error(text, &ty), None, "{text}");
        }
        assert_eq!(member_text_error("Paren (x)", &RtType::Integer), None);
    }
}

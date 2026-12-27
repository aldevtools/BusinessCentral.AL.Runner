//! The filter texts with an open parenthesis that `Record.SetFilter` rejects on an Enum or Option field before it looks for a
//! member (corpus PR 2963, FilterTextEnumWays.al, SetFilter_UnquotedParen_Refused, SetFilter_UnquotedParenOr_Refused and
//! SetFilter_QuotedWithAt_Refused; the other texts are cells of issue 12212; assumption `filter-text-member-captions`).
//!
//! Entry point: `member_text_error`.

use crate::filter::{did_not_expect, missing_quote};
use crate::value::RtType;

/// Whether `t` is ASCII letters, digits and blanks.
fn word(t: &str) -> bool {
    !t.trim().is_empty() && t.bytes().all(|b| b.is_ascii_alphanumeric() || b == b' ')
}

/// Whether `t` is a word with `(...)` around another one behind it, as `Paren (x)`.
fn word_with_parens(t: &str) -> bool {
    t.strip_suffix(')')
        .and_then(|t| t.split_once('('))
        .is_some_and(|(before, inside)| word(before) && word(inside))
}

/// The content of the term `@'...'`.
fn at_quoted(t: &str) -> Option<&str> {
    t.strip_prefix("@'")?.strip_suffix('\'')
}

/// The parse error (with the prefix `filter::FILTER_SYNTAX`) of the measured texts. `is_caption` says whether a term is the
/// caption of a member. `None` for every other text and type, which keep the answer of the parser.
///
/// - `Paren (x)`, alone or before a `|` list of words: BC did not expect the `(`, whether or not a member has the caption.
/// - `@'...'` with a `(` in it that nothing follows but its `)`, alone or in a `|` list with captions: a quote is missing.
/// - `@'paren (x)*'` alone: BC did not expect the `(`.
pub fn member_text_error(text: &str, ty: &RtType, is_caption: impl Fn(&str) -> bool) -> Option<String> {
    if !matches!(ty, RtType::Enum(_) | RtType::Option(_)) {
        return None;
    }
    let terms: Vec<&str> = text.split('|').collect();
    let Some(quoted) = terms.iter().find_map(|t| at_quoted(t)) else {
        let (first, others) = terms.split_first()?;
        return (word_with_parens(first) && others.iter().all(|t| word(t))).then(|| did_not_expect("("));
    };
    if terms.len() == 1 && quoted.strip_suffix('*').is_some_and(word_with_parens) {
        return Some(did_not_expect("("));
    }
    let (_, inside) = quoted.split_once('(')?;
    let ends_there = inside.find(')').is_none_or(|end| end + 1 == inside.len());
    let captions = terms.iter().filter(|t| word(t) && is_caption(t)).count();
    (ends_there && !quoted.contains('\'') && captions + 1 == terms.len()).then(missing_quote)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_measured_texts_of_a_member_field_have_an_error() {
        let ty = RtType::Enum(1);
        let error = |text: &str| member_text_error(text, &ty, |t| t == "Plain" || t == "Two Words");
        for text in [
            "Paren (x)",
            "Paren(x)",
            "Zzz (y)",
            "Paren (x)|Plain",
            "Paren (x)|Zzz",
            "Paren (x)|Plain|Two Words",
            "@'paren (x)*'",
        ] {
            let error = error(text).expect(text);
            assert!(error.contains("Did not expect '('."), "{error}");
        }
        for text in [
            "@'paren (x)'",
            "@'PAREN (X)'",
            "@'zzz('",
            "@'(*)'",
            "@'('",
            "@'paren (x)'|Plain",
            "Plain|@'paren (x)'",
        ] {
            assert_eq!(error(text), Some(missing_quote()), "{text}");
        }
        for text in [
            "'Paren (x)'",
            "(Plain)",
            "Plain",
            "Plain|Paren (x)",
            "@'plain'",
            "<>Paren (x)",
            "Paren (x",
            "@'a (x)'|'b'",
            "@'a (x)'|Zzz",
            "@'a (x)'|@'b (x)'",
            "@'a (x)*'|Plain",
            "@'a (x) b'",
        ] {
            assert_eq!(error(text), None, "{text}");
        }
        assert_eq!(member_text_error("Paren (x)", &RtType::Integer, |_| true), None);
    }
}

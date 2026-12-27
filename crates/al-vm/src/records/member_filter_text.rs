//! The caption of an Enum or Option member in a filter text: how a reader writes it, and how SetFilter and SetView read it back.
//!
//! `written_member_text` is the one rule for the quotes (corpus-pr2963:FilterTextEnumCaption.al, assumption
//! `filter-text-member-captions`). `member_filter_text` writes a value with it. `read_written_member_filter` compares a text
//! with what the rule writes for each member, so it has no second list of the characters that need quotes. Its callers ask it
//! only for a text the filter parser does not read, or to know what such a text means.

use super::*;
use crate::views::FilterForm;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::needs_quotes;

/// `text` in single quotes when it is only blank space or starts with a blank.
pub(crate) fn blank_quoted(text: String) -> String {
    if !text.is_empty() && (text.trim().is_empty() || text.starts_with(' ')) {
        return format!("'{text}'");
    }
    text
}

/// The text BC writes for a member with this caption: in single quotes, inner quotes doubled, when the caption holds a filter
/// operator or `..` or starts with a quote; blanks at an end do not quote it (corpus-pr2963:FilterTextEnumCaption.al).
fn written_member_text(caption: &str) -> String {
    if needs_quotes(caption) || caption.starts_with('\'') {
        format!("'{}'", caption.replace('\'', "''"))
    } else if caption.trim().is_empty() {
        blank_quoted(caption.to_string())
    } else {
        caption.to_string()
    }
}

/// The text of an Enum or Option value in a filter, `caption` being what `Format` gives. Marked where the text is not the one
/// a value of another type gets.
pub(crate) fn member_filter_text(caption: String) -> String {
    let shown = written_member_text(&caption);
    if shown != blank_quoted(caption) {
        assume(Assumption::FilterTextMemberCaption);
    }
    shown
}

/// The index of the one text of `written` that `text` starts with, up to its end, a `|` or a `..`, and what follows it; `None`
/// when no text or more than one stands there.
fn leading_term<'t>(written: &[String], text: &'t str) -> Option<(usize, &'t str)> {
    let mut found = written.iter().enumerate().filter_map(|(i, w)| {
        let rest = text.strip_prefix(w.as_str()).filter(|_| !w.is_empty())?;
        (rest.is_empty() || rest.starts_with('|') || rest.starts_with("..")).then_some((i, rest))
    });
    let term = found.next()?;
    found.next().is_none().then_some(term)
}

impl Session {
    /// What a filter text the parser answers with `error` gives: the members it names where the call is `measured`
    /// (`Record.SetFilter` from AL without placeholder arguments, SetView from AL with `FILTER()`), else `error`.
    pub(crate) fn written_member_or(
        &self,
        error: String,
        measured: bool,
        t: &TableDef,
        pos: usize,
        text: &str,
    ) -> Result<FilterExpr, String> {
        let read = measured.then(|| self.read_written_member_filter(t, pos, text));
        let expr = read.flatten().ok_or(error)?;
        assume(Assumption::FilterTextMemberCaption);
        Ok(expr)
    }

    /// The text of filter `f` in a view with field names: an Option field with an OptionCaption shows the captions
    /// (corpus-pr2963:FilterTextEnumReads.al), where SetView reads them back as the same members. Else its member names stand
    /// there, as in every view before.
    pub(crate) fn view_text_by_caption(&self, t: &TableDef, f: &FieldFilter) -> Result<String, Signal> {
        let names = self.filter_text_with(&f.expr, FilterForm::View)?;
        let ty = &t.fields[f.field].ty;
        if !matches!(ty, RtType::Option(_)) {
            return Ok(names);
        }
        let shown = self.filter_text_with(&self.with_option_captions(t, f.field, &f.expr), FilterForm::View)?;
        if shown == names {
            return Ok(names);
        }
        let Some(members) = self.read_written_member_filter(t, f.field, &shown) else {
            return Ok(names);
        };
        // A caption that the parser reads by itself, as another member's name or as an ordinal, does not come back.
        if matches!(self.parse_filter_text_both_at_signs_measured(&shown, ty), Ok(read) if !read.identical(&members)) {
            return Ok(names);
        }
        assume(Assumption::FilterTextMemberCaption);
        Ok(shown)
    }

    /// The filter of `typed`, a text a test gives `TestFilter.SetFilter` on the field at `pos`, when it is one member's caption
    /// in the quotes its filter operators need: `TestFilter.GetFilter` reads empty then (corpus-pr2963:FilterTextEnumReads.al).
    /// A quoted blank caption is not measured, and neither are the rows such a filter shows.
    pub(crate) fn typed_quoted_member(&self, t: &TableDef, pos: usize, typed: &str) -> Option<FilterExpr> {
        if !(typed.starts_with('\'') && needs_quotes(typed)) {
            return None;
        }
        let member = self
            .read_written_member_filter(t, pos, typed)
            .filter(|e| matches!(e, FilterExpr::Eq(_)))?;
        assume(Assumption::FilterTextMemberCaption);
        Some(member)
    }

    /// The filter of a text that names members of the Enum or Option field at `pos` as a filter text writes them: one member,
    /// a list of them with `|`, one range of two, or `<>` before one. `None` for every other text, field and language. The caller marks its
    /// answer with the assumption.
    pub(crate) fn read_written_member_filter(&self, t: &TableDef, pos: usize, text: &str) -> Option<FilterExpr> {
        let ty = &t.fields[pos].ty;
        if !matches!(ty, RtType::Enum(_) | RtType::Option(_)) || self.global_language() != 1033 {
            return None;
        }
        let (_, members) = self.members_of_field(t, pos).ok().flatten()?;
        let written: Vec<String> = members.iter().map(|(_, _, c)| written_member_text(c)).collect();
        let value = |i: usize| match ty {
            RtType::Enum(id) => Value::Enum(*id, members[i].0),
            RtType::Option(names) => Value::Option(members[i].0, names.clone()),
            _ => unreachable!("the type is checked above"),
        };
        let expr = if let Some(term) = text.strip_prefix("<>") {
            let (i, rest) = leading_term(&written, term)?;
            rest.is_empty().then(|| FilterExpr::Ne(value(i)))?
        } else {
            let mut terms = Vec::new();
            let mut rest = text;
            loop {
                let (i, after) = leading_term(&written, rest)?;
                if let Some(end) = after.strip_prefix("..") {
                    let (last, "") = leading_term(&written, end)? else {
                        return None;
                    };
                    return terms
                        .is_empty()
                        .then(|| FilterExpr::Range(Some(value(i)), Some(value(last))));
                }
                terms.push(FilterExpr::Eq(value(i)));
                match after.strip_prefix('|') {
                    Some(next) => rest = next,
                    None => break,
                }
            }
            if terms.len() == 1 {
                terms.remove(0)
            } else {
                FilterExpr::Or(terms)
            }
        };
        Some(expr)
    }
}

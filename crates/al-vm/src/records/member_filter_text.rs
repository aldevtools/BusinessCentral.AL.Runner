//! The caption of an Enum or Option member in a filter text: how a reader writes it, and how SetFilter and SetView read it back.
//!
//! `written_member_text` is the one rule for the quotes (corpus PR 2963, FilterTextEnumCaption.al, assumption
//! `filter-text-member-captions`). `member_filter_text` writes a value with it. `read_written_member_filter` compares a text
//! with what the rule writes for each member, so it has no second list of the characters that need quotes. Its callers ask it
//! only for a text the filter parser does not read, or to know what such a text means.

use super::*;
use crate::views::FilterForm;
use al_builtins::assumptions::{Assumption, add_hit_bits, assume, with_marks_apart};
use al_builtins::filter::needs_quotes;

/// `text` in single quotes when it is only blank space or starts with a blank.
pub(crate) fn blank_quoted(text: String) -> String {
    if !text.is_empty() && (text.trim().is_empty() || text.starts_with(' ')) {
        return format!("'{text}'");
    }
    text
}

/// The text BC writes for a member with this caption: in single quotes, inner quotes doubled, when the caption holds a filter
/// operator or `..` or starts with a quote; blanks at an end do not quote it (corpus PR 2963, FilterTextEnumCaption.al).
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
/// when no text or more than one stands there. With `first_of_same`, members that write the same text count as the first of
/// them, as SetView reads them (corpus PR 2963, FilterTextEnumReads.al).
fn leading_term<'t>(written: &[String], text: &'t str, first_of_same: bool) -> Option<(usize, &'t str)> {
    let mut found = written.iter().enumerate().filter_map(|(i, w)| {
        let rest = text.strip_prefix(w.as_str()).filter(|_| !w.is_empty())?;
        (rest.is_empty() || rest.starts_with('|') || rest.starts_with("..")).then_some((i, rest))
    });
    let term = found.next()?;
    found
        .all(|(i, _)| first_of_same && written[i] == written[term.0])
        .then_some(term)
}

/// Whether a text of captions is read as captions where the parser gives it another meaning: not measured for a wildcard, an
/// `@` or a term that is a number.
fn outranks_the_parser(text: &str) -> bool {
    !text.contains(['*', '?', '@'])
        && !text
            .split(['|', '.', '<', '>'])
            .any(|term| term.trim().parse::<i64>().is_ok())
}

impl Session {
    /// What a filter text the parser answers with `error` gives: the members it names where the call is `measured`
    /// (`Record.SetFilter` from AL without placeholder arguments), else `error`.
    pub(crate) fn written_member_or(
        &self,
        error: String,
        measured: bool,
        t: &TableDef,
        pos: usize,
        text: &str,
    ) -> Result<FilterExpr, String> {
        let read = measured.then(|| self.read_written_member_filter(t, pos, text, false));
        let expr = read.flatten().ok_or(error)?;
        assume(Assumption::FilterTextMemberCaption);
        Ok(expr)
    }

    /// The filter SetView takes for `text`, which the parser reads as `parsed`: the members it names by caption where the call
    /// is `measured` (from AL with `FILTER()`), also where a caption is another member's name or two members share it
    /// (corpus PR 2963, FilterTextEnumReads.al).
    pub(crate) fn view_member_or(
        &self,
        parsed: Result<FilterExpr, String>,
        measured: bool,
        t: &TableDef,
        pos: usize,
        text: &str,
    ) -> Result<FilterExpr, String> {
        let read = measured.then(|| self.read_written_member_filter(t, pos, text, true));
        match read.flatten() {
            Some(members) if !matches!(&parsed, Ok(p) if p.identical(&members) || !outranks_the_parser(text)) => {
                assume(Assumption::FilterTextMemberCaption);
                Ok(members)
            }
            _ => parsed,
        }
    }

    /// The text of filter `f` in a view with field names: an Option field with an OptionCaption shows the captions
    /// (corpus PR 2963, FilterTextEnumReads.al) where SetView reads them as captions. Else its member names stand there, as in
    /// every view before. Only the marks of the text that is returned stay.
    pub(crate) fn view_text_by_caption(&self, t: &TableDef, f: &FieldFilter) -> Result<String, Signal> {
        let (names, name_marks) = with_marks_apart(|| self.filter_text_with(&f.expr, FilterForm::View));
        let names = names?;
        let ty = &t.fields[f.field].ty;
        if matches!(ty, RtType::Option(_)) {
            let (shown, marks) = with_marks_apart(|| self.caption_view_text(t, f, &names));
            if let Some(shown) = shown? {
                add_hit_bits(marks);
                assume(Assumption::FilterTextMemberCaption);
                return Ok(shown);
            }
        }
        add_hit_bits(name_marks);
        Ok(names)
    }

    /// The text with captions of the Option filter `f`, `None` where the view keeps `names`.
    fn caption_view_text(&self, t: &TableDef, f: &FieldFilter, names: &str) -> Result<Option<String>, Signal> {
        let shown = self.filter_text_with(&self.with_option_captions(t, f.field, &f.expr), FilterForm::View)?;
        if shown == names {
            return Ok(None);
        }
        let Some(members) = self.read_written_member_filter(t, f.field, &shown, true) else {
            return Ok(None);
        };
        let parsed = self.parse_filter_text_both_at_signs_measured(&shown, &t.fields[f.field].ty);
        let comes_back = outranks_the_parser(&shown) || !matches!(parsed, Ok(p) if !p.identical(&members));
        Ok(comes_back.then_some(shown))
    }

    /// Whether `typed`, a text a test gives `TestFilter.SetFilter` on the field at `pos`, sets no filter: a member's caption
    /// in single quotes (corpus PR 2963, FilterTextEnumReads.al), or an Enum caption with a comma without them (assumption
    /// `filter-text-member-captions`). Not measured, so `false`: a caption with a quote, a blank one, another language.
    pub(crate) fn typed_sets_no_filter(&self, t: &TableDef, pos: usize, typed: &str) -> bool {
        let quoted = typed.strip_prefix('\'').and_then(|t| t.strip_suffix('\''));
        match (quoted, &t.fields[pos].ty) {
            (Some(inner), _) => self.is_typed_caption(t, pos, inner),
            (None, RtType::Enum(_)) => typed.contains(',') && self.is_typed_caption(t, pos, typed),
            _ => false,
        }
    }

    /// Whether `typed` is the caption of a member of the Enum or Option field at `pos`, as the TestFilter cells have it. On an
    /// Option without an OptionCaption only a member name that needs quotes is measured.
    pub(crate) fn is_typed_caption(&self, t: &TableDef, pos: usize, typed: &str) -> bool {
        let captioned = match &t.fields[pos].ty {
            RtType::Enum(_) => true,
            RtType::Option(_) => self.field_property(t, pos, "OptionCaption").is_some() || needs_quotes(typed),
            _ => false,
        };
        captioned
            && !typed.trim().is_empty()
            && !typed.contains('\'')
            && self.global_language() == 1033
            && matches!(self.members_of_field(t, pos), Ok(Some((_, m))) if m.iter().any(|(_, _, c)| c == typed))
    }

    /// The filter of a text that names members of the Enum or Option field at `pos` as a filter text writes them: one member,
    /// a list of them with `|`, one range of two, or `<>` before one. `None` for every other text, field and language. The caller marks its
    /// answer with the assumption.
    fn read_written_member_filter(
        &self,
        t: &TableDef,
        pos: usize,
        text: &str,
        first_of_same: bool,
    ) -> Option<FilterExpr> {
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
        let expr = if let Some(after_ne) = text.strip_prefix("<>") {
            let (i, rest) = leading_term(&written, after_ne, first_of_same)?;
            rest.is_empty().then(|| FilterExpr::Ne(value(i)))?
        } else {
            let mut terms = Vec::new();
            let mut rest = text;
            loop {
                let (i, after) = leading_term(&written, rest, first_of_same)?;
                if let Some(end) = after.strip_prefix("..") {
                    let (last, "") = leading_term(&written, end, first_of_same)? else {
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

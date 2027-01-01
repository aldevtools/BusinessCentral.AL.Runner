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

/// The content of `text` when it is one pair of single quotes with no quote inside.
fn one_quoted(text: &str) -> Option<&str> {
    let inner = text.strip_prefix('\'')?.strip_suffix('\'')?;
    (!inner.contains('\'')).then_some(inner)
}

/// The members of a field as a filter text names them.
struct MemberTexts {
    /// What `written_member_text` gives for the caption of each member, and the member.
    members: Vec<(String, Value)>,
    /// SetView reads the text: members that write the same text count as the first of them (corpus PR 2963,
    /// FilterTextEnumReads.al).
    view: bool,
    /// Every operator is read, else only what `read` says.
    operators: bool,
}

impl MemberTexts {
    /// The member whose text `text` starts with, up to the end of a term, and what follows it. Blanks before the term do not
    /// count: a member without a leading blank comes before one with it (cells of issue 12212, `Lead` and ` Lead`).
    fn term<'t>(&self, text: &'t str) -> Option<(Value, &'t str)> {
        let unblanked = text.trim_start_matches(' ');
        let named = self.term_as(unblanked, |written| written);
        if unblanked.len() == text.len() {
            return named;
        }
        named.or_else(|| self.term_as(unblanked, |written| written.trim_start_matches(' ')))
    }

    /// The one member that `text` starts with, each member's text taken as `form` gives it; `None` for more than one.
    fn term_as<'t>(&self, text: &'t str, form: fn(&str) -> &str) -> Option<(Value, &'t str)> {
        let mut found = self.members.iter().filter_map(|(written, value)| {
            let rest = text.strip_prefix(form(written)).filter(|_| !form(written).is_empty())?;
            let ends = rest.is_empty()
                || rest.starts_with('|')
                || rest.starts_with("..")
                || (self.operators && rest.starts_with('&'));
            ends.then_some((written, value, rest))
        });
        let (first, value, rest) = found.next()?;
        found
            .all(|(written, ..)| self.view && written == first)
            .then(|| (value.clone(), rest))
    }

    /// The comparison `text` starts with, and what follows it.
    fn comparison<'t>(&self, text: &'t str) -> Option<(FilterExpr, &'t str)> {
        type Compare = fn(Value) -> FilterExpr;
        const OPERATORS: [(&str, Compare); 5] = [
            ("<>", FilterExpr::Ne),
            (">=", FilterExpr::Ge),
            ("<=", FilterExpr::Le),
            (">", FilterExpr::Gt),
            ("<", FilterExpr::Lt),
        ];
        let read = |op: &str| self.operators || op == "<>";
        if let Some((op, compare)) = OPERATORS.iter().find(|(op, _)| read(op) && text.starts_with(op)) {
            let (value, rest) = self.term(&text[op.len()..])?;
            return (!rest.starts_with("..")).then(|| (compare(value), rest));
        }
        if let Some(end) = text.strip_prefix("..").filter(|_| self.operators) {
            let (last, rest) = self.term(end)?;
            return (!rest.starts_with("..")).then_some((FilterExpr::Range(None, Some(last)), rest));
        }
        let (first, rest) = self.term(text)?;
        let Some(end) = rest.strip_prefix("..") else {
            return Some((FilterExpr::Eq(first), rest));
        };
        if self.operators && (end.is_empty() || end.starts_with(['|', '&'])) {
            return Some((FilterExpr::Range(Some(first), None), end));
        }
        let (last, rest) = self.term(end)?;
        (!rest.starts_with("..")).then_some((FilterExpr::Range(Some(first), Some(last)), rest))
    }

    /// The filter of the whole `text`: one member, a list of them with `|`, one range of two or `<>` before one; with
    /// `operators` also `>`, `>=`, `<`, `<=`, an open range, and all of them joined with `&` and `|`. `None` for another text.
    fn read(&self, text: &str) -> Option<FilterExpr> {
        let joined = |mut parts: Vec<FilterExpr>, join: fn(Vec<FilterExpr>) -> FilterExpr| match parts.len() {
            1 => parts.remove(0),
            _ => join(parts),
        };
        let (mut any, mut all) = (Vec::new(), Vec::new());
        let mut rest = text;
        loop {
            let (part, after) = self.comparison(rest)?;
            all.push(part);
            if let Some(next) = after.strip_prefix('&') {
                rest = next;
                continue;
            }
            any.push(joined(std::mem::take(&mut all), FilterExpr::And));
            match after.strip_prefix('|') {
                Some(next) => rest = next,
                None => break,
            }
        }
        let list_of_members = any.len() == 1 || any.iter().all(|part| matches!(part, FilterExpr::Eq(_)));
        (self.operators || list_of_members).then(|| joined(any, FilterExpr::Or))
    }
}

/// Whether a text of captions is read as captions where the parser gives it another meaning: not measured for a wildcard, an
/// `@` or a term that is a number.
fn outranks_the_parser(text: &str) -> bool {
    !text.contains(['*', '?', '@'])
        && !text
            .split(['|', '&', '.', '<', '>', '='])
            .any(|term| term.trim().parse::<i64>().is_ok())
}

impl Session {
    /// A value beside `<>`, a comparison or in a range of two values: as `filter_value_with` writes it, except that a caption
    /// with a leading blank keeps its quotes there. BC's text of that shape is not measured, so it is the one from before.
    pub(crate) fn operand_text(&self, v: &Value, form: FilterForm) -> Result<String, Signal> {
        if form != FilterForm::Plain
            && let Some(caption) = self.leading_blank_caption(v)?
        {
            return Ok(blank_quoted(caption));
        }
        self.filter_value_with(v, form)
    }

    /// The caption of the Enum or Option value `v` when it starts with a blank.
    fn leading_blank_caption(&self, v: &Value) -> Result<Option<String>, Signal> {
        if !matches!(v, Value::Enum(..) | Value::Option(..)) {
            return Ok(None);
        }
        Ok(Some(self.message_value(v)?).filter(|c| c.starts_with(' ')))
    }

    /// Whether `filter_text_with` writes a value of `e` that has such a caption with `operand_text`.
    fn has_leading_blank_operand(&self, e: &FilterExpr) -> Result<bool, Signal> {
        Ok(match e {
            FilterExpr::Ne(v)
            | FilterExpr::Lt(v)
            | FilterExpr::Le(v)
            | FilterExpr::Gt(v)
            | FilterExpr::Ge(v)
            | FilterExpr::Range(Some(v), None)
            | FilterExpr::Range(None, Some(v)) => self.leading_blank_caption(v)?.is_some(),
            FilterExpr::Range(Some(a), Some(b))
                if al_builtins::ops::compare(a, b).ok() != Some(std::cmp::Ordering::Equal) =>
            {
                self.leading_blank_caption(a)?.is_some() || self.leading_blank_caption(b)?.is_some()
            }
            FilterExpr::And(parts) | FilterExpr::Or(parts) => {
                for part in parts {
                    if self.has_leading_blank_operand(part)? {
                        return Ok(true);
                    }
                }
                false
            }
            _ => false,
        })
    }

    /// The filter SetFilter takes for `text` on an Enum or Option field: what `option_caption_parse` reads with `parse`, which
    /// every other field and call keeps. `from`: the call is Record.SetFilter from AL, it is FieldRef.SetFilter without
    /// placeholder arguments; `args`: the call's arguments, placeholder arguments from the third on.
    ///
    /// Where the parser reads no member, the members `text` names as a filter text writes them: in Record.SetFilter without
    /// placeholder arguments, and for one caption without an operator, a quote or a wildcard also in the other calls. A caption
    /// that is a number comes before the ordinal on an Option field with an OptionCaption (cells of issue 12212).
    pub(crate) fn set_member_or(
        &self,
        shape: Option<&super::measured_setfilter::MeasuredSetFilter>,
        from: (bool, bool),
        args: &[Value],
        (t, pos): (&TableDef, usize),
        text: &str,
        parse: &dyn Fn(&str) -> Result<FilterExpr, String>,
    ) -> Result<FilterExpr, String> {
        let (record, fieldref) = from;
        let record_alone = record && args.len() <= 2;
        let parsed = self.option_caption_parse(shape, fieldref, t, pos, text, parse);
        // A caption in quotes is the caption (cells of issue 12212).
        let written = one_quoted(text).map_or_else(|| text.to_string(), written_member_text);
        let asked = match &parsed {
            Err(_) => {
                let one_caption = !needs_quotes(text) && !text.contains(['%', '\'', '@', '*', '?']);
                record_alone || (one_caption && (record || fieldref))
            }
            Ok(_) => {
                record_alone
                    && written.parse::<i64>().is_ok()
                    && matches!(t.fields[pos].ty, RtType::Option(_))
                    && self.field_property(t, pos, "OptionCaption").is_some()
            }
        };
        let read = asked.then(|| self.read_written_member_filter(t, pos, &written, false));
        match read.flatten() {
            Some(members) if !matches!(&parsed, Ok(p) if p.identical(&members)) => {
                assume(Assumption::FilterTextMemberCaption);
                Ok(members)
            }
            _ => parsed,
        }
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
        let captioned = self.with_option_captions(t, f.field, &f.expr);
        let shown = self.filter_text_with(&captioned, FilterForm::View)?;
        // Beside an operator BC's text of a leading-blank caption is not measured, also where the quoted text reads back.
        if shown == names || self.has_leading_blank_operand(&captioned)? {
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
        match (one_quoted(typed), &t.fields[pos].ty) {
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

    /// The filter of a text that names members of the Enum or Option field at `pos` as a filter text writes them
    /// (`MemberTexts::read`); in a `view` an Option field takes every operator (cells of issue 12212: GetView writes captions
    /// with each of them). `None` for every other text, field and language. The caller marks its answer with the assumption.
    fn read_written_member_filter(&self, t: &TableDef, pos: usize, text: &str, view: bool) -> Option<FilterExpr> {
        let ty = &t.fields[pos].ty;
        if self.global_language() != 1033 {
            return None;
        }
        let value = |ordinal: i32| match ty {
            RtType::Enum(id) => Some(Value::Enum(*id, ordinal)),
            RtType::Option(names) => Some(Value::Option(ordinal, names.clone())),
            _ => None,
        };
        let (_, members) = self.members_of_field(t, pos).ok().flatten()?;
        let texts = MemberTexts {
            members: members
                .iter()
                .map(|(ordinal, _, caption)| Some((written_member_text(caption), value(*ordinal)?)))
                .collect::<Option<_>>()?,
            view,
            operators: view && matches!(ty, RtType::Option(_)),
        };
        texts.read(text)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read(captions: &[&str], view: bool, text: &str) -> Option<FilterExpr> {
        let members = captions
            .iter()
            .enumerate()
            .map(|(i, c)| (written_member_text(c), Value::Integer(i as i32)))
            .collect();
        let texts = MemberTexts {
            members,
            view,
            operators: view,
        };
        texts.read(text)
    }

    fn is(found: Option<FilterExpr>, expected: FilterExpr) {
        assert!(found.as_ref().is_some_and(|f| f.identical(&expected)), "{found:?}");
    }

    #[test]
    fn a_leading_blank_does_not_count_and_the_member_without_one_comes_first() {
        for view in [false, true] {
            is(
                read(&["Plain", "Lead", " Lead"], view, " Lead"),
                FilterExpr::Eq(Value::Integer(1)),
            );
            is(
                read(&["Plain", " Lead"], view, " Lead"),
                FilterExpr::Eq(Value::Integer(1)),
            );
        }
        assert!(read(&["Plain", " Lead"], false, "Lead").is_none());
    }

    #[test]
    fn a_view_reads_every_operator_and_set_filter_only_the_measured_ones() {
        let captions = ["Plain", "Paren (x)", "A&B"];
        let v = Value::Integer;
        for (text, expr) in [
            (">'Paren (x)'", FilterExpr::Gt(v(1))),
            (">='Paren (x)'", FilterExpr::Ge(v(1))),
            ("<Plain", FilterExpr::Lt(v(0))),
            ("<=Plain", FilterExpr::Le(v(0))),
            ("'Paren (x)'..", FilterExpr::Range(Some(v(1)), None)),
            ("..'Paren (x)'", FilterExpr::Range(None, Some(v(1)))),
            (
                "<>'Paren (x)'&<>'A&B'",
                FilterExpr::And(vec![FilterExpr::Ne(v(1)), FilterExpr::Ne(v(2))]),
            ),
        ] {
            assert!(read(&captions, false, text).is_none(), "{text}");
            is(read(&captions, true, text), expr);
        }
        for (text, expr) in [
            ("<>'A&B'", FilterExpr::Ne(v(2))),
            ("Plain..'A&B'", FilterExpr::Range(Some(v(0)), Some(v(2)))),
            (
                "Plain|'A&B'",
                FilterExpr::Or(vec![FilterExpr::Eq(v(0)), FilterExpr::Eq(v(2))]),
            ),
        ] {
            is(read(&captions, false, text), expr);
        }
        assert!(read(&captions, false, "Plain|<>'A&B'").is_none());
    }
}

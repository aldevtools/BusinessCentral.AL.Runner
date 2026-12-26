//! SetFilter on an Option field with an OptionCaption, by a member's caption: the caption names that member, and GetFilter
//! shows the caption (`views::with_option_captions`).
//!
//! Pinned: Record.SetFilter in the measured shape (`MeasuredSetFilter`), members and captions that are not blank, the caption
//! as written, alone or in a `|` list, under GlobalLanguage 1033 and 1030 (corpus:"LT GL Filter NonMember"/OptionCaption_NonMember_English1033,
//! corpus:"LT GL Filter NonMember"/OptionCaption_NonMember_Danish1030: `Small`, `Medium|L`). Under 1033 also on a field with a blank
//! first member: Record.SetFilter in all three forms, one caption also in another case,
//! no blank beside an operator or at an end
//! (corpus:"LT OT Filter Tests"/FilterRecord_OptionBlankFirstMember), and FieldRef.SetFilter without placeholder arguments of one
//! caption (corpus:"LT OT Filter Tests"/FilterFieldRef_OptionAndEnum). Their other combinations under 1033 rest on assumption
//! `option-caption-filter`. Every other shape parses as main did (a caption is then no member). Entry point:
//! `option_caption_parse`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter_option_caption::{CaptionMatches, with_captions};

/// Who calls SetFilter.
#[derive(Clone, Copy, PartialEq, Eq)]
enum CaptionCaller {
    /// Record.SetFilter in the measured shape without a placeholder argument.
    Record,
    /// FieldRef.SetFilter without a placeholder argument.
    FieldRef,
}

impl CaptionCaller {
    /// Record.SetFilter in the measured `shape` without a placeholder argument, else FieldRef.SetFilter without one
    /// (`fieldref`); `None` for every other call.
    fn of(shape: Option<&super::measured_setfilter::MeasuredSetFilter>, fieldref: bool) -> Option<Self> {
        if shape.is_some_and(|s| s.without_argument()) {
            Some(Self::Record)
        } else {
            fieldref.then_some(Self::FieldRef)
        }
    }
}

/// The forms of a filter text the cells measure: one term or a `|` list of them, `<>` and one term, and `A..B`.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Form {
    Terms,
    NotEqual,
    Range,
}

/// The form of `text`; `None` for a text with an operator, wildcard or quote no cell measures.
fn form(text: &str) -> Option<Form> {
    let (form, rest) = match text.strip_prefix("<>") {
        Some(rest) => (Form::NotEqual, rest),
        None if text.contains("..") => (Form::Range, text),
        None => (Form::Terms, text),
    };
    if rest.contains(['*', '?', '@', '&', '<', '>', '=', '(', ')', '%', '\'', '"']) {
        return None;
    }
    let terms: Vec<&str> = match form {
        Form::Range => rest.split("..").collect(),
        _ => rest.split('|').collect(),
    };
    let one_term = form == Form::NotEqual && terms.len() == 1;
    let range = form == Form::Range && terms.len() == 2 && !rest.contains('|');
    let ok = terms.iter().all(|t| !t.trim().is_empty()) && (form == Form::Terms || one_term || range);
    ok.then_some(form)
}

impl Session {
    /// The captions of the Option field `pos` when they are of a measured kind: an OptionCaption (no OptionCaptionML) that
    /// differs from the members, each caption naming no other member by its name or caption, and a blank member only where
    /// both its name and its caption are blank; with whether such a blank member is there.
    pub(crate) fn measured_option_captions(
        &self,
        t: &TableDef,
        pos: usize,
    ) -> Option<(std::sync::Arc<[String]>, bool)> {
        let RtType::Option(names) = &t.fields[pos].ty else {
            return None;
        };
        if self.field_property(t, pos, "OptionCaption").is_none()
            || self.field_property(t, pos, "OptionCaptionML").is_some()
        {
            return None;
        }
        let Ok(Some((false, members))) = self.members_of_field(t, pos) else {
            return None;
        };
        let captions: Vec<String> = members.iter().map(|m| m.2.clone()).collect();
        if captions[..] == names[..] {
            return None;
        }
        let mut blank = false;
        for (i, (_, name, caption)) in members.iter().enumerate() {
            match (name.trim().is_empty(), caption.trim().is_empty()) {
                (true, true) => blank = true,
                (false, false) => {}
                _ => return None,
            }
            let clash = members.iter().enumerate().any(|(j, (_, n, c))| {
                j != i
                    && !caption.trim().is_empty()
                    && (n.trim().eq_ignore_ascii_case(caption.trim()) || c.trim().eq_ignore_ascii_case(caption.trim()))
            });
            if clash {
                return None;
            }
        }
        Some((captions.into(), blank))
    }

    /// Takes who called the SetFilter that runs now, with `args` its argument count: (Record.SetFilter from AL code,
    /// FieldRef.SetFilter without a placeholder argument).
    pub(crate) fn take_setfilter_callers(&mut self, args: usize) -> (bool, bool) {
        let from_al = std::mem::take(&mut self.setfilter_from_al);
        (from_al, std::mem::take(&mut self.setfilter_from_fieldref) && args == 2)
    }

    /// The filter of `text` on field `pos`, parsed by `parse`: with the field's captions as members where the shape is
    /// measured (see the module), else as main parsed it. `shape`: the call is the measured Record.SetFilter shape;
    /// `fieldref`: the call is FieldRef.SetFilter without a placeholder argument.
    pub(crate) fn option_caption_parse(
        &self,
        shape: Option<&super::measured_setfilter::MeasuredSetFilter>,
        fieldref: bool,
        t: &TableDef,
        pos: usize,
        text: &str,
        parse: &dyn Fn(&str) -> Result<FilterExpr, String>,
    ) -> Result<FilterExpr, String> {
        let caller = CaptionCaller::of(shape, fieldref);
        let language = self.global_language();
        let measured = caller.is_some() && matches!(language, 1033 | 1030);
        let Some((captions, blank)) = measured.then(|| self.measured_option_captions(t, pos)).flatten() else {
            return parse(text);
        };
        let Some(form) = form(text) else {
            return parse(text);
        };
        let (parsed, matches) = with_captions(captions, || parse(text));
        if parsed.is_err() || matches == CaptionMatches::default() {
            return parse(text);
        }
        let one_term = form == Form::Terms && !text.contains('|');
        // No pinned text has a blank beside an operator or at an end.
        let no_edge_blank = text
            .split(['|', '>'])
            .flat_map(|t| t.split(".."))
            .all(|t| t == t.trim());
        let pinned = match (caller, blank) {
            (Some(CaptionCaller::Record), false) => !matches.other_case && form == Form::Terms,
            (Some(CaptionCaller::Record), true) => {
                language == 1033 && no_edge_blank && (one_term || !matches.other_case)
            }
            (_, blank) => language == 1033 && blank && one_term && no_edge_blank && !matches.other_case,
        };
        if pinned {
            return parsed;
        }
        if language == 1033 {
            assume(Assumption::OptionCaptionFilter);
            return parsed;
        }
        parse(text)
    }
}

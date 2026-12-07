//! The errors of an Option filter value that is no member: a word (al-runner issue 8197, shape 1) and the negative number `-1`.
//!
//! the errors of an Option filter value that is no member, only in the measured shape: a word
//! (corpus:"LT GL Filter NonMember"/Option_NonMember_English1033, corpus:"LT GL Filter NonMember"/OptionCaption_NonMember_English1033, entry `option_non_member_error`) and the negative number `-1`
//! (corpus:"LT GL Filter NonMember"/Option_NonMember_English1033, entry `option_negative_error`, raised at the `filter::OPTION_NEGATIVE` refusal); every
//! other shape refuses. Both are called by the SetFilter arm of `records/op_inner.rs`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// `SetFilter` on field `pos`, whose parse gave `e` (`filter::OPTION_NOT_MEMBER` and the word); `shape`: the call is the
    /// measured Record.SetFilter shape, `fieldref`: the call is FieldRef.SetFilter without a placeholder argument, of the filter
    /// `text`. Raises BC's
    /// error, which lists the members, or the captions of a field with an OptionCaption, in the pinned shapes: the word alone,
    /// after `<>`, after a member and `|`, and before `..` and a member (corpus:"LT GL Filter NonMember"/TrySetFilter,
    /// corpus:"LT GL Filter NonMember"/Option_NonMember_English1033 members, corpus:"LT GL Filter NonMember"/OptionCaption_NonMember_English1033 captions), GlobalLanguage 1033. The word alone on a field with a blank first member (with
    /// a blank caption, or without OptionCaption, where the word may be words of letters) and through FieldRef.SetFilter rests
    /// on assumption `option-caption-filter` (corpus PR 1861, format-evaluate/OptionEnumTextConversion.al:969, :991, :1016).
    /// Every other text, caller, field and language keeps main's refusal (the Danish cells :154-157 are pinned and not
    /// answered here).
    pub(crate) fn option_non_member_error(
        &self,
        shape: Option<&super::measured_setfilter::MeasuredSetFilter>,
        fieldref: bool,
        text: &str,
        t: &TableDef,
        pos: usize,
        e: &str,
    ) -> Signal {
        let word = &e[al_builtins::filter::OPTION_NOT_MEMBER.len()..];
        let refused = || Signal::unsupported(format!("SetFilter: `{word}` is not an option member"));
        let RtType::Option(members) = &t.fields[pos].ty else {
            return refused();
        };
        let Some(text) = shape
            .filter(|s| s.without_argument())
            .map(|s| s.text)
            .or(fieldref.then_some(text))
        else {
            return refused();
        };
        let no_caption = self.option_without_captions(t, pos);
        // `words`: the word may be words of letters with one blank between them, as `Closed Cap` on the field without
        // OptionCaption whose first member is blank (corpus PR 1861, OptionEnumTextConversion.al:984, :991); elsewhere letters.
        let (shown, assumed, words) = if no_caption && members.iter().all(|m| !m.trim().is_empty()) {
            (members.to_vec(), false, false)
        } else if no_caption && blank_first_member(members) {
            (members.to_vec(), true, true)
        } else {
            match self.measured_option_captions(t, pos) {
                Some((captions, blank)) => (captions.to_vec(), blank, false),
                None => return refused(),
            }
        };
        let assumed = assumed || shape.is_none();
        let member = |x: &str| {
            members
                .iter()
                .chain(shown.iter())
                .any(|m| !m.trim().is_empty() && m.trim().eq_ignore_ascii_case(x.trim()))
        };
        // The pinned word is no prefix of a member; whether BC reads a prefix as the member is not pinned. The assumed shapes
        // measure the word alone (OptionEnumTextConversion.al:958, :984, :1010).
        let lower = word.to_lowercase();
        let pinned_form = text.strip_prefix("<>") == Some(word)
            || text
                .split_once('|')
                .is_some_and(|(a, b)| b == word && member(a) && !b.contains('|'))
            || text
                .split_once("..")
                .is_some_and(|(a, b)| a == word && member(b) && !b.contains(".."));
        let measured_form = text == word || (!assumed && pinned_form);
        let measured_word = if words {
            al_builtins::filter::words_of_letters(word)
        } else {
            word.bytes().all(|b| b.is_ascii_alphabetic())
        };
        let measured = measured_form
            && measured_word
            && !members
                .iter()
                .chain(shown.iter())
                .any(|m| m.to_lowercase().starts_with(&lower))
            && self.global_language() == 1033;
        if !measured {
            return refused();
        }
        if assumed {
            assume(Assumption::OptionCaptionFilter);
        }
        let reason = format!(
            "'{word}' is not an option. The existing options are: {}",
            shown.join(",")
        );
        self.filter_error(t, pos, text, &reason)
    }

    /// `SetFilter` on field `pos`, whose parse gave `e` (`filter::OPTION_NEGATIVE` and the value); `shape`: the call is the
    /// measured Record.SetFilter shape. Only the pinned cell raises BC's error (corpus:"LT GL Filter NonMember"/TrySetFilter,
    /// corpus:"LT GL Filter NonMember"/Option_NonMember_English1033): the pinned shape, the filter text as written `-1`, an
    /// Option field whose members are all non-blank and that has no OptionCaption or OptionCaptionML, GlobalLanguage 1033. Every
    /// other number, text, caller, field and language refuses (the Danish text of 1030, corpus:"LT GL Filter NonMember"/Option_NonMember_Danish1030, is pinned and not answered).
    pub(crate) fn option_negative_error(
        &self,
        shape: Option<&super::measured_setfilter::MeasuredSetFilter>,
        t: &TableDef,
        pos: usize,
        e: &str,
    ) -> Signal {
        let value = &e[al_builtins::filter::OPTION_NEGATIVE.len()..];
        let refused = || {
            Signal::unsupported(format!(
                "SetFilter: `{value}` is not an option member (a negative number)"
            ))
        };
        let RtType::Option(members) = &t.fields[pos].ty else {
            return refused();
        };
        let measured = shape.is_some_and(|s| s.without_argument() && s.text == "-1")
            && value == "-1"
            && members.iter().all(|m| !m.trim().is_empty())
            && self.option_without_captions(t, pos)
            && self.global_language() == 1033;
        if !measured {
            return refused();
        }
        let reason = format!("'-1' is not an option. The existing options are: {}", members.join(","));
        self.filter_error(t, pos, value, &reason)
    }
}

/// Whether `members` is a blank first member and members that are not blank.
fn blank_first_member(members: &[String]) -> bool {
    members
        .split_first()
        .is_some_and(|(first, rest)| first.trim().is_empty() && rest.iter().all(|m| !m.trim().is_empty()))
}

//! The errors of an Option filter value that is no member, only in the measured shapes: a word
//! (corpus:"LT GL Filter NonMember"/Option_NonMember_English1033, corpus:"LT GL Filter NonMember"/OptionCaption_NonMember_English1033,
//! corpus:"LT GL Filter NonMember"/Option_NonMember_Danish1030,
//! entry `option_non_member_error`) and the negative number `-1` (corpus:"LT GL Filter NonMember"/Option_NonMember_English1033,
//! corpus:"LT GL Filter NonMember"/Option_NonMember_Danish1030, entry `option_negative_error`). Every other shape gives `None`.
//! Both are called by `non_member_filter.rs`, which refuses then.

use super::non_member_filter::{Form, NonMemberCall, plain};
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// `SetFilter` on the Option field `pos` with the members `members`, whose parse gave the value `word` that is no member.
    /// BC's error lists the members, or the captions of a field with an OptionCaption.
    ///
    /// Record.SetFilter in the measured shape, no blank member: a word of letters alone, after `<>`, after a member and `|`, and
    /// before `..` and a member, under 1033 (corpus:"LT GL Filter NonMember"/Option_NonMember_English1033,
    /// corpus:"LT GL Filter NonMember"/OptionCaption_NonMember_English1033) and, without OptionCaption, under 1030
    /// (corpus:"LT GL Filter NonMember"/Option_NonMember_Danish1030); under 1033 also `M9` alone on the members `M0,M1,...` ([`numbered_as_the_members`],
    /// corpus:"LT P68 Transfer Enum Opt"/OptionField_OrdinalNotAMember_AssignStoreAndFilter). A field with an OptionCaption under
    /// 1030 (corpus:"LT GL Filter NonMember"/OptionCaption_NonMember_Danish1030) stays refused: GetFilters of the same test
    /// shows the member's name there, where BC shows the caption.
    ///
    /// Assumption `option-caption-filter` (corpus PR 1861, format-evaluate/OptionEnumTextConversion.al:969, :991, :1016), under
    /// 1033: the word alone on a field with a blank first member (without OptionCaption the word may be words of letters), and
    /// through FieldRef.SetFilter without a placeholder argument.
    pub(super) fn option_non_member_error(
        &self,
        call: &NonMemberCall,
        t: &TableDef,
        pos: usize,
        members: &[String],
        word: &str,
    ) -> Option<Signal> {
        if !(call.record || call.fieldref) {
            return None;
        }
        let no_caption = self.option_without_captions(t, pos);
        // `words`: the word may be words of letters with one blank between them, as `Closed Cap` on the field without
        // OptionCaption whose first member is blank (corpus PR 1861, OptionEnumTextConversion.al:984, :991); elsewhere letters.
        let (shown, blank, words) = if no_caption && members.iter().all(|m| !m.trim().is_empty()) {
            (members.to_vec(), false, false)
        } else if no_caption && blank_first_member(members) {
            (members.to_vec(), true, true)
        } else {
            let (captions, blank) = self.measured_option_captions(t, pos)?;
            (captions.to_vec(), blank, false)
        };
        let assumed = blank || !call.record;
        let member = |x: &str| {
            members
                .iter()
                .chain(shown.iter())
                .any(|m| !m.trim().is_empty() && m.trim().eq_ignore_ascii_case(x.trim()))
        };
        let form = Form::of(call.text, word, &member)?;
        // The 1030 cells write the member as it is declared (`Alpha|Delta`, `Delta..Gamma`).
        let exact = || Form::of(call.text, word, &|x| members.iter().any(|m| m == x)).is_some();
        let form_measured = match self.global_language() {
            // The assumed shapes measure the word alone (OptionEnumTextConversion.al:958, :984, :1010).
            1033 => form == Form::Alone || !assumed,
            1030 => {
                !assumed
                    && no_caption
                    && t.fields[pos].stored
                    && exact()
                    && members.iter().all(|m| plain(m))
                    && self.measured_field(t, pos)
            }
            _ => false,
        };
        let letters = word.bytes().all(|b| b.is_ascii_alphabetic());
        let numbered = !assumed
            && t.fields[pos].stored
            && no_caption
            && form == Form::Alone
            && self.global_language() == 1033
            && numbered_as_the_members(word, members)
            && self.measured_field(t, pos);
        let word_measured = letters || numbered || words && al_builtins::filter::words_of_letters(word);
        // The pinned word is no prefix of a member; whether BC reads a prefix as the member is not pinned on an Option field.
        if !form_measured || !word_measured || super::non_member_filter::starts_a_member(word, members, &shown) {
            return None;
        }
        if assumed {
            assume(Assumption::OptionCaptionFilter);
        }
        self.not_an_option_error(t, pos, call.text, word, &shown)
    }

    /// `SetFilter` on the Option field `pos` with a negative number. Only the pinned cell raises BC's error: Record.SetFilter in
    /// the measured shape, the filter text as written `-1`, members that are all non-blank, no OptionCaption or OptionCaptionML,
    /// GlobalLanguage 1033 or 1030 (corpus:"LT GL Filter NonMember"/Option_NonMember_English1033,
    /// corpus:"LT GL Filter NonMember"/Option_NonMember_Danish1030).
    pub(super) fn option_negative_error(
        &self,
        call: &NonMemberCall,
        t: &TableDef,
        pos: usize,
        members: &[String],
    ) -> Option<Signal> {
        let measured = call.record
            && call.text == "-1"
            && members.iter().all(|m| !m.trim().is_empty())
            && self.option_without_captions(t, pos)
            && match self.global_language() {
                1033 => true,
                1030 => t.fields[pos].stored && members.iter().all(|m| plain(m)) && self.measured_field(t, pos),
                _ => false,
            };
        measured
            .then(|| self.not_an_option_error(t, pos, "-1", "-1", members))
            .flatten()
    }
}

/// Whether the members are the same letters and the numbers 0, 1, 2, ... in this order, and `word` the letters and a number
/// after the last, as `M9` on `M0,M1,M2,M3,M4,M5`
/// (corpus:"LT P68 Transfer Enum Opt"/OptionField_OrdinalNotAMember_AssignStoreAndFilter). `M1` on `M0,M2,M3`, where the number
/// is a valid ordinal, and `M9` on `Alpha,Beta` are not measured.
fn numbered_as_the_members(word: &str, members: &[String]) -> bool {
    let letters = word.trim_end_matches(|c: char| c.is_ascii_digit());
    let after_the_last = |n: usize| n >= members.len() && word == format!("{letters}{n}");
    al_builtins::filter::letters_then_digits(word)
        && members.iter().enumerate().all(|(i, m)| *m == format!("{letters}{i}"))
        && word[letters.len()..].parse().is_ok_and(after_the_last)
}

/// Whether `members` is a blank first member and members that are not blank.
fn blank_first_member(members: &[String]) -> bool {
    members
        .split_first()
        .is_some_and(|(first, rest)| first.trim().is_empty() && rest.iter().all(|m| !m.trim().is_empty()))
}

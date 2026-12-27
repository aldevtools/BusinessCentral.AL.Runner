//! The error of an Enum filter value that is no member (al-runner issue 10919), only in the measured shapes:
//!
//! | Caller | Language | Filter text |
//! |---|---|---|
//! | Record.SetFilter | 1033 | words alone, also the start of a shown member; `X*` and `*X` alone, X a part of a shown member; a word after `Member\|` and after `<>` |
//! | Record.SetFilter | 1030 | a word alone, after `Member\|` and after `<>` |
//! | Record.SetFilter | 2067 | words alone; `X*` and `*X` alone, X a part of a shown member |
//! | FieldRef.SetFilter | 1033, 2067 | words alone |
//! | Record.SetFilter on a FlowFilter field | 1033 | words alone |
//!
//! The wildcard and `@` texts of FieldRef.SetFilter are in `non_member_filter.rs` (`pattern_error`). Entry points:
//! `measured_enum_members`, `enum_non_member_error` (by `non_member_filter.rs`).

use super::non_member_filter::{Form, NonMemberCall, plain, starts_a_member};
use super::*;

impl Session {
    /// The names of the members of enum `id` and the texts the error lists for them, when the enum and the field `pos` are of
    /// the measured kind: the enum and the field belong to the table's app, no enumextension, the ordinals 0, 1, 2, ..., no
    /// blank name or caption. A member shows its caption, else its name (corpus:"LT GL Filter NonMember"/Enum_NonMember_English1033,
    /// also under 1030, corpus:"LT GL Filter NonMember"/Enum_NonMember_Danish1030); a `CaptionML` is measured under 1033 and 2067
    /// (corpus:"LT ECR Enum Readers"/ECR_FilterWordsMixed_1033, corpus:"LT ECR Enum Readers"/ECR_FilterWordsMixed_2067), and every
    /// enum measured under 2067 has one.
    pub(super) fn measured_enum_members(
        &self,
        t: &TableDef,
        pos: usize,
        id: u32,
    ) -> Option<(Vec<String>, Vec<String>)> {
        let objects = &self.engine.program.objects;
        let (table, o) = (&objects[t.object as usize], &objects[id as usize]);
        if table.app != o.app
            || self.is_flowfield(t, pos)
            || objects.enum_extended(id as usize)
            || !self.measured_field(t, pos)
        {
            return None;
        }
        self.note_enum(id);
        let by_language = self.enum_ml_captions(id, None).ok()?;
        match self.global_language() {
            1033 => {}
            1030 if by_language.is_empty() => {}
            2067 if !by_language.is_empty() => {}
            _ => return None,
        }
        let mut names = Vec::new();
        let mut shown = Vec::new();
        for (i, (ordinal, name)) in o.enum_values.iter().enumerate() {
            let caption = by_language
                .iter()
                .chain(&o.enum_captions)
                .find(|(v, _)| v == ordinal)
                .map_or(name, |(_, c)| c);
            // A value with a unit in a translation file of the app: which caption the list shows is not measured. The app of the
            // measured enums ships a da-DK and an nl-NL file without a unit for them.
            if self.has_enum_value_translation(id, name) {
                return None;
            }
            if *ordinal != i as i32 || !plain(name) || !plain(caption) {
                return None;
            }
            names.push(name.clone());
            shown.push(caption.clone());
        }
        Some((names, shown))
    }

    /// `SetFilter` on the Enum field `pos` with the members of enum `id`, whose parse gave the value `value` that is no
    /// member: BC's error in the shapes of the module's table, `None` in every other.
    ///
    /// Record, 1033: corpus:"LT GL Filter NonMember"/Enum_NonMember_English1033 (`Purple`, `Red|Purple`, `<>Purple`),
    /// corpus:"LT EFCap Filter"/SetFilter_UnknownText_Result (`Nonexistent Caption`, `Primary`),
    /// corpus:"LT Variant Time Enum"/SetFilter_EnumField_UnknownText (`Bet`, `Bet*`),
    /// corpus:"LT ECR Enum Readers"/ECR_FilterWordsStatus_1033 (`*cap`). Record, 1030:
    /// corpus:"LT GL Filter NonMember"/Enum_NonMember_Danish1030. Record, 2067:
    /// corpus:"LT ECR Enum Readers"/ECR_FilterWordsStatus_2067 (`Closed cap`, `*BE`, `Ges*`). A FlowFilter field, words alone:
    /// corpus:"LT ECR Enum Readers"/ECR_Relations_1033. FieldRef, words alone:
    /// corpus:"LT ECR Enum Readers"/ECR_FieldRefs_1033, corpus:"LT ECR Enum Readers"/ECR_FieldRefs_2067.
    pub(super) fn enum_non_member_error(
        &self,
        call: &NonMemberCall,
        t: &TableDef,
        pos: usize,
        id: u32,
        value: &str,
    ) -> Option<Signal> {
        let (names, shown) = &self.measured_enum_members(t, pos, id)?;
        let language = self.global_language();
        // Under 1030 the member before `|` is one that shows its name (`Red|Purple`); under 1033 also one with a caption
        // (`Alpha|Gamma`, corpus:"LT Variant Time Enum"/SetFilter_EnumField_UnknownText).
        let member = |x: &str| {
            let mut pairs = names.iter().zip(shown);
            pairs.any(|(n, s)| n == x && (language == 1033 || n == s))
        };
        let form = Form::of(call.text, value, &member)?;
        let letters = |x: &str| !x.is_empty() && x.bytes().all(|b| b.is_ascii_alphabetic());
        let words = al_builtins::filter::words_of_letters(value);
        let starts = starts_a_member(value, names, shown);
        let other_word = words && !starts;
        // The measured starts are written as the member is: `Primary` of `Primary Item`, `Bet` of `Beta Caption`.
        let start = words && shown.iter().any(|m| m.starts_with(value));
        // The measured stars are a part of a shown text, not a whole name: `Clo*`, `Bet*`, `*cap`.
        let part = |x: &str| letters(x) && !names.iter().chain(shown).any(|m| m == x);
        let one_star = value
            .strip_suffix('*')
            .is_some_and(|x| part(x) && shown.iter().any(|m| m.starts_with(x)))
            || value
                .strip_prefix('*')
                .is_some_and(|x| part(x) && shown.iter().any(|m| m.ends_with(x)));
        let stored = t.fields[pos].stored;
        let measured = if call.record && stored {
            match (language, form) {
                (1033, Form::Alone) => other_word || start || one_star,
                (2067, Form::Alone) => other_word || one_star,
                (1030, Form::Alone) => letters(value) && !starts,
                (1033 | 1030, Form::NotEqual | Form::AfterMember) => letters(value) && !starts,
                _ => false,
            }
        } else {
            // FieldRef.SetFilter on a stored field, or a FlowFilter field. The 2067 cell of a FlowFilter
            // (corpus:"LT ECR Enum Readers"/ECR_Relations_2067) stays refused: its test also reads a Dutch TableRelation error,
            // which this runner words in English.
            let caller =
                call.plain_fieldref && stored && matches!(language, 1033 | 2067) || call.record && language == 1033;
            caller && form == Form::Alone && other_word
        };
        measured
            .then(|| self.not_an_option_error(t, pos, call.text, value, shown))
            .flatten()
    }
}

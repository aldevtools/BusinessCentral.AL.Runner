//! A text given to `FieldRef.Validate` of an Option or Enum field, or to `FieldRef.Value :=` of an Enum field: a text that
//! names a member (its name or caption, in any case, also the blank caption) raises the Evaluate error of an Option, and the
//! text `-1` into an Option field through Validate is that ordinal, both under language 1033, the language the tests set
//! nothing else in (corpus:"LT OT Validate Tests"/ValidateText_OptionField). The cells [`pinned`] leaves out rest on assumption
//! `fieldref-option-text`. Every other text and language keeps main's path.
//!
//! Entry point: `fieldref_option_text`.

use crate::Session;
use crate::records::option_caption_filter::BlankMember;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

impl Session {
    /// What the text `s` gives in the field at `pos` (`validate`: `FieldRef.Validate`, else `FieldRef.Value :=`); `None` for
    /// a shape the probe does not measure. `FieldRef.Value :=` of a text into an Option field keeps its pinned path
    /// (`fieldref_value_into`).
    pub(crate) fn fieldref_option_text(
        &self,
        t: &TableDef,
        pos: usize,
        s: &str,
        validate: bool,
    ) -> Result<Option<Result<Value, Signal>>, Signal> {
        let ty = &t.fields[pos].ty;
        let option = matches!(ty, RtType::Option(_));
        // The tests run under language 1033 only (they call no GlobalLanguage): in any other language main's path stays.
        let measured_language = al_builtins::format::FormatCtx::language(self) == 1033;
        if !(measured_language && (matches!(ty, RtType::Enum(_)) || (option && validate))) {
            return Ok(None);
        }
        // `-1` through Validate is the ordinal -1 (corpus:"LT OT Validate Tests"/ValidateText_OptionField `negative`), measured there on
        // a field with captions and a blank first member.
        if let RtType::Option(m) = ty
            && s == "-1"
        {
            if !self.captioned_with_blank_first(t, pos) {
                assume(Assumption::FieldrefOptionText);
            }
            return Ok(Some(Ok(Value::Option(-1, m.clone()))));
        }
        // The measured texts are letters and blanks: member names, captions, `Nonsense`, ` `; a text of other characters keeps
        // main's path.
        if s.is_empty() || !s.bytes().all(|b| b.is_ascii_alphabetic() || b == b' ') {
            return Ok(None);
        }
        if self.text_names_member(t, pos, s)? != Some(true) {
            return Ok(None);
        }
        if !self.pinned(t, pos, s)? {
            assume(Assumption::FieldrefOptionText);
        }
        let from28 = al_builtins::assumptions::inherited_in(
            self.engine.target.as_ref(),
            al_version::member_text_into_option_evaluate_error(self.engine.target.as_ref()),
        );
        Ok(al_builtins::fieldref_variant_cells::text_evaluate_error(s, ty, from28).map(Err))
    }

    /// Whether the corpus pins the error of `s`, a text that names a member: on an Option field with captions and a blank first
    /// member in any case and also blank (corpus:"LT OT Validate Tests"/ValidateText_OptionField), on an Option field without captions and with a blank first
    /// member and on an Enum field without a blank value the name or caption as written, not blank (corpus:"LT OT Validate Tests"/ValidateText_OptionFieldNoCaption, corpus:"LT OT Validate Tests"/ValidateText_EnumField,
    /// corpus:"LT OT Validate Tests"/AssignText_OptionAndEnumField).
    fn pinned(&self, t: &TableDef, pos: usize, s: &str) -> Result<bool, Signal> {
        if let RtType::Option(members) = &t.fields[pos].ty {
            if !self.option_without_captions(t, pos) {
                return Ok(self.captioned_with_blank_first(t, pos));
            }
            if BlankMember::of(members) != BlankMember::First {
                return Ok(false);
            }
        }
        let Some((_, members)) = self.members_of_field(t, pos)? else {
            return Ok(false);
        };
        let blank = |x: &str| x.trim().is_empty();
        let enum_with_blank = matches!(t.fields[pos].ty, RtType::Enum(_))
            && members.iter().any(|(_, name, caption)| blank(name) || blank(caption));
        let as_written = members.iter().any(|(_, name, caption)| name == s || caption == s);
        Ok(as_written && !blank(s) && !enum_with_blank)
    }

    /// Whether the field is the captioned one of the tests: an OptionCaption that differs from the members, and a blank first member.
    fn captioned_with_blank_first(&self, t: &TableDef, pos: usize) -> bool {
        matches!(self.measured_option_captions(t, pos), Some((_, BlankMember::First)))
    }

    /// Whether the text `s` names a member of the Option or Enum field at `pos` by its name or caption, in any case; `None` when
    /// the field's members are not known.
    pub(crate) fn text_names_member(&self, t: &TableDef, pos: usize, s: &str) -> Result<Option<bool>, Signal> {
        Ok(self.members_of_field(t, pos)?.map(|(_, members)| {
            members
                .iter()
                .any(|(_, name, caption)| name.eq_ignore_ascii_case(s) || caption.eq_ignore_ascii_case(s))
        }))
    }
}

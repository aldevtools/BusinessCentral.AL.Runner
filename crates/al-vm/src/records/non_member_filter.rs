//! `SetFilter` on an Option or Enum field with a value that is no member: which call and which filter text it is, and the
//! refusal of every shape `option_filter_error.rs` and `enum_filter_error.rs` do not answer.
//!
//! Entry points: `at_member_check`, `NonMemberCall::of` and `non_member_filter_error` (by the SetFilter arm of
//! `records/op_inner.rs`).

use super::*;
use al_builtins::filter::{ENUM_NOT_MEMBER, OPTION_NEGATIVE, OPTION_NOT_MEMBER};

/// Who called SetFilter, with which filter text.
pub(super) struct NonMemberCall<'a> {
    /// Record.SetFilter in the measured shape without a placeholder argument (`MeasuredSetFilter`).
    pub(super) record: bool,
    /// FieldRef.SetFilter without a placeholder argument, on any record.
    pub(super) fieldref: bool,
    /// `fieldref`, on a record that is not temporary, in filter group 0: the FieldRef calls of
    /// corpus:"LT FRM Probe"/Cell and corpus:"LT ECR Enum Readers"/FieldRefs.
    pub(super) plain_fieldref: bool,
    /// The filter text as written.
    pub(super) text: &'a str,
}

impl<'a> NonMemberCall<'a> {
    pub(super) fn of(
        shape: Option<&super::measured_setfilter::MeasuredSetFilter>,
        fieldref: bool,
        rec: &Rec,
        text: &'a str,
    ) -> Self {
        let r = rec.borrow();
        NonMemberCall {
            record: shape.is_some_and(|s| s.without_argument()),
            fieldref,
            plain_fieldref: fieldref && !r.temporary && r.filter_group == 0,
            text,
        }
    }
}

/// Where the value that is no member stands in the filter text.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Form {
    /// The whole text.
    Alone,
    /// `<>` and the value.
    NotEqual,
    /// A member, `|` and the value.
    AfterMember,
    /// The value, `..` and a member.
    BeforeMember,
}

impl Form {
    /// The form of `text` around `value`; `member` says whether a term names a member. `None` for every other text.
    pub(super) fn of(text: &str, value: &str, member: &dyn Fn(&str) -> bool) -> Option<Self> {
        if text == value {
            Some(Form::Alone)
        } else if text.strip_prefix("<>") == Some(value) {
            Some(Form::NotEqual)
        } else if text
            .split_once('|')
            .is_some_and(|(a, b)| b == value && member(a) && !b.contains('|'))
        {
            Some(Form::AfterMember)
        } else if text
            .split_once("..")
            .is_some_and(|(a, b)| a == value && member(b) && !b.contains(".."))
        {
            Some(Form::BeforeMember)
        } else {
            None
        }
    }
}

/// Whether `text` is letters, digits and single blanks inside, as every name and caption a measured error prints. How BC prints
/// an apostrophe, a quote or another character of a caption in the error is not measured.
pub(super) fn plain(text: &str) -> bool {
    !text.is_empty()
        && text
            .split(' ')
            .all(|w| !w.is_empty() && w.bytes().all(|b| b.is_ascii_alphanumeric()))
}

/// Whether `word` is the start of a member's name or of its shown text, in any case.
pub(super) fn starts_a_member(word: &str, names: &[String], shown: &[String]) -> bool {
    let word = word.to_lowercase();
    names.iter().chain(shown).any(|m| m.to_lowercase().starts_with(&word))
}

/// The value of a wildcard or `@` text on an Option or Enum field whose members are `names`: `*`, `?`, `<>*`, and a member's
/// name with `@` before it or `*` at one end (corpus:"LT FRM Scalar Tests"/Filter_Opt_Wild,
/// corpus:"LT FRM Scalar Tests"/Filter_Enum_Wild). BC reads each as a value, not as a pattern. `None` for every other text.
fn pattern_value<'a>(text: &'a str, names: &[String]) -> Option<&'a str> {
    // A name of letters: another character or a blank in it is not measured.
    let named =
        |x: Option<&str>| x.is_some_and(|x| names.iter().any(|n| n == x) && x.bytes().all(|b| b.is_ascii_alphabetic()));
    match text {
        "*" | "?" => Some(text),
        "<>*" => Some("*"),
        _ => (named(text.strip_prefix('@')) || named(text.strip_prefix('*')) || named(text.strip_suffix('*')))
            .then_some(text),
    }
}

impl Session {
    /// `SetFilter` on the Option or Enum field `pos`, whose parse gave `e`: BC's error in the measured shapes, else the refusal.
    pub(super) fn non_member_filter_error(&self, call: &NonMemberCall, t: &TableDef, pos: usize, e: &str) -> Signal {
        let answer = match &t.fields[pos].ty {
            RtType::Option(members) => {
                if let Some(word) = e.strip_prefix(OPTION_NOT_MEMBER) {
                    self.option_non_member_error(call, t, pos, members, word)
                } else if e.starts_with(OPTION_NEGATIVE) {
                    self.option_negative_error(call, t, pos, members)
                } else {
                    None
                }
            }
            RtType::Enum(id) => e
                .strip_prefix(ENUM_NOT_MEMBER)
                .and_then(|value| self.enum_non_member_error(call, t, pos, *id, value)),
            _ => None,
        };
        answer
            .or_else(|| self.pattern_error(call, t, pos))
            .unwrap_or_else(|| Signal::unsupported(format!("SetFilter: {}", refused_text(e))))
    }

    /// FieldRef.SetFilter of `@` and a member's name: the parser reads it as the member, BC raises
    /// (corpus:"LT FRM Scalar Tests"/Filter_Enum_Wild `at.Enum`, corpus:"LT FRM Scalar Tests"/Filter_Opt_Wild `at.Opt`).
    pub(super) fn at_member_check(
        &self,
        fieldref: bool,
        rec: &Rec,
        text: &str,
        t: &TableDef,
        pos: usize,
    ) -> Result<(), Signal> {
        if !(fieldref && text.starts_with('@')) {
            return Ok(());
        }
        self.pattern_error(&NonMemberCall::of(None, fieldref, rec, text), t, pos)
            .map_or(Ok(()), Err)
    }

    /// FieldRef.SetFilter with a wildcard or `@` text ([`pattern_value`]) on a stored Option or Enum field whose members show
    /// their names, GlobalLanguage 1033.
    fn pattern_error(&self, call: &NonMemberCall, t: &TableDef, pos: usize) -> Option<Signal> {
        if !(call.plain_fieldref && t.fields[pos].stored && self.global_language() == 1033) {
            return None;
        }
        let names = match &t.fields[pos].ty {
            RtType::Option(members)
                if members.iter().all(|m| plain(m))
                    && self.option_without_captions(t, pos)
                    && self.measured_field(t, pos) =>
            {
                members.to_vec()
            }
            RtType::Enum(id) => {
                let (names, shown) = self.measured_enum_members(t, pos, *id)?;
                (names == shown).then_some(names)?
            }
            _ => return None,
        };
        let value = pattern_value(call.text, &names)?;
        self.not_an_option_error(t, pos, call.text, value, &names)
    }

    /// Whether field `pos` is of the kind the measured cells use. The table is an ordinary table of an app and declares the
    /// field itself; no tableextension sets the `Caption` of the field or of the table; neither has a `CaptionML`, a
    /// `CaptionClass` or a unit in a translation file of the language in force. The error names the field by its name (every
    /// cell) and the table by its name or, under 1033, by its `Caption` (corpus:"LT RfT Field Filters"/SetFilter_Errors). Both
    /// are [`plain`] texts.
    pub(super) fn measured_field(&self, t: &TableDef, pos: usize) -> bool {
        let program = &self.engine.program;
        let object = &program.objects[t.object as usize];
        let own_field =
            object.table.as_ref().and_then(|x| x.fields.get(pos)).is_some_and(|f| {
                !f.caption_modified && f.declared_in.is_none_or(|by| by as usize == t.object as usize)
            });
        // The lowering gives the caption of a tableextension to a table without one, so the extensions are asked.
        let extension_caption = crate::table_facts::extensions_of(program, t.object as usize)
            .iter()
            .any(|&e| {
                let own = &program.objects[e].properties;
                own.iter()
                    .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"))
            });
        let table = &object.properties;
        let declares = |name: &str| {
            self.field_property(t, pos, name).is_some() || table.iter().any(|(k, _)| k.eq_ignore_ascii_case(name))
        };
        let (field, caption) = (&t.fields[pos].name, self.source_caption(t));
        own_field
            && !extension_caption
            && !declares("CaptionML")
            && !declares("CaptionClass")
            && !declares("TableType")
            && object.id.is_some_and(|id| id < 2_000_000_000)
            && plain(field)
            && plain(&caption)
            && self.field_caption(t, pos) == *field
            && (self.global_language() == 1033 || !declares("Caption") && caption == t.name)
            && !self.has_name_translation(t, pos)
    }
}

/// The refusal text of the parse error `e`.
fn refused_text(e: &str) -> String {
    if let Some(v) = e.strip_prefix(OPTION_NOT_MEMBER) {
        format!("`{v}` is not an option member")
    } else if let Some(v) = e.strip_prefix(OPTION_NEGATIVE) {
        format!("`{v}` is not an option member (a negative number)")
    } else if let Some(v) = e.strip_prefix(ENUM_NOT_MEMBER) {
        format!("`{v}` is not a member of the enum")
    } else {
        e.to_string()
    }
}

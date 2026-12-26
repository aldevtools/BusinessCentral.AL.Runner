//! The key text of `Evaluate(RecordId, '<table>: <key>')`: its split into values (`split_key_text`, every place), and the
//! reader of the pinned key layouts for Evaluate into a RecordId variable, by table name and by number (codeunits "ERK Empty
//! Values A", "ERK Empty Values B", "ERK Key Errors", "ERK Value Forms", "ERK Value Forms AssertError", "ERK Format 9 Empty
//! Values" and "ERK Format 9 Key Errors" of the corpus). Entry points: `split_key_text`, `Session::measured_key_values`,
//! `Session::measured_key_text`.

use crate::Session;
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

/// A key text split at its commas outside double quotes.
pub(crate) enum KeyText {
    /// Each value with whether it was quoted (a quoted value may hold `""` for a quote).
    Parts(Vec<(String, bool)>),
    /// A quote that is not closed.
    Unclosed,
    /// Characters after a closing quote.
    AfterQuote,
}

/// Splits the key text `k` (corpus:"LT EVR Tests"/Evaluate_WrongNumberOfValues,
/// RoundTrip_KeyValueWithComma). A quote inside a value that does not start with one is a character (`A"B` reads `A"B`,
/// corpus:"ERK Key Errors"/RecordId_Quote_2).
pub(crate) fn split_key_text(k: &str) -> KeyText {
    let mut parts = Vec::new();
    let mut rest = k;
    loop {
        if let Some(q) = rest.strip_prefix('"') {
            let mut value = String::new();
            let mut chars = q.char_indices();
            let tail = loop {
                match chars.next() {
                    Some((_, '"')) => match chars.clone().next() {
                        Some((_, '"')) => {
                            chars.next();
                            value.push('"');
                        }
                        Some((i, _)) => break &q[i..],
                        None => break "",
                    },
                    Some((_, c)) => value.push(c),
                    None => return KeyText::Unclosed,
                }
            };
            parts.push((value, true));
            match tail.strip_prefix(',') {
                Some(more) => rest = more,
                None if tail.is_empty() => break,
                None => return KeyText::AfterQuote,
            }
        } else {
            match rest.split_once(',') {
                Some((v, more)) => {
                    parts.push((v.to_string(), false));
                    rest = more;
                }
                None => {
                    parts.push((rest.to_string(), false));
                    break;
                }
            }
        }
    }
    KeyText::Parts(parts)
}

/// The kind of a key field in the measured layouts, by the type of the field.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Kind {
    Code,
    Text,
    Integer,
    BigInteger,
    Decimal,
    Option,
    Enum,
    Boolean,
    Date,
    Time,
    DateTime,
    Guid,
}

fn kind(ty: &RtType) -> Option<Kind> {
    Some(match ty {
        RtType::Code(_) => Kind::Code,
        RtType::Text(_) => Kind::Text,
        RtType::Integer => Kind::Integer,
        RtType::BigInteger => Kind::BigInteger,
        RtType::Decimal => Kind::Decimal,
        RtType::Option(_) => Kind::Option,
        RtType::Enum(_) => Kind::Enum,
        RtType::Boolean => Kind::Boolean,
        RtType::Date => Kind::Date,
        RtType::Time => Kind::Time,
        RtType::DateTime => Kind::DateTime,
        RtType::Guid => Kind::Guid,
        _ => return None,
    })
}

/// The pinned primary keys of three and four fields: corpus:"ERK Empty Values B"/RecordId_EmptyValues_CCI,
/// corpus:"ERK Empty Values B"/RecordId_EmptyValues_ICC,
/// corpus:"ERK Empty Values B"/RecordId_EmptyValues_CIC,
/// corpus:"ERK Empty Values B"/RecordId_EmptyValues_CICI_ByNumber,
/// corpus:"ERK Empty Values B"/RecordId_EmptyValues_ICIC_ByNumber,
/// corpus:"ERK Empty Values B"/RecordId_EmptyValues_DOGC_ByNumber (a Date, an Option, a Guid and a Code field) and
/// corpus:"ERK Value Forms"/RecordId_ValueForms_IntegerIntegerCode.
const MEASURED_LONG_KEYS: [&[Kind]; 7] = {
    use Kind::*;
    [
        &[Code, Code, Integer],
        &[Integer, Code, Code],
        &[Code, Integer, Code],
        &[Code, Integer, Code, Integer],
        &[Integer, Code, Integer, Code],
        &[Date, Option, Guid, Code],
        &[Integer, Integer, Code],
    ]
};

/// Whether `kinds` is a pinned primary key: one field of any of the twelve kinds
/// (corpus:"ERK Empty Values A"/RecordId_EmptyValues_Code and the test of each other kind
/// there), two fields of which one is a Code field and the other of any kind, after it
/// (corpus:"ERK Empty Values B"/RecordId_EmptyValues_CodeText and its neighbors) or before it
/// (corpus:"ERK Empty Values A"/RecordId_EmptyValues_TextCode and its neighbors), two Integer fields
/// (corpus:"ERK Value Forms"/RecordId_ValueForms_IntegerInteger), or one of [`MEASURED_LONG_KEYS`].
fn measured_layout(kinds: &[Kind]) -> bool {
    match kinds {
        [_] => true,
        [Kind::Code, _] | [_, Kind::Code] | [Kind::Integer, Kind::Integer] => true,
        _ => MEASURED_LONG_KEYS.contains(&kinds),
    }
}

/// How an Option key field is declared, among the pinned declarations.
#[derive(Clone, Copy, PartialEq, Eq)]
enum OptionShape {
    /// No blank member, no OptionCaption, no OptionCaptionML (`OptionMembers = Alpha,Beta` only,
    /// corpus:"ERK Value Forms"/RecordId_ValueForms_Option_One).
    Plain,
    /// An OptionCaption or an OptionCaptionML, not both, and no blank member
    /// (corpus:"ERK Value Forms"/RecordId_ValueForms_OptionCaption,
    /// corpus:"ERK Value Forms"/RecordId_ValueForms_OptionCaptionML).
    Captions,
    /// The first member blank and no other, no OptionCaption, no OptionCaptionML
    /// (`OptionMembers = " ",Alpha,Beta`, corpus:"ERK Value Forms"/RecordId_ValueForms_OptionBlank).
    BlankFirst,
}

impl Session {
    /// The shape of the Option field at `p` with `members`; `None` for a declaration no corpus test pins.
    fn option_shape(&self, t: &TableDef, p: usize, members: &[String]) -> Option<OptionShape> {
        let caption = self.field_property(t, p, "OptionCaption").is_some();
        let caption_ml = self.field_property(t, p, "OptionCaptionML").is_some();
        let blanks: Vec<usize> = (members.iter().enumerate())
            .filter(|(_, m)| m.trim().is_empty())
            .map(|(i, _)| i)
            .collect();
        match (blanks.as_slice(), caption, caption_ml) {
            ([], false, false) => Some(OptionShape::Plain),
            ([], true, false) | ([], false, true) => Some(OptionShape::Captions),
            ([0], false, false) => Some(OptionShape::BlankFirst),
            _ => None,
        }
    }

    /// The kinds of `t`'s primary key fields when the layout is measured and each Option field is declared as in the corpus:
    /// [`OptionShape::Plain`] in any measured layout, the other shapes as the only key field (the corpus has
    /// them in one-field keys only); `None` otherwise.
    fn measured_kinds(&self, t: &TableDef) -> Option<Vec<Kind>> {
        let mut kinds = Vec::new();
        for &p in &t.keys[0] {
            let ty = &t.fields[p].ty;
            if let RtType::Option(members) = ty {
                match self.option_shape(t, p, members)? {
                    OptionShape::Plain => {}
                    OptionShape::Captions | OptionShape::BlankFirst if t.keys[0].len() == 1 => {}
                    OptionShape::Captions | OptionShape::BlankFirst => return None,
                }
            }
            kinds.push(kind(ty)?);
        }
        measured_layout(&kinds).then_some(kinds)
    }

    /// Whether the one key field of `t` is an Option field whose first member is blank ([`OptionShape::BlankFirst`]).
    fn blank_first_option_key(&self, t: &TableDef) -> bool {
        match t.keys[0].as_slice() {
            [p] => matches!(&t.fields[*p].ty, RtType::Option(members)
                if self.option_shape(t, *p, members) == Some(OptionShape::BlankFirst)),
            _ => false,
        }
    }

    /// Whether `measured_key_values` reads the key text `k` of table `t` with format number `number`: number 0 or 9
    /// (codeunits "ERK Format 9 Empty Values" and "ERK Format 9 Key Errors" pin 9 on every key text; no other number is
    /// pinned), a pinned layout, and no value that is not quoted has blanks around it (not pinned), but for a key text of
    /// blanks only of a one-field Option key whose first member is blank
    /// (corpus:"ERK Value Forms"/RecordId_ValueForms_OptionBlank `num  `, `name  `).
    pub(crate) fn measured_key_text(&self, t: &TableDef, k: &str, number: i64) -> bool {
        (number == 0 || number == 9)
            && self.measured_kinds(t).is_some()
            && match split_key_text(k) {
                KeyText::Parts(parts) => {
                    parts.iter().all(|(v, quoted)| *quoted || v.trim() == v.as_str())
                        || (k.trim().is_empty() && self.blank_first_option_key(t))
                }
                KeyText::Unclosed | KeyText::AfterQuote => true,
            }
    }

    /// The key values of `k` for Evaluate into a RecordId variable, when `measured_key_text` holds (the caller checks it):
    /// - a quote not closed and characters after a closing quote: `Ok(None)`, the RecordID error
    ///   (corpus:"ERK Key Errors"/RecordId_Quote_1 to `_9`,
    ///   corpus:"ERK Key Errors"/RecordId_UnclosedQuote_Number_AssertError,
    ///   corpus:"ERK Key Errors"/RecordId_UnclosedQuote_Name_AssertError);
    /// - a key text of blanks only (a one-field Option key whose first member is blank): no key values, as an empty key text
    ///   (corpus:"ERK Value Forms"/RecordId_ValueForms_OptionBlank `num  `);
    /// - one trailing empty value that is not quoted is dropped (`A,5,` reads `A,5`,
    ///   corpus:"ERK Empty Values B"/RecordId_EmptyValues_CodeInteger);
    ///   then more values than fields: `Ok(None)` (corpus:"ERK Key Errors"/RecordId_RejectedKey_30);
    /// - each value as `measured_parts` reads it; an error is the caller's to turn into the last error when the result is
    ///   used, and is raised as a statement (corpus:"ERK Key Errors"/RecordId_RejectedKey_1 to `_30`;
    ///   corpus:"ERK Value Forms AssertError"/RecordId_AssertError_Integer_One and its neighbors).
    pub(crate) fn measured_key_values(
        &mut self,
        t: &TableDef,
        k: &str,
        number: i64,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let Some(kinds) = self.measured_kinds(t) else {
            return Err(Signal::unsupported(
                "Evaluate into a RecordId of a key layout that is not pinned",
            ));
        };
        match split_key_text(k) {
            KeyText::Unclosed | KeyText::AfterQuote => Ok(None),
            KeyText::Parts(_) if k.trim().is_empty() => Ok(Some(Vec::new())),
            KeyText::Parts(mut parts) => {
                if parts.len() > 1 && parts.last().is_some_and(|(v, quoted)| !quoted && v.is_empty()) {
                    parts.pop();
                }
                self.measured_parts(t, &kinds, &parts, number)
            }
        }
    }

    /// The key values of `parts` (the trailing empty value dropped) for `measured_key_values`
    /// (codeunit "ERK Value Forms", corpus:"ERK Value Forms"/RecordId_ValueForms_Integer_One and the test of
    /// each other kind; format number 9 in its `xml` column and in the "ERK Format 9" codeunits):
    /// - more values than fields: `Ok(None)`;
    /// - a key of a Code and a Text field: the pinned reader of that key (corpus:"LT Y68 Small Tests"/Q5_Evaluate_RecordId_CodeAndText_Forms, corpus:"LT Y68 Small Tests"/Q5_Format_RecordId_CodeAndText_Rows, corpus:"LT Y68 Small Tests"/AddKey, corpus:"LT Y68 Small Tests"/Rows);
    /// - an empty value (not quoted, `""`, or `" "` but for a Text field) of a Code, Text, Date, Time or DateTime field is the
    ///   empty value of its type, a Text `" "` keeps its blank
    ///   (corpus:"ERK Empty Values A"/RecordId_EmptyValues_Text);
    /// - an Option field reads its value with `option_key_part` (measured): a member name in any case, a caption, an ordinal
    ///   (corpus:"ERK Value Forms"/RecordId_ValueForms_Option_One, `_Option_Before`, `_Option_After`,
    ///   corpus:"ERK Value Forms"/RecordId_ValueForms_OptionCaption,
    ///   corpus:"ERK Value Forms"/RecordId_ValueForms_OptionCaptionML);
    /// - a Boolean field reads an empty value as the empty text: `" "` fails with `The value "" can't be evaluated into type
    ///   Boolean.` (corpus:"ERK Value Forms"/RecordId_ValueForms_Boolean_One, `_Boolean_Before`, `_Boolean_After`);
    /// - every other value is read as Evaluate reads its field's type with `number`, and a value that is none fails with that
    ///   type's error, the value as written in it (`The value " " can't be evaluated into type Integer.`; Guid
    ///   InvalidGuidFormat; Enum InvalidOptionString).
    fn measured_parts(
        &mut self,
        t: &TableDef,
        kinds: &[Kind],
        parts: &[(String, bool)],
        number: i64,
    ) -> Result<Option<Vec<Value>>, Signal> {
        if parts.len() > kinds.len() {
            return Ok(None);
        }
        if let Some(key) = crate::recordid_code_text::code_text_key(t, parts) {
            return Ok(key);
        }
        let mut key = Vec::new();
        for ((v, _), (&p, &kind)) in parts.iter().zip(t.keys[0].iter().zip(kinds)) {
            let ty = &t.fields[p].ty;
            let empty = match kind {
                Kind::Text => v.is_empty(),
                _ => v.trim().is_empty(),
            };
            if empty && matches!(kind, Kind::Code | Kind::Text | Kind::Date | Kind::Time | Kind::DateTime) {
                key.push(Value::default_for(ty));
                continue;
            }
            if let RtType::Option(members) = ty {
                key.push(self.option_key_part(t, p, members, v, true)?);
                continue;
            }
            let v = match kind {
                Kind::Boolean if empty => "",
                _ => v.as_str(),
            };
            let used = std::mem::replace(&mut self.ret_used, false);
            let r = al_builtins::evaluate::evaluate_key_part(self, ty, v, number);
            self.ret_used = used;
            key.push(r?);
        }
        Ok(Some(key))
    }
}

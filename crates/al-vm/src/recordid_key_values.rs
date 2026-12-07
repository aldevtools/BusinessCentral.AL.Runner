//! The key text of `Evaluate(RecordId, '<table>: <key>')`: its split into values (`split_key_text`, every place), and the
//! reader of the key layouts corpus PR 1877 measures for Evaluate into a RecordId variable, by table name and by number
//! (assumption `evaluate-record-id-key-values`; format-evaluate/EvaluateRecordIdEmptyKeyValues.al,
//! EvaluateRecordIdKeyErrors.al). Entry points: `split_key_text`, `Session::measured_key_values`,
//! `Session::measured_key_text`.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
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
/// EvaluateRecordIdKeyErrors.al:567).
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

/// Who reads a key text of `Evaluate(RecordId, ...)`: any place but a RecordId variable, or a RecordId variable whose table the
/// text names by name or by table number (al-vm `refs.rs` `evaluate_record_id_text`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum KeyReader {
    Place,
    VariableByName,
    VariableByNumber,
}

/// The answer main gave for a key text whose answer is `r` on the path of `reader`. By table number main answered a refused
/// key text false, clean (`refs.rs` `evaluate_record_id_text` maps a `Signal::Unsupported` there to `Ok(None)`); by name
/// the refusal is main's answer.
fn main_answer(reader: KeyReader, r: Result<Option<Vec<Value>>, Signal>) -> Result<Option<Vec<Value>>, Signal> {
    match (reader, r) {
        (KeyReader::VariableByNumber, Err(Signal::Unsupported(..))) => Ok(None),
        (_, r) => r,
    }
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

/// The primary keys of three and four fields corpus PR 1877 measures (EvaluateRecordIdEmptyKeyValues.al:1761 CCI, :1817
/// ICC, :1873 CIC, :1929 CICI, :2029 ICIC, :2129 DOGC: a Date, an Option, a Guid and a Code field; EvaluateRecordIdValueForms.al:
/// 1891 Integer-Integer-Code).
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

/// Whether `kinds` is a primary key corpus PR 1877 measures: one field of any of the twelve kinds (EvaluateRecordIdEmptyKeyValues.al:
/// 508-860), two fields of which one is a Code field and the other of any kind, before or after it (:860-1272, :1313-1761),
/// two Integer fields (EvaluateRecordIdValueForms.al:1850), or one of [`MEASURED_LONG_KEYS`].
fn measured_layout(kinds: &[Kind]) -> bool {
    match kinds {
        [_] => true,
        [Kind::Code, _] | [_, Kind::Code] | [Kind::Integer, Kind::Integer] => true,
        _ => MEASURED_LONG_KEYS.contains(&kinds),
    }
}

/// How an Option key field is declared, among the declarations corpus PR 1877 measures.
#[derive(Clone, Copy, PartialEq, Eq)]
enum OptionShape {
    /// No blank member, no OptionCaption, no OptionCaptionML (EvaluateRecordIdEmptyKeyValues.al:74, :188, :310, :460:
    /// `OptionMembers = Alpha,Beta` only).
    Plain,
    /// An OptionCaption or an OptionCaptionML, not both, and no blank member (EvaluateRecordIdValueForms.al:15 table 92056,
    /// :25 table 92057).
    Captions,
    /// The first member blank and no other, no OptionCaption, no OptionCaptionML (EvaluateRecordIdValueForms.al:35 table
    /// 92058: `OptionMembers = " ",Alpha,Beta`).
    BlankFirst,
}

impl Session {
    /// The shape of the Option field at `p` with `members`; `None` for a declaration no probe measures.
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

    /// The kinds of `t`'s primary key fields when the layout is measured and each Option field is declared as the probe's:
    /// [`OptionShape::Plain`] in any measured layout, the other shapes as the only key field (EvaluateRecordIdValueForms.al:
    /// 1717-1849 measures them in one-field keys only); `None` otherwise.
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
    /// (EvaluateRecordIdFormat9.al measures 9 on every key text of the probe; no other number is measured), a measured
    /// layout, and no value that is not quoted has blanks around it (no probe measures one), but for a key text of blanks
    /// only of a one-field Option key whose first member is blank (EvaluateRecordIdValueForms.al:1809 `num  `, `name  `).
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
    /// - a quote not closed and characters after a closing quote: `Ok(None)`, the RecordID error (EvaluateRecordIdKeyErrors.al:
    ///   551-679, :695 by number, :714 by name);
    /// - a key text of blanks only (a one-field Option key whose first member is blank): no key values, as an empty key text
    ///   (EvaluateRecordIdValueForms.al:1809 `num  `);
    /// - one trailing empty value that is not quoted is dropped (`A,5,` reads `A,5`, EvaluateRecordIdEmptyKeyValues.al:1349);
    ///   then more values than fields: `Ok(None)` (EvaluateRecordIdKeyErrors.al:535);
    /// - each value as `measured_parts` reads it; an error is the caller's to turn into the last error when the result is
    ///   used, and is raised as a statement (EvaluateRecordIdKeyErrors.al:71-535; codeunit 92062 "ERK Value Forms
    ///   AssertError").
    ///
    /// The assumption flags only an answer that differs from main's (`main_answer`): main gave every other one. An error where
    /// main also rejected the text flags its readers only (`AlError::read_hits`).
    pub(crate) fn measured_key_values(
        &mut self,
        t: &TableDef,
        k: &str,
        number: i64,
        reader: KeyReader,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let Some(kinds) = self.measured_kinds(t) else {
            return Err(Signal::unsupported(
                "Evaluate into a RecordId of a key layout corpus PR 1877 does not measure",
            ));
        };
        let r = match split_key_text(k) {
            KeyText::Unclosed | KeyText::AfterQuote => Ok(None),
            KeyText::Parts(_) if k.trim().is_empty() => Ok(Some(Vec::new())),
            KeyText::Parts(mut parts) => {
                if parts.len() > 1 && parts.last().is_some_and(|(v, quoted)| !quoted && v.is_empty()) {
                    parts.pop();
                }
                self.measured_parts(t, &kinds, &parts, number)
            }
        };
        let r = main_answer(reader, r);
        let place = main_answer(reader, self.place_key_values(t, k, number));
        if same_answer(&r, &place) {
            return r;
        }
        match (r, place) {
            // Main rejected the text too (false, or raised as a statement): only a reader of the error sees the new answer.
            (Err(Signal::Error(mut e)), Ok(None) | Err(Signal::Error(_))) => {
                e.read_hits = e.read_hits.with(Assumption::EvaluateRecordIdKeyValues);
                Err(Signal::Error(e))
            }
            (r, _) => {
                assume(Assumption::EvaluateRecordIdKeyValues);
                r
            }
        }
    }

    /// The key values of `parts` (the trailing empty value dropped) for `measured_key_values`
    /// (EvaluateRecordIdValueForms.al:145-1935, the same with format number 9 in its `xml` column; EvaluateRecordIdFormat9.al):
    /// - more values than fields: `Ok(None)`;
    /// - a key of a Code and a Text field: the pinned reader of that key (corpus:"LT Y68 Small Tests"/Q5_Evaluate_RecordId_CodeAndText_Forms, corpus:"LT Y68 Small Tests"/Q5_Format_RecordId_CodeAndText_Rows, corpus:"LT Y68 Small Tests"/AddKey, corpus:"LT Y68 Small Tests"/Rows);
    /// - an empty value (not quoted, `""`, or `" "` but for a Text field) of a Code, Text, Date, Time or DateTime field is the
    ///   empty value of its type, a Text `" "` keeps its blank (EvaluateRecordIdEmptyKeyValues.al:536);
    /// - an Option field reads its value with `option_key_part` (measured): a member name in any case, a caption, an ordinal
    ///   (EvaluateRecordIdKeyErrors.al:215-263; EvaluateRecordIdValueForms.al:628-766, :1717-1849);
    /// - a Boolean field reads an empty value as the empty text: `" "` fails with `The value "" can't be evaluated into type
    ///   Boolean.` (EvaluateRecordIdValueForms.al:904-1040);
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

/// Whether the answer `r` of a measured key text is main's answer `place` (`main_answer` of `Session::place_key_values`,
/// pinned by the citations of `evaluate_record_key`): the same key values, both no key, or the same error. Only another
/// answer (a refusal of main included) is the assumption's and flagged.
fn same_answer(r: &Result<Option<Vec<Value>>, Signal>, place: &Result<Option<Vec<Value>>, Signal>) -> bool {
    match (r, place) {
        (Ok(Some(a)), Ok(Some(b))) => a.len() == b.len() && a.iter().zip(b).all(|(x, y)| x.identical(y)),
        (Ok(None), Ok(None)) => true,
        (Err(Signal::Error(a)), Err(Signal::Error(b))) => a == b,
        _ => false,
    }
}

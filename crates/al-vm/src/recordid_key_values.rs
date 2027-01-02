//! The key text of `Evaluate(RecordId, '<table>: <key>')`: its split into values (`split_key_text`, every place), and the
//! reader of the pinned key layouts for Evaluate into a RecordId variable, by table name and by number (codeunits "ERK Empty
//! Values A", "ERK Empty Values B", "ERK Key Errors", "ERK Value Forms", "ERK Value Forms AssertError", "ERK Format 9 Empty
//! Values" and "ERK Format 9 Key Errors" of the corpus). Blanks around a value that is not quoted, and the layouts of
//! [`ASSUMED_KEYS`], run through assumption `evaluate-record-id-key-layouts` where main's rules
//! (`Session::evaluate_record_key`) answer otherwise. Entry points: `split_key_text`, `Session::measured_key_text`,
//! `Session::variable_key_values`, `mark_rejection`.

use crate::Session;
use al_builtins::assumptions::{Assumption, HitBits, add_hit_bits, assume, with_marks_apart};
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{RtType, Value};
use al_builtins::value_codec::same_stored;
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
    split(k, false)
}

/// A blank Evaluate drops around a key value: a space or a tab (corpus PR NEWPR, the `Blanks` and `Tabs` tests). Another
/// white space character is not measured.
pub(crate) const BLANKS: [char; 2] = [' ', '\t'];

/// `split_key_text`; `trim`: [`BLANKS`] around a value are dropped, outside its quotes only, and a value of blanks alone counts
/// as quoted: it stands for a value as `""` does (`A, ` and `A,` differ, corpus PR NEWPR, the `Blanks` tests).
fn split(k: &str, trim: bool) -> KeyText {
    let outer = |v: &'_ str| -> usize {
        if trim {
            v.len() - v.trim_start_matches(BLANKS).len()
        } else {
            0
        }
    };
    let mut parts = Vec::new();
    let mut rest = k;
    loop {
        let raw = rest;
        rest = &rest[outer(rest)..];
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
            let tail = &tail[outer(tail)..];
            parts.push((value, true));
            match tail.strip_prefix(',') {
                Some(more) => rest = more,
                None if tail.is_empty() => break,
                None => return KeyText::AfterQuote,
            }
        } else {
            let (v, more) = match rest.split_once(',') {
                Some((v, more)) => (v, Some(more)),
                None => (rest, None),
            };
            let v = if trim { v.trim_end_matches(BLANKS) } else { v };
            let only_blanks = v.is_empty() && rest.len() != raw.len();
            parts.push((v.to_string(), only_blanks));
            match more {
                Some(more) => rest = more,
                None => break,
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

/// The primary keys besides those of `measured_layout` that corpus PR NEWPR measures: EvaluateRecordIdKeyErrors.al
/// (RecordId_IntegerText_BothValues, RecordId_TextInteger_BothValues, RecordId_ThreeCodes_AllValues and their neighbors) and
/// EvaluateRecordIdValueForms.al (the `_Values`, `_EmptyValues`, `_Rejected` and `_Blanks` test of each other one).
const ASSUMED_KEYS: [&[Kind]; 13] = {
    use Kind::*;
    [
        &[Integer, Text],
        &[Text, Integer],
        &[Code, Code, Code],
        &[Enum, Code, Integer],
        &[Option, Code, Integer],
        &[Integer, Integer, Integer],
        &[Guid, Integer],
        &[Option, Integer],
        &[Enum, Integer],
        &[Code, Code, Code, Integer],
        &[Text, Text],
        &[Integer, Date],
        &[Integer, Integer, Text],
    ]
};

/// What the answer of `measured_key_values` rests on.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Evidence {
    /// Pinned corpus tests.
    Pinned,
    /// Assumption `evaluate-record-id-key-layouts`.
    Assumed,
}

/// The place whose key text is read.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum KeyPlace {
    /// Evaluate into a RecordId variable of a text that names the table.
    VariableByName,
    /// Evaluate into a RecordId variable of a text with the table's number.
    VariableByNumber,
    /// A filter text, a FieldRef.
    Other,
}

/// The entry whose answer is the error `e` of a rejected key text, where main rejects the text too: each reader of the error
/// marks it, and a test that reads only the rejection keeps main's clean result.
pub(crate) fn mark_rejection(e: &mut AlError) {
    e.read_hits = e.read_hits | HitBits::EMPTY.with(Assumption::EvaluateRecordIdKeyLayouts);
}

/// Whether main's rules and the measured ones give the same key values, or the same error.
fn same_answer(main: &Result<Option<Vec<Value>>, Signal>, measured: &Result<Option<Vec<Value>>, Signal>) -> bool {
    match (main, measured) {
        (Ok(None), Ok(None)) => true,
        (Ok(Some(a)), Ok(Some(b))) => a.len() == b.len() && a.iter().zip(b).all(|(a, b)| same_stored(a, b)),
        (Err(Signal::Error(a)), Err(Signal::Error(b))) => a.code == b.code && a.message == b.message,
        _ => false,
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
    fn measured_kinds(&self, t: &TableDef) -> Option<(Vec<Kind>, Evidence)> {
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
        let evidence = match kinds.as_slice() {
            k if measured_layout(k) => Evidence::Pinned,
            k if ASSUMED_KEYS.contains(&k) => Evidence::Assumed,
            _ => return None,
        };
        Some((kinds, evidence))
    }

    /// Whether the Option key field at `p` is declared with its members only ([`OptionShape::Plain`]); true for another type.
    pub(crate) fn plain_option(&self, t: &TableDef, p: usize) -> bool {
        match &t.fields[p].ty {
            RtType::Option(members) => self.option_shape(t, p, members) == Some(OptionShape::Plain),
            _ => true,
        }
    }

    fn plain_options(&self, t: &TableDef) -> bool {
        t.keys[0].iter().all(|&p| self.plain_option(t, p))
    }

    /// Whether the one key field of `t` is an Option field whose first member is blank ([`OptionShape::BlankFirst`]).
    fn blank_first_option_key(&self, t: &TableDef) -> bool {
        match t.keys[0].as_slice() {
            [p] => matches!(&t.fields[*p].ty, RtType::Option(members)
                if self.option_shape(t, *p, members) == Some(OptionShape::BlankFirst)),
            _ => false,
        }
    }

    /// What the reading of the key text `k` of table `t` with format number `number` by `measured_key_values` rests on, `None`
    /// where nothing measures it. Number 0 or 9 (codeunits "ERK Format 9 Empty Values" and "ERK Format 9 Key Errors" pin 9 on
    /// every key text; no other number is measured). Pinned: a pinned layout, and no blanks around a value that is not quoted,
    /// but for a key text of blanks only of a one-field Option key whose first member is blank
    /// (corpus:"ERK Value Forms"/RecordId_ValueForms_OptionBlank `num  `, `name  `). Assumed: such blanks, and the layouts of
    /// [`ASSUMED_KEYS`], and a key text of blanks only for a one-field key. Blanks only for a longer key are not measured.
    pub(crate) fn measured_key_text(&self, t: &TableDef, k: &str, number: i64) -> Option<Evidence> {
        if number != 0 && number != 9 {
            return None;
        }
        let (kinds, layout) = self.measured_kinds(t)?;
        if k.trim().is_empty() {
            if self.blank_first_option_key(t) {
                return Some(Evidence::Pinned);
            }
            // Blanks alone read as an empty key text (a Code key: corpus:"LT N582 RecordId Text"/N582_Evaluate_RecordId_BlanksAroundCodeKey;
            // each other kind and tabs: RecordId_Blanks_Integer_More, RecordId_Tabs_Integer and their neighbors, corpus PR NEWPR,
            // one-field keys).
            return match kinds.as_slice() {
                [Kind::Code] if k.chars().all(|c| c == ' ') => Some(Evidence::Pinned),
                [_] if k.chars().all(|c| BLANKS.contains(&c)) && self.plain_options(t) => Some(Evidence::Assumed),
                _ => None,
            };
        }
        let outer_blanks = match split_key_text(k) {
            KeyText::Parts(parts) => parts.iter().any(|(v, quoted)| !quoted && v.trim() != v.as_str()),
            // `A, "5` and `"A" ,5` split here at the blank; `split` without the blanks reads them.
            KeyText::Unclosed | KeyText::AfterQuote if !self.plain_options(t) => return Some(layout),
            KeyText::Unclosed | KeyText::AfterQuote => !matches!(
                (split_key_text(k), split(k, true)),
                (KeyText::Unclosed, KeyText::Unclosed) | (KeyText::AfterQuote, KeyText::AfterQuote)
            ),
        };
        // No test measures blanks around the value of an Option field with a caption or a blank member.
        if outer_blanks && !self.plain_options(t) {
            return None;
        }
        // Another white space character than those of `BLANKS` around a value is not measured.
        if let KeyText::Parts(parts) = split(k, true)
            && parts.iter().any(|(v, quoted)| !quoted && v.trim() != v.as_str())
        {
            return None;
        }
        Some(if outer_blanks { Evidence::Assumed } else { layout })
    }

    /// The key values of `k` for Evaluate into a RecordId variable, where `evidence` is what `measured_key_text` gives. An
    /// assumed text keeps main's answer, unmarked, where main's rules (`main`) give the same; where both reject it, only the
    /// error is the assumption's ([`mark_rejection`]). By number main's rules reject every key text
    /// they refuse or fail on, with the RecordID error (`refs.rs` `evaluate_record_id_text`).
    pub(crate) fn variable_key_values(
        &mut self,
        (t, k, number): (&TableDef, &str, i64),
        evidence: Evidence,
        place: KeyPlace,
        main: impl FnOnce(&mut Self) -> Result<Option<Vec<Value>>, Signal>,
    ) -> Result<Option<Vec<Value>>, Signal> {
        // A quote not closed and characters after a closing quote are rejected in the pinned layouts, whatever the blanks.
        let pinned_layout = matches!(self.measured_kinds(t), Some((_, Evidence::Pinned)));
        let rejected = pinned_layout && !matches!(split_key_text(k), KeyText::Parts(_));
        match (evidence, rejected) {
            (Evidence::Pinned, true) => return Ok(None),
            (Evidence::Pinned, false) => return self.measured_key_values(t, k, number),
            (Evidence::Assumed, _) => {}
        }
        let (main, marks) = with_marks_apart(|| {
            if rejected {
                return Ok(None);
            }
            match main(self) {
                Err(Signal::Error(_) | Signal::Unsupported(_)) if place == KeyPlace::VariableByNumber => Ok(None),
                answer => answer,
            }
        });
        let (measured, value_marks) = with_marks_apart(|| self.measured_key_values(t, k, number));
        // Where the measured reader refuses a value, main's answer stays.
        if same_answer(&main, &measured) || matches!(measured, Err(Signal::Unsupported(_))) {
            add_hit_bits(marks);
            return main;
        }
        add_hit_bits(value_marks);
        match measured {
            Err(Signal::Error(mut e)) if matches!(main, Ok(None) | Err(Signal::Error(_))) => {
                mark_rejection(&mut e);
                Err(Signal::Error(e))
            }
            other => {
                assume(Assumption::EvaluateRecordIdKeyLayouts);
                other
            }
        }
    }

    /// The key values of `k`, when `measured_key_text` gives an evidence (the caller checks it). Blanks around a value are
    /// dropped outside its quotes, so that blanks alone are an empty value (corpus PR NEWPR, the `Blanks` tests), but not the
    /// trailing one that is dropped: `A, ` of a Code and an Integer field fails.
    /// - a quote not closed and characters after a closing quote: `Ok(None)`, the RecordID error
    ///   (corpus:"ERK Key Errors"/RecordId_Quote_1 to `_9`,
    ///   corpus:"ERK Key Errors"/RecordId_UnclosedQuote_Number_AssertError,
    ///   corpus:"ERK Key Errors"/RecordId_UnclosedQuote_Name_AssertError);
    /// - a key text of blanks only: no key values, as an empty key text (an Option key whose first member is blank:
    ///   corpus:"ERK Value Forms"/RecordId_ValueForms_OptionBlank `num  `; any other one-field key: corpus PR NEWPR);
    /// - one trailing empty value that is not quoted is dropped (`A,5,` reads `A,5`,
    ///   corpus:"ERK Empty Values B"/RecordId_EmptyValues_CodeInteger);
    ///   then more values than fields: `Ok(None)` (corpus:"ERK Key Errors"/RecordId_RejectedKey_30);
    /// - each value as `measured_parts` reads it; an error is the caller's to turn into the last error when the result is
    ///   used, and is raised as a statement (corpus:"ERK Key Errors"/RecordId_RejectedKey_1 to `_30`;
    ///   corpus:"ERK Value Forms AssertError"/RecordId_AssertError_Integer_One and its neighbors).
    fn measured_key_values(&mut self, t: &TableDef, k: &str, number: i64) -> Result<Option<Vec<Value>>, Signal> {
        let Some((kinds, _)) = self.measured_kinds(t) else {
            return Err(Signal::unsupported(
                "Evaluate into a RecordId of a key layout that is not pinned",
            ));
        };
        match split(k, true) {
            KeyText::Unclosed | KeyText::AfterQuote => Ok(None),
            KeyText::Parts(_) if k.trim().is_empty() => Ok(Some(Vec::new())),
            KeyText::Parts(mut parts) => {
                if parts.len() > 1 && k.ends_with(',') {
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
            let v = if kind == Kind::Boolean && empty { "" } else { v.as_str() };
            key.push(self.measured_key_value(ty, kind, v, number)?);
        }
        Ok(Some(key))
    }

    /// The value `v` of a key field of type `ty`, as Evaluate reads it. Where that rejects or refuses a value with [`BLANKS`]
    /// around it (it was quoted, `split` drops the others), BC reads it without them, and a rejected Code or Boolean value is
    /// named without them (the `Blanks` and `Tabs` tests, corpus PR NEWPR: `" true "` with format number 9, a tab beside an
    /// Integer, Date or Guid). A Text value keeps them.
    fn measured_key_value(&mut self, ty: &RtType, kind: Kind, v: &str, number: i64) -> Result<Value, Signal> {
        let used = std::mem::replace(&mut self.ret_used, false);
        let written = al_builtins::evaluate::evaluate_key_part(self, ty, v, number);
        let bare = v.trim_matches(BLANKS);
        let value = match written {
            Err(written) if bare != v && kind != Kind::Text => {
                match (
                    al_builtins::evaluate::evaluate_key_part(self, ty, bare, number),
                    written,
                ) {
                    (Ok(value), _) => {
                        assume(Assumption::EvaluateRecordIdKeyLayouts);
                        Ok(value)
                    }
                    (Err(Signal::Error(mut e)), written) if matches!(kind, Kind::Code | Kind::Boolean) => {
                        if matches!(written, Signal::Error(_)) {
                            mark_rejection(&mut e);
                        } else {
                            assume(Assumption::EvaluateRecordIdKeyLayouts);
                        }
                        Err(Signal::Error(e))
                    }
                    (Err(_), written) => Err(written),
                }
            }
            written => written,
        };
        self.ret_used = used;
        value
    }
}

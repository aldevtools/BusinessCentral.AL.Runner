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

/// Splits the key text `k` (format-evaluate/EvaluateRecordIdComposite.al:Evaluate_WrongNumberOfValues,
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
/// ICC, :1873 CIC, :1929 CICI, :2029 ICIC, :2129 DOGC: a Date, an Option, a Guid and a Code field).
const MEASURED_LONG_KEYS: [&[Kind]; 6] = {
    use Kind::*;
    [
        &[Code, Code, Integer],
        &[Integer, Code, Code],
        &[Code, Integer, Code],
        &[Code, Integer, Code, Integer],
        &[Integer, Code, Integer, Code],
        &[Date, Option, Guid, Code],
    ]
};

/// Whether `kinds` is a primary key corpus PR 1877 measures: one field of any of the twelve kinds (EvaluateRecordIdEmptyKeyValues.al:
/// 508-860), two fields of which one is a Code field and the other of any kind, before or after it (:860-1272, :1313-1761),
/// or one of [`MEASURED_LONG_KEYS`].
fn measured_layout(kinds: &[Kind]) -> bool {
    match kinds {
        [_] => true,
        [Kind::Code, _] | [_, Kind::Code] => true,
        _ => MEASURED_LONG_KEYS.contains(&kinds),
    }
}

impl Session {
    /// The kinds of `t`'s primary key fields when the layout is measured and each Option field is as the probe's: no blank
    /// member, and neither OptionCaption nor OptionCaptionML (EvaluateRecordIdEmptyKeyValues.al:74, :188, :310, :460:
    /// `OptionMembers = Alpha,Beta` only); `None` otherwise.
    fn measured_kinds(&self, t: &TableDef) -> Option<Vec<Kind>> {
        let mut kinds = Vec::new();
        for &p in &t.keys[0] {
            let ty = &t.fields[p].ty;
            if let RtType::Option(members) = ty {
                if members.iter().any(|m| m.trim().is_empty()) || !self.option_without_captions(t, p) {
                    return None;
                }
            }
            kinds.push(kind(ty)?);
        }
        measured_layout(&kinds).then_some(kinds)
    }

    /// Whether `measured_key_values` reads the key text `k` of table `t`: a measured layout, and no value that is not quoted
    /// has blanks around it (no probe measures one).
    pub(crate) fn measured_key_text(&self, t: &TableDef, k: &str) -> bool {
        self.measured_kinds(t).is_some()
            && match split_key_text(k) {
                KeyText::Parts(parts) => parts.iter().all(|(v, quoted)| *quoted || v.trim() == v.as_str()),
                KeyText::Unclosed | KeyText::AfterQuote => true,
            }
    }

    /// The key values of `k` for Evaluate into a RecordId variable, when `measured_key_text` holds (the caller checks it):
    /// - a quote not closed and characters after a closing quote: `Ok(None)`, the RecordID error (EvaluateRecordIdKeyErrors.al:
    ///   551-679, :695 by number, :714 by name);
    /// - one trailing empty value that is not quoted is dropped (`A,5,` reads `A,5`, EvaluateRecordIdEmptyKeyValues.al:1349);
    ///   then more values than fields: `Ok(None)` (EvaluateRecordIdKeyErrors.al:535);
    /// - an empty value (not quoted, `""`, or `" "` but for a Text field) of a Code, Text, Date, Time or DateTime field is the
    ///   empty value of its type (`""` for a Text field, `" "` keeps its blank: :536); of an Integer, BigInteger, Decimal,
    ///   Option, Enum, Boolean or Guid field Evaluate fails (:564-860, :896, :1349 `A,""`), its last error and its statement
    ///   form not measured: main's error where main's reader fails too, else with the result used false with a last error no
    ///   reader may read, as a statement refused;
    /// - another value raises the error of its field's type, which the caller turns into the last error when the result is
    ///   used (EvaluateRecordIdKeyErrors.al:71-535): an Option field reads a member name in any case and an ordinal
    ///   (`evaluate_option_key_part`, :215-263), a Boolean field reads `1` and `true` as Yes (:343, :359).
    ///
    /// The assumption flags only an answer that differs from `place_key_values` (`same_answer`): main gave every other one. An
    /// error where main also rejected the text flags its readers only (`AlError::read_hits`).
    pub(crate) fn measured_key_values(
        &mut self,
        t: &TableDef,
        k: &str,
        number: i64,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let Some(kinds) = self.measured_kinds(t) else {
            return Err(Signal::unsupported(
                "Evaluate into a RecordId of a key layout corpus PR 1877 does not measure",
            ));
        };
        let mut parts = match split_key_text(k) {
            KeyText::Parts(parts) => parts,
            KeyText::Unclosed | KeyText::AfterQuote => {
                assume(Assumption::EvaluateRecordIdKeyValues);
                return Ok(None);
            }
        };
        if parts.len() > 1 && parts.last().is_some_and(|(v, quoted)| !quoted && v.is_empty()) {
            parts.pop();
        }
        let place = self.place_key_values(t, k, number);
        let Some(r) = self.measured_parts(t, &kinds, &parts, number) else {
            match place {
                Err(Signal::Error(_)) => return place,
                // Main's false (or main's raise) too; every reader of the last error this gives refuses.
                Ok(None) => {}
                _ => assume(Assumption::EvaluateRecordIdKeyValues),
            }
            return self.unmeasured_empty_value();
        };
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

    /// The failure of an empty value of a number, Option, Enum, Boolean or Guid field where main's reader does not fail: with
    /// the result used false with a last error no reader may read, as a statement refused (neither measured).
    fn unmeasured_empty_value(&self) -> Result<Option<Vec<Value>>, Signal> {
        if self.ret_used {
            return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error_for(
                "evaluate-record-id-key-values: the last error of an empty key value",
            ))));
        }
        Err(Signal::unsupported(
            "Evaluate into a RecordId of an empty key value of a number, Option, Enum, Boolean or Guid field as a statement (not measured)",
        ))
    }

    /// The key values of `parts` (the trailing empty value dropped) for `measured_key_values`; `None` for an empty value of a
    /// number, Option, Enum, Boolean or Guid field (Evaluate fails, how it fails is not measured).
    fn measured_parts(
        &mut self,
        t: &TableDef,
        kinds: &[Kind],
        parts: &[(String, bool)],
        number: i64,
    ) -> Option<Result<Option<Vec<Value>>, Signal>> {
        if parts.len() > kinds.len() {
            return Some(Ok(None));
        }
        // A Code and a Text field: the pinned reader of that key (errors/Y68Small.al:65-180).
        if let Some(key) = crate::recordid_code_text::code_text_key(t, parts) {
            return Some(Ok(key));
        }
        let mut key = Vec::new();
        for ((v, _), (&p, &kind)) in parts.iter().zip(t.keys[0].iter().zip(kinds)) {
            let ty = &t.fields[p].ty;
            let empty = match kind {
                Kind::Text => v.is_empty(),
                _ => v.trim().is_empty(),
            };
            if empty {
                match kind {
                    Kind::Code | Kind::Text | Kind::Date | Kind::Time | Kind::DateTime => {
                        key.push(Value::default_for(ty));
                        continue;
                    }
                    _ => return None,
                }
            }
            if let RtType::Option(members) = ty {
                match self.evaluate_option_key_part(t, p, members, v) {
                    Ok(x) => key.push(x),
                    Err(e) => return Some(Err(e)),
                }
                continue;
            }
            let used = std::mem::replace(&mut self.ret_used, false);
            let r = al_builtins::evaluate::evaluate_key_part(self, ty, v, number);
            self.ret_used = used;
            match r {
                Ok(x) => key.push(x),
                Err(e) => return Some(Err(e)),
            }
        }
        Some(Ok(Some(key)))
    }
}

/// Whether the answer `r` of a measured key text is the one every other place gives for it (`Session::place_key_values`,
/// pinned by the citations of `evaluate_record_key`): the same key values, both no key, or the same error. Only another
/// answer (a refusal of that path included) is the assumption's and flagged.
fn same_answer(r: &Result<Option<Vec<Value>>, Signal>, place: &Result<Option<Vec<Value>>, Signal>) -> bool {
    match (r, place) {
        (Ok(Some(a)), Ok(Some(b))) => a.len() == b.len() && a.iter().zip(b).all(|(x, y)| x.identical(y)),
        (Ok(None), Ok(None)) => true,
        (Err(Signal::Error(a)), Err(Signal::Error(b))) => a == b,
        _ => false,
    }
}

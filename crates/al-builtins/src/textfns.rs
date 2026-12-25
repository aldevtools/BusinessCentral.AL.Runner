//! Text functions and methods, TextBuilder and BigText.
//!
//! Positions are 1-based and count UTF-16 code units, like AL. Every behaviour
//! cites the corpus test that pins it (corpus:"Test String Method Contracts",
//! corpus:"Test Text Extended", corpus:"Test Text Operations", corpus:"Test Text Processing Contracts",
//! corpus:"Test TextBuilder", corpus:"Test BigText"); cases outside the pinned ones, and every
//! error whose text is not pinned, raise `Signal::Unsupported`.
//!
//! Entry points: `secret_or_text`, `native_for`.

use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, raise, text_of, unsupported};
use crate::signature::Signature;
use crate::value::{LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

type NResult = Result<Value, Signal>;

fn u16s(s: &str) -> Vec<u16> {
    s.encode_utf16().collect()
}

/// The text of `u`, or a refusal naming `op` when `u` holds half of a surrogate pair. Real BC keeps the half in the text
/// (corpus:"LT CR Text Leads"/Utf16_SurrogatePairs, corpus:"LT TextIdx Assign"/TextIndex_CharacterValues); this runtime
/// cannot hold it until ADR-068 is built, and U+FFFD in its place would be a guessed value (hard rule 4).
fn from_u16(u: &[u16], op: &str) -> Result<String, Signal> {
    String::from_utf16(u)
        .map_err(|_| Signal::unsupported(format!("{op} that ends up with half of a surrogate pair (not pinned)")))
}

/// `Text.Substring` and `Text.Remove` through a pair keep the half (ADR-068); the corpus reads the length of the result
/// (corpus:"LT TxA Index 1"/Index_Unicode, `'😀a'.Substring(1, 1)` has length 1, `.Remove(1, 1)` length 2).
/// A reader that is not audited refuses on the half (ADR-068 item 3).
fn from_u16_length_pinned(u: &[u16]) -> crate::text::Txt {
    crate::text::Txt::from_units(u)
}

/// `h` with every `old` replaced by `new`, left to right, matches not overlapping, unit by unit.
fn replace_units(h: &[u16], old: &[u16], new: &[u16]) -> Vec<u16> {
    let mut out = Vec::with_capacity(h.len());
    let mut i = 0;
    while i < h.len() {
        if h[i..].starts_with(old) {
            out.extend_from_slice(new);
            i += old.len();
        } else {
            out.push(h[i]);
            i += 1;
        }
    }
    out
}

fn text(a: &[Value], i: usize) -> Result<crate::text::Txt, Signal> {
    // An unknown value (`Value::Unknown`) is refused with the reason it holds.
    if let Some(why) = a.get(i).and_then(Value::unknown) {
        return unsupported(why);
    }
    a.get(i)
        .and_then(text_of)
        .ok_or_else(|| Signal::unsupported(format!("text argument {i} of type {}", a.get(i).describe())))
}

/// A Text argument that may be a Guid: the Guid's upper-case text form, as in an assignment. Pinned for the functions that
/// call this (corpus:"LT Guid As Text Argument"/Guid_AsTextArgument_MoreStringFunctions, Guid_AsTextArgument_MoreStringFunctions: DelStr,
/// PadStr, ConvertStr, IncStr, SelectStr, InsStr, DelChr, Contains, IndexOf, StartsWith, Replace; and
/// corpus:"LT Y70 Probes"/GuidAsText_OtherFunctions, GuidAsText_OtherFunctions: EndsWith, LastIndexOf, Split, TrimStart, TrimEnd,
/// IndexOfAny). Other text functions keep refusing a Guid.
fn text_or_guid(a: &[Value], i: usize) -> Result<crate::text::Txt, Signal> {
    if let Some(Value::Guid(g)) = a.get(i) {
        return Ok(crate::format::format_guid(g).into());
    }
    text(a, i)
}

/// The receiver of a text method: a shared handle, no copy of the text.
fn recv_text(r: &Option<&mut Value>) -> Result<crate::text::Txt, Signal> {
    match r.as_deref().and_then(text_of) {
        Some(s) => Ok(s),
        None => match r.as_deref().and_then(Value::unknown) {
            Some(why) => unsupported(why),
            None => unsupported("Text method on something that is not text"),
        },
    }
}

fn int(a: &[Value], i: usize) -> Result<i64, Signal> {
    match a.get(i) {
        Some(Value::Integer(n)) => Ok(i64::from(*n)),
        Some(Value::BigInteger(n)) => Ok(*n),
        Some(Value::Byte(n)) => Ok(i64::from(*n)),
        // An Option converts to its ordinal (`SelectStr(Target, Text)` with an Option parameter in Base Application's
        // Calculate Standard Cost); the same conversion as `I := OptionValue` (ops::convert).
        // (corpus:"LT P98 OptCopyStr", corpus:"LT P98 OptPadStr", corpus:"LT P98 OptSelectStr")
        Some(Value::Option(o, _)) => Ok(i64::from(*o)),
        other => unsupported(format!("integer argument {i} of type {}", other.describe())),
    }
}

/// An Integer argument of PadStr, CopyStr, DelStr, InsStr or SelectStr: an Integer as `int` takes it, or a Decimal
/// (`decimal_as_int`).
pub(crate) fn int_or_decimal(a: &[Value], i: usize) -> Result<i64, Signal> {
    match a.get(i) {
        Some(Value::Decimal(d)) => decimal_as_int(d),
        _ => int(a, i),
    }
}

/// A Decimal where one of these text functions takes an Integer: a whole value is that Integer, a fraction raises
/// ConversionCast with the value as written (text/text-methods/
/// PadStr.Codeunit.al:122-235, CopyStr, DelStr, InsStr and SelectStr `*Decimal*` tests).
/// A whole value beyond the Integer range is not pinned.
pub(crate) fn decimal_as_int(d: &rust_decimal::Decimal) -> Result<i64, Signal> {
    if !d.fract().is_zero() {
        return raise(
            format!("Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value {d} to System.Int32."),
            "ConversionCast",
        );
    }
    match i32::try_from(d.trunc().mantissa() / 10i128.pow(d.trunc().scale())) {
        Ok(n) => Ok(i64::from(n)),
        Err(_) => unsupported(format!(
            "a whole Decimal {d} beyond the Integer range as a text function argument (not pinned)"
        )),
    }
}

/// Index of `needle` in `hay` at or after `from` (0-based), by UTF-16 code units.
fn find(hay: &[u16], needle: &[u16], from: usize) -> Option<usize> {
    if from > hay.len() || needle.is_empty() {
        return None;
    }
    hay[from..]
        .windows(needle.len())
        .position(|w| w == needle)
        .map(|p| p + from)
}

// ------------------------------------------------------ searching

fn contains(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Contains,
        crate::marked_text::At::Receiver,
        contains,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let (s, sub) = (recv_text(&r)?, text_or_guid(a, 0)?);
    // An empty text is found (corpus:"Probe Format Eval Text"/Text_EmptyArguments_ContainsStartsEndsAreTrueIndexOfIsOne).
    Ok(Value::Boolean(s.contains(sub.as_str())))
}

fn starts_with(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::StartsWith,
        crate::marked_text::At::Receiver,
        starts_with,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let (s, sub) = (recv_text(&r)?, text_or_guid(a, 0)?);
    // corpus:"Probe Format Eval Text"/Text_EmptyArguments_ContainsStartsEndsAreTrueIndexOfIsOne.
    Ok(Value::Boolean(s.starts_with(sub.as_str())))
}

fn ends_with(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (s, sub) = (recv_text(&r)?, text_or_guid(a, 0)?);
    // corpus:"Probe Format Eval Text"/Text_EmptyArguments_ContainsStartsEndsAreTrueIndexOfIsOne.
    Ok(Value::Boolean(s.ends_with(sub.as_str())))
}

/// The .NET argument errors of the string methods (corpus:"PA Text Date Format"/Text_SubstringBounds,
/// Text_IndexOfAndTextBuilderEdges).
fn out_of_range(msg: &str) -> Signal {
    crate::native::raise::<()>(msg.to_string(), "ArgumentOutOfRange").unwrap_err()
}

fn start_error(name: &str, v: i64) -> Signal {
    out_of_range(&format!(
        "{name} ('{v}') must be a non-negative value. (Parameter '{name}')\\Actual value was {v}."
    ))
}

/// An AL range error (`OutsidePermittedRange`), numbers grouped like the platform does.
fn permitted(name: &str, n: usize, cur: i64, lo: &str, hi: &str) -> Signal {
    let g = |v: i64| {
        let d = v.unsigned_abs().to_string();
        let mut o = String::new();
        for (i, c) in d.chars().enumerate() {
            if i > 0 && (d.len() - i) % 3 == 0 {
                o.push(',');
            }
            o.push(c);
        }
        if v < 0 { format!("-{o}") } else { o }
    };
    raise::<()>(
        format!(
            "The value of {name} parameter {n} is outside of the permitted range. The current value is: {}. The permitted range is: from {lo} to {hi}.",
            g(cur)
        ),
        "OutsidePermittedRange",
    )
    .unwrap_err()
}

const INT_MAX: &str = "2,147,483,647";

/// The first place `needle` (not empty) lies in `hay`. Skips to each occurrence of the first byte and compares from there: the
/// texts a program searches are short, and the set-up of the general text search cost more than the search (the needle is
/// ASCII, so a byte match is a character match).
fn find_ascii(hay: &[u8], needle: &[u8]) -> Option<usize> {
    let (first, rest) = needle.split_first()?;
    let last = hay.len().checked_sub(needle.len())?;
    let mut i = 0;
    while i <= last {
        i += hay[i..=last].iter().position(|b| b == first)?;
        if hay[i + 1..i + needle.len()] == *rest {
            return Some(i);
        }
        i += 1;
    }
    None
}

/// 1-based, 0 when absent (corpus:"Test Text Extended" TextIndexOf_*).
fn index_of(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Find,
        crate::marked_text::At::Receiver,
        index_of,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let (st, sb) = (recv_text(&r)?, text_or_guid(a, 0)?);
    // Text of ASCII only is searched where it lies, with no copy of it (the length and the flag are cached).
    if st.is_ascii() && sb.is_ascii() {
        let from = if a.len() > 1 {
            let n = int(a, 1)?;
            if n < 1 || n as usize > st.len() + 1 {
                return Err(out_of_range(
                    "Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'startIndex')",
                ));
            }
            n as usize - 1
        } else {
            0
        };
        if sb.is_empty() {
            return Ok(Value::Integer(from as i32 + 1));
        }
        return Ok(Value::Integer(
            find_ascii(&st.as_bytes()[from..], sb.as_bytes()).map_or(0, |p| (p + from) as i32 + 1),
        ));
    }
    // Unit by unit, so a lone half is searched as itself (ADR-068; the corpus's Probe Observer searches every observed
    // text, corpus:"Probe Observer"/ReplaceBetween, on the values of corpus:"LT TextIdx Assign"/TextIndex_CharacterValues).
    let (s, sub) = (st.units(), sb.units());
    let from = if a.len() > 1 {
        let n = int(a, 1)?;
        // A start outside 1 to the length plus one raises (corpus:"PA Text Date Format"/Text_IndexOfAndTextBuilderEdges).
        if n < 1 || n as usize > s.len() + 1 {
            return Err(out_of_range(
                "Index was out of range. Must be non-negative and less than or equal to the size of the collection. (Parameter 'startIndex')",
            ));
        }
        n as usize - 1
    } else {
        0
    };
    // The empty text is found at the start (corpus:"Probe Format Eval Text"/Text_EmptyArguments_ContainsStartsEndsAreTrueIndexOfIsOne: IndexOf('') = 1),
    // at the start index with one (Text_IndexOfAndTextBuilderEdges).
    if sub.is_empty() {
        return Ok(Value::Integer(from as i32 + 1));
    }
    Ok(Value::Integer(find(&s, &sub, from).map_or(0, |p| p as i32 + 1)))
}

/// `LastIndexOf(Value [, StartIndex])`. The empty text is found one past the end
/// (`'hello'.LastIndexOf('') = 6`); with a 1-based start index the match lies within the first
/// `StartIndex` characters (`'hello'.LastIndexOf('l', 3) = 3`), both in
/// corpus:"Probe Format Eval Text"/Text_EmptyArguments_ContainsStartsEndsAreTrueIndexOfIsOne.
fn last_index_of(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (st, sb) = (recv_text(&r)?, text_or_guid(a, 0)?);
    // A start index is valid from 1 to one past the end (corpus
    // corpus:"LT TxA Search 1"/LastIndexOf_StartIndex: 10 of 9 characters is
    // allowed, 0, -1 and 100 are not; corpus:"LT PnA Text Functions"/LastIndexOf_Cases).
    // The empty text is found one past the start index (`'abcabcabc'.LastIndexOf('', 5) = 6`).
    let ascii = st.is_ascii() && sb.is_ascii();
    let len = if ascii { st.len() } else { u16s(&st).len() };
    // On an empty text a start index of 0 or 1 finds nothing, and the empty text at 1
    // (corpus:"LT TxA Search 1"/LastIndexOf_StartIndex_Empty: `E.LastIndexOf('', 1) = 1`, `('a', 1) = 0`, `('a', 0) = 0`,
    // no error), and `E.LastIndexOf('', 0)` is 1 too (corpus:"LT TxA Search 1"/PW_LastIndexOf_EmptyValue_StartZero).
    if len == 0 && a.len() > 1 && matches!(int(a, 1)?, 0 | 1) {
        return Ok(Value::Integer(if sb.is_empty() { 1 } else { 0 }));
    }
    let start = if a.len() > 1 {
        let n = int(a, 1)?;
        if n < 1 || n as usize > len + 1 {
            return Err(out_of_range(
                "Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'startIndex')",
            ));
        }
        n as usize
    } else {
        len + 1
    };
    // With a start index the empty text is found one past it, but never past the end: `'hello'.LastIndexOf('', 5)` and `('', 6)`
    // are both 6 (corpus:"LT TxA Search 1"/PW_LastIndexOf_EmptyValue_StartZero).
    if sb.is_empty() {
        return Ok(Value::Integer(
            if a.len() > 1 { (start + 1).min(len + 1) } else { start } as i32,
        ));
    }
    let limit = start.min(len);
    // Text of ASCII only is searched where it lies, with no copy of it.
    if ascii {
        return Ok(Value::Integer(
            st[..limit].rfind(sb.as_str()).map_or(0, |p| p as i32 + 1),
        ));
    }
    let (s, sub) = (u16s(&st), u16s(&sb));
    let pos = s[..limit].windows(sub.len()).rposition(|w| w == sub.as_slice());
    Ok(Value::Integer(pos.map_or(0, |p| p as i32 + 1)))
}

fn index_of_any(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let s = u16s(&recv_text(&r)?);
    // The 1-based start index counts in the text: `'Hello, World'.IndexOfAny(['o', ','], 6)` is 6
    // (corpus:"LT P89 TextConst Methods"/IndexOfAny_Overloads). A start outside the text is not pinned.
    let from = if a.len() > 1 {
        let n = int(a, 1)?;
        // One past the end finds nothing and raises nothing (corpus:"LT TxA Search 1"/IndexOfAny_StartIndex `any_start12`).
        if n >= 1 && n as usize == s.len() + 1 {
            return Ok(Value::Integer(0));
        }
        if n < 1 || n as usize > s.len() {
            return unsupported("IndexOfAny with a start index outside the text (not pinned)");
        }
        n as usize - 1
    } else {
        0
    };
    let set: Vec<u16> = match &a[0] {
        Value::List(items) => items
            .borrow()
            .iter()
            .map(|v| match v {
                Value::Char(c) => Ok(*c),
                other => unsupported(format!("IndexOfAny list element {}", other.describe())),
            })
            .collect::<Result<_, _>>()?,
        v => match text_or_guid(std::slice::from_ref(v), 0) {
            Ok(t) => u16s(&t),
            Err(_) => return unsupported("IndexOfAny with something that is not a list of characters or text"),
        },
    };
    Ok(Value::Integer(
        s[from..]
            .iter()
            .position(|c| set.contains(c))
            .map_or(0, |p| (p + from) as i32 + 1),
    ))
}

/// `Remove(StartIndex [, Count])`: 1-based, `'Hello, World'.Remove(6)` is `Hello` and `Remove(6, 3)` is `Helloorld`
/// (corpus:"LT P89 TextConst Methods"/Edit_1). The errors outside the text follow text/text-methods/
/// corpus:"LT TxA Edit 1"/Remove_OneArg, corpus:"LT TxA Edit 1"/Remove_TwoArgs (Remove_OneArg, Remove_TwoArgs): with one argument a start below 1 is `StartIndex cannot be less
/// than 1.`, one just past the end removes nothing and one further is `startIndex cannot be larger than length of string.`; with
/// two a start below 1 or a negative count is the non-negative error of `startIndex` (start - 1) or `count`, and a count past the
/// end is `count ('C') must be less than or equal to 'R'.`. Two arguments with a start further than just past the end are not
/// pinned.
fn remove(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Delete,
        crate::marked_text::At::Receiver,
        remove,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let s = recv_text(&r)?.units();
    let start = int(a, 0)?;
    let len = s.len() as i64;
    let from = start - 1;
    let to = if a.len() > 1 {
        let n = int(a, 1)?;
        if from < 0 {
            return Err(start_error("startIndex", from));
        }
        if n < 0 {
            return Err(start_error("count", n));
        }
        if from > len {
            return unsupported("Text.Remove with a start index more than one past the end and a count (not pinned)");
        }
        if n > len - from {
            return Err(out_of_range(&format!(
                "count ('{n}') must be less than or equal to '{}'. (Parameter 'count')\\Actual value was {n}.",
                len - from
            )));
        }
        (from + n) as usize
    } else {
        if start < 1 {
            return Err(out_of_range(
                "StartIndex cannot be less than 1. (Parameter 'startIndex')",
            ));
        }
        if from > len {
            // GetLastErrorText(true): the text for an error without a privacy classification
            // (corpus:"ERR LastErr Codes Test" TextSites_ExcludeFlag `textremove_true`; corpus pull request 1327).
            return crate::native::with_origin(
                Err(out_of_range(
                    "startIndex cannot be larger than length of string. (Parameter 'startIndex')",
                )),
                crate::native::ErrorOrigin::Redacted(crate::native::NOT_CLASSIFIED.into()),
            );
        }
        s.len()
    };
    let from = from as usize;
    let mut out = s[..from].to_vec();
    out.extend_from_slice(&s[to..]);
    Ok(Value::Text(from_u16_length_pinned(&out)))
}

// ---------------------------------------------------- transforming

fn to_upper(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Map,
        crate::marked_text::At::Receiver,
        to_upper,
        c,
        &r,
        a,
    ) {
        return v;
    }
    Ok(Value::Text(crate::native::method_upper(&recv_text(&r)?).into()))
}

fn to_lower(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Map,
        crate::marked_text::At::Receiver,
        to_lower,
        c,
        &r,
        a,
    ) {
        return v;
    }
    Ok(Value::Text(crate::native::method_lower(&recv_text(&r)?).into()))
}

/// Trim removes white space (the corpus only has spaces); with a character set, those characters.
fn trim_with(r: &Option<&mut Value>, a: &[Value], start: bool, end: bool) -> NResult {
    let s = recv_text(r)?;
    let set: Option<Vec<char>> = match a.first() {
        Some(v) => Some(
            text_or_guid(std::slice::from_ref(v), 0)
                .map_err(|_| Signal::Unsupported("Trim characters that are not text".into()))?
                .chars()
                .collect(),
        ),
        None => None,
    };
    // An empty set trims white space like no set (corpus:"PA Text Date Format"/Text_TrimWithCharacterSet).
    let strip = |c: char| {
        set.as_ref()
            .filter(|cs| !cs.is_empty())
            .map_or(c.is_whitespace(), |cs| cs.contains(&c))
    };
    let mut out: &str = &s;
    if start {
        out = out.trim_start_matches(strip);
    }
    if end {
        out = out.trim_end_matches(strip);
    }
    Ok(Value::Text(out.to_string().into()))
}

fn trim(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    trim_with(&r, a, true, true)
}
fn trim_start(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    trim_with(&r, a, true, false)
}
fn trim_end(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    trim_with(&r, a, false, true)
}

fn replace(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Replace,
        crate::marked_text::At::Receiver,
        replace,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let (s, old, new) = (recv_text(&r)?, text_or_guid(a, 0)?, text(a, 1)?);
    if old.utf16_len() == 0 {
        // corpus:"Probe Format Eval Text"/Text_EmptyArguments_ContainsStartsEndsAreTrueIndexOfIsOne.
        return raise(
            "The value cannot be an empty string. (Parameter 'oldValue')",
            "Argument",
        );
    }
    // A text with half of a surrogate pair is replaced in unit by unit (ADR-068; the Probe Observer replaces in every
    // observed text, corpus:"Probe Observer"/Observe, on the values of corpus:"LT TextIdx Assign"/TextIndex_CharacterValues).
    if s.has_lone() || old.has_lone() || new.has_lone() {
        return Ok(Value::Text(crate::text::Txt::from_units(&replace_units(
            &s.units(),
            &old.units(),
            &new.units(),
        ))));
    }
    Ok(Value::Text(s.replace(old.as_str(), new.as_str()).into()))
}

/// 1-based `StartIndex`; `Count` defaults to the rest. Out-of-range arguments are not pinned.
fn substring(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Range,
        crate::marked_text::At::Receiver,
        substring,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let st = recv_text(&r)?;
    let ascii = st.is_ascii();
    // Text of ASCII only is sliced where it lies; anything else goes through its UTF-16 units.
    let s: Vec<u16> = if ascii { Vec::new() } else { st.units() };
    let len = if ascii { st.len() } else { s.len() };
    let start = int(a, 0)?;
    let count = if a.len() > 1 { Some(int(a, 1)?) } else { None };
    if start > len as i64 + 1 {
        // corpus:"Probe Format Eval Text"/Text_OutOfRangeArguments. GetLastErrorText(true) of `Substring(Start)`: the
        // text for an error without a privacy classification (corpus:"ERR LastErr Codes Test"/ArgumentOutOfRange_ExcludeFlag); with
        // a length it is not measured.
        let r = raise(
            "startIndex cannot be larger than length of string. (Parameter 'startIndex')",
            "ArgumentOutOfRange",
        );
        return match count {
            None => crate::native::with_origin(
                r,
                crate::native::ErrorOrigin::Redacted(crate::native::NOT_CLASSIFIED.into()),
            ),
            Some(_) => r,
        };
    }
    if start < 1 {
        return Err(start_error("startIndex", start - 1));
    }
    let from = start as usize - 1;
    let to = match count {
        Some(c) if c < 0 => return Err(start_error("length", c)),
        // A count past the end is clamped (corpus:"Probe Format Eval Text"/Text_OutOfRangeArguments:
        // 'hello'.Substring(2, 10) = 'ello').
        Some(c) => len.min(from + c as usize),
        None => len,
    };
    if ascii {
        return Ok(Value::Text(st[from..to].to_string().into()));
    }
    Ok(Value::Text(from_u16_length_pinned(&s[from..to])))
}

/// The number types a `Char` fill is measured for.
fn is_number_fill(v: &Value) -> bool {
    matches!(
        v,
        Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Byte(_)
            | Value::Decimal(_)
            | Value::Duration(_)
            | Value::Option(..)
    )
}

/// The fill of `PadLeft` and `PadRight` as text; empty when it is not a fill the caller serves. The parameter is a `Char`: a
/// number passed there converts into it as in an assignment (`conv::convert_cell`), before the width is looked at
/// (corpus-pr2846:"TXT Integer As Char Tests"/Pad_IssueRepro, Pad_ByteVar255, PadLeft_OutOfRange65536,
/// Pad_OutOfRangeNegativeWidth; half of a surrogate pair, Pad_Surrogate55296, stays refused: no `Txt` holds it).
fn pad_fill(v: &Value) -> Result<crate::text::Txt, Signal> {
    let converted = if is_number_fill(v) {
        assume(Assumption::PadFillNumberAsChar);
        crate::conv::convert_cell(v, &crate::value::RtType::Char).transpose()?
    } else {
        None
    };
    Ok(text_of(converted.as_ref().unwrap_or(v)).unwrap_or_default())
}

/// A Variant passed as the fill converts as one passed to a by-value `Char` parameter, with that conversion's errors
/// (corpus-pr2846:"TXT Integer As Char Tests"/Pad_VariantText12, Pad_VariantBooleanTrue, Pad_VariantErrorDecimalFraction,
/// Pad_VariantErrorBigInteger3000000000). A Char and a Text or Code of one UTF-16 unit are the fill as they are
/// (Pad_VariantChar65, Pad_VariantTextX); a kind no case measures goes on as it is, too.
pub(crate) fn pad_fill_variant(v: Value) -> Result<Value, Signal> {
    // A held Option field converts by its ordinal (corpus-pr2846:"TXT Integer As Char Tests"/Pad_FieldRefOption).
    let v = crate::conv::option_field_variant::read(v, false);
    let measured = match &v {
        Value::Text(_) | Value::Code(_) => text_of(&v).is_none_or(|t| t.encode_utf16().count() != 1),
        Value::Boolean(_) | Value::Enum(..) => true,
        _ => is_number_fill(&v),
    };
    if !measured {
        return Ok(v);
    }
    assume(Assumption::PadFillNumberAsChar);
    let char_type = crate::value::RtType::Char;
    // Two texts the Variant-to-Char matrix has no cell for, measured for this fill only (Pad_VariantErrorTextEmpty, and
    // Pad_VariantErrorText70000: a digit text beyond a Char raises the cast of the Integer it holds).
    if let Some(t) = text_of(&v) {
        if t.is_empty() {
            return raise(
                "The expression Variant cannot be type-converted to a Char value.",
                "TypeConversion:Format",
            );
        }
        if t.bytes().all(|b| b.is_ascii_digit())
            && let Ok(n) = t.parse::<i32>()
            && n > i32::from(u16::MAX)
        {
            return crate::ops::convert(Value::Integer(n), &char_type);
        }
    }
    crate::ops::convert(crate::conv::variant_into(v, &char_type)?, &char_type)
}

/// A `FieldRef`'s `Value`, `GetRangeMin` or `GetRangeMax` passed as the fill. A Text or Code value raises whatever it holds
/// (corpus-pr2846:"TXT Integer As Char Tests"/Pad_FieldRefErrorTextX, Pad_FieldRefErrorText12, Pad_FieldRefErrorCodeEmpty,
/// Pad_FieldRefRangeErrorText12); every other value converts as the same value held by a Variant does, where a number
/// takes the errors of a plain number (Pad_FieldRefErrorDecimalFraction, Pad_FieldRefBooleanTrue, Pad_FieldRefEnum).
pub(crate) fn pad_fill_field(v: Value) -> Result<Value, Signal> {
    let v = crate::conv::option_field_variant::read(v, false);
    let nav_type = match &v {
        Value::Text(_) => "NavText",
        Value::Code(_) => "NavCode",
        v if is_number_fill(v) => return Ok(v.clone()),
        _ => return pad_fill_variant(v),
    };
    assume(Assumption::PadFillNumberAsChar);
    raise(
        &format!("Unable to convert from Microsoft.Dynamics.Nav.Runtime.{nav_type} to System.Char."),
        "Conversion",
    )
}

fn pad(r: &Option<&mut Value>, a: &[Value], left: bool) -> NResult {
    let s = recv_text(r)?;
    let width = int(a, 0)?;
    let fill = match a.get(1) {
        Some(v) => pad_fill(v)?,
        None => " ".to_string().into(),
    };
    let mut it = fill.chars();
    let (Some(f), None) = (it.next(), it.next()) else {
        return unsupported("PadLeft/PadRight with a fill that is not one character");
    };
    // corpus:"LT TxA Edit 1"/PadLeft_Basic, corpus:"LT TxA Edit 1"/PadRight_Basic; corpus:"LT P103 TC Edge"/P103_TcPadRemove_Edge.
    if width < 0 {
        let e = Err(out_of_range(&format!(
            "totalWidth ('{width}') must be a non-negative value. (Parameter 'totalWidth')\\Actual value was {width}."
        )));
        // GetLastErrorText(true) of PadLeft and PadRight: the text for an error without a privacy classification
        // (corpus:"ERR LastErr Codes Test"/ArgumentOutOfRange_ExcludeFlag; PadRight: TextSites_ExcludeFlag `padright_true`, corpus
        // pull request 1327).
        return crate::native::with_origin(
            e,
            crate::native::ErrorOrigin::Redacted(crate::native::NOT_CLASSIFIED.into()),
        );
    }
    let have = Value::text_len(&s);
    let missing = (width as usize).saturating_sub(have);
    let fill: String = std::iter::repeat_n(f, missing).collect();
    Ok(Value::Text(if left {
        (fill + &s).into()
    } else {
        (s.to_string() + &fill).into()
    }))
}

fn pad_left(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    pad(&r, a, true)
}
fn pad_right(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    pad(&r, a, false)
}

/// Separators are whole strings, tried in the order given at each position; a list of
/// characters separates at each character; no separator splits on white space. Empty parts
/// are kept (corpus:"Test Text Extended" TextSplit_*).
fn split(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let s = u16s(&recv_text(&r)?);
    let seps: Vec<Vec<u16>> = match a {
        [] => Vec::new(),
        [Value::List(items)] => items
            .borrow()
            .iter()
            .map(|v| match v {
                Value::Char(c) => Ok(vec![*c]),
                Value::Text(t) | Value::Code(t) => Ok(u16s(t)),
                other => unsupported(format!("Split separator {}", other.describe())),
            })
            .collect::<Result<_, _>>()?,
        many => many
            .iter()
            .map(|v| {
                text_or_guid(std::slice::from_ref(v), 0)
                    .map(|t| u16s(&t))
                    .map_err(|_| Signal::Unsupported("Split separator that is not text".into()))
            })
            .collect::<Result<_, _>>()?,
    };
    // An empty separator never matches; a list of only empty separators does not split at all
    // (corpus:"Probe Format Eval Text"/Text_Split_TriesSeparatorsInOrderAndKeepsEmptyParts:
    // 'hello'.Split('') has one part).
    let whitespace = seps.is_empty();
    let seps: Vec<Vec<u16>> = seps.into_iter().filter(|s| !s.is_empty()).collect();
    let is_ws = |c: u16| char::from_u32(u32::from(c)).is_some_and(char::is_whitespace);
    let mut parts: Vec<Value> = Vec::new();
    let (mut start, mut i) = (0usize, 0usize);
    while i < s.len() {
        let hit = if whitespace {
            is_ws(s[i]).then_some(1)
        } else {
            seps.iter().find(|sep| s[i..].starts_with(sep)).map(|sep| sep.len())
        };
        match hit {
            Some(n) => {
                parts.push(Value::Text(from_u16(&s[start..i], "Text.Split")?.into()));
                i += n;
                start = i;
            }
            None => i += 1,
        }
    }
    parts.push(Value::Text(from_u16(&s[start..], "Text.Split")?.into()));
    Ok(Value::List(Rc::new(RefCell::new(parts.into()))))
}

// -------------------------------------------------------- functions

/// Simultaneous mapping: each character of `FromCharacters` becomes the character at the same
/// position of `ToCharacters` (corpus:"Test Text Processing Contracts" ConvertStr_Swap_IsSimultaneous).
fn convert_str(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Map,
        crate::marked_text::At::Arg0,
        convert_str,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let (s, from, to) = (text_or_guid(a, 0)?, u16s(&text(a, 1)?), u16s(&text(a, 2)?));
    if from.len() != to.len() {
        // corpus:"Probe Format Eval Text"/Text_OutOfRangeArguments.
        return raise(
            format!(
                "ALConvertStr expects 2 strings in the conversion to be of equal length: Converting from {} to {}.",
                from_u16(&from, "ConvertStr")?,
                from_u16(&to, "ConvertStr")?
            ),
            "InvalidStringFormat",
        );
    }
    let mapped: Vec<u16> = u16s(&s)
        .into_iter()
        .map(|c| from.iter().position(|f| *f == c).map_or(c, |i| to[i]))
        .collect();
    Ok(Value::Text(from_u16(&mapped, "ConvertStr")?.into()))
}

/// `DelChr(String [, Where [, Which]])`: `Where` is `<` (leading), `>` (trailing), `<>` (both) or
/// `=` (all); `Which` is the set of characters (a space when omitted: corpus:"Test Text Extended"
/// DelChr_TrimLeadingAndTrailingSpaces).
fn del_chr(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let s = text_or_guid(a, 0)?;
    let wh = if a.len() > 1 { text(a, 1)? } else { "=".into() };
    let which: Vec<char> = if a.len() > 2 {
        text(a, 2)?.chars().collect()
    } else {
        vec![' ']
    };
    let strip = |c: char| which.contains(&c);
    // Where is up to three of `=`, `<`, `>` in any order: an `=` deletes everywhere, else `<` and `>` trim that end
    // (corpus:"LT P136 DelChr"/P136_DelChr_ThreeCharWhere and P136_DelChr_DoubledAndOddWhere: `=<>`, `<=>`,
    // `=>`, `<<`, `>>`, `==`, `<>>`, `<<>`, `><`). An empty Where changes nothing; any other character is an error.
    // Four and five characters read the same way (corpus:"LT Evaluate DelChr Edges"/DelChr_WhereLongerThanOne `=<>=`, `<<<<`, `<>=<`, `=<>=<`); longer texts are not pinned.
    if wh.chars().any(|c| !matches!(c, '=' | '<' | '>')) {
        return raise("Incorrect use of the where parameter.", "ALSystemString");
    }
    if wh.chars().count() > 5 {
        return unsupported(format!(
            "DelChr with Where `{wh}` (more than five characters is not pinned)"
        ));
    }
    let (all, lead, trail) = (wh.contains('='), wh.contains('<'), wh.contains('>'));
    Ok(Value::Text(match (all, lead, trail) {
        (true, ..) => s.chars().filter(|c| !strip(*c)).collect(),
        (false, true, true) => s.trim_matches(strip).to_string().into(),
        (false, true, false) => s.trim_start_matches(strip).to_string().into(),
        (false, false, true) => s.trim_end_matches(strip).to_string().into(),
        (false, false, false) => s,
    }))
}

/// Increments the last block of digits, keeping its width; no digit gives an empty text
/// (corpus:"Test Text Extended" IncStr_*, corpus:"Test Text Processing Contracts" IncStr_*; digits that are not at
/// the end: corpus:"Probe Format Eval Text"/IncStr_IncrementsTheLastDigitBlock,
/// `IncStr('A1B') = 'A2B'`).
fn inc_str(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let by: i128 = if a.len() > 1 { i128::from(int(a, 1)?) } else { 1 };
    let s = text_or_guid(a, 0)?;
    let chars: Vec<char> = s.chars().collect();
    let Some(last) = chars.iter().rposition(char::is_ascii_digit) else {
        return Ok(Value::Text(String::new().into()));
    };
    let first = chars[..=last]
        .iter()
        .rposition(|c| !c.is_ascii_digit())
        .map_or(0, |p| p + 1);
    let (head, rest) = chars.split_at(first);
    let (num, tail) = rest.split_at(last + 1 - first);
    // The digit block plus the increment, keeping the width of the block (`A099` gives `A100`, `A9` gives `A10`);
    // a negative increment subtracts (corpus:"PA Text Date Format"/Text_IncStrAndConvertStr).
    let digits: String = num.iter().collect();
    let Ok(value) = digits.parse::<i128>() else {
        return unsupported("IncStr of a digit block beyond 38 digits (not pinned)");
    };
    let sum = value + by;
    // corpus:"LT TxB IncStr"/IncStrIncrement, corpus:"LT TxB IncStr"/IncStrIncrementErrors; the BigInteger increment: BM_IncStr_BigIntegerIncrement `big_neg_below_zero`.
    if sum < 0 {
        return raise("The result of incrementing cannot be negative.", "InvalidOperation");
    }
    let mut out: String = head.iter().collect();
    out.push_str(&format!("{sum:0width$}", width = num.len()));
    out.extend(tail.iter());
    Ok(Value::Text(out.into()))
}

fn pad_str(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let s = text_or_guid(a, 0)?;
    let len = int_or_decimal(a, 1)?;
    let fill = if a.len() > 2 { text(a, 2)? } else { " ".into() };
    let mut it = fill.chars();
    // A fill that is not one character and a negative length are range errors (corpus:"LT TxB PadStr":
    // 37-73, 100-118). Both at once is not pinned.
    let (Some(f), None) = (it.next(), it.next()) else {
        if len < 0 {
            return unsupported("PadStr with a negative length and a fill that is not one character (not pinned)");
        }
        return Err(permitted("PADSTR", 3, fill.chars().count() as i64, "1", "1"));
    };
    let Ok(want) = usize::try_from(len) else {
        return Err(permitted("PADSTR", 2, len, "0", INT_MAX));
    };
    let u = u16s(&s);
    // Shorter than the text truncates (corpus:"Test Text Processing Contracts" PadStr_LengthLessThanStringLen_Truncates).
    if want <= u.len() {
        return Ok(Value::Text(from_u16(&u[..want], "PadStr")?.into()));
    }
    let mut out = s.into_string();
    out.extend(std::iter::repeat_n(f, want - u.len()));
    Ok(Value::Text(out.into()))
}

// A cut through a pair keeps the half, and a half of the text stays (ADR-068; corpus:"LT CR Text Leads"/Utf16_SurrogatePairs#'delstr_2_1' `delstr_2_1`,
// corpus:"LT TxA Index 1"/LT_BU_Index_SurrogatePairs).
fn del_str(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch(
        crate::marked_text::Kind::Delete,
        crate::marked_text::At::Arg0,
        del_str,
        c,
        &r,
        a,
    ) {
        return v;
    }
    let s = text_or_guid(a, 0)?.units();
    let pos = int_or_decimal(a, 1)?;
    // corpus:"PA Text Date Format"/Text_DelStrInsStr: the position must be 1 or more (the upper bound the
    // message names is 2048 without a length and the largest Integer with one); a length must be 0 or more.
    if pos < 1 {
        return Err(permitted(
            "DELSTR",
            2,
            pos,
            "1",
            if a.len() > 2 { INT_MAX } else { "2048" },
        ));
    }
    if a.len() > 2 {
        let n = int_or_decimal(a, 2)?;
        if n < 0 {
            return Err(permitted("DELSTR", 3, n, "0", INT_MAX));
        }
    }
    // A position past the end deletes nothing (corpus:"Probe Format Eval Text"/Text_OutOfRangeArguments).
    if pos as usize > s.len() {
        return Ok(Value::Text(crate::text::Txt::from_units(&s)));
    }
    let from = pos as usize - 1;
    let to = if a.len() > 2 {
        s.len().min(from + int_or_decimal(a, 2)? as usize)
    } else {
        s.len()
    };
    let mut out = s[..from].to_vec();
    out.extend_from_slice(&s[to..]);
    Ok(Value::Text(crate::text::Txt::from_units(&out)))
}

fn ins_str(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let s = u16s(&text_or_guid(a, 0)?);
    let sub = u16s(&text(a, 1)?);
    let pos = int_or_decimal(a, 2)?;
    if pos < 1 {
        return Err(permitted("INSSTR", 3, pos, "1", INT_MAX));
    }
    // A position past the end appends (corpus:"Probe Format Eval Text"/Text_OutOfRangeArguments).
    let at = (pos as usize - 1).min(s.len());
    let mut out = s[..at].to_vec();
    out.extend_from_slice(&sub);
    out.extend_from_slice(&s[at..]);
    Ok(Value::Text(from_u16(&out, "InsStr")?.into()))
}

/// An index outside the list raises with the text and code of
/// corpus:"Probe Format Eval Text"/SelectStr_IndexOutsideTheList_Throws (indexes 4, 0 and -1).
fn select_str(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = crate::marked_text::dispatch_select_str(select_str, c, a) {
        return v;
    }
    let n = int_or_decimal(a, 0)?;
    let list = text_or_guid(a, 1)?;
    let parts: Vec<&str> = list.split(',').collect();
    match usize::try_from(n - 1).ok().and_then(|i| parts.get(i)) {
        Some(p) => Ok(Value::Text((*p).to_string().into())),
        None => raise(
            format!("The SELECTSTR comma-string {list} does not contain a value for index {n}."),
            "InvalidStringFormat",
        ),
    }
}

// ----------------------------------------------------------- SecretText

fn secret(content: String) -> Value {
    Value::Library(
        "SecretText".into(),
        Rc::new(RefCell::new(LibraryValue::Text(content.into()))),
    )
}

/// The content of a SecretText value; a never-assigned one is empty.
fn secret_content(v: &Value) -> Result<String, Signal> {
    match v {
        Value::Library(_, h) => match &*h.borrow() {
            LibraryValue::Empty => Ok(String::new()),
            LibraryValue::Text(s) => Ok(s.to_string()),
            _ => unsupported("SecretText holding something else"),
        },
        // A Text or Code variable is taken as its content where a SecretText is expected
        // (corpus:"LT SecretText From Text"/SecretStrSubstNo_TextArgument, SecretText_TextToParameter).
        Value::Text(t) | Value::Code(t) if !t.has_marker() => Ok(t.to_string()),
        other => unsupported(format!("{} used as a SecretText", other.describe())),
    }
}

/// The text of a Text or SecretText argument (IsolatedStorage takes both).
pub fn secret_or_text(v: &Value) -> Result<String, Signal> {
    match crate::native::text_of(v) {
        Some(t) => Ok(t.to_string()),
        None => secret_content(v),
    }
}

/// Emptiness is zero length: a single space is content (corpus:"Test SecretText").
fn secret_is_empty(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    match r {
        Some(v) => Ok(Value::Boolean(secret_content(v)?.is_empty())),
        None => unsupported("SecretText.IsEmpty without a receiver"),
    }
}

/// `Unwrap()`: the text the secret carries, "the one API that returns the plain text"
/// (the file header of corpus:"Test SecretText"); a never-assigned secret is empty.
fn secret_unwrap(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    match r {
        Some(v) => Ok(Value::Text(secret_content(v)?.into())),
        None => unsupported("SecretText.Unwrap without a receiver"),
    }
}

fn secret_str_subst_no(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let template = text(a, 0)?;
    let args: Vec<Value> = a[1..]
        .iter()
        .map(|v| secret_content(v).map(|s| Value::Text(s.into())))
        .collect::<Result<_, _>>()?;
    Ok(secret(crate::native::substitute(&template, &args, c)?))
}

// ----------------------------------------------- TextBuilder, BigText

fn string_of(r: Option<&mut Value>) -> Result<Rc<RefCell<LibraryValue>>, Signal> {
    match r {
        Some(Value::Library(_, h)) => {
            if matches!(&*h.borrow(), LibraryValue::Empty) {
                *h.borrow_mut() = LibraryValue::Text(Default::default());
            }
            if matches!(&*h.borrow(), LibraryValue::Text(_) | LibraryValue::TextCap(..)) {
                Ok(h.clone())
            } else {
                unsupported("TextBuilder or BigText method on something else")
            }
        }
        other => unsupported(format!("TextBuilder or BigText method on {}", other.describe())),
    }
}

fn with_string<T>(h: &Rc<RefCell<LibraryValue>>, f: impl FnOnce(&mut crate::text::Txt) -> T) -> T {
    match &mut *h.borrow_mut() {
        LibraryValue::Text(s) | LibraryValue::TextCap(s, _) => f(s),
        _ => unreachable!("checked by string_of"),
    }
}

/// A TextBuilder whose text outgrew its capacity takes the larger of the length it needs and twice the capacity it had (types/
/// corpus:"LT P144 TB Capacity"/P144_Growth_ByAppend: 16, 32, 64, 128, then 1000 for an append
/// that needs 1000; P144_Growth_BigAppendAtOnce: 40, 500, then 1000 for the 503 an AppendLine needs).
fn grow_capacity(h: &Rc<RefCell<LibraryValue>>) {
    let (len, cap) = match &*h.borrow() {
        // The lossy text has the length of the exact one: a lone half and its U+FFFD are one unit each.
        LibraryValue::Text(s) => (text_len_over(s.audited_str(), 16), 16i64),
        LibraryValue::TextCap(s, c) => (text_len_over(s.audited_str(), i64::from(*c)), i64::from(*c)),
        _ => return,
    };
    if len > cap {
        let new = len.max(cap * 2).min(i64::from(i32::MAX)) as i32;
        let s = with_string(h, std::mem::take);
        *h.borrow_mut() = LibraryValue::TextCap(s, new);
    }
}

/// The UTF-16 length of `s` (`Value::text_len`), or its byte length when that is at most `cap`: a text has no more UTF-16
/// units than bytes, so it does not outgrow `cap` then, and the count (a walk of the whole text at every append) is not
/// needed.
fn text_len_over(s: &str, cap: i64) -> i64 {
    if s.len() as i64 <= cap {
        return s.len() as i64;
    }
    Value::text_len(s) as i64
}

/// A Text argument of a TextBuilder method. A call stack text (it holds `CALL_STACK_MARK`) is carried into the builder
/// and out of `ToText` like `+` carries it; no text function reads it (al-runner issue 6310; corpus
/// corpus:"LT WD Call Stack To Blob", codeunit 90742: the call stack text round-trips and is not empty).
/// A Guid is its upper-case braced text, also inside a Variant (corpus:"LT Y49 TB Guid"/TbAppendGuid_Field_Filter, corpus:"LT Y49 TB Guid"/TrySetFilter, corpus:"LT Y49 TB Guid"/TbAppendGuid_Parameter, corpus:"LT Y49 TB Guid"/TbAppendLineGuid_Insert, corpus:"LT Y49 TB Guid"/TbAppendGuid_Case, corpus:"LT Y49 TB Guid"/TbAppendGuid_Variant, corpus:"LT Y49 TB Guid"/TryAppendVariant:
/// Append, AppendLine, Insert, both texts of Replace).
fn tb_text(a: &[Value], i: usize) -> Result<crate::text::Txt, Signal> {
    match a.get(i) {
        // The mark is no surrogate unit, so the lossy text of a lone half answers the same.
        Some(Value::Text(t) | Value::Code(t)) if t.audited_str().contains(crate::native::CALL_STACK_MARK) => {
            Ok(t.clone())
        }
        Some(Value::Text(t) | Value::Code(t)) if t.has_marker() && crate::rendered_text::carried(t.audited_str()) => {
            Ok(t.clone())
        }
        Some(Value::Guid(g)) => Ok(crate::format::format_guid(g).into()),
        _ => text(a, i),
    }
}

fn tb_append(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (h, t) = (string_of(r)?, tb_text(a, 0)?);
    // A lone half is appended as it is (LtSurrogateHalves.al Ops_tb_1).
    with_string(&h, |s| {
        crate::text::half_kept(&[s, &t]);
        s.push_txt(&t)
    });
    grow_capacity(&h);
    Ok(Value::Boolean(true))
}

/// `Append` of a Variant (lowering picks this for an argument that is a Variant variable or parameter): a Variant holding an Integer, BigInteger, Decimal, Boolean, Date, Time or DateTime raises the
/// Variant-to-Text conversion error and appends nothing; a Text or Code appends. Pinned for Date (also blank), DateTime (also blank),
/// Time, Decimal, Boolean and Integer, and for the fields of every such type through `RecordRef.FieldIndex(i).Value()`
/// (corpus:"LT TBV Tests"/Variant_Dates, Variant_Decimals, Variant_OtherTypes, RecordRef_FieldIndexValue;
/// corpus:"LT NumTxt Format"/TextBuilderAppend_VariantNumber_Result, TextBuilderAppend_VariantNumber_Result). Other kinds keep the plain
/// `Append`. A `FieldRef.Value()` written directly as the argument stays on `tb_append`, which refuses a number (only the form through
/// a Variant parameter is pinned).
pub fn tb_append_variant(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(
        Value::Integer(_)
        | Value::BigInteger(_)
        | Value::Decimal(_)
        | Value::Boolean(_)
        | Value::Date(..)
        | Value::Time(_)
        | Value::DateTime(_),
    ) = a.first()
    {
        // Any value of the Variant-to-Text conversion that raises gives the pinned error text.
        crate::ops::convert(Value::Integer(0), &crate::value::RtType::Text(None))?;
    }
    tb_append(c, r, a)
}

/// `Append(FieldRef.Value())` written directly as the argument appends the value as `Format` shows it, for the field types the
/// corpus pins: Integer, Decimal, Boolean, Date (blank and set) and Code
/// (corpus:"LT TBD Tests", through `FieldRef` and `RecordRef.FieldIndex(i)`), and
/// Enum and Option (caption), BigInteger, Time, DateTime, Duration, DateFormula, Guid, Blob (`*`, one space when empty), Media,
/// MediaSet and RecordId, set and blank (text/text-methods/Y49FieldRefIntoText.al:356-470).
/// Other kinds are refused.
pub fn tb_append_field_value(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    use crate::library_kind::LibraryKind as L;
    match a.first() {
        Some(
            v @ (Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Boolean(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::DateFormula(_)
            | Value::Guid(_)
            | Value::Option(..)
            | Value::Enum(..)
            | Value::Blob(_)
            | Value::Library(L::Media | L::MediaSet | L::RecordId, _)),
        ) => {
            let t = crate::format::try_format(v, 0, 0, &*c).map_err(Signal::unsupported)?;
            a[0] = Value::Text(t.into());
            tb_append(c, r, a)
        }
        Some(Value::Text(_) | Value::Code(_)) => tb_append(c, r, a),
        other => unsupported(format!(
            "TextBuilder.Append of a FieldRef value of type {} (not pinned)",
            other.describe()
        )),
    }
}

/// The line terminator is a carriage return and a line feed (corpus:"Probe Format Eval Text":
/// TextBuilder_AppendLine_EndsWithNewLineOnly, corpus:"Test TextBuilder"/TextBuilder_AppendLine_AddsNewline).
fn tb_append_line(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let t = if a.is_empty() {
        crate::text::Txt::default()
    } else {
        tb_text(a, 0)?
    };
    with_string(&h, |s| {
        // A lone half is appended as it is (LtSurrogateHalves.al Ops_tb_1).
        crate::text::half_kept(&[s, &t]);
        s.push_txt(&t);
        s.push_str("\r\n");
    });
    grow_capacity(&h);
    Ok(Value::Boolean(true))
}

/// The range `ToText(start, count)` reads when it reaches outside the text, by the rules corpus:"LT PnA TextBuilder"/ToTextWithStartAndLength
/// (ToTextWithStartAndLength) measures on `hello`, or `None`:
/// - a start of 0 or below reads from the first character with the count kept: `ToText(0, 2)` and `ToText(-1, 2)` are `he`
///   (op20, op28);
/// - from a start inside the text or one past its end, a count past the end stops at the end: `ToText(2, 10)` is `ello` (op24),
///   `ToText(6, 1)` is empty (op23);
/// - from a start inside the text, a negative count reads nothing: `ToText(2, -1)` is empty (op25).
///
/// A start of 0 or below with a count past the end or a negative one, a start more than one past the end, a negative count from
/// one past the end, and a text with a surrogate half are measured by no cell: `None`.
fn clipped_outside(u: &[u16], start: i64, count: i64) -> Option<std::ops::Range<usize>> {
    if u.iter().any(|&c| crate::text::is_surrogate(c)) {
        return None;
    }
    let len = u.len() as i64;
    match (start, count) {
        (..=0, 0..) if count <= len => Some(0..count as usize),
        (1.., 0..) if start <= len + 1 => Some(start as usize - 1..(start - 1 + count).min(len) as usize),
        (1.., ..0) if start <= len => Some(start as usize - 1..start as usize - 1),
        _ => None,
    }
}

fn tb_to_text(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let s = with_string(&h, |s| s.clone());
    if a.is_empty() {
        return Ok(Value::Text(s));
    }
    let u = s.units();
    let (start, count) = (int(a, 0)?, int(a, 1)?);
    // A start of 0 reads from the first character: `ToText(0, 10)` of ten characters is all of them, `ToText(0, 0)` of an empty
    // builder is empty (corpus:"LT TxC TB ToText"/ToText_Overloads, corpus:"LT TxC TB ToText"/ToText_EmptyBuilder).
    let start = if start == 0 && (0..=u.len() as i64).contains(&count) {
        1
    } else {
        start
    };
    if start < 1 || count < 0 || (start as usize - 1) + count as usize > u.len() {
        if let Some(range) = clipped_outside(&u, start, count) {
            return Ok(Value::Text(from_u16(&u[range], "TextBuilder.ToText")?.into()));
        }
        // Outside the text BC raises no error (corpus:"LT TxC TB ToText"/ToText_Errors, corpus:"LT TxC TB ToText"/ToText_EmptyBuilder ToText_Errors, ToText_EmptyBuilder); the text of a
        // range `clipped_outside` does not answer is measured by no cell, so the result is a value every read of which is
        // refused.
        return Ok(Value::Unknown(
            "the text TextBuilder.ToText(StartIndex, Count) gives outside the text (not pinned)".into(),
        ));
    }
    let (from, to) = (start as usize - 1, (start + count) as usize - 1);
    // A range of a builder with a lone half keeps the half (LtSurrogateHalves.al Ops_tb_3); a range end inside a whole pair
    // is not measured and keeps main's refusal.
    if s.has_lone() && !cuts_pair(&u, from) && !cuts_pair(&u, to) {
        crate::text::half_kept(&[&s]);
        return Ok(Value::Text(crate::text::Txt::from_units(&u[from..to])));
    }
    Ok(Value::Text(from_u16(&u[from..to], "TextBuilder.ToText")?.into()))
}

/// Whether unit position `i` of `u` falls between the high and the low half of one whole pair.
fn cuts_pair(u: &[u16], i: usize) -> bool {
    i > 0 && i < u.len() && (0xD800..0xDC00).contains(&u[i - 1]) && (0xDC00..0xE000).contains(&u[i])
}

fn tb_length(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if !a.is_empty() {
        return tb_set_length(ctx, r, a);
    }
    let h = string_of(r)?;
    // The lossy text has the length of the exact one: a lone half and its U+FFFD are one unit each.
    Ok(Value::Integer(
        with_string(&h, |s| Value::text_len(s.audited_str())) as i32
    ))
}

/// `Length(N)` cuts the text to N characters or extends it with NUL characters, and the capacity grows to hold it
/// (corpus:"LT TxC TB Clear Len"/Length_Getter_Setter; corpus:"LT TxC TB MaxCap"/Length_Larger_Than_Capacity
/// Length_Larger_Than_Capacity); above the largest capacity it overflows (corpus:"LT TxC TB Clear Len"/Length_Errors). A negative length,
/// and the answer of the setter, are not pinned.
fn tb_set_length(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let n = int(a, 0)?;
    if n > i64::from(i32::MAX) {
        return crate::native::raise("Arithmetic operation resulted in an overflow.", "AL:Overflow");
    }
    if n < 0 {
        return unsupported("setting TextBuilder.Length to a negative number (not pinned)");
    }
    if ctx.ret_used() {
        return unsupported("the answer of setting TextBuilder.Length (not pinned)");
    }
    let mut u = with_string(&h, |s| u16s(s));
    u.resize(n as usize, 0);
    let cut = from_u16(&u, "TextBuilder.Length")?;
    with_string(&h, |s| *s = cut.into());
    grow_capacity(&h);
    Ok(Value::Integer(n as i32))
}

/// `Replace(Old, New, StartIndex, Count)` replaces within the Count characters from StartIndex (1-based): `aXaXaXaX` with `X`
/// to `-` from 2 for 4 is `a-a-aXaX`, `aX` to `-` from 1 for 4 is `--aXaX`. A start below 1, a negative count, or a range past
/// the end is the argument error and leaves the text (corpus:"LT TxC TB Replace"/Replace_StartCount, corpus:"LT TxC TB Replace"/Replace_StartCount_Errors, from 0, -1 and
/// `5, 5` of six characters); an empty range just past the end changes nothing. The answer of the call is not pinned.
fn tb_replace_range(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let (old, new) = (text(a, 0)?, text(a, 1)?);
    let (start, count) = (int(a, 2)?, int(a, 3)?);
    let u = with_string(&h, |s| u16s(s));
    let invalid = || {
        crate::native::raise::<Value>(
            "An invalid argument was passed to a 'TextBuilder' data type method.".to_string(),
            "ArgumentOutOfRange",
        )
    };
    if ctx.ret_used() {
        return unsupported("the answer of TextBuilder.Replace(Old, New, StartIndex, Count) (not pinned)");
    }
    if start < 1 || count < 0 || start - 1 + count > u.len() as i64 {
        return invalid();
    }
    if old.is_empty() {
        return unsupported(
            "TextBuilder.Replace(Old, New, StartIndex, Count) of an empty Old in the text (not pinned)",
        );
    }
    let (from, to) = ((start - 1) as usize, (start - 1 + count) as usize);
    let op = "TextBuilder.Replace";
    let mid = from_u16(&u[from..to], op)?.replace(old.as_str(), new.as_str());
    let mut out = from_u16(&u[..from], op)?;
    out.push_str(&mid);
    out.push_str(&from_u16(&u[to..], op)?);
    with_string(&h, |s| *s = out.into());
    grow_capacity(&h);
    Ok(Value::Boolean(true))
}

fn tb_clear(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    // Clear keeps the capacity (corpus:"LT TxC TB Clear Len"/Clear_Basics `capKept`).
    let cap = capacity_of(&h);
    *h.borrow_mut() = LibraryValue::TextCap(Default::default(), cap);
    Ok(Value::Null)
}

/// The capacity of a TextBuilder: 16 until it is set (corpus:"LT TxC TB Capacity"/Capacity_Defaults, also after `Append('abc')`),
/// then the set value; it grows by doubling when the text outgrows it (only "at least the length" is pinned:
/// Capacity_GrowsWithAppend, Length_Larger_Than_Capacity; docs/probes-needed.md "TextBuilder.Capacity").
fn capacity_of(h: &Rc<RefCell<LibraryValue>>) -> i32 {
    match &*h.borrow() {
        LibraryValue::TextCap(_, c) => *c,
        _ => 16,
    }
}

/// `Capacity()` reads and `Capacity(N)` sets the capacity (corpus:"LT TxC TB Capacity"/Capacity_Setter: `Capacity(100)` reads 100;
/// `Capacity(6)` on six characters reads 6). A capacity below the length is not pinned.
fn tb_capacity(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    // The probe does not read the Capacity of a builder that holds a lone surrogate half: refused.
    if with_string(&h, |s| s.has_lone()) {
        let at = std::panic::Location::caller();
        return Err(Signal::unsupported(crate::text::unaudited_reason(at)));
    }
    if a.is_empty() {
        return Ok(Value::Integer(capacity_of(&h)));
    }
    let n = int(a, 0)?;
    let len = with_string(&h, |s| Value::text_len(s)) as i64;
    if n < len || n > i64::from(i32::MAX) {
        return unsupported("TextBuilder.Capacity set below the length or above the maximum (not pinned)");
    }
    let s = with_string(&h, std::mem::take);
    *h.borrow_mut() = LibraryValue::TextCap(s, n as i32);
    Ok(Value::Integer(n as i32))
}

/// `Insert(Position, Text)` puts the text before 1-based `Position` (corpus:"Test TextBuilder"
/// TextBuilder_Insert_InsertsAtPosition, corpus:"Test Text Processing Contracts" TextBuilder_Insert_AtOne_Prepends).
fn tb_insert(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let (pos, t) = (int(a, 0)?, tb_text(a, 1)?);
    let (u, lone) = with_string(&h, |s| {
        crate::text::half_kept(&[s, &t]);
        (s.units(), s.has_lone() || t.has_lone())
    });
    if pos < 1 || pos as usize > u.len() + 1 {
        return crate::native::raise::<Value>(
            "An invalid argument was passed to a 'TextBuilder' data type method.".to_string(),
            "ArgumentOutOfRange",
        );
    }
    let at = pos as usize - 1;
    let mut out = u[..at].to_vec();
    out.extend(t.units());
    out.extend_from_slice(&u[at..]);
    // A lone half is inserted as it is (LtSurrogateHalves.al Ops_tb_2); a position inside a whole pair is not measured and
    // keeps main's refusal.
    let joined = if lone && !cuts_pair(&u, at) {
        crate::text::Txt::from_units(&out)
    } else {
        from_u16(&out, "TextBuilder.Insert")?.into()
    };
    with_string(&h, |s| *s = joined);
    grow_capacity(&h);
    Ok(Value::Boolean(true))
}

/// `Remove(StartIndex, Count)`: 1-based start (corpus:"Test TextBuilder" TextBuilder_Remove_RemovesChars).
fn tb_remove(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let (start, count) = (int(a, 0)?, int(a, 1)?);
    let u = with_string(&h, |s| u16s(s));
    if start < 1 || count < 0 || (start as usize - 1) + count as usize > u.len() {
        return crate::native::raise::<Value>(
            "An invalid argument was passed to a 'TextBuilder' data type method.".to_string(),
            "ArgumentOutOfRange",
        );
    }
    let from = start as usize - 1;
    let mut out = u[..from].to_vec();
    out.extend_from_slice(&u[from + count as usize..]);
    let cut = from_u16(&out, "TextBuilder.Remove")?;
    with_string(&h, |s| *s = cut.into());
    Ok(Value::Boolean(true))
}

/// `EnsureCapacity(N)` makes the capacity at least N and answers true; N above the maximum is an overflow; zero and a negative N
/// change nothing (corpus:"LT TxC TB Capacity"/EnsureCapacity_Basics).
fn tb_ensure_capacity(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let n = int(a, 0)?;
    if n > i64::from(i32::MAX) {
        return crate::native::raise("Arithmetic operation resulted in an overflow.", "AL:Overflow");
    }
    // A negative capacity whose answer is used answers false and changes nothing, on an empty builder and on one holding 'abc',
    // with capacity 16 and 50 (corpus:"LT AX Filler Builder AutoFmt"/EnsureCapacityMinus1_EmptyBuilders, corpus:"LT AX Filler Builder AutoFmt"/EnsureCapacityMinus1_AbcBuilders, `Ret := TB.EnsureCapacity(-1)`
    // in a TryFunction; corpus:"LT TxC TB Capacity"/EnsureCapacity_Basics raises nothing either). Called as a statement on a builder that holds text it
    // is an argument error (corpus:"LT P144 TB Capacity"/P144_EnsureCapacity_Negative: 'abc' appended,
    // capacity 16). Called as a statement on an empty builder is not pinned.
    if n < 0 {
        if ctx.ret_used() {
            return Ok(Value::Boolean(false));
        }
        if with_string(&h, |s| !s.is_empty()) {
            return crate::native::raise::<Value>(
                "An invalid argument was passed to a 'TextBuilder' data type method.".to_string(),
                "ArgumentOutOfRange",
            );
        }
        return unsupported(
            "TextBuilder.EnsureCapacity of a negative number on an empty builder, as a statement (not pinned)",
        );
    }
    if n > i64::from(capacity_of(&h)) {
        let s = with_string(&h, std::mem::take);
        *h.borrow_mut() = LibraryValue::TextCap(s, n as i32);
    }
    Ok(Value::Boolean(true))
}

fn tb_replace(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let (old, new) = (tb_text(a, 0)?, tb_text(a, 1)?);
    if old.is_empty() {
        return crate::native::raise::<Value>(
            "An invalid argument was passed to a 'TextBuilder' data type method.".to_string(),
            "Argument",
        );
    }
    with_string(&h, |s| {
        if s.has_lone() || old.has_lone() || new.has_lone() {
            // Replace unit by unit keeps a lone half (LtSurrogateHalves.al Ops_tb_2).
            crate::text::half_kept(&[s, &old, &new]);
            *s = crate::text::Txt::from_units(&replace_units(&s.units(), &old.units(), &new.units()));
        } else {
            *s = s.replace(old.as_str(), new.as_str()).into();
        }
    });
    grow_capacity(&h);
    Ok(Value::Boolean(true))
}

/// `AddText(Text or BigText [, Position])`: appends; with a position the text goes in before that character, at the end when the
/// position is past it, and a position below 1 is the range error of INSSTR (corpus:"LT P93 BigText":
/// 95-235, a BigText added to itself included).
fn bt_add_text(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let t = match a.first() {
        Some(Value::Library(_, o)) => match &*o.borrow() {
            LibraryValue::Text(s) | LibraryValue::TextCap(s, _) => s.to_string(),
            LibraryValue::Empty => String::new(),
            _ => return unsupported("BigText.AddText of something that is no BigText"),
        },
        // Rendered content is carried at the end (ADR-040 amendment 2026-11-12, P2; `rendered_text::guard` refuses a position).
        Some(Value::Text(t)) if t.has_marker() && crate::rendered_text::carried(t.audited_str()) => t.to_string(),
        _ => text(a, 0)?.to_string(),
    };
    if a.len() > 1 {
        let pos = int(a, 1)?;
        if pos < 1 {
            return Err(permitted("INSSTR", 3, pos, "1", INT_MAX));
        }
        let mut u = with_string(&h, |s| u16s(s));
        let at = (pos as usize - 1).min(u.len());
        u.splice(at..at, t.encode_utf16());
        let joined = from_u16(&u, "BigText.AddText")?;
        with_string(&h, |s| *s = joined.into());
        return Ok(Value::Null);
    }
    with_string(&h, |s| s.push_str(&t));
    Ok(Value::Null)
}

/// `Read(InStream)`: answers true and REPLACES the text the BigText holds
/// (corpus:"PE BigText Probe"/Read_Utf8BytesAsWindows1252, corpus:"PE BigText Probe"/Read_IntoBigTextThatHasText_ReplaceOrAppend, corpus:"PE BigText Probe"/Read_EmptyStream_AndTwice).
fn bt_read(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    // A whole read of rendered report content gives its mark (ADR-040 amendment 2026-11-12, A2; `rendered_text`).
    let text = match crate::rendered_text::read_in(a.first(), false, "BigText.Read") {
        Some(read) => read?,
        None => crate::stream_bigtext::read_all_text(&mut a[0])?,
    };
    with_string(&h, |s| *s = text.into());
    Ok(Value::Boolean(true))
}

/// `Write(OutStream)`: appends the text in the stream's encoding (see `stream_bigtext::write_bigtext`).
fn bt_write(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let text = with_string(&h, |s| s.clone());
    crate::stream_bigtext::write_bigtext(&mut a[0], &text)?;
    Ok(Value::Null)
}

fn bt_length(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    Ok(Value::Integer(with_string(&h, |s| Value::text_len(s)) as i32))
}

/// 1-based position of the first occurrence, 0 when absent (corpus:"Test System Extended" BigTextTextPos_*).
fn bt_text_pos(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let (hay, needle) = (with_string(&h, |s| u16s(s)), u16s(&text(a, 0)?));
    // An empty text is not found, in an empty BigText and in one with text (corpus:"LT StT BigText"/EmptyBigText#'textpos-empty' `textpos-empty`, corpus:"LT StT BigText"/TextPosForms#'empty' `empty`).
    if needle.is_empty() {
        return Ok(Value::Integer(0));
    }
    Ok(Value::Integer(find(&hay, &needle, 0).map_or(0, |p| p as i32 + 1)))
}

/// `GetSubText(var Text, Position [, Length])`; returns the number of characters.
/// `GetSubText(var Text or BigText, Position [, Length])` answers the number of characters it gives: from the position to the end,
/// or at most Length; a position past the end gives nothing. A position below 1 and a negative length are the range errors of
/// COPYSTR (corpus:"LT P93 BigText"). Both at once, and an empty part into a BigText that holds
/// text, are not pinned.
fn bt_get_sub_text(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let h = string_of(r)?;
    let u = with_string(&h, |s| u16s(s));
    let pos = int(a, 1)?;
    let len = if a.len() > 2 { Some(int(a, 2)?) } else { None };
    if pos < 1 && len.is_some_and(|l| l < 0) {
        return unsupported("BigText.GetSubText with a position below 1 and a negative length (not pinned)");
    }
    if pos < 1 {
        return Err(permitted("COPYSTR", 2, pos, "1", INT_MAX));
    }
    if let Some(l) = len.filter(|l| *l < 0) {
        return Err(permitted("COPYSTR", 3, l, "0", INT_MAX));
    }
    let from = (pos as usize - 1).min(u.len());
    let to = len.map_or(u.len(), |l| (from + l as usize).min(u.len()));
    let part = from_u16(&u[from..to], "BigText.GetSubText")?;
    let n = (to - from) as i32;
    match &mut a[0] {
        Value::Library(_, t)
            if !matches!(
                &*t.borrow(),
                LibraryValue::Text(_) | LibraryValue::TextCap(..) | LibraryValue::Empty
            ) =>
        {
            return unsupported("BigText.GetSubText into something that is no BigText");
        }
        Value::Library(_, t) => {
            let holds = match &*t.borrow() {
                LibraryValue::Text(s) | LibraryValue::TextCap(s, _) => !s.is_empty(),
                _ => false,
            };
            if part.is_empty() && holds {
                return unsupported("BigText.GetSubText of nothing into a BigText that holds text (not pinned)");
            }
            if !part.is_empty() {
                *t.borrow_mut() = LibraryValue::Text(part.into());
            }
        }
        v => *v = Value::Text(part.into()),
    }
    Ok(Value::Integer(n))
}

// --------------------------------------------------------------- dispatch

pub fn native_for(sig: &Signature) -> Option<NativeFn> {
    let params: Vec<&str> = sig.params.iter().map(|p| p.ty.as_str()).collect();
    let f: NativeFn = match (sig.receiver.as_str(), sig.name.as_str(), params.as_slice()) {
        ("Text" | "Label", "Contains", [_]) => contains,
        ("Text" | "Label", "StartsWith", [_]) => starts_with,
        ("Text" | "Label", "EndsWith", [_]) => ends_with,
        ("Text" | "Label", "IndexOf", _) => index_of,
        ("Text" | "Label", "LastIndexOf", _) => last_index_of,
        ("Text" | "Label", "IndexOfAny", _) => index_of_any,
        ("Text" | "Label", "ToUpper", []) => to_upper,
        ("Text" | "Label", "ToLower", []) => to_lower,
        ("Text" | "Label", "Trim", []) => trim,
        ("Text" | "Label", "TrimStart", _) => trim_start,
        ("Text" | "Label", "TrimEnd", _) => trim_end,
        ("Text" | "Label", "Replace", [_, _]) => replace,
        ("Text" | "Label", "Remove", _) => remove,
        ("Text" | "Label", "Substring", _) => substring,
        ("Text" | "Label", "PadLeft", _) => pad_left,
        ("Text" | "Label", "PadRight", _) => pad_right,
        // A Label has Split like a Text (corpus:"PV Label Foreach Probe", staging 8217373).
        ("Text" | "Label", "Split", _) => split,
        ("Text", "ConvertStr", [_, _, _]) => convert_str,
        ("Text", "DelChr", _) => del_chr,
        ("Text", "IncStr", _) => inc_str,
        ("Text", "PadStr", _) => pad_str,
        ("Text", "DelStr", _) => del_str,
        ("Text", "InsStr", [_, _, _]) => ins_str,
        ("Text", "SelectStr", [_, _]) => select_str,
        ("SecretText", "IsEmpty", []) => secret_is_empty,
        ("SecretText", "Unwrap", []) => secret_unwrap,
        ("SecretText", "SecretStrSubstNo", _) => secret_str_subst_no,
        ("TextBuilder", "Append", [_]) => tb_append,
        ("TextBuilder", "AppendLine", _) => tb_append_line,
        ("TextBuilder", "ToText", _) => tb_to_text,
        ("TextBuilder", "Length", _) => tb_length,
        ("TextBuilder", "Clear", []) => tb_clear,
        ("TextBuilder", "Capacity", _) => tb_capacity,
        ("TextBuilder", "Insert", [_, _]) => tb_insert,
        ("TextBuilder", "Remove", [_, _]) => tb_remove,
        ("TextBuilder", "EnsureCapacity", [_]) => tb_ensure_capacity,
        ("TextBuilder", "Replace", [_, _]) => tb_replace,
        ("TextBuilder", "Replace", [_, _, _, _]) => tb_replace_range,
        ("BigText", "AddText", ["Text" | "BigText", ..]) => bt_add_text,
        ("BigText", "Read", [_]) => bt_read,
        ("BigText", "Write", [_]) => bt_write,
        ("BigText", "Length", []) => bt_length,
        ("BigText", "TextPos", [_]) => bt_text_pos,
        ("BigText", "GetSubText", ["Text" | "BigText", ..]) => bt_get_sub_text,
        _ => return None,
    };
    Some(f)
}

#[cfg(test)]
mod find_ascii_tests {
    use super::find_ascii;

    /// The search finds what `str::find` finds, the first place, for every shape of hay and needle.
    #[test]
    fn it_finds_what_str_find_finds() {
        let hays = [
            "",
            "a",
            "ab",
            "abc",
            "aab",
            "aaab",
            "abab",
            "xxabcxxabc",
            "mississippi",
            "a b c",
            "aaaaa",
        ];
        let needles = [
            "a", "b", "ab", "abc", "aab", "ss", "issi", "pi", "abcd", "zz", "aaaaaa", " ",
        ];
        for h in hays {
            for n in needles {
                assert_eq!(find_ascii(h.as_bytes(), n.as_bytes()), h.find(n), "{h:?} {n:?}");
            }
        }
        assert_eq!(find_ascii(b"abc", b""), None);
    }
}

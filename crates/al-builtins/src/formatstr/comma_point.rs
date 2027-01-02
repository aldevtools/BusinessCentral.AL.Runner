//! `<Comma,x>` in a format string: the one owner of every string with such an element (al-runner issues 10006, 10007, 10032
//! and 12214). Pinned by the codeunits 74380-74384 in format-evaluate/format-comma/ (corpus:"FC Comma Decimal",
//! corpus:"FC Comma Integer", corpus:"FC Comma Date And Time", corpus:"FC Comma DateTime" and corpus:"FC Comma Language"),
//! corpus:"LT FCM Tests" and corpus:"DT Format Second Dec Comma"; measured further by corpus PR 2963 (not yet pinned).
//!
//! The rule, one for every type:
//! - A `<Comma,x>` element with exactly one character x, not `<` or `>`, writes nothing. `<Comma>`, `<Comma,>` and
//!   `<Comma,..>` are the invalid-format error (FormatCommaDecimal.al:33, :63; FormatCommaDateTime.al:32;
//!   FormatCommaDateTimeValue.al:82).
//! - Directly after a code that writes a decimal point ([`writes_point`]) it is that point, for this code alone. The last
//!   of several elements wins (FormatCommaDecimal.al:63). Anywhere else it changes nothing (FormatCommaDecimal.al:87;
//!   corpus:"LT FCM Tests"/Format_CommaBeforeDecimals_Decimal).
//! - It does not change which codes a type takes. The rest of the text is the text of the string without the elements.
//! - The language does not change the text (FormatCommaLanguage.al:31-515, GlobalLanguage 1031 and 1036).
//!
//! Entry: [`serve`]. The tables [`CELLS`] and [`PINNED_END`] and [`pinned_time`] do not decide the text: they say which
//! strings the pinned corpus measures. Every other string runs under the assumption `format-comma-element`.

use super::{
    FieldPlaces, INVALID_FORMAT_MARK, RAISE_MARK, code, fit_length, format_pieces, region, second_dec, separators,
    write_point,
};
use crate::assumptions::{Assumption, add_hit_bits, assume, take_hit_bits};
use crate::describe::Describe;
use crate::format::{FormatCtx, WithoutRegion, pad};
use crate::value::Value;
use rust_decimal::{Decimal, RoundingStrategy};

/// The value types of the measured rows.
#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Decimal,
    Integer,
    BigInteger,
    Date,
    ClosingDate,
    Time,
    DateTime,
    Duration,
    Text,
    Boolean,
}

const NUMBERS: &[Kind] = &[Kind::Decimal, Kind::Integer, Kind::BigInteger];
const WHOLE: &[Kind] = &[Kind::Integer, Kind::BigInteger];
const DECIMAL: &[Kind] = &[Kind::Decimal];
const TEXT_DATE: &[Kind] = &[Kind::Text, Kind::Date, Kind::ClosingDate];
const DURATION: &[Kind] = &[Kind::Duration, Kind::DateTime];
/// Every language, with a report region, field places and a length too.
const ANY: &[i32] = &[];
const EN: &[i32] = &[1033];
const ALL: &[i32] = &[1033, 1031, 1036];
const DE_FR: &[i32] = &[1031, 1036];

macro_rules! p23 {
    () => {
        "<Precision,2:3><Sign><Integer><Decimals>"
    };
}
macro_rules! ymd {
    () => {
        "<Year4>-<Month,2>-<Day,2>"
    };
}
macro_rules! hms {
    () => {
        "<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>"
    };
}

/// The pinned strings: the types, the exact format string and the languages it was measured under. A row with languages is
/// measured with Length 0, no field places and no report region.
const CELLS: &[(&[Kind], &str, &[i32])] = &[
    // FormatCommaFormatString.al:37-200 and corpus:"LT FCM Tests"/Format_CommaOnOtherTypes, Format_CommaWithoutDecimals_OtherTypes:
    // the element alone, and number codes on a value that is no number.
    (NUMBERS, "<Comma,.>", ANY),
    (TEXT_DATE, "<Comma,.>", ANY),
    (DURATION, "<Comma,.>", ANY),
    (&[Kind::Integer], "<Decimals><Comma,.>", ANY),
    (TEXT_DATE, "<Decimals><Comma,.>", ANY),
    (TEXT_DATE, "<Sign><Integer><Decimals><Comma,.>", ANY),
    (TEXT_DATE, "<Sign><Integer><Decimals><Comma,,>", ANY),
    (TEXT_DATE, "<Sign><Integer><Decimals><Comma>", ANY),
    (TEXT_DATE, "<Integer><Comma,.><Decimals>", ANY),
    (TEXT_DATE, "<Integer><Comma,,><Decimals>", ANY),
    (TEXT_DATE, "<Integer Thousand><Comma,.><Decimals,3>", ANY),
    (DURATION, "<Integer><Comma,,><Decimals>", ANY),
    (DURATION, "<Integer Thousand><Comma,.><Decimals>", ANY),
    (DURATION, "<Integer Thousand><Comma,.>", ANY),
    // corpus:"LT FCM Tests"/Format_CommaWithThousandAndWidth_Decimal and corpus:"LT Y7 Format Prec 0:3 Comma"/Y7_Comma_First_Prec03.
    (DECIMAL, "<Integer,10><Comma,.><Decimals,3>", ANY),
    (DECIMAL, "<Integer Thousand,12><Comma,.><Decimals,3>", ANY),
    (DECIMAL, "<Integer,8><Filler Character,0><Comma,.><Decimals,2>", ANY),
    (DECIMAL, "<Comma,.><Precision,0:3><Sign><Integer><Decimals>", ANY),
    // FormatCommaMore.al:541 `bare_`, :571 `first_`, `mid_`, :620 Format_Std0CommaComma_OtherTypes_En.
    (DECIMAL, "<Precision,1:1><Standard Format,0><Comma>", ANY),
    (DECIMAL, "<Comma,,><Precision,1:1><Standard Format,0>", ANY),
    (DECIMAL, "<Precision,1:1><Comma,,><Standard Format,0>", ANY),
    (WHOLE, "<Precision,1:1><Standard Format,0><Comma,,>", ANY),
    (WHOLE, "<Standard Format,0><Comma,,>", ANY),
    // FormatCommaDecimal.al:33-117 and FormatCommaInteger.al:32-740 (1234.5678, negatives, zero, whole numbers, 0.5, 0.0005,
    // 99999.9996, 1234567.891; Integer and BigInteger 1234, -1234, 0 and the maximum).
    (NUMBERS, concat!(p23!(), "<Comma,.>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,,>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma, >"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,x>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,;>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,>"), EN),
    (NUMBERS, concat!(p23!(), "<Comma,..>"), EN),
    (NUMBERS, concat!(p23!(), "<Comma,.><Comma,,>"), EN),
    (NUMBERS, concat!(p23!(), "<Comma,.>X"), EN),
    (NUMBERS, concat!("<Comma,.>", p23!()), EN),
    (NUMBERS, "<Precision,2:3><Comma,.><Sign><Integer><Decimals>", EN),
    (NUMBERS, "<Precision,2:3><Sign><Comma,.><Integer><Decimals>", EN),
    (NUMBERS, "<Precision,2:3><Sign><Integer><Comma,.><Decimals>", EN),
    (NUMBERS, "<Precision,2:3><Sign><Integer><Comma,.>", EN),
    (NUMBERS, "<Precision,2:3><Comma,.>", EN),
    (NUMBERS, "<Precision,2:3><Standard Format,0><Comma,.>", EN),
    (
        NUMBERS,
        "<Precision,2:3><Sign><Integer Thousand><Decimals><Comma,.>",
        EN,
    ),
    (NUMBERS, "<Precision,1:4><Sign><Integer><Decimals><Comma,.>", EN),
    (NUMBERS, "<Precision,0:0><Sign><Integer><Decimals><Comma,.>", EN),
    (&[Kind::BigInteger], "<Decimals><Comma,.>", EN),
    // FormatCommaLanguage.al:31-200: the string without the element, under 1031 and 1036.
    (&[Kind::Decimal], p23!(), DE_FR),
    // FormatCommaDateTime.al:32-195 (2024-03-05 and 0D).
    (&[Kind::Date], concat!(ymd!(), "<Comma,.>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,,>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma, >"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,x>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,;>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,.><Comma,,>"), EN),
    (&[Kind::Date], concat!(ymd!(), "<Comma,.>Z"), EN),
    (&[Kind::Date], concat!("<Comma,.>", ymd!()), EN),
    (&[Kind::Date], "<Year4><Comma,.>-<Month,2>-<Day,2>", EN),
    (&[Kind::Date], "<Year4>-<Month,2><Comma,.>-<Day,2>", EN),
    (&[Kind::Date], "<Day,2><Comma,,><Month,2>", EN),
    (&[Kind::Date], "<Standard Format,0><Comma,.>", ALL),
    (&[Kind::Date], "<Standard Format,1><Comma,.>", EN),
    (&[Kind::Date], "<Standard Format,9><Comma,.>", EN),
    (&[Kind::Date, Kind::Time, Kind::DateTime], "<Comma>", EN),
    // FormatCommaDateTime.al:196-630 (14:30:59.123, 14:30:59, 09:05:00.050, 00:00:00, 23:59:59.999).
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma>"), ALL),
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma,.><Comma,,>"), EN),
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma,.><Thousands>"), EN),
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma,.>Z"), EN),
    // FormatCommaDateTimeValue.al:32-600 (2024-03-05 14:30:59.123, 0, 50 and 999 ms, midnight, 0DT).
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma>"),
        ALL,
    ),
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.>Z"),
        ALL,
    ),
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.><Comma,,>"),
        EN,
    ),
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.><Thousands>"),
        EN,
    ),
];

/// The Decimal strings that end in one `<Comma,x>` element and that the corpus pins: the string without the element, the
/// characters x measured after it. A number reaches the strings only without a length (`formatstr::format_with_places`).
const PINNED_END: &[(&str, &[char])] = &[
    ("<Sign><Integer><Decimals>", &['.', ',']),
    // corpus:"LT FCM Tests" Format_SignIntegerDecimalsWidth3Comma_Lang1033/_Lang2055/_Lang1031 (BC 27, 28, 29): width 3
    // includes the point; a longer fraction is `***`, not rounded.
    ("<Sign><Integer><Decimals,3>", &['.']),
    ("<Decimals>", &['.']),
    // TP_Format_PrecisionStrings on corpus branch al-runtime-rs-staging-pub-tp (`p2comma.`, `p2comma,`, `p2thousand`):
    // `1,234,50` for `<Precision,2:2><Integer Thousand><Decimals><Comma,,>` of 1234.5.
    ("<Precision,2:2><Sign><Integer><Decimals>", &['.', ',']),
    ("<Precision,2:2><Integer Thousand><Decimals>", &[',']),
    // TQ_Format_PrecisionComma on corpus branch al-runtime-rs-staging-pub-tq: `1235`, `1,234.568`, `1234,568` of 1234.56789.
    ("<Precision,0:0><Integer><Decimals>", &[',']),
    ("<Precision,1:3><Integer Thousand><Decimals>", &['.']),
    // Corpus master (corpus PR 871: corpus:"LT NP4 Format Json" NP4_Format_Precision33_CommaDot, _OtherCommaChars): the
    // character after `Comma,` is the decimal point, whatever it is (`1234;568`, `1234 568`, `1234x568`).
    ("<Precision,3:3><Sign><Integer><Decimals>", &[',', '.', ';', ' ', 'x']),
    ("<Precision,0:3><Sign><Integer><Decimals>", &['.']),
    ("<Precision,3:5><Sign><Integer><Decimals>", &['.']),
    ("<Precision,3:3><Sign><Integer Thousand><Decimals>", &['.']),
    // Corpus master (corpus PR 886) corpus:"LT Y7 Format Prec 0:3 Comma"/Y7_Prec03_Sign_IntegerThousand_Decimals_Comma,
    // Y7_Prec03_Integer_Decimals_Comma: with `<Integer Thousand>` and without `<Sign>`.
    ("<Precision,0:3><Sign><Integer Thousand><Decimals>", &['.']),
    ("<Precision,0:3><Integer><Decimals>", &['.']),
    // FormatCommaMore.al:258-640 (GlobalLanguage 1031 writes what 1033 writes). Standard Format 0, 1, 2 and 9 write the
    // decimal point as x and keep the thousands commas (:294-370, :408-540); 3 and 4 ignore the element (:484, :503).
    ("<Precision,1:1><Standard Format,0>", &[',', '.', ';']),
    ("<Standard Format,0>", &[',', '.']),
    ("<Precision,2:2><Standard Format,0>", &[',']),
    ("<Precision,0:2><Standard Format,0>", &[',']),
    ("<Precision,1:1><Standard Format,1>", &[',']),
    ("<Precision,1:1><Standard Format,2>", &[',']),
    ("<Precision,1:1><Standard Format,3>", &[',']),
    ("<Precision,1:1><Standard Format,4>", &[',']),
    ("<Standard Format,9>", &[',']),
];

/// Two Decimal strings keep the `.` of their element under a report region, though the element comes before the decimals.
const KEEPS_ITS_POINT: [&str; 2] = [
    "<Integer><Comma,.><Decimals>",
    "<Comma,.><Precision,0:3><Sign><Integer><Decimals>",
];

/// Measured on a Date, a Time and a DateTime: the invalid-format error (corpus PR 2963, FormatCommaElementTypes.al `plain`).
const NUMBER_STRING: &str = "<Sign><Integer Thousand><Decimals>";

/// The strings measured on 0D, 0T and 0DT (corpus PR 2963, FormatCommaElementTypes.al, the Date, Time and DateTime tests).
const MEASURED_UNDEFINED: [&str; 11] = [
    NUMBER_STRING,
    "<Sign><Integer Thousand><Decimals><Comma,,>",
    "<Sign><Integer Thousand><Comma,,><Decimals>",
    "<Comma,,>",
    "<Integer><Comma,,>",
    "<Integer Thousand><Comma,,>",
    "<Sign><Integer Thousand><1000Character,.><Decimals><Comma,,>",
    "<Decimals><Comma,,>",
    "<Standard Format,0><Comma,,>",
    "<Integer><Comma,z>",
    "<Sign><Integer Thousand><Decimals><Comma>",
];

/// A `<Comma,x>` element: x, and the length of the text before it in the string without the elements.
pub(super) type Element = (char, usize);

/// Why [`split`] cannot read a string: an element without exactly one character (the invalid-format error), or a code that
/// only starts like the element, or has no end.
enum Broken {
    Invalid,
    Unread,
}

/// The string without its `<Comma,..>` elements, and the elements.
fn split(template: &str) -> Result<(String, Vec<Element>), Broken> {
    let mut stripped = String::new();
    let mut elements = Vec::new();
    let mut rest = template;
    while let Some(at) = rest.find("<Comma") {
        stripped.push_str(&rest[..at]);
        let close = rest[at..].find('>').ok_or(Broken::Unread)?;
        let mut arg = rest[at + "<Comma".len()..at + close].chars();
        match (arg.next(), arg.next(), arg.next()) {
            (Some(','), Some(x), None) if x != '<' => elements.push((x, stripped.len())),
            (None | Some(','), ..) => return Err(Broken::Invalid),
            _ => return Err(Broken::Unread),
        }
        rest = &rest[at + close + 1..];
    }
    stripped.push_str(rest);
    Ok((stripped, elements))
}

/// The `<Precision,A:B>` pairs of the measured strings that the pinned gate in `numeric_of` does not take.
const PRECISION_PAIRS: &[(u32, u32)] = &[(2, 3), (1, 4), (0, 1)];

fn kind(v: &Value) -> Option<Kind> {
    Some(match v {
        Value::Decimal(_) => Kind::Decimal,
        Value::Integer(_) => Kind::Integer,
        Value::BigInteger(_) => Kind::BigInteger,
        Value::Date(_, false) => Kind::Date,
        Value::Date(_, true) => Kind::ClosingDate,
        Value::Time(_) => Kind::Time,
        Value::DateTime(_) => Kind::DateTime,
        Value::Duration(_) => Kind::Duration,
        Value::Text(_) => Kind::Text,
        Value::Boolean(_) => Kind::Boolean,
        _ => return None,
    })
}

/// Whether `code` writes a decimal point that a `<Comma,x>` directly after it names. `None`: not measured.
fn writes_point(k: Kind, code: &str, any_case: bool) -> Option<bool> {
    let (name, arg) = code.split_once(',').map_or((code, None), |(n, a)| (n, Some(a.trim())));
    let is = |known: &str| name.eq_ignore_ascii_case(known);
    match k {
        Kind::Decimal if is("Decimals") || is("Decimal") => Some(true),
        Kind::Decimal if is("Standard Format") => match arg {
            Some("0" | "1" | "2" | "9") => Some(true),
            Some("3" | "4") => Some(false),
            _ => None,
        },
        Kind::Time | Kind::DateTime => {
            let canonical = matches!(code, "Second dec" | "Second dec.");
            Some(canonical || any_case && is_second_dec(code))
        }
        _ => Some(false),
    }
}

/// `<Second dec>` or `<Second dec.>` in any case, with or without a width.
fn is_second_dec(code: &str) -> bool {
    second_dec::without_width(code.split(',').next().unwrap_or(code))
}

/// The elements that name the point of a `<Second dec>`: the last one directly behind each such code, with the code.
/// Pin: corpus PR 2963, FormatCommaElementSecondDecRegion.al.
fn behind_second_dec<'a>(stripped: &'a str, elements: &'a [Element]) -> impl Iterator<Item = (char, &'a str)> {
    elements.iter().enumerate().filter_map(move |(i, &(x, at))| {
        let (_, code) = stripped[..at].strip_suffix('>')?.rsplit_once('<')?;
        let last = elements[i + 1..].iter().all(|(_, later)| *later != at);
        (last && is_second_dec(code)).then_some((x, code))
    })
}

/// What a string's elements do.
#[derive(Default)]
pub(super) struct Points {
    /// The number of a code among the codes of the string, and the character that code writes as its decimal point.
    /// `None`: the region's (`region::point_before_decimals`).
    points: Vec<(usize, Option<char>)>,
    /// The `<Precision,A:B>` pairs the string may use on top of the pinned ones.
    pub(super) precision_pairs: &'static [(u32, u32)],
    /// An element at a place whose effect no cell measures.
    unmeasured: bool,
}

impl Points {
    fn read(k: Kind, stripped: &str, elements: &[Element], any_case: bool) -> Self {
        // The codes with the place where each one ends.
        let mut codes = Vec::new();
        let mut end = 0;
        while let Some((code, open)) = stripped[end..].find('<').and_then(|open| {
            let inner = &stripped[end + open + 1..];
            inner.find('>').map(|close| (&inner[..close], open))
        }) {
            end += open + code.len() + 2;
            codes.push((code, end));
        }
        let mut read = Points::default();
        for &(x, at) in elements {
            let Some(n) = codes.iter().position(|(_, end)| *end == at) else {
                continue;
            };
            match writes_point(k, codes[n].0, any_case) {
                Some(true) => {
                    read.points.retain(|(i, _)| *i != n);
                    read.points.push((n, Some(x)));
                }
                // An element behind `<Second dec>` that is not read here keeps that code's `.` under every region. Behind
                // another code of a Time or DateTime it changes nothing (FormatCommaElement.al
                // `SecondDec_ElementNotDirectlyBehind_ChangesNothing`); on a Decimal that is not measured.
                Some(false) if matches!(k, Kind::Time | Kind::DateTime) => {
                    if is_second_dec(codes[n].0) {
                        read.points.retain(|(i, _)| *i != n);
                        read.points.push((n, Some('.')));
                    }
                }
                Some(false) => {
                    let earlier = codes[..n]
                        .iter()
                        .any(|(c, _)| writes_point(k, c, any_case) != Some(false));
                    read.unmeasured |= x != '.' && earlier;
                }
                None => read.unmeasured = true,
            }
        }
        read
    }

    /// What the code `text`, the piece `piece` of the string (codes are the odd pieces), writes.
    pub(super) fn code(
        &self,
        v: &Value,
        piece: usize,
        text: &str,
        numeric: Option<&super::Numeric>,
        ctx: &dyn FormatCtx,
    ) -> Result<String, String> {
        let Some((_, x)) = self.points.iter().find(|(n, _)| 2 * n + 1 == piece) else {
            return code(v, text, numeric, ctx);
        };
        // This call only keeps the region's refusals: the text comes from the second one, so its marks are dropped.
        let before = take_hit_bits();
        let read = code(v, text, numeric, ctx);
        take_hit_bits();
        add_hit_bits(before);
        read?;
        let plain = code(v, text, numeric, &WithoutRegion(ctx))?;
        Ok(write_point(plain, *x, v, ctx))
    }
}

/// Length 0, no field places and the session's own region.
pub(super) fn plain_call(length: i32, places: FieldPlaces, ctx: &dyn FormatCtx) -> bool {
    length == 0 && matches!(places, (0, false, _)) && ctx.region().is_none() && ctx.region_unpinned().is_none()
}

/// What the entry of the assumption covers: a string that is not pinned, on a plain call, on no closing date. 0D, 0T and 0DT
/// take only the strings that have a cell for them. No cell of it has a filler character.
fn covered(v: &Value, k: Kind, template: &str, plain_call: bool) -> bool {
    let undefined = matches!(v, Value::Date(0, _) | Value::Time(0) | Value::DateTime(0));
    let filler = template.to_ascii_lowercase().contains("<filler character");
    plain_call && !filler && k != Kind::ClosingDate && (!undefined || MEASURED_UNDEFINED.contains(&template))
}

/// Whether [`CELLS`] has the string for this value and call.
fn pinned_cell(v: &Value, k: Kind, template: &str, plain_call: bool, ctx: &dyn FormatCtx) -> bool {
    CELLS.iter().any(|(kinds, t, langs)| {
        *t == template
            && kinds.contains(&k)
            && (langs.is_empty() || (plain_call && langs.contains(&ctx.language()) && !negative_to_zero(v, template)))
    })
}

/// The pinned strings of a Time and a DateTime (corpus:"DT Format Second Dec Comma"/Time_Format_SecondDecComma, _More,
/// DateTime_Format_SecondDecComma): no element is directly after `<Second dec>` or `<Second dec.>`, or only one is, and it
/// ends the string.
fn pinned_time(k: Kind, stripped: &str, elements: &[Element]) -> bool {
    let mut after = elements.iter().filter(|(_, at)| {
        ["<Second dec>", "<Second dec.>"]
            .iter()
            .any(|d| stripped[..*at].ends_with(d))
    });
    matches!(k, Kind::Time | Kind::DateTime)
        && after.next().is_none_or(|(_, at)| *at == stripped.len())
        && after.next().is_none()
}

/// A negative Decimal that `<Precision,A:B>` rounds to zero: no cell has one (the measured negatives are -0.5 and -1234.5678).
fn negative_to_zero(v: &Value, template: &str) -> bool {
    let Value::Decimal(d) = v else { return false };
    let spelled = super::canonical_template(template, true);
    let Some(max) = spelled
        .as_deref()
        .unwrap_or(template)
        .split_once("<Precision,")
        .and_then(|(_, r)| r.split_once('>'))
        .and_then(|(p, _)| p.split_once(':'))
        .and_then(|(_, b)| b.parse::<u32>().ok())
    else {
        return false;
    };
    d.is_sign_negative()
        && !d.is_zero()
        && d.round_dp_with_strategy(max, RoundingStrategy::MidpointAwayFromZero) == Decimal::ZERO
}

/// `<Precision,1:1><Standard Format,N>` with N 0 to 4 on a negative Decimal that it rounds to zero: the minus stays, `-0,0`
/// for 0, 1 and 2, `0.0-` for 3 and 4 (FormatCommaMore.al:446-503 `v_-0.04`, :571 `first_-0.04`). Only a string with an
/// element is measured.
fn negative_zero(v: &Value, stripped: &str) -> Option<Decimal> {
    let std = stripped
        .strip_prefix("<Precision,1:1><Standard Format,")?
        .strip_suffix('>')?;
    match v {
        Value::Decimal(d) if matches!(std, "0" | "1" | "2" | "3" | "4") && negative_to_zero(v, stripped) => {
            Some(d.abs())
        }
        _ => None,
    }
}

/// A code that only a number takes.
fn has_number_code(stripped: &str) -> bool {
    ["<Sign", "<Integer", "<Decimals"].iter().any(|c| {
        stripped.match_indices(c).any(|(at, c)| {
            [">", ",", " Thousand"]
                .iter()
                .any(|end| stripped[at + c.len()..].starts_with(end))
        })
    })
}

/// Whether a comma string's text longer than a `Format` length is cut to it: a Time, a positive length, language 1033 or
/// 1031, without a report format region or under a measured one (corpus PR 2963, FormatCommaElementSecondDecRegion.al,
/// `Length_*`). Every other call keeps its whole text: no cell cuts one. A Date or a DateTime with a length stops at the
/// gate of `format::length`.
fn cuts(v: &Value, length: i32, ctx: &dyn FormatCtx) -> bool {
    matches!(v, Value::Time(_))
        && length > 0
        && matches!(ctx.language(), 1033 | 1031)
        && second_dec::measured_session(ctx)
}

/// `Format(v, length, template)` of a string with a `<Comma` element, and of the few strings without one that only the cells
/// of this module measure; else `None` (the caller answers or refuses it).
pub(super) fn serve(
    v: &Value,
    length: i32,
    template: &str,
    places: FieldPlaces,
    ctx: &dyn FormatCtx,
) -> Option<Result<String, String>> {
    if template.contains("<Comma") {
        let text = with_elements(v, length, template, places, ctx);
        return Some(text.map(|out| {
            if !cuts(v, length, ctx) {
                return pad(out, length);
            }
            // Only a text the length shortens differs from main's.
            if out.chars().count() > length.unsigned_abs() as usize {
                assume(Assumption::FormatCommaElement);
            }
            fit_length(v, out, length)
        }));
    }
    let k = kind(v)?;
    if template == NUMBER_STRING
        && plain_call(length, places, ctx)
        && matches!(k, Kind::Date | Kind::Time | Kind::DateTime)
    {
        assume(Assumption::FormatCommaElement);
        return Some(Err(format!("{INVALID_FORMAT_MARK}{template}")));
    }
    if !pinned_cell(v, k, template, plain_call(length, places, ctx), ctx) {
        return None;
    }
    let points = Points {
        precision_pairs: PRECISION_PAIRS,
        ..Points::default()
    };
    Some(format_pieces(v, 0, template, places, &points, ctx))
}

/// The one string measured with both a `<Comma,x>` element and a filler character that no pin covers (assumption
/// `format-filler-element`).
const FILLED: &str = "<Integer,6><Comma,,><Filler Character,*><Decimals,4>|";

/// [`FILLED`]: an Integer and a BigInteger raise the invalid-format error; a Decimal writes what the string writes without
/// the `<Comma,,>`. `None`: a Decimal 0, a Decimal field with fewest places, a format region other than en-US, or another type.
fn filled_comma(v: &Value, places: FieldPlaces, ctx: &dyn FormatCtx) -> Option<Result<String, String>> {
    let region_measured =
        ctx.region_unpinned().is_none() && crate::format::region_in_force(ctx).is_none_or(|r| r == "en-US");
    let out = match v {
        Value::Integer(_) | Value::BigInteger(_) => Err(format!("{INVALID_FORMAT_MARK}{FILLED}")),
        Value::Decimal(d) if !d.is_zero() && places.0 == 0 && region_measured => {
            let without = FILLED.replace("<Comma,,>", "");
            format_pieces(v, 0, &without, places, &Points::default(), ctx)
        }
        _ => return None,
    };
    assume(Assumption::FormatFillerElement);
    Some(out)
}

fn with_elements(
    v: &Value,
    length: i32,
    template: &str,
    places: FieldPlaces,
    ctx: &dyn FormatCtx,
) -> Result<String, String> {
    let refuse = || {
        Err(format!(
            "format string `{template}`: this `<Comma` element is not measured on {}",
            v.describe()
        ))
    };
    let invalid = || Err(format!("{INVALID_FORMAT_MARK}{template}"));
    let Some(k) = kind(v) else { return refuse() };
    if template == FILLED {
        return filled_comma(v, places, ctx).unwrap_or_else(refuse);
    }
    let plain_call = plain_call(length, places, ctx);
    let mut pinned = pinned_cell(v, k, template, plain_call, ctx);
    let covered = covered(v, k, template, plain_call);
    // The error of a number code names the string as given (FormatCommaMore.al:118-123). A Time, and a DateTime without a
    // cell, keep the text without the elements: no cell shows the other one.
    let names_elements = match k {
        Kind::Time => false,
        Kind::DateTime => pinned,
        _ => true,
    };
    let (stripped, elements) = match split(template) {
        Ok(read) => read,
        Err(Broken::Unread) => return refuse(),
        Err(Broken::Invalid) => {
            // `<Comma>` after nothing but the codes of `separators` is pinned on every number (corpus:"LT FM Numeric"
            // Format_Integer_0_2, Format_Integer_1_2, Format_BigInteger_0_2).
            let head = template.split_once("<Comma>").and_then(|(head, _)| split(head).ok());
            pinned |= NUMBERS.contains(&k)
                && head.is_some_and(|(head, els)| els.len() < 2 && separators::parse(&head).is_some());
            if !pinned && !covered {
                return refuse();
            }
            if !pinned {
                assume(Assumption::FormatCommaElement);
            }
            return invalid();
        }
    };
    let keeps_point = k == Kind::Decimal && KEEPS_ITS_POINT.contains(&template);
    if !keeps_point && let Some(read) = separators::format(v, template, &stripped, &elements, covered, places, ctx) {
        return read;
    }
    if let [(x, at)] = elements[..] {
        pinned |= k == Kind::Decimal
            && at == stripped.len()
            && PINNED_END.iter().any(|(p, xs)| *p == stripped && xs.contains(&x));
    }
    pinned |= keeps_point;
    // A number string with a thousands character that `separators` declines is not read without its elements.
    if !pinned && NUMBERS.contains(&k) && stripped.contains("<1000Character,") {
        return refuse();
    }
    let zero = negative_zero(v, &stripped);
    // An element behind a `<Second dec>` is the point at every Length and under every measured region; elsewhere a
    // spelling main does not read keeps main's `.`.
    let takes_element = matches!(k, Kind::Time | Kind::DateTime)
        && behind_second_dec(&stripped, &elements).next().is_some()
        && matches!(places, (0, false, _))
        && second_dec::measured_session(ctx)
        && self::covered(v, k, template, true);
    // Only a text that differs from main's is marked: main reads the two pinned spellings, and with a `.` or no point
    // written every spelling gives the same.
    let differs = takes_element
        && behind_second_dec(&stripped, &elements).any(|(x, code)| {
            x != '.' && writes_point(k, code, false) == Some(false) && second_dec::writes_a_point(v, code)
        });
    let mut points = Points::read(k, &stripped, &elements, takes_element);
    let time_pinned = !differs && pinned_time(k, &stripped, &elements);
    if !pinned && !time_pinned {
        let to_zero = zero.is_none() && negative_to_zero(v, &stripped);
        if points.unmeasured || !(covered || takes_element) || to_zero {
            return refuse();
        }
    }
    if plain_call && !negative_to_zero(v, &stripped) {
        points.precision_pairs = PRECISION_PAIRS;
    }
    if keeps_point {
        // `<Decimals>` is the last code of both strings.
        let point = region::point_before_decimals(template, ctx);
        points.points = vec![(stripped.matches('<').count() - 1, point)];
    }
    let abs = zero.map(Value::Decimal);
    let places = if zero.is_some() { (0, false, false) } else { places };
    let out = match format_pieces(abs.as_ref().unwrap_or(v), 0, &stripped, places, &points, ctx) {
        Err(e) if !e.starts_with(INVALID_FORMAT_MARK) && !e.starts_with(RAISE_MARK) => {
            // A Time and a DateTime get here past the gate above (`pinned_time`): outside what the entry covers, the
            // refusal stays.
            if NUMBERS.contains(&k) || !has_number_code(&stripped) || !(pinned || covered) {
                return Err(e);
            }
            if names_elements {
                invalid()
            } else {
                Err(format!("{INVALID_FORMAT_MARK}{stripped}"))
            }
        }
        out => {
            pinned |= time_pinned;
            match out {
                Err(e) if e.starts_with(INVALID_FORMAT_MARK) && names_elements => invalid(),
                out => out,
            }
        }
    };
    if !pinned {
        // A Date or a Duration whose standard format writes a point: whether the element names it is not measured.
        let spelled = super::canonical_template(&stripped, false);
        let std_point = matches!(k, Kind::Date | Kind::Duration)
            && spelled.as_deref().unwrap_or(&stripped).contains("<Standard Format");
        if std_point && elements.iter().any(|(x, _)| *x != '.') && out.as_ref().is_ok_and(|o| o.contains('.')) {
            return refuse();
        }
        assume(Assumption::FormatCommaElement);
    }
    match (zero, out) {
        (Some(_), Ok(out)) => Ok(match out.strip_suffix(' ') {
            Some(digits) => format!("{digits}-"),
            None => format!("-{out}"),
        }),
        (_, out) => out,
    }
}

#[cfg(test)]
mod standard_format_tests;

#[cfg(test)]
mod tests {
    use super::*;
    use crate::assumptions::{clear_hits, take_hits};

    /// A session with a language and, optionally, a report format region.
    struct Session(i32, Option<&'static str>);
    impl FormatCtx for Session {
        fn enum_name(&self, _: u32, _: i32) -> String {
            String::new()
        }
        fn language(&self) -> i32 {
            self.0
        }
        fn region(&self) -> Option<String> {
            self.1.map(str::to_string)
        }
    }

    fn run(
        v: &Value,
        length: i32,
        template: &str,
        places: (u32, bool),
        ctx: &Session,
    ) -> Option<Result<String, String>> {
        clear_hits();
        let r = serve(v, length, template, (places.0, places.1, false), ctx);
        assert!(take_hits().is_empty(), "{template}: marks no assumption");
        r
    }

    /// The text of a string that only the assumption covers, or `None` when it is refused.
    fn assumed(v: &Value, template: &str, ctx: &Session) -> Option<Result<String, String>> {
        clear_hits();
        let r = serve(v, 0, template, (0, false, false), ctx).filter(|r| !is_refused(r));
        assert_eq!(take_hits().contains(&Assumption::FormatCommaElement), r.is_some());
        r
    }

    /// An element beside a `<Filler Character,c>`: only the pinned strings and [`FILLED`] have a cell. Every other string stays
    /// refused, in any spelling of the filler code.
    #[test]
    fn an_element_beside_a_filler_character_is_refused() {
        let en = Session(1033, None);
        let day = crate::format::day_from_civil(2026, 6, 15);
        let stamp = Value::DateTime((i64::from(day) - 1) * 86_400_000 + 13 * 3_600_000 + 1);
        for (v, template) in [
            (dec("12.5"), "<Integer,6><Filler Character,*><Decimals><Comma,,>"),
            (dec("12.5"), "<Integer,6><filler character,*><Decimals><Comma,,>"),
            (dec("12.5"), "<Integer,6><Comma,,><Filler Character,0><Decimals,4>|"),
            (dec("12.5"), "<Integer,6><Filler Character,*><Comma>"),
            (Value::Integer(12), "<Integer,6><Filler Character,*><Comma,,>"),
            (Value::BigInteger(12), "<Integer,6><Filler Character,*><Comma,,>"),
            (Value::Date(day, false), "<Day,4><Filler Character,*><Comma,,>"),
            (
                Value::Time(45_296_790),
                "<Hours24,4><Filler Character,*><second dec.><Comma,,>",
            ),
            (stamp, "<Hours24,4><Filler Character,*><Second dec.><Comma,,>Z"),
        ] {
            clear_hits();
            let r = serve(&v, 0, template, (0, false, false), &en);
            let hits = take_hits();
            // A Time keeps main's `.` for the respelled code.
            let time = matches!(v, Value::Time(_));
            assert!(r.as_ref().is_some_and(|r| is_refused(r) != time), "{template}: {r:?}");
            assert!(!hits.contains(&Assumption::FormatCommaElement), "{template}");
        }
    }

    fn is_refused(r: &Result<String, String>) -> bool {
        matches!(r, Err(e) if !e.starts_with(INVALID_FORMAT_MARK))
    }

    fn dec(s: &str) -> Value {
        Value::Decimal(s.parse().unwrap())
    }

    /// Corpus PR 2963, FormatCommaElement.al: the element names the point of the code directly before it, for this code alone;
    /// the last of two wins; before the decimals or after a literal it changes nothing. All marked.
    #[test]
    fn an_element_sets_the_point_of_the_code_before_it() {
        let en = Session(1033, None);
        for (template, want) in [
            ("<Precision,2:3><Sign><Integer><Comma,,><Decimals>", "1234.50"),
            ("<Sign><Integer Thousand><Decimals><Comma,;><Comma,,>", "1,234,5"),
            ("<Integer><Decimals><Comma,;><Decimals><Comma,,>", "1234;5,5"),
            ("<Sign><Integer Thousand><Decimals> EUR<Comma,,>", "1,234.5 EUR"),
            ("<Integer>.<Decimals><Comma,,>", "1234.,5"),
            ("<Integer>.5<Comma,,>", "1234.5"),
            (
                "<Sign><Integer Thousand><Decimals><Comma,,><1000Character,.>",
                "1,234,5",
            ),
            (
                "<Sign><Integer Thousand><1000Character,.><Decimals><Comma,,>",
                "1.234,5",
            ),
        ] {
            assert_eq!(
                assumed(&dec("1234.5"), template, &en),
                Some(Ok(want.into())),
                "{template}"
            );
        }
        // The point of a code further back, and a character that is not one: refused, and the error.
        let gap = "<Precision,2:2><Integer><Decimals><Sign><Comma,,>";
        assert_eq!(assumed(&dec("1234.5"), gap, &en), None);
        let lt = "<Sign><Integer><Decimals><Comma,<>";
        assert_eq!(
            assumed(&dec("1234.5"), lt, &en),
            Some(Err(format!("{INVALID_FORMAT_MARK}{lt}")))
        );
    }

    /// BC names the string as it was given, with its elements (FormatCommaMore.al:118-123, FormatCommaFormatString.al:147-152
    /// and :210-215). A Time has no such cell: its text names the string without the elements.
    #[test]
    fn the_error_names_the_string_with_its_elements() {
        let en = Session(1033, None);
        let day = crate::format::day_from_civil(2026, 6, 15);
        let stamp = Value::DateTime((i64::from(day) - 1) * 86_400_000 + 13 * 3_600_000 + 1);
        for (v, template) in [
            (
                Value::BigInteger(1234567890123),
                "<Integer Thousand><Comma,.><Decimals>",
            ),
            (Value::Duration(3_723_000), "<Integer Thousand><Comma,.><Decimals>"),
            (Value::Duration(3_723_000), "<Integer><Comma,,><Decimals>"),
            (stamp.clone(), "<Integer Thousand><Comma,.><Decimals>"),
            (stamp.clone(), "<Integer><Comma,,><Decimals>"),
            (Value::Date(day, false), "<Sign><Integer><Decimals><Comma,,>"),
            (Value::Date(day, false), "<Decimals><Comma,.>"),
            (Value::Text("a".into()), "<Integer><Comma,.><Decimals>"),
        ] {
            assert_eq!(
                run(&v, 0, template, (0, false), &en),
                Some(Err(format!("{INVALID_FORMAT_MARK}{template}"))),
                "{template} on {}",
                v.describe()
            );
        }
        let time = Value::Time(52_259_124);
        assert_eq!(
            run(&time, 0, "<Foo><Comma,.>", (0, false), &en),
            Some(Err(format!("{INVALID_FORMAT_MARK}<Foo>")))
        );
    }

    /// An element before the decimals names the default point: a measured region replaces it (`region::point_before_decimals`, corpus PR
    /// 3028). Beside a `<Precision,..>` only under language 1033 (cells D05, D06 of the probe).
    #[test]
    fn a_point_before_the_decimals_under_a_region() {
        let de = Session(1033, Some("de-DE"));
        let [plain, precision] = KEEPS_ITS_POINT;
        clear_hits();
        let r = serve(&dec("1234.5"), 0, plain, (0, false, false), &de);
        assert_eq!(r, Some(Ok("1234,5".into())));
        assert!(take_hits().contains(&Assumption::DecimalFieldFormatString));
        for region in ["de-DE", "fr-CH"] {
            let ctx = Session(1033, Some(region));
            let r = serve(&dec("-1234.5"), 0, precision, (0, false, false), &ctx);
            assert_eq!(r, Some(Ok("-1234,5".into())), "{region}");
        }
        let r = serve(
            &dec("1234.5"),
            0,
            precision,
            (0, false, false),
            &Session(1033, Some("de-de")),
        );
        assert_eq!(r, Some(Ok("1234,5".into())));
        // Another language keeps the `.`.
        let german = Session(1031, Some("de-DE"));
        let r = serve(&dec("1234.5"), 0, precision, (0, false, false), &german);
        assert_eq!(r, Some(Ok("1234.5".into())));
    }

    /// A `Format` length that cuts the text marks the entry: main keeps the whole text there. A length the text fits adds no
    /// mark (FormatCommaElementSecondDecRegion.al `Length_*`).
    #[test]
    fn a_length_that_cuts_the_text_is_marked() {
        let time = Value::Time(45_296_790);
        let en = Session(1033, None);
        for (length, want, marked) in [(2, "34", true), (12, "       34:56", false)] {
            clear_hits();
            let got = serve(
                &time,
                length,
                "<Minutes,2>:<Seconds,2><Comma,;>",
                (0, false, false),
                &en,
            );
            assert_eq!(got, Some(Ok(want.into())), "{length}");
            assert_eq!(
                take_hits().contains(&Assumption::FormatCommaElement),
                marked,
                "{length}"
            );
        }
    }

    /// Under de-DE, de-de and fr-CH `<Second dec>` writes `,` unless an element directly behind names the point
    /// (FormatCommaElementSecondDecRegion.al). en-US, no region and another language keep the `.`.
    #[test]
    fn second_decimals_under_a_comma_region() {
        let time = Value::Time(45_296_790);
        let day = i64::from(crate::format::day_from_civil(2026, 3, 15));
        let stamp = Value::DateTime((day - 1) * 86_400_000 + 45_296_790);
        let show = |v: &Value, length: i32, template: &str, ctx: &Session| {
            serve(v, length, template, (0, false, false), ctx)
                .unwrap_or_else(|| super::super::format_codes(v, length, template, (0, false, false), ctx))
        };
        for region in ["de-DE", "de-de", "fr-CH"] {
            for language in [1033, 1031] {
                let ctx = Session(language, Some(region));
                for (template, want) in [
                    ("<Second dec.>", ",789"),
                    ("<second dec>", ",789"),
                    ("<Second dec,5>", ",7890"),
                    ("<Second dec.>:<Seconds,2>", ",789:56"),
                    ("<Filler Character,0><Second dec.>", ",789"),
                    ("<second dec.><Comma,;>", ";789"),
                    ("<second dec.><Comma,,>", ",789"),
                    ("<second dec.><Comma,.>", ".789"),
                    ("<Second dec.><Comma,.>", ".789"),
                ] {
                    for v in [&time, &stamp] {
                        assert_eq!(show(v, 0, template, &ctx), Ok(want.into()), "{region} {template}");
                    }
                }
                assert_eq!(show(&time, 2, "<Second dec.>", &ctx), Ok(",7".into()));
            }
        }
        // The element behind any `<Second dec>`, at every Length and under every measured region.
        for region in [None, Some("de-DE"), Some("fr-CH"), Some("en-US")] {
            let ctx = Session(1033, region);
            for (length, template, want) in [
                (2, "<second dec.><Comma,;>", ";7"),
                (12, "<second dec.><Comma,;>", "        ;789"),
                (12, "<Second dec.><Comma,;>:<Seconds,2>", "     ;789:56"),
                (0, "<Second dec.><Comma,;>:<Seconds,2>", ";789:56"),
                (0, "<Second dec,4><Comma,;>", ";789"),
                (0, "<second dec,5><Comma,;>", ";7890"),
                (0, "<Second dec,3><Comma,;>", "***"),
            ] {
                let got = show(&time, length, template, &ctx).map(|s| s.trim_end().to_string());
                assert_eq!(got, Ok(want.into()), "{region:?} {length} {template}");
            }
        }
        // A Time string without a `<Second dec>` code is cut too; under a language no cell has, it keeps its whole text.
        for (language, template, want) in [
            (1033, "<Minutes,2>:<Seconds,2><Comma,;>", "34"),
            (1031, "<Hours24><Comma,;><Minutes,2>", "12"),
            (1036, "<Minutes,2>:<Seconds,2><Comma,;>", "34:56"),
        ] {
            assert_eq!(
                show(&time, 2, template, &Session(language, None)),
                Ok(want.into()),
                "{language} {template}"
            );
        }
        // A value the code writes no point for stays unmarked.
        clear_hits();
        let whole = Value::Time(43_500_001);
        assert_eq!(
            show(&whole, 0, "<Second dec,4><Comma,;>", &Session(1033, None)),
            Ok("0000".into())
        );
        assert!(take_hits().is_empty());
        for ctx in [
            Session(1033, None),
            Session(1033, Some("en-US")),
            Session(1036, Some("de-DE")),
            Session(1033, Some("da-DK")),
        ] {
            clear_hits();
            assert_eq!(show(&time, 0, "<Second dec.>", &ctx), Ok(".789".into()));
            assert!(take_hits().is_empty());
        }
        clear_hits();
        show(&time, 0, "<Second dec.>", &Session(1033, Some("de-DE"))).unwrap();
        assert!(take_hits().contains(&Assumption::FormatCommaElement));
    }

    /// The reporters' strings (FormatCommaDecimal.al:33, :147; FormatCommaDateTimeValue.al:32) run unmarked.
    #[test]
    fn the_reported_strings_run_unmarked() {
        let en = Session(1033, None);
        let p23 = "<Precision,2:3><Sign><Integer><Decimals><Comma,.>";
        assert_eq!(run(&dec("12.5"), 0, p23, (0, false), &en), Some(Ok("12.50".into())));
        let semi = "<Precision,2:3><Sign><Integer><Decimals><Comma,;>";
        assert_eq!(
            run(&dec("-1234.5678"), 0, semi, (0, false), &en),
            Some(Ok("-1234;568".into()))
        );
        let bare = "<Precision,2:3><Sign><Integer><Decimals><Comma>";
        assert_eq!(
            run(&dec("1"), 0, bare, (0, false), &en),
            Some(Err(format!("{INVALID_FORMAT_MARK}{bare}")))
        );
        let iso = concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.>Z");
        let day = i64::from(crate::format::day_from_civil(2024, 3, 5));
        let dt = Value::DateTime((day - 1) * 86_400_000 + (14 * 3600 + 30 * 60 + 59) * 1000 + 123 + 1);
        assert_eq!(
            run(&dt, 0, iso, (0, false), &en),
            Some(Ok("2024-03-05T14:30:59.123Z".into()))
        );
    }

    /// The facts the entry reads besides the row: a length, field places, a report region, a negative value that rounds to
    /// zero and a closing date are refused; another language runs under the assumption.
    #[test]
    fn unmeasured_facts_are_refused() {
        let en = Session(1033, None);
        let refused = |r: Option<Result<String, String>>| r.is_some_and(|r| is_refused(&r));
        let p23 = "<Precision,2:3><Sign><Integer><Decimals><Comma,.>";
        assert!(refused(run(&dec("1234.5678"), 10, p23, (0, false), &en)));
        assert!(refused(run(&dec("1234.5678"), 0, p23, (2, false), &en)));
        let de = Session(1033, Some("de-DE"));
        assert!(refused(run(&dec("1234.5678"), 0, p23, (0, false), &de)));
        assert_eq!(
            assumed(&dec("1234.5678"), p23, &Session(1053, None)),
            Some(Ok("1234.568".into()))
        );
        assert!(refused(run(&dec("-0.0004"), 0, p23, (0, false), &en)));
        let dated = "<Year4>-<Month,2>-<Day,2><Comma,.>";
        let day = crate::format::day_from_civil(2024, 3, 5);
        assert_eq!(
            run(&Value::Date(day, false), 0, dated, (0, false), &en),
            Some(Ok("2024-03-05".into()))
        );
        assert!(refused(run(&Value::Date(day, true), 0, dated, (0, false), &en)));
    }

    /// A session whose report format region is not known.
    struct Unpinned;
    impl FormatCtx for Unpinned {
        fn enum_name(&self, _: u32, _: i32) -> String {
            String::new()
        }
        fn language(&self) -> i32 {
            1033
        }
        fn region_unpinned(&self) -> Option<String> {
            Some("not known".into())
        }
    }

    /// The rows of the entry were measured with no report format region: under one, every new string keeps main's refusal.
    #[test]
    fn a_report_region_keeps_every_new_string() {
        let de = Session(1033, Some("de-DE"));
        let day = Value::Date(crate::format::day_from_civil(2026, 6, 15), false);
        for (v, template) in [
            (dec("1234.5"), "<Sign><Integer Thousand><Decimals> EUR<Comma,,>"),
            (dec("12.25"), "<Precision,2:3><Sign><Integer><Decimals><Comma,.>"),
            (dec("1234.5"), "<Comma,,><Sign><Integer><Decimals>X"),
            (dec("1234.5"), "<Sign><Integer><Decimals><Comma,<>"),
            (
                dec("1234.5"),
                "<Sign><Integer Thousand><1000Character,.><Decimals><Comma,,>",
            ),
            (day.clone(), "<Year4><Comma,;>"),
            (day.clone(), NUMBER_STRING),
            // A number code on a Time or a DateTime is refused too, not raised as the invalid-format error.
            (Value::Time(52_259_124), "<Integer><Comma,.>"),
            (Value::DateTime(63_915_000_000_001), "<Comma, ><Decimals>"),
        ] {
            // Without an element, the thousands character string is measured on a plain call alone.
            let without = "<Sign><Integer Thousand><1000Character,.><Decimals>";
            assert!(crate::formatstr::format_with_string(&dec("1234.5"), 0, without, &de).is_err());
            for r in [
                serve(&v, 0, template, (0, false, false), &de),
                serve(&v, 0, template, (0, false, false), &Unpinned),
            ] {
                assert!(
                    r.as_ref().is_none_or(is_refused),
                    "{template} on {}: {r:?}",
                    v.describe()
                );
            }
        }
    }

    /// A DateTime outside [`CELLS`] and a Time name the string without its elements, as before this path; no cell shows
    /// the full string for them.
    #[test]
    fn a_time_and_an_unpinned_datetime_error_names_the_string_without_elements() {
        let en = Session(1033, None);
        let stamp = Value::DateTime(63_915_000_000_001);
        let time = Value::Time(52_259_124);
        clear_hits();
        let r = serve(&stamp, 0, "<Text><Comma,.>", (0, false, false), &en);
        assert!(take_hits().is_empty(), "main's answer: {r:?}");
        assert_eq!(r, Some(Err(format!("{INVALID_FORMAT_MARK}<Text>"))));
        // A string that only the assumption covers: the same text, marked.
        for (v, template, named) in [
            (&stamp, "<Hours24,2><Integer><Comma,.>", "<Hours24,2><Integer>"),
            (&time, "<Integer><Comma,.>", "<Integer>"),
            (&time, "<Sign><Comma,.>", "<Sign>"),
        ] {
            assert_eq!(
                assumed(v, template, &en),
                Some(Err(format!("{INVALID_FORMAT_MARK}{named}"))),
                "{template} on {}",
                v.describe()
            );
        }
    }

    /// Corpus PR 2963, FormatCommaElement.al `SecondDec_*`: each `<Second dec.>`, in any case, writes the character of the
    /// last element directly behind it, whatever follows. A string that writes `.` either way stays unmarked, and a region
    /// keeps the `.`.
    #[test]
    fn a_second_dec_in_any_case_takes_the_element() {
        let en = Session(1033, None);
        let time = Value::Time(45_296_790);
        for (template, shown) in [
            ("<second dec.><Comma,,>", ",789"),
            ("<SECOND DEC.><Comma,,>", ",789"),
            ("<second dec><Comma,,>", ",789"),
            ("<second dec.><Comma,,>Z", ",789Z"),
            ("<Second dec.><Comma,,>Z", ",789Z"),
            ("<Second dec.><Comma,,>:<Seconds,2>", ",789:56"),
            ("<second dec.><Comma,,>:<Seconds,2>", ",789:56"),
            ("<second dec><Comma,,><Hours24>", ",78912"),
            ("<second dec.><Comma,,><Hours><second dec.><Comma,,>", ",78912,789"),
            ("<Second dec.><Comma,;><Hours><Second dec.><Comma,,>", ";78912,789"),
            ("<second dec.><Comma,,><Hours><second dec.>", ",78912.789"),
            ("<second dec.><Comma,,><Hours><second dec.><Comma,.>", ",78912.789"),
            ("<Second dec.><Comma,;><Hours><Comma,,>", ";78912"),
            ("<second dec.><Comma,,>:<Comma,;><Hours24>", ",789:12"),
            ("<second dec.><Comma,,><Comma,;><Hours24>", ";78912"),
        ] {
            assert_eq!(assumed(&time, template, &en), Some(Ok(shown.into())), "{template}");
        }
        for ctx in [Session(1033, None), Session(1033, Some("de-DE"))] {
            assert_eq!(
                run(&time, 0, "<second dec.><Comma,.>", (0, false), &ctx),
                Some(Ok(".789".into()))
            );
        }
    }

    /// Corpus PR 2963, FormatCommaElement.al: an element left of the pair keeps the point, with and without grouping.
    #[test]
    fn an_element_left_of_a_thousands_pair_keeps_the_point() {
        let en = Session(1033, None);
        for (template, shown) in [
            ("<Comma,,><Integer><1000Character,.><Decimals>", "1.234.5"),
            ("<Sign><Comma,,><Integer><1000Character,.><Decimals>", "-1.234.5"),
        ] {
            assert_eq!(
                run(&dec("-1234.5"), 0, template, (0, false), &en),
                Some(Ok(shown.into())),
                "{template}"
            );
        }
        // With `<Integer Thousand>` the string is one that only the assumption covers.
        let template = "<Sign><Comma,,><Integer Thousand><1000Character,.><Decimals>";
        assert_eq!(assumed(&dec("-1234.5"), template, &en), Some(Ok("-1.234.5".into())));
    }

    /// The formatter reads a code in any case, so the refusals do too.
    #[test]
    fn a_refusal_reads_a_code_in_any_case() {
        let en = Session(1033, None);
        // Standard format 9 of a Duration writes a point (`PT1H2M3.004S`).
        let took = Value::Duration(3_723_004);
        for (v, template) in [
            (&took, "<standard format,9><Comma,,>"),
            (&dec("-0.0004"), "<precision,2:3><Sign><Integer><Decimals><Comma,.>"),
        ] {
            let r = serve(v, 0, template, (0, false, false), &en);
            assert!(r.as_ref().is_some_and(is_refused), "{template}: {r:?}");
        }
    }

    /// Corpus PR 2963 measures 0D, 0T and 0DT on the strings of FormatCommaElementTypes.al alone.
    #[test]
    fn an_undefined_value_takes_only_its_measured_strings() {
        let en = Session(1033, None);
        // A new string on a Date; on a Time and a DateTime the same element is one main reads (`pinned_time`).
        let new = serve(&Value::Date(0, false), 0, "<Integer><Comma,;>", (0, false, false), &en);
        assert!(new.as_ref().is_some_and(is_refused), "{new:?}");
        let measured = "<Integer><Comma,z>";
        assert_eq!(
            assumed(&Value::Date(0, false), measured, &en),
            Some(Err(format!("{INVALID_FORMAT_MARK}{measured}")))
        );
        for v in [Value::Date(0, false), Value::Time(0), Value::DateTime(0)] {
            assert_eq!(
                assumed(&v, NUMBER_STRING, &en),
                Some(Err(format!("{INVALID_FORMAT_MARK}{NUMBER_STRING}"))),
                "{}",
                v.describe()
            );
        }
    }

    /// Two elements beside a thousands character are not measured: the string is not read without them.
    #[test]
    fn a_declined_thousands_character_string_is_not_read_without_its_elements() {
        let en = Session(1033, None);
        for template in [
            "<Sign><Integer Thousand><1000Character,.><Decimals><Comma,,><Comma,;>",
            "<Sign><Integer Thousand><Comma,,><1000Character,.><Decimals>",
        ] {
            let r = run(&dec("1234.5"), 0, template, (0, false), &en);
            assert!(r.as_ref().is_some_and(is_refused), "{template}: {r:?}");
        }
    }
}

//! Format strings on a Boolean that corpus PR 1889 (open; al-runner issue 10188) measured on BC 27.5, 28.5 and 29.0,
//! format-evaluate/format-matrix/FMBooleanNumber.al, under GlobalLanguage 1033 and 1031; served through the assumption entry
//! `format-boolean-number-codes` until a bump pins the file:
//! - `<Number>` is 1 for true and 0 for false; the name in any case (`<number>`, `<NUMBER>`). `<Number,N>` pads it on the right
//!   to N with blanks, or with the character of a `<Filler Character,*>` before or after it; N 0 and 1 do not pad. Literal
//!   text around it stays, `<Text>` next to it is `Yes`/`No` (`Ja`/`Nein` in 1031), `<Standard Format,2>` next to it is 1 or 0
//!   (:84-138, :140-194, :490-516).
//! - FMBooleanCompose.al (:47-1437, true and false, 1033 and 1031) measured the codes composed: the string splits into literal
//!   text and codes, the pieces join in order, a positive length pads the joined text on the right with blanks or cuts it, a
//!   negative length neither pads nor cuts. `<Filler Character,*>`, `<Comma,.>` and `<Precision,0:0>` are empty pieces. A date,
//!   time or number code (`OTHER_CODES`) anywhere raises InvalidFormatString with the whole string, with or without a length;
//!   `<Standard Format,5>` raises InvalidStandardFormat in any position (under 1033, where its text is English).
//!   `<Standard Format,2>` after a digit piece gives a control character or raises in BC: not served.
//! - Alone: `<Number` (no `>`), `<Numbers>` and `<Foo>` raise InvalidFormatString; `<Standard Format,N>` for N 6 to 8 and 10
//!   raises InvalidStandardFormat naming the type 'Char'; `<Comma,.>` and `<Precision,0:0>` give an empty text (:196-318).
//!
//! Any other string, length, language or region is `None`: the caller answers as before.
//! Entry point: `serve`.

use super::{INVALID_FORMAT_MARK, RAISE_MARK};
use crate::format::{FormatCtx, format_value};
use crate::value::Value;

/// The codes that raise InvalidFormatString alone on a Boolean (:196-256 `<Month>` .. `<Integer Thousand>`).
const OTHER_CODES: [&str; 16] = [
    "Month",
    "Month Text",
    "Year",
    "Year4",
    "Quarter",
    "Week",
    "Weekday",
    "Weekday Text",
    "Closing",
    "Hours12",
    "Minutes",
    "Seconds",
    "Second dec",
    "Thousands",
    "AM/PM",
    "Integer Thousand",
];

/// The answer of `Format(v, length, template)` for a measured cell, `None` for any other.
pub(super) fn serve(v: &Value, length: i32, template: &str, ctx: &dyn FormatCtx) -> Option<Result<String, String>> {
    // The cells ran in a test codeunit: GlobalLanguage 1033 or 1031, the session's own region, outside a report.
    let (Value::Boolean(b), 1033 | 1031, None, None) = (v, ctx.language(), ctx.region(), ctx.region_unpinned()) else {
        return None;
    };
    let out = match lone(template) {
        Some(r) if length == 0 => r,
        Some(_) => return None,
        None => composed(*b, length, template, v, ctx)?,
    };
    crate::assumptions::assume(crate::assumptions::Assumption::FormatBooleanNumberCodes);
    Some(out)
}

/// The strings measured alone and not made of closed codes: an error or the empty text.
fn lone(template: &str) -> Option<Result<String, String>> {
    if matches!(template, "<Number" | "<Numbers>" | "<Foo>") {
        return Some(Err(format!("{INVALID_FORMAT_MARK}{template}")));
    }
    matches!(template, "<Comma,.>" | "<Precision,0:0>").then(|| Ok(String::new()))
}

/// The width of `<Number,N>`: plain digits, N 0 to 30 (FMBooleanCompose.al:60-72, :376).
fn number_width(t: &str) -> Option<usize> {
    let digits = t.strip_prefix("Number,")?;
    let plain =
        !digits.is_empty() && digits.bytes().all(|c| c.is_ascii_digit()) && (digits == "0" || !digits.starts_with('0'));
    plain.then(|| digits.parse().ok()).flatten().filter(|w| *w <= 30)
}

/// A string of literal text and codes, the pieces joined in order and the length applied to the joined text (FMBooleanCompose.al:
/// :47-1437, true and false, 1033 and 1031): `<Number>`, `<Number,N>`, `<Text>`, `<Filler Character,*>`, `<Comma,.>`,
/// `<Precision,0:0>` and `<Standard Format,2>` after no digit; an invalid code anywhere raises InvalidFormatString; a lone
/// `<Standard Format,N>` raises InvalidStandardFormat under 1033. Everything else is `None`.
fn composed(b: bool, length: i32, template: &str, v: &Value, ctx: &dyn FormatCtx) -> Option<Result<String, String>> {
    let pieces = super::split_pieces(template)?;
    let codes: Vec<&str> = pieces.iter().filter(|(c, _)| *c).map(|(_, t)| *t).collect();
    if codes.iter().any(|c| OTHER_CODES.contains(c)) {
        // Whatever text or code is around it, with the whole string in the text.
        return Some(Err(format!("{INVALID_FORMAT_MARK}{template}")));
    }
    if let [code] = codes[..]
        && let Some(n) = code.strip_prefix("Standard Format,")
    {
        // The text is English, so only 1033 serves it (format_fns.rs raises it as it is in every language). `<Standard Format,5>`
        // is measured in any position and with a length (FMBooleanCompose.al:57-60, :229); 6 to 8 and 10 alone (FMBooleanNumber.al:258-318).
        let alone = length == 0 && template == format!("<Standard Format,{n}>");
        return (ctx.language() == 1033 && (n == "5" || alone && matches!(n, "6" | "7" | "8" | "10"))).then(|| {
            Err(format!(
                "{RAISE_MARK}InvalidStandardFormat{RAISE_MARK}Standard format number {n} does not exist for the type 'Char'."
            ))
        });
    }
    let has_number = codes
        .iter()
        .any(|c| c.eq_ignore_ascii_case("Number") || number_width(c).is_some());
    // Without a `<Number..>` code only `<Text>`, `<Filler Character,*>`, `<Comma,.>` and `<Precision,0:0>` are served, and `<Text>`
    // alone without a length keeps main's answer (pinned there).
    let text_codes = !codes.is_empty()
        && codes
            .iter()
            .all(|c| matches!(*c, "Text" | "Filler Character,*" | "Comma,." | "Precision,0:0"))
        && !(length == 0 && template == "<Text>");
    if !has_number && !text_codes {
        return None;
    }
    let filler = if codes.contains(&"Filler Character,*") {
        '*'
    } else {
        ' '
    };
    let digit = if b { "1" } else { "0" };
    let (mut out, mut digit_before) = (String::new(), false);
    for (is_code, t) in pieces {
        if !is_code {
            out.push_str(t);
        } else if t.eq_ignore_ascii_case("Number") {
            out.push_str(digit);
            digit_before = true;
        } else if let Some(w) = number_width(t) {
            out.push_str(digit);
            out.extend(std::iter::repeat_n(filler, w.saturating_sub(1)));
            digit_before = true;
        } else if t == "Standard Format,2" && !digit_before && has_number {
            // After a digit BC gives a control character or raises (`<Number><Standard Format,2>`, FMBooleanCompose.al:469):
            // not served. Before a `<Number>` it is the digit (:470).
            out.push_str(digit);
            digit_before = true;
        } else if t == "Text" {
            match format_value(v, 0, 0, ctx) {
                Ok(s) => out.push_str(&s),
                Err(_) => return None,
            }
        } else if !matches!(t, "Filler Character,*" | "Comma,." | "Precision,0:0") {
            return None;
        }
    }
    let n = out.chars().count();
    let out = match usize::try_from(length) {
        Ok(0) => out,
        Ok(l) if l >= n => format!("{out:<l$}"),
        Ok(l) => out.chars().take(l).collect(),
        // A negative length neither pads nor cuts (`<Number,10>` with -5 keeps its pad, FMBooleanCompose.al:277-281).
        Err(_) => out,
    };
    Some(Ok(out))
}

//! Format strings on a Boolean that corpus PR 1889 (open; al-runner issue 10188) measured on BC 27.5, 28.5 and 29.0,
//! format-evaluate/format-matrix/FMBooleanNumber.al, under GlobalLanguage 1033 and 1031; served through the assumption entry
//! `format-boolean-number-codes` until a bump pins the file:
//! - `<Number>` is 1 for true and 0 for false; the name in any case (`<number>`, `<NUMBER>`). `<Number,N>` pads it on the right
//!   to N with blanks, or with the character of a `<Filler Character,*>` before or after it; N 0 and 1 do not pad. Literal
//!   text around it stays, `<Text>` next to it is `Yes`/`No` (`Ja`/`Nein` in 1031), `<Standard Format,2>` next to it is 1 or 0
//!   (:84-138, :140-194, :490-516).
//! - With a length the string `<Number>`, also with literal text around it, and the string `<Text>` are padded on the right with
//!   blanks or cut to a positive length (5, 2, 1); a negative length (-5) leaves a shorter text (:320-362).
//! - Alone: `<Number` (no `>`), `<Numbers>`, `<Foo>` and the date, time and number codes of `OTHER_CODES` raise
//!   InvalidFormatString; `<Standard Format,N>` for N 5 to 8 and 10 raises InvalidStandardFormat naming the type 'Char';
//!   `<Comma,.>` and `<Precision,0:0>` give an empty text (:196-256, :258-318).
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
        None => number_string(*b, length, template, v, ctx)?,
    };
    crate::assumptions::assume(crate::assumptions::Assumption::FormatBooleanNumberCodes);
    Some(out)
}

/// The strings measured alone: an error or the empty text.
fn lone(template: &str) -> Option<Result<String, String>> {
    let invalid = || Some(Err(format!("{INVALID_FORMAT_MARK}{template}")));
    if matches!(template, "<Number" | "<Numbers>" | "<Foo>") {
        return invalid();
    }
    if matches!(template, "<Comma,.>" | "<Precision,0:0>") {
        return Some(Ok(String::new()));
    }
    let code = template.strip_prefix('<')?.strip_suffix('>')?;
    if OTHER_CODES.contains(&code) {
        return invalid();
    }
    let n = code.strip_prefix("Standard Format,")?;
    matches!(n, "5" | "6" | "7" | "8" | "10").then(|| {
        Err(format!(
            "{RAISE_MARK}InvalidStandardFormat{RAISE_MARK}Standard format number {n} does not exist for the type 'Char'."
        ))
    })
}

/// A string of literal text and the codes `<Number>`, `<Number,N>`, `<Text>`, `<Filler Character,*>` and `<Standard Format,2>`
/// with at least one `<Number..>` code; a length only with one `<Number>` and literal text, or with `<Text>` alone.
fn number_string(
    b: bool,
    length: i32,
    template: &str,
    v: &Value,
    ctx: &dyn FormatCtx,
) -> Option<Result<String, String>> {
    let mut pieces: Vec<(bool, &str)> = Vec::new();
    let mut rest = template;
    while let Some(open) = rest.find('<') {
        pieces.push((false, &rest[..open]));
        let after = &rest[open + 1..];
        let close = after.find('>')?;
        pieces.push((true, &after[..close]));
        rest = &after[close + 1..];
    }
    pieces.push((false, rest));
    let codes: Vec<&str> = pieces.iter().filter(|(c, _)| *c).map(|(_, t)| *t).collect();
    let is_number = |c: &&str| c.eq_ignore_ascii_case("Number") || c.starts_with("Number,");
    // `<Text>` alone is measured with a length only (:320-362: 5, 2, -5); without one it keeps main's answer.
    let text_in_length = length != 0 && template == "<Text>";
    if !codes.iter().any(is_number) && !text_in_length {
        return None;
    }
    if length != 0 && !text_in_length && !(codes.len() == 1 && codes[0].eq_ignore_ascii_case("Number")) {
        return None;
    }
    let filler = if codes.contains(&"Filler Character,*") {
        '*'
    } else {
        ' '
    };
    let digit = if b { "1" } else { "0" };
    let mut out = String::new();
    for (is_code, t) in pieces {
        if !is_code {
            out.push_str(t);
        } else if t.eq_ignore_ascii_case("Number") || t == "Standard Format,2" {
            out.push_str(digit);
        } else if let Some(w) = t.strip_prefix("Number,") {
            let w: usize = w.parse().ok()?;
            out.push_str(digit);
            out.extend(std::iter::repeat_n(filler, w.saturating_sub(1)));
        } else if t == "Text" {
            match format_value(v, 0, 0, ctx) {
                Ok(s) => out.push_str(&s),
                Err(_) => return None,
            }
        } else if t != "Filler Character,*" {
            return None;
        }
    }
    let n = out.chars().count();
    let out = match usize::try_from(length) {
        Ok(0) => out,
        Ok(l) if l >= n => format!("{out:<l$}"),
        Ok(l) => out.chars().take(l).collect(),
        Err(_) if n <= length.unsigned_abs() as usize => out,
        Err(_) => return None,
    };
    Some(Ok(out))
}

//! Format strings on a Boolean that corpus PR 1889 (open; al-runner issue 10188) measured on BC 27.5, 28.5 and 29.0,
//! format-evaluate/format-matrix/FMBooleanNumber.al, under GlobalLanguage 1033 and 1031; served through the assumption entry
//! `format-boolean-number-codes` until a bump pins the file:
//! - `<Number>` is 1 for true and 0 for false; the name in any case (`<number>`, `<NUMBER>`). `<Number,N>` pads it on the right
//!   to N with blanks, or with the character of a `<Filler Character,*>` before or after it; N 0 and 1 do not pad. Literal
//!   text around it stays, `<Text>` next to it is `Yes`/`No` (`Ja`/`Nein` in 1031), `<Standard Format,2>` next to it is 1 or 0
//!   (:84-138, :140-194, :490-516).
//! - FMBooleanCompose.al (:47-1437, true and false, 1033 and 1031) measured the codes composed: the string splits into literal
//!   text and codes, the pieces join in order, a positive length pads the joined text on the right with blanks or cuts it, a
//!   negative length cuts it to its size and never pads. `<Filler Character,*>`, `<Comma,.>` and `<Precision,0:0>` are empty pieces. A date,
//!   time or number code (`OTHER_CODES`) anywhere raises InvalidFormatString with the whole string, with or without a length;
//!   `<Standard Format,5>` raises InvalidStandardFormat in any position (under 1033, where its text is English).
//!   `<Standard Format,2>` right after a `<Number>` or a `<Standard Format,2>` digit is the control character 2 (:142, :144); after any
//!   other digit piece it is not measured and not served. `<Number><Standard Format,5>`, `<Number><Standard Format,10>` (length 0)
//!   raise AL:IndexOutOfRange (:138, :145), `<Number,5,3>` and `<Number,x>` (length 0) raise InvalidFormatString (:198, :199).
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
        // `<Comma,.>` and `<Precision,0:0>` alone are empty pieces, padded or cut by the length like any other string
        // (FMBooleanCompose.al:77, :246-248).
        None => composed(*b, length, template, v, ctx)?,
    };
    crate::assumptions::assume(crate::assumptions::Assumption::FormatBooleanNumberCodes);
    Some(out)
}

/// The strings measured alone and not made of closed codes: an error or the empty text.
fn lone(template: &str) -> Option<Result<String, String>> {
    matches!(template, "<Number" | "<Numbers>" | "<Foo>").then(|| Err(format!("{INVALID_FORMAT_MARK}{template}")))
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
    // Two whole strings at length 0 raise as measured (FMBooleanCompose.al:138, :145 and :198, true and false, 1033 and 1031).
    if length == 0 {
        match template {
            "<Number><Standard Format,5>" | "<Number><Standard Format,10>" => {
                return Some(Err(format!(
                    "{RAISE_MARK}AL:IndexOutOfRange{RAISE_MARK}Index was outside the bounds of the array."
                )));
            }
            "<Number,5,3>" | "<Number,x>" => return Some(Err(format!("{INVALID_FORMAT_MARK}{template}"))),
            _ => {}
        }
    }
    // A code spelled other than canonically (a name in other case, a blank after the comma) is not measured: main reads it through
    // `canonical_template`, and which error wins next to another code is main's (FMBooleanCompose.al measured the canonical names only).
    if super::canonical_template(template, false).is_some() {
        return None;
    }
    let pieces = super::split_pieces(template)?;
    let codes: Vec<&str> = pieces.iter().filter(|(c, _)| *c).map(|(_, t)| *t).collect();
    // A Standard Format code next to an invalid code: which error wins is not measured, main answers.
    let standard_format = codes.iter().any(|c| c.starts_with("Standard Format,"));
    if codes.iter().any(|c| OTHER_CODES.contains(c)) {
        if standard_format {
            return None;
        }
        // Whatever text or code is around it, with the whole string in the text.
        return Some(Err(format!("{INVALID_FORMAT_MARK}{template}")));
    }
    if let [code] = codes[..]
        && let Some(n) = code.strip_prefix("Standard Format,")
        && matches!(n, "5" | "6" | "7" | "8" | "10")
    {
        // `<Standard Format,5>` is measured in any position and with a length, in English under 1033 (FMBooleanCompose.al:57-60,
        // :229) and in German under 1031 (:833-835, :945-947); 6 to 8 and 10 alone with length 0 under 1033 only (FMBooleanNumber.al:258-318).
        let alone = length == 0 && template == format!("<Standard Format,{n}>");
        let text = match (ctx.language(), n) {
            (1033, "5") => format!("Standard format number {n} does not exist for the type 'Char'."),
            (1031, "5") => "Die Standardformatnummer 5 ist für den Typ 'Char' nicht vorhanden.".to_string(),
            (1033, "6" | "7" | "8" | "10") if alone => {
                format!("Standard format number {n} does not exist for the type 'Char'.")
            }
            _ => return None,
        };
        return Some(Err(format!("{RAISE_MARK}InvalidStandardFormat{RAISE_MARK}{text}")));
    }
    let has_number = codes
        .iter()
        .any(|c| c.eq_ignore_ascii_case("Number") || number_width(c).is_some());
    // Without a `<Number..>` code only `<Text>`, `<Filler Character,*>`, `<Comma,.>` and `<Precision,0:0>` are served, and `<Text>`
    // alone without a length keeps main's answer (pinned there).
    let text_codes = !codes.is_empty()
        && codes.iter().all(|c| {
            matches!(
                *c,
                "Text" | "Filler Character,*" | "Comma,." | "Precision,0:0" | "Standard Format,2"
            )
        })
        && !(length == 0 && template == "<Text>")
        && template != "<Standard Format,2>";
    if !has_number && !text_codes {
        return None;
    }
    let filler = if codes.contains(&"Filler Character,*") {
        '*'
    } else {
        ' '
    };
    let digit = if b { "1" } else { "0" };
    // `digit_before`: a digit piece came before; `plain_before`: the piece just before is a `<Number>` or a `<Standard Format,2>` digit.
    let (mut out, mut digit_before, mut plain_before) = (String::new(), false, false);
    for (is_code, t) in pieces {
        let plain_prev = std::mem::take(&mut plain_before);
        if !is_code {
            // The empty text between two codes keeps the adjacency.
            plain_before = plain_prev && t.is_empty();
            out.push_str(t);
        } else if t.eq_ignore_ascii_case("Number") {
            out.push_str(digit);
            (digit_before, plain_before) = (true, true);
        } else if let Some(w) = number_width(t) {
            out.push_str(digit);
            out.extend(std::iter::repeat_n(filler, w.saturating_sub(1)));
            digit_before = true;
        } else if t == "Standard Format,2" && !digit_before {
            out.push_str(digit);
            (digit_before, plain_before) = (true, true);
        } else if t == "Standard Format,2" && plain_prev {
            // Right after a `<Number>` or a `<Standard Format,2>` digit it is the control character 2 (FMBooleanCompose.al:142, :144).
            out.push('\u{2}');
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
        // A negative length cuts to its size and never pads (`<Number,10>` with -5 is `1` and four blanks, FMBooleanCompose.al:277-281;
        // `Bool: <Number>` with -5 is `Bool:`, :355; `<Number,5>` with -8 stays five wide, :357).
        Err(_) => out.chars().take(length.unsigned_abs() as usize).collect(),
    };
    Some(Ok(out))
}

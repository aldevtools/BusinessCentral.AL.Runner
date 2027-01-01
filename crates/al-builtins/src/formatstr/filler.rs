//! `<Filler Character,c>` on numbers, dates and times: the character pads the element right before it, to that element's
//! width (al-runner issue 12860, assumption `format-filler-element`).
//!
//! What the cells show:
//! - An element without a width has nothing to pad. Literal text between the element and the filler ends the pair, and a
//!   filler at the start of the string pads nothing.
//! - Of two fillers in a row the last one counts. On a number a `<Precision,..>` between element and filler is skipped.
//! - `<Sign,N>`, `<Integer,N>` and `<Integer Thousand,N>` are padded on the left, `<Decimals,N>` and `<Month Text,N>` on the
//!   right; `<Decimals,N>` keeps the digits the value has (`.01**`). A number that does not fit keeps its stars.
//!
//! Text values have their own rule (`text_codes`, `text_template`).

use super::{Numeric, second_dec};
use crate::assumptions::{Assumption, assume};
use crate::value::Value;

/// The parts of a format string: (is a code, its text). Literal text and codes alternate, literal text first.
type Pieces<'a> = [(bool, &'a str)];

/// The character of a `<Filler Character,c>` code: exactly one. A longer text is no filler, and the code keeps its
/// refusal.
fn character(text: &str) -> Option<char> {
    let mut chars = text.strip_prefix("Filler Character,")?.chars();
    chars.next().filter(|_| chars.next().is_none())
}

/// The code right after `pieces[i]`, without literal text between them.
fn next_code<'a>(pieces: &Pieces<'a>, i: usize) -> Option<&'a str> {
    match (pieces.get(i + 1), pieces.get(i + 2)) {
        (Some((false, "")), Some((true, text))) => Some(text),
        _ => None,
    }
}

/// The filler that belongs to the number element at `i`.
fn of_number(pieces: &Pieces, i: usize) -> Option<char> {
    let mut found = None;
    let mut at = i;
    while let Some(text) = next_code(pieces, at) {
        match character(text) {
            Some(c) => found = Some(c),
            None if text.starts_with("Precision,") => {}
            None => break,
        }
        at += 2;
    }
    found
}

/// Whether the string is `<Filler Character,*>` alone on an Option value (an option variable or field, a FieldClass, also
/// in a Variant): there is no element to pad, and `Format` writes nothing. Other characters are not measured.
pub(super) fn alone_on_option(v: &Value, template: &str) -> bool {
    let alone = matches!(v, Value::Option(..)) && template == "<Filler Character,*>";
    if alone {
        assume(Assumption::FormatFillerElement);
    }
    alone
}

/// `part`, the text of the number element at `i` with its default padding, padded with the element's filler. `differs` is
/// set where that is not the pinned reading; the caller passes it to [`mark`] when the whole string has a text.
pub(super) fn number(part: String, pieces: &Pieces, i: usize, n: &Numeric, differs: &mut bool) -> String {
    let Some((name, _)) = pieces[i].1.split_once(',') else {
        return part;
    };
    let filler = of_number(pieces, i);
    let width = part.chars().count();
    let out = match (name, filler) {
        ("Sign" | "Integer" | "Integer Thousand", Some(c)) => pad_left(part.trim_start_matches(' '), width, c),
        // `<Decimals,N>` with a filler is not measured in a string with a `<Precision,..>`, nor on a Decimal field with
        // fewest places (DecimalPlaces).
        ("Decimals", Some(c)) if n.precision.is_none() && n.min_decimals == 0 => {
            let digits = n.value.fract().normalize().scale() as usize;
            let kept: String = part.chars().take(digits + 1).collect();
            pad_right(&kept, width, c)
        }
        _ => part.clone(),
    };
    // `<Integer,N>` with its own filler is pinned (corpus:"LT P86 Format Decimal"/Str_Mid_3 `s23`, `s24`); it is assumed
    // only where the text differs from the one with the last filler behind the first `<Integer>` code of the string.
    let pinned = match name {
        "Integer" => pad_left(
            part.trim_start_matches(' '),
            width,
            behind_first_integer(pieces).unwrap_or(' '),
        ),
        _ => part,
    };
    *differs |= out != pinned;
    out
}

/// Marks the format when a number element `differs` from the pinned reading. A string that raises later has no text, and
/// its error is not marked.
pub(super) fn mark(differs: bool) {
    if differs {
        assume(Assumption::FormatFillerElement);
    }
}

/// The last filler anywhere behind the first `<Integer>` or `<Integer,N>` code.
fn behind_first_integer(pieces: &Pieces) -> Option<char> {
    let first = pieces
        .iter()
        .position(|(code, t)| *code && (*t == "Integer" || t.starts_with("Integer,")))?;
    pieces[first + 1..]
        .iter()
        .rev()
        .filter(|(is_code, _)| *is_code)
        .find_map(|(_, text)| character(text))
}

fn pad_left(text: &str, width: usize, c: char) -> String {
    let pad = width.saturating_sub(text.chars().count());
    std::iter::repeat_n(c, pad).chain(text.chars()).collect()
}

fn pad_right(text: &str, width: usize, c: char) -> String {
    let pad = width.saturating_sub(text.chars().count());
    text.chars().chain(std::iter::repeat_n(c, pad)).collect()
}

/// Whether `v` is of a type and state measured with a filler: a Date, and a Time that is not 0T. A DateTime is not measured.
fn measured_moment(v: &Value) -> bool {
    matches!(v, Value::Date(..)) || matches!(v, Value::Time(t) if *t != 0)
}

const DATE_ELEMENTS: [&str; 11] = [
    "Day",
    "Month",
    "Month Text",
    "Year",
    "Year4",
    "Week",
    "Weekday",
    "Weekday Text",
    "Quarter",
    "Week Year",
    "Week Year4",
];

const TIME_ELEMENTS: [&str; 7] = [
    "Hours24",
    "Hours12",
    "Minutes",
    "Seconds",
    "Second dec",
    "Thousands",
    "AM/PM",
];

/// The elements of a Date or Time measured with a filler: the name, and the width if it has one.
fn moment_element<'a>(v: &Value, text: &'a str) -> Option<(&'a str, Option<usize>)> {
    let (name, width) = match text.split_once(',') {
        Some((name, w)) => (name, Some(w.parse().ok().filter(|w| *w > 0)?)),
        None => (text, None),
    };
    let measured = measured_moment(v)
        && match v {
            Value::Date(..) => DATE_ELEMENTS.contains(&name),
            _ => TIME_ELEMENTS.contains(&name),
        };
    measured.then_some((name, width))
}

/// Whether the caller reads a `<Filler Character,0>` behind the element `text` itself, with a pinned result
/// (corpus:"LT AJ Scalars"/Format_FillerCharacter_OnDate_1, corpus:"LT DtT Format"/QR_Time_Format_StampStrings).
fn caller_pads_zero(v: &Value, text: &str) -> bool {
    matches!(
        text,
        "Hours24,2" | "Hours12,2" | "Minutes,2" | "Seconds,2" | "Day,2" | "Month,2" | "Year4" | "Year,2"
    ) || matches!(v, Value::Date(..))
        && ["Day,", "Month,", "Year4,", "Year,"]
            .iter()
            .any(|p| text.starts_with(p))
        || matches!(v, Value::Time(_)) && second_dec::without_width(text)
}

/// The one filler of the Date or Time element at `i`; two in a row are not measured there.
fn of_moment(pieces: &Pieces, i: usize) -> Option<char> {
    let c = character(next_code(pieces, i)?)?;
    let another = next_code(pieces, i + 2).is_some_and(|t| character(t).is_some());
    (!another).then_some(c)
}

/// The Date or Time element at `i` padded with its filler. `None`: not measured, or read by the caller. `render` gives
/// the text of a code as the string without the filler writes it.
///
/// The measured rule: the element's text without a width is padded to the width, names, `<AM/PM>` and `<Second dec>` on
/// the right, numbers on the left, and `#` centers a number (the odd character goes behind). A text that does not fit
/// stays as the element writes it with that width.
pub(super) fn moment(
    v: &Value,
    pieces: &Pieces,
    i: usize,
    render: impl Fn(&str) -> Result<String, String>,
) -> Option<Result<String, String>> {
    let c = of_moment(pieces, i)?;
    let (name, width) = moment_element(v, pieces[i].1)?;
    if c == '0' && caller_pads_zero(v, pieces[i].1) {
        return None;
    }
    let text = match render(name) {
        Ok(text) => text,
        Err(e) => return Some(Err(e)),
    };
    let width = width.unwrap_or(0);
    let length = text.chars().count();
    if width > 0 && length > width {
        assume(Assumption::FormatFillerElement);
        return Some(render(pieces[i].1));
    }
    let pad = width.saturating_sub(length);
    // `#` that pads shows another text where a further filler follows, and on `<Thousands>` of 0: neither has a rule.
    let another = pieces
        .iter()
        .skip(i + 3)
        .any(|(code, t)| *code && character(t).is_some());
    if c == '#' && pad > 0 && (another || name == "Thousands" && text == "0") {
        return Some(Err(format!(
            "`<Filler Character,#>` that pads `<{}>` here (not pinned)",
            pieces[i].1
        )));
    }
    assume(Assumption::FormatFillerElement);
    Some(Ok(match name {
        "Month Text" | "Weekday Text" | "AM/PM" | "Second dec" => pad_right(&text, width, c),
        _ if c == '#' => pad_right(&pad_left(&text, length + pad / 2, c), width, c),
        _ => pad_left(&text, width, c),
    }))
}

/// Whether the filler code at `i` of a Date or Time string writes nothing: it belongs to the element before it, or literal
/// text behind a code stands before it.
pub(super) fn is_silent(v: &Value, pieces: &Pieces, i: usize) -> bool {
    if character(pieces[i].1).is_none() || i < 3 && !pieces[i - 1].1.is_empty() {
        return false;
    }
    if pieces[i - 1].1.is_empty() {
        return i >= 2 && of_moment(pieces, i - 2).is_some() && moment_element(v, pieces[i - 2].1).is_some();
    }
    let silent = measured_moment(v);
    if silent {
        assume(Assumption::FormatFillerElement);
    }
    silent
}

#[cfg(test)]
#[path = "filler/tests.rs"]
mod tests;

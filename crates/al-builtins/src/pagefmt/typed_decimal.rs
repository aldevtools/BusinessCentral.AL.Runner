//! A text typed into a Decimal control of a test page: the number it reads as, or why the client refuses it (al-runner issue
//! 11889, assumption `testpage-typed-decimal-places`). Entry points: `read` (typed text), `read_in_variant` (a text that a
//! Variant holds), `places_refusal`, `not_a_part`, `translated`, `not_evaluated`.
use rust_decimal::{Decimal, RoundingStrategy};

/// From this many decimal places on a control has no limit: `DecimalPlaces = 0 : 18` takes 19 typed places and keeps the first 18
/// digits (corpus-pr2842:"TP Typed Decimal Entries"/Text_LongEntry_2).
const NO_LIMIT: u32 = 18;

/// How a typed text reads.
#[derive(Debug, PartialEq, Eq)]
pub enum Typed {
    Number(Decimal),
    /// A plain number with more significant decimal places than the control shows.
    TooManyPlaces(Decimal),
    /// Neither a number nor a measured calculation.
    NotAnExpression,
}

/// A number as `[sign] digits [. digits]` or with a minus sign at the end; thousands separators may stand anywhere before the point.
struct Number {
    value: Decimal,
    signed: bool,
    /// The decimal places without the zeros at the end.
    places: usize,
    /// The digits before the point without the zeros in front.
    whole: usize,
}

fn number(text: &str) -> Option<Number> {
    let t = text.trim();
    let (negative, body) = match (t.strip_prefix('-'), t.strip_prefix('+'), t.strip_suffix('-')) {
        (Some(rest), _, _) => (Some(true), rest),
        (_, Some(rest), _) => (Some(false), rest),
        (_, _, Some(rest)) => (Some(true), rest),
        _ => (None, t),
    };
    let (whole, fraction) = body.split_once('.').unwrap_or((body, ""));
    let whole = whole.replace(',', "");
    let digits = |s: &str| s.bytes().all(|b| b.is_ascii_digit());
    if !digits(&whole) || !digits(fraction) || (whole.is_empty() && fraction.is_empty()) {
        return None;
    }
    let value: Decimal = match fraction {
        "" => whole.parse().ok()?,
        _ => format!("0{whole}.{fraction}").parse().ok()?,
    };
    Some(Number {
        value: if negative == Some(true) { -value } else { value },
        signed: negative.is_some(),
        places: fraction.trim_end_matches('0').len(),
        whole: whole.trim_start_matches('0').len(),
    })
}

/// The value of a measured calculation: two operands around one of `+ - * /`, an operand being an unsigned number or another
/// calculation in parentheses (corpus-pr2842:"TP Typed Decimal Entries"/Text_Calculation_1, Text_Calculation_2, and `(1.234)` of
/// Text_Negative_1). Two operators without parentheses, blanks and a division by zero are not measured: `None`.
fn calculation(t: &str) -> Option<Decimal> {
    let mut depth = 0i32;
    let mut split = None;
    for (i, c) in t.char_indices() {
        match c {
            '(' => depth += 1,
            ')' => depth -= 1,
            '+' | '-' | '*' | '/' if depth == 0 => {
                if split.replace((i, c)).is_some() {
                    return None;
                }
            }
            _ => {}
        }
        if depth < 0 {
            return None;
        }
    }
    let Some((at, op)) = split else {
        return calculation(t.strip_prefix('(')?.strip_suffix(')')?).or_else(|| operand(&t[1..t.len() - 1]));
    };
    let (a, b) = (operand(&t[..at])?, operand(&t[at + 1..])?);
    match op {
        '+' => a.checked_add(b),
        '-' => a.checked_sub(b),
        '*' => a.checked_mul(b),
        _ => a.checked_div(b),
    }
}

fn operand(t: &str) -> Option<Decimal> {
    if t.starts_with('(') {
        return calculation(t);
    }
    number(t).filter(|n| !n.signed && t.trim() == t).map(|n| n.value)
}

fn rounded(d: Decimal, max: u32) -> Decimal {
    d.round_dp_with_strategy(max, RoundingStrategy::MidpointAwayFromZero)
}

/// The typed text `text` in a control that shows at most `max` decimal places. Only a plain number is held to the places: one
/// with a sign and a calculation are rounded (corpus-pr2842:"TP Typed Decimal Entries"/Text_Negative_1). A blank after a number
/// with too many places is not measured: it is rounded, as before.
pub fn read(text: &str, max: u32) -> Typed {
    let t = text.trim();
    if t.is_empty() {
        return Typed::Number(Decimal::ZERO);
    }
    let Some(n) = number(text) else {
        return calculation(t).map_or(Typed::NotAnExpression, |d| Typed::Number(rounded(d, max)));
    };
    if n.signed || text.ends_with(' ') {
        return Typed::Number(rounded(n.value, max));
    }
    if max < NO_LIMIT {
        return if n.places > max as usize {
            Typed::TooManyPlaces(n.value)
        } else {
            Typed::Number(n.value)
        };
    }
    let kept = (NO_LIMIT as usize).saturating_sub(n.whole) as u32;
    Typed::Number(n.value.round_dp_with_strategy(kept, RoundingStrategy::ToZero))
}

/// The text a Variant holds, read as a number and rounded to `max` places. `None`: BC raises the error of `not_evaluated`, for the
/// empty text, an exponent, parentheses and a calculation too (corpus-pr2842:"TP Typed Decimal Entries"/Variant_Exponent,
/// Variant_LeadingZeroAndBlanks, Variant_NotANumber, Variant_Sign).
pub fn read_in_variant(text: &str, max: u32) -> Option<Decimal> {
    number(text).map(|n| rounded(n.value, max.min(NO_LIMIT)))
}

/// The error text of a Variant's text that is no number, in the languages measured
/// (corpus-pr2842:"TP Typed Decimal Entries"/Language_1031_InVariant, Language_1043_InVariant).
pub fn not_evaluated(text: &str, language: i32) -> Option<String> {
    Some(match language {
        1033 => format!("The value \"{text}\" can't be evaluated into type Decimal."),
        1031 => format!("Der Wert „{text}“ kann nicht in Typ Decimal ausgewertet werden."),
        1043 => format!("De waarde \"{text}\" kan niet worden geëvalueerd tot type Decimal."),
        _ => return None,
    })
}

const PLACES: (&str, &str) = (" The field can have a maximum of ", " decimal places.");
const NOT_A_PART: &str = "' is not a part of a valid decimal expression.";

/// The refusal of a number with too many places. An entry of 20 characters and more is named by its first and last 8
/// (corpus-pr2842:"TP Typed Decimal Entries"/Text_LongEntry_1).
pub fn places_refusal(text: &str, caption: &str, max: u32) -> String {
    let chars: Vec<char> = text.chars().collect();
    let named = if chars.len() < 20 {
        text.to_string()
    } else {
        super::first_and_last_8(&chars)
    };
    format!(
        "Your entry of '{named}' is not an acceptable value for '{caption}'.{}{max}{}",
        PLACES.0, PLACES.1
    )
}

/// The part of a refused text the error quotes: the whole text, and `1E` for `1E-2` (corpus-pr2842:"TP Typed Decimal
/// Entries"/Text_Exponent_1, Text_Exponent_2).
pub fn not_a_part(text: &str) -> &str {
    match text.split_once(['-', '+']) {
        Some((head, exponent)) if exponent_head(head) && exponent.bytes().all(|b| b.is_ascii_digit()) => head,
        _ => text,
    }
}

fn exponent_head(head: &str) -> bool {
    head.strip_suffix(['E', 'e'])
        .is_some_and(|n| number(n).is_some_and(|n| !n.signed))
}

/// The German or Dutch text of a refusal of a Decimal entry; `hint` is the Refresh hint. The sentence in front stays English
/// (corpus-pr2842:"TP Typed Decimal Entries"/Language_1031, Language_1043). `None`: not such a refusal.
pub fn translated(language: i32, msg: &str, hint: &str) -> Option<String> {
    let german = match language {
        1031 => true,
        1043 => false,
        _ => return None,
    };
    let sentence = if let Some((head, max)) = msg.strip_suffix(PLACES.1).and_then(|m| m.rsplit_once(PLACES.0)) {
        match german {
            true => format!("{head} Dieses Feld kann maximal {max} Dezimalstellen enthalten."),
            false => format!("{head} Het veld kan maximaal {max} decimale posities bevatten."),
        }
    } else {
        let (head, part) = msg.strip_suffix(NOT_A_PART)?.split_once("'. '")?;
        match german {
            true => format!("{head}'. '{part}' ist kein Teil eines gültigen Dezimalausdrucks."),
            false => format!("{head}'. {part} maakt geen deel uit van een geldige decimale expressie."),
        }
    };
    let hint = match (hint, german) {
        ("", _) => "",
        (" (Select Refresh to discard errors)", true) => " (Wählen Sie 'Aktualisieren' aus, um Fehler zu verwerfen.)",
        (" (Select Refresh to discard errors)", false) => " (Selecteer Vernieuwen om fouten te verwijderen)",
        _ => return None,
    };
    Some(format!("{sentence}{hint}"))
}

/// Whether the languages of the refusal texts are measured.
pub fn language_measured(language: i32) -> bool {
    matches!(language, 1031 | 1033 | 1043)
}

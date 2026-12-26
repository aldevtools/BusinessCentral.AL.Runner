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
    /// No number and no calculation: the sentence of the refusal that says why.
    Refused(String),
}

/// A number as `[sign] digits [. digits] [sign]`, with one sign at most and blanks around it but not behind a sign in front.
/// Thousands separators may stand anywhere between the first digit and the point.
struct Number {
    value: Decimal,
    signed: bool,
    /// The decimal places without the zeros at the end.
    places: usize,
    /// The digits before the point without the zeros in front.
    whole: usize,
}

fn number(text: &str) -> Option<Number> {
    let t = text.trim_matches(' ');
    let (negative, body) = if let Some(rest) = t.strip_prefix(['-', '+']) {
        (t.starts_with('-'), rest)
    } else if let Some(rest) = t.strip_suffix(['-', '+']) {
        (t.ends_with('-'), rest.trim_end_matches(' '))
    } else {
        (false, t)
    };
    let (whole, fraction) = body.split_once('.').unwrap_or((body, ""));
    let digits = |s: &str| s.bytes().all(|b| b.is_ascii_digit());
    let plain = whole.replace(',', "");
    if whole.starts_with(',') || !digits(&plain) || !digits(fraction) || (plain.is_empty() && fraction.is_empty()) {
        return None;
    }
    let value: Decimal = match fraction {
        "" => plain.parse().ok()?,
        _ => format!("0{plain}.{fraction}").parse().ok()?,
    };
    Some(Number {
        value: if negative { -value } else { value },
        signed: body.len() < t.len(),
        places: fraction.trim_end_matches('0').len(),
        whole: plain.trim_start_matches('0').len(),
    })
}

/// Why a typed calculation has no value.
enum Fault {
    /// The part that is no number (`3E2` of `5-3E2`).
    Part(String),
    /// A sentence of its own.
    Sentence(&'static str),
    /// Not measured, or no single part to name: the whole text is quoted.
    Whole,
}

const MISSING: &str = "A character is missing at the end of the expression.";
const NOT_OPENED: &str = "No opening parenthesis to match closing parenthesis.";
const BY_ZERO: &str = "You cannot use an expression that divides by zero.";

/// A calculation with `+ - * /` and parentheses, `*` and `/` first, from left to right (observed on a local BC, standalone app
/// `Typed decimal rest`: Typed_Calc1, Typed_Calc2, Typed_Calc3, Typed_Form).
struct Calculation<'a> {
    rest: &'a str,
}

impl<'a> Calculation<'a> {
    fn value(text: &'a str) -> Result<Decimal, Fault> {
        let mut c = Calculation { rest: text };
        let d = c.sum()?;
        match c.rest.trim_matches(' ') {
            "" => Ok(d),
            r if r.starts_with(['(', ')']) => Err(Fault::Sentence(NOT_OPENED)),
            _ => Err(Fault::Whole),
        }
    }

    fn operator(&mut self, of: [char; 2]) -> Option<char> {
        let t = self.rest.trim_start_matches(' ');
        let op = t.chars().next().filter(|c| of.contains(c))?;
        self.rest = &t[1..];
        Some(op)
    }

    fn sum(&mut self) -> Result<Decimal, Fault> {
        let mut d = self.product()?;
        while let Some(op) = self.operator(['+', '-']) {
            let b = self.product()?;
            d = if op == '+' { d.checked_add(b) } else { d.checked_sub(b) }.ok_or(Fault::Whole)?;
        }
        Ok(d)
    }

    fn product(&mut self) -> Result<Decimal, Fault> {
        let mut d = self.operand()?;
        while let Some(op) = self.operator(['*', '/']) {
            let b = self.operand()?;
            if op == '/' && b.is_zero() {
                return Err(Fault::Sentence(BY_ZERO));
            }
            d = if op == '*' { d.checked_mul(b) } else { d.checked_div(b) }.ok_or(Fault::Whole)?;
        }
        Ok(d)
    }

    /// `(...)` or a number, each with one sign directly in front. The first character of a number is taken whatever it is, so
    /// `*2`, `--5` and the `)` of `()` are the parts the refusal names.
    fn operand(&mut self) -> Result<Decimal, Fault> {
        let t = self.rest.trim_start_matches(' ');
        let body = t.strip_prefix(['-', '+']).unwrap_or(t);
        let Some(first) = body.chars().next() else {
            return Err(if t.is_empty() { Fault::Whole } else { Fault::Sentence(MISSING) });
        };
        if first == '(' {
            self.rest = &body[1..];
            let d = self.sum()?;
            let after = self.rest.trim_start_matches(' ');
            self.rest = match after.strip_prefix(')') {
                Some(r) => r,
                None if after.is_empty() => return Err(Fault::Sentence(MISSING)),
                None => return Err(Fault::Whole),
            };
            return Ok(if t.starts_with('-') { -d } else { d });
        }
        let from = t.len() - body.len() + first.len_utf8();
        let end = t[from..].find(['+', '-', '*', '/', ')']).map_or(t.len(), |i| from + i);
        let part = &t[..end];
        self.rest = &t[end..];
        match number(part) {
            Some(n) => Ok(n.value),
            None if part.trim_end_matches(' ') == part => Err(Fault::Part(part.to_string())),
            None => Err(Fault::Whole),
        }
    }
}

/// The value of a typed calculation, or the sentence of its refusal. A sign at the end belongs to the whole text: `(1.234)-` is
/// -1.234 and `1+` is 1.
fn calculation(text: &str) -> Result<Decimal, String> {
    let t = text.trim_matches(' ');
    let signless = t.strip_suffix(['-', '+']).filter(|r| !r.is_empty());
    let value = Calculation::value(signless.unwrap_or(t)).map(|d| match signless {
        Some(_) if t.ends_with('-') => -d,
        _ => d,
    });
    // A sign at the end of a calculation with an operator of its own is not measured.
    let value = match signless {
        Some(r) if value.is_ok() && r[1..].contains(['+', '-', '*', '/']) => Err(Fault::Whole),
        _ => value,
    };
    value.map_err(|f| match f {
        Fault::Part(p) => not_a_part(&p),
        Fault::Sentence(s) => s.to_string(),
        Fault::Whole => not_a_part(text),
    })
}

fn rounded(d: Decimal, max: u32) -> Decimal {
    d.round_dp_with_strategy(max, RoundingStrategy::MidpointAwayFromZero)
}

/// The typed text `text` in a control that shows at most `max` decimal places. Only a plain number is held to the places, blanks
/// around it or not: one with a sign and a calculation are rounded (corpus-pr2842:"TP Typed Decimal Entries"/Text_Negative_1).
pub fn read(text: &str, max: u32) -> Typed {
    if text.trim().is_empty() {
        return Typed::Number(Decimal::ZERO);
    }
    let Some(n) = number(text) else {
        return match calculation(text) {
            Ok(d) => Typed::Number(rounded(d, max)),
            Err(why) => Typed::Refused(why),
        };
    };
    if n.signed {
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

/// The sentence that says why the client refuses the typed text `text`.
pub fn refusal(text: &str) -> String {
    match read(text, NO_LIMIT) {
        Typed::Refused(why) => why,
        _ => not_a_part(text),
    }
}

/// The sentence that refuses `part` of a typed text (corpus-pr2842:"TP Typed Decimal Entries"/Text_Exponent_1, Text_Exponent_2).
pub fn not_a_part(part: &str) -> String {
    format!("'{part}{NOT_A_PART}")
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

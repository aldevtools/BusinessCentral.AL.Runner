//! A text typed into a Decimal or Integer control of a test page: the number it reads as, or why the client refuses it
//! (al-runner issue 11889, assumption `testpage-typed-decimal-places`). Entry points: `read` (typed text), `read_integer`,
//! `read_in_variant` (a text that a Variant holds), `places_refusal`, `not_a_part`, `translated`, `not_evaluated`.
use rust_decimal::{Decimal, RoundingStrategy};

/// A typed number has at most this many digits, zeros in front not counted: `DecimalPlaces = 0 : 18` takes `1.2345678901234567891`
/// and keeps the first 18 digits (corpus-pr2842:"TP Typed Decimal Entries"/Text_LongEntry_2).
const DIGITS: u32 = 18;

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
    })
}

/// Why a typed calculation has no value.
enum Fault {
    /// The part that is no number (`3E2` of `5-3E2`).
    Part(String),
    /// A sentence of its own.
    Sentence(&'static str),
    /// The text ends behind this character, where a value has to follow.
    NoValueAfter(char),
    /// Not measured, or no single part to name: the whole text is quoted.
    Whole,
}

const MISSING: &str = "A character is missing at the end of the expression.";
const NOT_OPENED: &str = "No opening parenthesis to match closing parenthesis.";
const NO_VALUE_AFTER: &str = "Value is missing after ";
const BY_ZERO: &str = "You cannot use an expression that divides by zero.";

/// A calculation with `+ - * /` and parentheses, `*` and `/` first, from left to right
/// (corpus-pr2842:"TP Typed Number Forms"/Typed_Calc1, Typed_Calc2, Typed_Calc3, Typed_Form, Typed_Rest1, Typed_Rest2).
struct Calculation<'a> {
    rest: &'a str,
    /// The operator or opening parenthesis read last.
    last: char,
}

impl<'a> Calculation<'a> {
    fn value(text: &'a str) -> Result<Decimal, Fault> {
        let mut c = Calculation { rest: text, last: ' ' };
        let d = c.sum()?;
        // Behind an operand any character is taken as the operator: `(2)(3)` fails at its last `)`, `(2)3` and `(1)(` for the
        // value behind it.
        let mut rest = c.rest.trim_matches(' ').chars();
        match (rest.next(), rest.as_str()) {
            (None, _) => Ok(d),
            (Some(')'), _) => Err(Fault::Sentence(NOT_OPENED)),
            (Some('('), r) if r.ends_with(')') => Err(Fault::Sentence(NOT_OPENED)),
            // `(2)(3` is 2.
            (Some('('), r) if number(r).is_some_and(|n| !n.signed) => Ok(d),
            (Some(op), "") => Err(Fault::NoValueAfter(op)),
            _ => Err(Fault::Whole),
        }
    }

    fn operator(&mut self, of: [char; 2]) -> Option<char> {
        let t = self.rest.trim_start_matches(' ');
        let op = t.chars().next().filter(|c| of.contains(c))?;
        self.rest = &t[1..];
        self.last = op;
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
    /// `*2`, `--5` and the `)` of `()` are the parts the refusal names, with the blanks in front (` 3E2` of `1 + 3E2`).
    fn operand(&mut self) -> Result<Decimal, Fault> {
        let t = self.rest.trim_start_matches(' ');
        let body = t.strip_prefix(['-', '+']).unwrap_or(t);
        let Some(first) = body.chars().next() else {
            return Err(if t.is_empty() {
                Fault::NoValueAfter(self.last)
            } else {
                Fault::Sentence(MISSING)
            });
        };
        if first == '(' {
            (self.rest, self.last) = (&body[1..], first);
            let d = self.sum()?;
            let after = self.rest.trim_start_matches(' ');
            self.rest = match after.strip_prefix(')') {
                Some(r) => r,
                None if after.is_empty() => return Err(Fault::Sentence(MISSING)),
                None => return Err(Fault::Whole),
            };
            return Ok(if t.starts_with('-') { -d } else { d });
        }
        let from = self.rest.len() - body.len() + first.len_utf8();
        let end = self.rest[from..]
            .find(['+', '-', '*', '/', ')'])
            .map_or(self.rest.len(), |i| from + i);
        let (part, rest) = self.rest.split_at(end);
        self.rest = rest;
        match number(part) {
            Some(n) => Ok(n.value),
            None if part.trim_end_matches(' ') == part => Err(Fault::Part(part.to_string())),
            None => Err(Fault::Whole),
        }
    }
}

/// The value of a typed calculation, or the sentence of its refusal. A sign at the end belongs to the whole text: `1+2-` is -3 and
/// `1+` is 1.
fn calculation(text: &str) -> Result<Decimal, String> {
    let t = text.trim_matches(' ');
    let signless = t.strip_suffix(['-', '+']).filter(|r| !r.trim_matches(' ').is_empty());
    let value = Calculation::value(signless.unwrap_or(t));
    value
        .map(|d| match signless {
            Some(_) if t.ends_with('-') => -d,
            _ => d,
        })
        .map_err(|f| match f {
            Fault::Part(p) => not_a_part(&p),
            Fault::Sentence(s) => s.to_string(),
            Fault::NoValueAfter(c) => format!("{NO_VALUE_AFTER}{c}."),
            Fault::Whole => not_a_part(text),
        })
}

fn rounded(d: Decimal, max: u32) -> Decimal {
    d.round_dp_with_strategy(max, RoundingStrategy::MidpointAwayFromZero)
}

/// `d` with its first `DIGITS` digits; the digits before the point are all kept. A number with no more digits keeps its zeros at
/// the end, which the refusal of a bound shows (corpus-pr2842:"TP Typed Number Forms"/Typed_BoundText1).
fn cut(d: Decimal) -> Decimal {
    let digits = d.mantissa().unsigned_abs().checked_ilog10().map_or(1, |n| n + 1);
    if digits <= DIGITS {
        return d;
    }
    let places = d.scale().saturating_sub(digits.saturating_sub(DIGITS));
    d.round_dp_with_strategy(places, RoundingStrategy::ToZero).normalize()
}

/// The typed text `text` in a control that shows at most `max` decimal places. Only a plain number is held to the places, blanks
/// around it or not: one with a sign and a calculation are rounded (corpus-pr2842:"TP Typed Decimal Entries"/Text_Negative_1).
/// A plain number is cut to its digits before its places count, the others after they are rounded.
pub fn read(text: &str, max: u32) -> Typed {
    if text.trim().is_empty() {
        return Typed::Number(Decimal::ZERO);
    }
    let Some(n) = number(text) else {
        return match calculation(text) {
            Ok(d) => Typed::Number(cut(rounded(d, max))),
            Err(why) => Typed::Refused(why),
        };
    };
    if n.signed {
        return Typed::Number(cut(rounded(n.value, max)));
    }
    let d = cut(n.value);
    if d.normalize().scale() > max {
        Typed::TooManyPlaces(n.value)
    } else {
        Typed::Number(d)
    }
}

/// The typed text `text` in an Integer or BigInteger control: a number with a sign on either side or in parentheses, which make it
/// negative; thousands separators stand anywhere behind the first digit, and only zeros behind the point. A calculation is none
/// (corpus-pr2842:"TP Typed Number Forms"/Typed_Integer1 to Typed_Integer5). A BigInteger also takes blanks behind a minus sign in front
/// (corpus-pr2842:"TP Typed Number Forms"/Typed_BigInteger2, Typed_IntegerForms).
pub fn read_integer(text: &str, big: bool) -> Option<Decimal> {
    let t = text.trim_matches(' ');
    if big && let Some(r) = t.strip_prefix('-').and_then(|r| r.strip_prefix(' ')) {
        return number(r).filter(|n| !n.signed && n.places == 0).map(|n| -n.value);
    }
    let inner = t.strip_prefix('(').and_then(|r| r.strip_suffix(')'));
    let n = number(inner.unwrap_or(t))?;
    if n.places > 0 || inner.is_some_and(|r| n.signed || r.contains(' ')) {
        return None;
    }
    Some(if inner.is_some() { -n.value } else { n.value })
}

/// The text a Variant holds, read as a number and rounded to `max` places. `None`: BC raises the error of `not_evaluated`, for the
/// empty text, an exponent, parentheses and a calculation too (corpus-pr2842:"TP Typed Decimal Entries"/Variant_Exponent,
/// Variant_LeadingZeroAndBlanks, Variant_NotANumber, Variant_Sign).
pub fn read_in_variant(text: &str, max: u32) -> Option<Decimal> {
    number(text).map(|n| rounded(n.value, max.min(DIGITS)))
}

/// The error text of a Variant's text that is no number of the type `ty`, in the languages measured
/// (corpus-pr2842:"TP Typed Number Shapes"/Words_1036, Words_1030, Words_1031, Words_1043).
pub fn not_evaluated(text: &str, ty: &str, language: i32) -> Option<String> {
    let [before, between, after] = match language {
        1033 => ["The value \"", "\" can't be evaluated into type ", "."],
        _ => words(language)?.evaluated,
    };
    Some(format!("{before}{text}{between}{ty}{after}"))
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
    match read(text, DIGITS) {
        Typed::Refused(why) => why,
        _ => not_a_part(text),
    }
}

/// The sentence that refuses `part` of a typed text (corpus-pr2842:"TP Typed Decimal Entries"/Text_Exponent_1, Text_Exponent_2).
pub fn not_a_part(part: &str) -> String {
    format!("'{part}{NOT_A_PART}")
}

const BOUNDS: [&str; 2] = [
    "The value must be greater than or equal to ",
    "The value must be less than or equal to ",
];
const HINT: &str = " (Select Refresh to discard errors)";

/// The platform's words of a refused number entry in one language. A pair or triple stands around the named parts.
struct Words {
    language: i32,
    places: [&'static str; 2],
    not_a_part: [&'static str; 2],
    no_value: [&'static str; 2],
    /// Around the value and the type of the Evaluate error.
    evaluated: [&'static str; 3],
    by_zero: &'static str,
    missing: &'static str,
    not_opened: &'static str,
    hint: &'static str,
}

/// Measured languages other than 1033
/// (corpus-pr2842:"TP Typed Number Shapes"/Words_1031, Words_1043, Words_1036, Words_1030).
const WORDS: [Words; 4] = [
    Words {
        language: 1031,
        places: ["Dieses Feld kann maximal ", " Dezimalstellen enthalten."],
        not_a_part: ["'", "' ist kein Teil eines gültigen Dezimalausdrucks."],
        no_value: ["Ein Wert fehlt nach '", "'."],
        evaluated: ["Der Wert „", "“ kann nicht in Typ ", " ausgewertet werden."],
        by_zero: "Ein Ausdruck, der durch null geteilt wird, darf nicht verwendet werden.",
        missing: "Am Ende des Ausdrucks fehlt ein Zeichen.",
        not_opened: "Der Klammerausdruck ist unvollständig (runde Klammer links fehlt).",
        hint: " (Wählen Sie 'Aktualisieren' aus, um Fehler zu verwerfen.)",
    },
    Words {
        language: 1043,
        places: ["Het veld kan maximaal ", " decimale posities bevatten."],
        not_a_part: ["", " maakt geen deel uit van een geldige decimale expressie."],
        no_value: ["Waarde ontbreekt na ", "."],
        evaluated: ["De waarde \"", "\" kan niet worden geëvalueerd tot type ", "."],
        by_zero: "U kunt geen expressie met deling door nul gebruiken.",
        missing: "Er ontbreekt een teken aan het einde van de expressie.",
        not_opened: "Er is geen openingshaakje dat overeenkomt met het sluithaakje.",
        hint: " (Selecteer Vernieuwen om fouten te verwijderen)",
    },
    Words {
        language: 1036,
        places: ["Le champ peut contenir au maximum ", " décimales."],
        not_a_part: ["'", "' ne fait pas partie d'une expression décimale valide."],
        no_value: ["La valeur est manquante après ", "."],
        evaluated: ["La valeur «\u{a0}", "\u{a0}» ne peut pas être évaluée en type ", "."],
        by_zero: "Vous ne pouvez pas utiliser une expression qui permet de diviser par zéro.",
        missing: "Un caractère est manquant à la fin de l'expression.",
        not_opened: "Aucune parenthèse ouvrante correspondant à la parenthèse fermante.",
        hint: " (Sélectionnez Actualiser pour annuler les erreurs)",
    },
    Words {
        language: 1030,
        places: ["Feltet kan maksimalt have ", " decimaler."],
        not_a_part: ["'", "' er ikke en del af et gyldigt decimaludtryk."],
        no_value: ["Der mangler en værdi efter ", "."],
        evaluated: ["Værdien \"", "\" kan ikke evalueres til typen ", "."],
        by_zero: "Du kan ikke bruge et udtryk, hvor der divideres med nul.",
        missing: "Der mangler et tegn til sidst i udtrykket.",
        not_opened: "Der er ingen startparenteser, der matcher slutparenteserne.",
        hint: " (Vælg Opdater for at afvise fejl)",
    },
];

fn words(language: i32) -> Option<&'static Words> {
    WORDS.iter().find(|w| w.language == language)
}

/// The text of a refusal of a Decimal, Integer or BigInteger entry in a measured language other than 1033; `hint` is the Refresh
/// hint. The sentence in front stays English, and so does a bound sentence, which `bound` admits for an Integer or Decimal control
/// (corpus-pr2842:"TP Typed Number Shapes"/Words_1031, Words_1043, Words_1036, Words_1030). `None`: not such a refusal.
pub fn translated(language: i32, msg: &str, hint: &str, bound: bool) -> Option<String> {
    let w = words(language)?;
    let sentence = if let Some((head, max)) = msg.strip_suffix(PLACES.1).and_then(|m| m.rsplit_once(PLACES.0)) {
        let [before, after] = w.places;
        format!("{head} {before}{max}{after}")
    } else if let Some((head, c)) = msg.strip_suffix('.').and_then(|m| m.rsplit_once(NO_VALUE_AFTER))
        && c.chars().count() == 1
    {
        let [before, after] = w.no_value;
        format!("{head}{before}{c}{after}")
    } else if let Some((head, value, ty)) = ["Integer", "BigInteger"].into_iter().find_map(|ty| {
        let m = msg.strip_suffix(&format!("\" can't be evaluated into type {ty}."))?;
        m.split_once("'. The value \"").map(|(head, value)| (head, value, ty))
    }) {
        format!("{head}'. {}", not_evaluated(value, ty, language)?)
    } else if let Some((head, sentence)) = [(BY_ZERO, w.by_zero), (MISSING, w.missing), (NOT_OPENED, w.not_opened)]
        .into_iter()
        .find_map(|(english, other)| Some((msg.strip_suffix(english)?, other)))
    {
        format!("{head}{sentence}")
    } else if bound && BOUNDS.iter().any(|b| msg.starts_with(b)) {
        msg.to_string()
    } else {
        let (head, part) = msg.strip_suffix(NOT_A_PART)?.split_once("'. '")?;
        let [before, after] = w.not_a_part;
        format!("{head}'. {before}{part}{after}")
    };
    let hint = match hint {
        "" => "",
        HINT => w.hint,
        _ => return None,
    };
    Some(format!("{sentence}{hint}"))
}

/// Whether the languages of the refusal texts are measured.
pub fn language_measured(language: i32) -> bool {
    language == 1033 || words(language).is_some()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn shown(text: &str, max: u32) -> String {
        match read(text, max) {
            Typed::Number(d) => d.normalize().to_string(),
            Typed::TooManyPlaces(_) => "too many places".into(),
            Typed::Refused(why) => why,
        }
    }

    /// The numbers and calculations BC reads in a control with two places
    /// (corpus-pr2842:"TP Typed Number Forms"/Typed_Calc1, Typed_Calc2, Typed_Calc3, Typed_Blank, Typed_Form).
    #[test]
    fn a_typed_calculation_is_read_and_rounded() {
        for (text, value) in [
            ("1+2*3", "7"),
            ("9-2-3", "4"),
            ("8/2/2", "2"),
            ("1+ 2", "3"),
            ("2*-3", "-6"),
            ("-(1+2)", "-3"),
            ("(1+2)*(3+4)", "21"),
            ("((1.234))", "1.23"),
            ("(1.234)-", "-1.23"),
            ("1+", "1"),
            ("3-1.", "2"),
            ("1,000+1", "1001"),
            (" -1.234", "-1.23"),
            ("1.234 -", "-1.23"),
            (" ", "0"),
            (".5", "0.5"),
            ("1,,2", "12"),
            ("5,", "5"),
            ("2--3", "5"),
            ("1+2-", "-3"),
            ("1*2-", "-2"),
        ] {
            assert_eq!(shown(text, 2), value, "{text}");
        }
    }

    /// Which part of the text the refusal names (the same cells).
    #[test]
    fn a_refusal_names_the_part_that_is_no_number() {
        for (text, part) in [
            ("*2", "*2"),
            ("()", ")"),
            ("2(3)", "2(3"),
            ("2^3", "2^3"),
            ("--5", "--5"),
            ("+ 1.234", "+ 1.234"),
            ("1.23 4", "1.23 4"),
            (".", "."),
            (",5", ",5"),
            ("1.2,3", "1.2,3"),
            ("1.5E+1", "1.5E"),
            ("5-3E2", "3E2"),
            ("1 + 3E2", " 3E2"),
            (" 1E2", "1E2"),
            ("2 * 3 4", " 3 4"),
        ] {
            assert_eq!(shown(text, 2), not_a_part(part), "{text}");
        }
        for (text, why) in [
            ("1/(1-1)", BY_ZERO),
            ("(1+2", MISSING),
            ("-", MISSING),
            ("1+2)", NOT_OPENED),
            ("(2)(3)", NOT_OPENED),
            ("5*", "Value is missing after *."),
            ("1+-", "Value is missing after +."),
            ("3-(", "Value is missing after (."),
            ("(1)(", "Value is missing after (."),
            ("(2)3", "Value is missing after 3."),
        ] {
            assert_eq!(shown(text, 2), why, "{text}");
        }
    }

    /// Only a plain number is held to the places; from 18 places on the first 18 digits are kept.
    #[test]
    fn a_plain_number_is_held_to_the_places() {
        assert_eq!(shown("1.234", 2), "too many places");
        assert_eq!(shown(" 1.234 ", 2), "too many places");
        assert_eq!(shown("1.2300", 2), "1.23");
        assert_eq!(shown("1.2345678901234567891", 18), "1.23456789012345678");
        for (text, max, value) in [
            ("-1.1234567890123456789", 18, "-1.12345678901234567"),
            ("1.1234567890123456789-", 18, "-1.12345678901234567"),
            ("(1.1234567890123456789)", 18, "1.12345678901234567"),
            ("-1.1234567890123456789", 17, "-1.12345678901234568"),
            ("0.1234567890123456789", 18, "0.123456789012345678"),
            ("-0.1234567890123456789", 18, "-0.123456789012345679"),
            ("12.1234567890123456789", 18, "12.1234567890123456"),
            ("1.123456789012345678", 17, "1.12345678901234567"),
            ("0.0000000000000000019", 18, "too many places"),
            ("2/3", 18, "0.666666666666666667"),
            ("100/3", 18, "33.3333333333333333"),
        ] {
            assert_eq!(shown(text, max), value, "{text}");
        }
        assert_eq!(read_in_variant("1.235", 2).map(|d| d.to_string()), Some("1.24".into()));
        for text in ["(1)", "1+1", "1E2", "- 1", "-5-", "", " "] {
            assert_eq!(read_in_variant(text, 2), None, "{text}");
        }
    }

    #[test]
    fn a_typed_integer_is_read() {
        for (text, value) in [
            ("12,34", 1234),
            ("5,", 5),
            ("5-", -5),
            ("(5)", -5),
            ("1.0", 1),
            ("5.", 5),
            ("-1,234", -1234),
        ] {
            assert_eq!(read_integer(text, false), Some(value.into()), "{text}");
        }
        for text in [",5", "1+1", "1.5", "1 234", "- 5", "( 5 )"] {
            assert_eq!(read_integer(text, false), None, "{text}");
        }
        assert_eq!(read_integer("- 5", true), Some((-5).into()));
    }

    /// The hint is translated with the refusal; a language without measured texts gives nothing.
    #[test]
    fn a_refusal_is_translated() {
        let msg = places_refusal("1.2345678901234567890", "Amount", 2);
        assert!(msg.starts_with("Your entry of '1.234567...34567890' is not"), "{msg}");
        let german = translated(1031, &msg, " (Select Refresh to discard errors)", false).unwrap_or_default();
        assert!(german.ends_with(
            "maximal 2 Dezimalstellen enthalten. (Wählen Sie 'Aktualisieren' aus, um Fehler zu verwerfen.)"
        ));
        assert_eq!(translated(1040, &msg, "", false), None);
        assert_eq!(translated(1031, "Some other text.", "", false), None);
        assert_eq!(not_evaluated("x", "Decimal", 1040), None);
    }
}

//! `<1000Character,x>` and `<Comma,y>` in a format string of a number (al-runner issue 7369). Pinned by corpus master
//! corpus:"LT FCM Tests" (corpus PR 1247): Format_CommaAfterIntegerAndThousandChar_IssueStrings_En, _Variants1_En,
//! _Variants2_En, _Variants3_En and _De; and corpus:"LT FM Numeric" (corpus PR 1249) `<Integer><1000Character,.>`
//! on an Integer, a BigInteger and a Decimal.
//!
//! What the cells show, the same under GlobalLanguage 1033 and 1031:
//! - `<1000Character,x>` groups the digits of `<Integer>` in threes with `x` (`1.234.567`).
//! - `<Comma,y>` after a decimals code (`<Decimals>`, `<Decimals,N>`, `<Decimal,N>`) is the character before the fraction; before
//!   it, it changes nothing.
//! - Under a report format region, `<Integer Thousand>` groups with the region's thousands separator and the fraction follows
//!   the region's decimal separator, unless the string names another character (al-runner 8652; corpus PR 2711,
//!   FormatLengthNumberThousand.al and FormatLengthNumberSeparators.al, not yet pinned).
//! - A whole Decimal shows its decimals code as zeros (`0,00`, `1.000,00`, corpus:"LT FM Numeric"/Format_Decimal_0_2, corpus:"LT FM Numeric"/Format_Decimal_1000_2).
//! - `<Decimals,N>`: N counts the separator; the fraction is padded with zeros to N - 1 digits, and a longer one is N stars (not
//!   rounded). `<Decimals>`: every digit of the fraction.
//! - `<Sign>` writes the minus of a negative value; without it no sign is written.

use super::INVALID_FORMAT_MARK;
use super::comma_point::Element;
use crate::assumptions::{Assumption, assume};
use crate::format::FormatCtx;
use crate::value::Value;
use rust_decimal::Decimal;

/// The string with both `<Integer Thousand>` and a `<1000Character>` that corpus PR 2711 measures (FormatLengthNumberRegion.al,
/// not yet pinned); the named character groups the digits, as on `<Integer>`.
const THOUSAND_AND_CHARACTER: &str = "<Integer Thousand><1000Character,,>";
/// The one without a `<Comma,x>` that corpus PR 2963 measures (FormatCommaElement.al `DotThousandsNoComma`, not yet pinned).
const THOUSAND_CHARACTER_DECIMALS: &str = "<Sign><Integer Thousand><1000Character,.><Decimals>";
const THOUSAND_THEN_CHARACTER: &str = "<Integer Thousand><1000Character,";

/// The strings measured with a `<1000Character>` before `<Integer Thousand>`: the character changes nothing, the groups keep the
/// default separator (`1,234.5678`) or the region's (assumption `decimal-field-format-string`, on a Decimal variable, a field
/// and a FieldRef; regions: `region::measured`).
const CHARACTER_BEFORE_THOUSAND: [&str; 2] = [
    "<1000Character,.><Integer Thousand><Decimals>",
    "<1000Character, ><Integer Thousand><Decimals>",
];

/// One code of a template of this family.
pub(super) enum Code {
    Sign,
    Integer,
    IntegerThousand,
    /// `<Decimals>` (`None`) or `<Decimals,N>`.
    Decimals(Option<usize>),
}

/// The codes of a string without `<Comma,..>` elements and the character of its one `<1000Character,x>`; `None` when it has
/// anything else.
pub(super) fn parse(stripped: &str) -> Option<(Vec<Code>, Option<char>)> {
    let mut codes = Vec::new();
    let mut thousand: Option<char> = None;
    let mut rest = stripped;
    while !rest.is_empty() {
        let inner = rest.strip_prefix('<')?;
        let close = inner.find('>')?;
        let code = &inner[..close];
        rest = &inner[close + 1..];
        match code {
            "Sign" => codes.push(Code::Sign),
            "Integer" => codes.push(Code::Integer),
            "Integer Thousand" => codes.push(Code::IntegerThousand),
            "Decimals" => codes.push(Code::Decimals(None)),
            c if c.starts_with("1000Character,") && thousand.is_none() => {
                let mut ch = c["1000Character,".len()..].chars();
                thousand = Some(ch.next()?);
                if ch.next().is_some() {
                    return None;
                }
            }
            c => {
                let width = c.strip_prefix("Decimals,").or_else(|| c.strip_prefix("Decimal,"))?;
                codes.push(Code::Decimals(Some(width.parse().ok().filter(|w| *w > 0)?)));
            }
        }
    }
    Some((codes, thousand))
}

/// The text of a number for `template`, whose `<Comma,x>` elements [`super::comma_point::split`] took out (`stripped`, `elements`),
/// or `None` when it is not of this family (the caller refuses or reads it otherwise). A field's `min_decimals` show in
/// `<Decimals>`, its `negative_zero` in `<Sign>` (assumption `decimal-field-format-string`).
pub(super) fn format(
    v: &Value,
    template: &str,
    stripped: &str,
    elements: &[Element],
    covered: bool,
    (min_decimals, negative_zero, _): super::FieldPlaces,
    ctx: &dyn FormatCtx,
) -> Option<Result<String, String>> {
    let (value, whole_number_type) = match v {
        Value::Decimal(d) => (*d, false),
        Value::Integer(i) => (Decimal::from(*i), true),
        Value::BigInteger(i) => (Decimal::from(*i), true),
        _ => return None,
    };
    let (codes, mut thousand) = parse(stripped)?;
    if elements.len() > 1 || (thousand.is_none() && elements.is_empty()) {
        return None;
    }
    if CHARACTER_BEFORE_THOUSAND.contains(&template) && !whole_number_type && super::region::measured(ctx) {
        assume(Assumption::DecimalFieldFormatString);
        thousand = None;
    }
    let integers = codes
        .iter()
        .filter(|c| matches!(c, Code::Integer | Code::IntegerThousand))
        .count();
    let decimals = codes.iter().filter(|c| matches!(c, Code::Decimals(_))).count();
    // One integer code; decimals codes only on a Decimal. The other combinations are not pinned.
    if integers != 1 || decimals > 1 {
        return None;
    }
    // Beside `<Integer Thousand>` the character groups the digits only directly after that code (corpus PR 2963,
    // FormatCommaElement.al `ThousandsAfterComma`, `ThousandsBeforeInteger`). An element between the two is not measured.
    let both = thousand.is_some() && codes.iter().any(|c| matches!(c, Code::IntegerThousand));
    let after_integer = template.contains(THOUSAND_THEN_CHARACTER);
    let thousand = thousand.filter(|_| !both || after_integer);
    if both && template != THOUSAND_AND_CHARACTER {
        if !covered
            || (elements.is_empty() && template != THOUSAND_CHARACTER_DECIMALS)
            || (!after_integer && stripped.contains(THOUSAND_THEN_CHARACTER))
        {
            return None;
        }
        // Without an element the decimals code on a whole number is the pinned error below.
        if !(elements.is_empty() && whole_number_type) {
            assume(Assumption::FormatCommaElement);
        }
    }
    // On an Integer or a BigInteger a decimals code of this family is the invalid-format error (corpus:"LT FCM Tests":
    // the cells `_0` and `_1000`, whose values are Integer literals; corpus:"LT FM Numeric"/Format_Integer_0_1, corpus:"LT FM Numeric"/Format_Integer_0_2, corpus:"LT FM Numeric"/Format_BigInteger_0_1, corpus:"LT FM Numeric"/Format_BigInteger_0_2).
    // `<Decimals>` alone with a `<1000Character>` raised the same error unmarked before this function read it, and corpus PR
    // 2711 measures it (FormatLengthNumberThousand.al): unmarked.
    if whole_number_type && decimals > 0 {
        return Some(Err(format!("{INVALID_FORMAT_MARK}{template}")));
    }
    if template == THOUSAND_AND_CHARACTER {
        assume(Assumption::FormatLengthNumberString);
    }
    let (thousands, region_point) = crate::format::region_separators(!whole_number_type, ctx);
    let named_point = elements
        .first()
        .filter(|(_, at)| stripped[..*at].contains("<Decimal"))
        .map(|(x, _)| *x);
    // One writer of the number elements, given the separators that the string does not name.
    let write = |region_thousands: char, region_point: char| {
        let point = named_point.unwrap_or(region_point);
        let abs = value.abs();
        let mut out = String::new();
        for c in &codes {
            match c {
                Code::Sign if negative_zero || (value.is_sign_negative() && !value.is_zero()) => out.push('-'),
                Code::Sign => {}
                Code::Integer => out.push_str(&grouped(abs.trunc(), thousand)),
                Code::IntegerThousand => {
                    out.push_str(&grouped(abs.trunc(), thousand.or(Some(region_thousands))));
                }
                Code::Decimals(width) => {
                    let digits = abs.fract().normalize().to_string();
                    let digits = digits.strip_prefix("0.").unwrap_or("");
                    match width {
                        None if digits.is_empty() && min_decimals == 0 => {}
                        None => {
                            out.push(point);
                            out.push_str(&format!("{digits:0<width$}", width = min_decimals as usize));
                        }
                        Some(w) if digits.len() > w - 1 => out.push_str(&"*".repeat(*w)),
                        Some(w) => {
                            out.push(point);
                            out.push_str(&format!("{digits:0<width$}", width = w - 1));
                        }
                    }
                }
            }
        }
        out
    };
    let out = write(thousands, region_point);
    // A text the region changes is assumed.
    super::assume_region_text(&out, &write(',', '.'), ctx);
    Some(Ok(out))
}

/// The whole number `n` (not negative) in digits, grouped in threes with `sep` when there is one.
fn grouped(n: Decimal, sep: Option<char>) -> String {
    let digits = n.normalize().to_string();
    let Some(sep) = sep else {
        return digits;
    };
    let mut out = String::new();
    for (i, ch) in digits.chars().enumerate() {
        if i > 0 && (digits.len() - i) % 3 == 0 {
            out.push(sep);
        }
        out.push(ch);
    }
    out
}

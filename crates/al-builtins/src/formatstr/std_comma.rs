//! `<Standard Format,N>` with a `<Comma,x>` element on a Decimal (al-runner issue 6792). Real BC's values: corpus
//! master 3eb812ed, format-evaluate/FormatCommaMore.al:258-640 (BC 27.5, 28.5 and 29.0 gave the same
//! values; GlobalLanguage 1031 writes what 1033 writes).

use super::INVALID_FORMAT_MARK;
use crate::assumptions::{Assumption, assume};
use crate::format::FormatCtx;
use crate::value::Value;

/// The `<Precision,A:B>` (or none) and `<Standard Format,N>` pairs the probe covers, with the `<Comma,x>` characters measured
/// after them. Standard Format 0, 1, 2 and 9 write the decimal point as `x` and keep the thousands commas (`1,234,567,9`,
/// :294-370, :408-540); 3 and 4 ignore the element (:484, :503).
const PINNED: &[(&str, u8, &[char])] = &[
    ("<Precision,1:1>", 0, &[',', '.', ';']),
    ("", 0, &[',', '.']),
    ("<Precision,2:2>", 0, &[',']),
    ("<Precision,0:2>", 0, &[',']),
    ("<Precision,1:1>", 1, &[',']),
    ("<Precision,1:1>", 2, &[',']),
    ("<Precision,1:1>", 3, &[',']),
    ("<Precision,1:1>", 4, &[',']),
    ("", 9, &[',']),
];

/// The one string measured with both a `<Comma,x>` element and a filler character (assumption `format-filler-element`).
const FILLED: &str = "<Integer,6><Comma,,><Filler Character,*><Decimals,4>|";

/// [`FILLED`]: an Integer and a BigInteger raise the invalid-format error; a Decimal writes what the string writes without
/// the `<Comma,,>`. `None`: a Decimal 0, a Decimal field with fewest places, a format region other than en-US, or another type.
fn filled_comma(v: &Value, places: super::FieldPlaces, ctx: &dyn FormatCtx) -> Option<Result<String, String>> {
    let region_measured =
        ctx.region_unpinned().is_none() && crate::format::region_in_force(ctx).is_none_or(|r| r == "en-US");
    let out = match v {
        Value::Integer(_) | Value::BigInteger(_) => Err(format!("{INVALID_FORMAT_MARK}{FILLED}")),
        Value::Decimal(d) if !d.is_zero() && places.0 == 0 && region_measured => {
            let without = FILLED.replace("<Comma,,>", "");
            super::format_with_field_places(v, 0, &without, places, ctx)
        }
        _ => return None,
    };
    assume(Assumption::FormatFillerElement);
    Some(out)
}

/// `Format(v, 0, template)` for a template made of an optional `<Precision,A:B>`, a `<Standard Format,N>` and a
/// `<Comma,x>` element. `None`: not such a template, or a shape the probe does not pin (the caller refuses it).
pub(super) fn standard_comma(
    v: &Value,
    template: &str,
    places: super::FieldPlaces,
    ctx: &dyn FormatCtx,
) -> Option<Result<String, String>> {
    const P11_STD0: &str = "<Precision,1:1><Standard Format,0>";
    if template == FILLED {
        return filled_comma(v, places, ctx);
    }
    match v {
        // An Integer and a BigInteger write their digits (:620 Format_Std0CommaComma_OtherTypes_En).
        Value::Integer(_) | Value::BigInteger(_) => {
            let pinned = [
                "<Precision,1:1><Standard Format,0><Comma,,>",
                "<Standard Format,0><Comma,,>",
            ];
            if !pinned.contains(&template) {
                return None;
            }
            return Some(Ok(match v {
                Value::Integer(i) => i.to_string(),
                Value::BigInteger(i) => i.to_string(),
                _ => unreachable!("integer"),
            }));
        }
        Value::Decimal(_) => {}
        _ => return None,
    }
    // `<Comma>` without a character is the invalid-format error; the element before or between the two codes changes nothing
    // (:541 `bare_`, :571 `first_`, `mid_`).
    let (prefix, point) = match template {
        "<Precision,1:1><Standard Format,0><Comma>" => return Some(Err(format!("{INVALID_FORMAT_MARK}{template}"))),
        "<Comma,,><Precision,1:1><Standard Format,0>" | "<Precision,1:1><Comma,,><Standard Format,0>" => {
            (P11_STD0, None)
        }
        t => {
            let body = t.strip_suffix('>')?;
            let (prefix, x) = body.rsplit_once("<Comma,")?;
            let mut chars = x.chars();
            let (Some(x), None) = (chars.next(), chars.next()) else {
                return None;
            };
            let (precision, std) = prefix.strip_suffix('>')?.rsplit_once("<Standard Format,")?;
            let std: u8 = std.parse().ok()?;
            let (_, _, xs) = PINNED.iter().find(|(p, n, _)| *p == precision && *n == std)?;
            if !xs.contains(&x) {
                return None;
            }
            (prefix, if std == 3 || std == 4 { None } else { Some(x) })
        }
    };
    // A negative value that rounds to zero under `<Precision,1:1>` keeps its minus: `-0,0` (formats 0, 1, 2), `0.0-` (3, 4)
    // (:446-503 `v_-0.04`, :571 `first_-0.04`). Only this path writes it: without a `<Comma,x>` element no corpus case pins it,
    // and the shared `<Precision,A:B><Standard Format,N>` path refuses it.
    let negative_zero = match v {
        Value::Decimal(d) => {
            prefix.starts_with("<Precision,1:1>")
                && d.is_sign_negative()
                && !d.is_zero()
                && d.abs() < rust_decimal::Decimal::new(5, 2)
        }
        _ => false,
    };
    let render = |ctx: &dyn FormatCtx| match (negative_zero, v) {
        (true, Value::Decimal(d)) => {
            super::format_with_string(&Value::Decimal(d.abs()), 0, prefix, ctx).map(|s| match s.strip_suffix(' ') {
                Some(t) => format!("{t}-"),
                None => format!("-{s}"),
            })
        }
        _ => super::format_with_field_places(v, 0, prefix, places, ctx),
    };
    // With a `<Comma,x>` that changes the text this render only keeps the region's refusals: the text comes from the second
    // render, so its marks are dropped.
    let before = crate::assumptions::take_hit_bits();
    let formatted = render(ctx);
    if point.is_some() {
        crate::assumptions::take_hit_bits();
    }
    crate::assumptions::add_hit_bits(before);
    let out = match formatted {
        Ok(out) => out,
        Err(e) => return Some(Err(e)),
    };
    // Under a `<Comma,x>` that changes the text, x and the region's thousands separator are written on the text without a
    // region. A negative zero's sign is already in place there.
    let out = match point {
        Some(x) => match render(&crate::format::WithoutRegion(ctx)) {
            Ok(plain) => super::write_point(plain, Some(x), v, ctx),
            Err(e) => return Some(Err(e)),
        },
        None => out,
    };
    Some(Ok(out))
}

#[cfg(test)]
mod tests {
    use crate::native::Signal;
    use crate::native::tests::{call, t};
    use crate::value::Value;
    use rust_decimal::Decimal;
    use std::str::FromStr;

    fn fmt(v: Value, length: i32, template: &str) -> Result<Value, Signal> {
        call("System.Format#2", vec![v, Value::Integer(length), t(template)])
    }

    /// A format string, a Length, and the inputs with the text BC wrote for each.
    type Case = (&'static str, i32, &'static [(&'static str, &'static str)]);

    #[rustfmt::skip]
    const CASES: &[Case] = &[
        // Format_Prec11Std0CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,0><Comma,,>", 0, &[("0", "0,0"), ("0.04", "0,0"), ("-0.04", "-0,0"), ("0.05", "0,1"), ("-1.45", "-1,5"), ("6.38", "6,4"), ("999.94", "999,9"), ("999.95", "1,000,0"), ("1234.5", "1,234,5"), ("1234567.89", "1,234,567,9")]),
        // Format_Std0CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Standard Format,0><Comma,,>", 0, &[("0", "0"), ("0.04", "0,04"), ("-0.04", "-0,04"), ("0.05", "0,05"), ("-1.45", "-1,45"), ("6.38", "6,38"), ("999.94", "999,94"), ("999.95", "999,95"), ("1234.5", "1,234,5"), ("1234567.89", "1,234,567,89")]),
        // Format_Prec11Std0CommaComma_De (corpus:"LT FCM Tests", GlobalLanguage 1031)
        ("<Precision,1:1><Standard Format,0><Comma,,>", 0, &[("0", "0,0"), ("0.04", "0,0"), ("-0.04", "-0,0"), ("0.05", "0,1"), ("-1.45", "-1,5"), ("6.38", "6,4"), ("999.94", "999,9"), ("999.95", "1,000,0"), ("1234.5", "1,234,5"), ("1234567.89", "1,234,567,9")]),
        // Format_Std0CommaComma_De (corpus:"LT FCM Tests", GlobalLanguage 1031)
        ("<Standard Format,0><Comma,,>", 0, &[("0", "0"), ("0.04", "0,04"), ("-0.04", "-0,04"), ("0.05", "0,05"), ("-1.45", "-1,45"), ("6.38", "6,38"), ("999.94", "999,94"), ("999.95", "999,95"), ("1234.5", "1,234,5"), ("1234567.89", "1,234,567,89")]),
        // Format_Prec11Std0CommaDot_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,0><Comma,.>", 0, &[("0", "0.0"), ("0.04", "0.0"), ("-0.04", "-0.0"), ("0.05", "0.1"), ("-1.45", "-1.5"), ("6.38", "6.4"), ("999.94", "999.9"), ("999.95", "1,000.0"), ("1234.5", "1,234.5"), ("1234567.89", "1,234,567.9")]),
        // Format_Std0CommaDot_De (corpus:"LT FCM Tests", GlobalLanguage 1031)
        ("<Standard Format,0><Comma,.>", 0, &[("0", "0"), ("0.04", "0.04"), ("-0.04", "-0.04"), ("0.05", "0.05"), ("-1.45", "-1.45"), ("6.38", "6.38"), ("999.94", "999.94"), ("999.95", "999.95"), ("1234.5", "1,234.5"), ("1234567.89", "1,234,567.89")]),
        // Format_Prec22Std0CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,2:2><Standard Format,0><Comma,,>", 0, &[("0", "0,00"), ("0.04", "0,04"), ("-0.04", "-0,04"), ("0.05", "0,05"), ("-1.45", "-1,45"), ("6.38", "6,38"), ("999.94", "999,94"), ("999.95", "999,95"), ("1234.5", "1,234,50"), ("1234567.89", "1,234,567,89")]),
        // Format_Prec02Std0CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,0:2><Standard Format,0><Comma,,>", 0, &[("0", "0"), ("0.04", "0,04"), ("-0.04", "-0,04"), ("0.05", "0,05"), ("-1.45", "-1,45"), ("6.38", "6,38"), ("999.94", "999,94"), ("999.95", "999,95"), ("1234.5", "1,234,5"), ("1234567.89", "1,234,567,89")]),
        // Format_Prec11Std1CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,1><Comma,,>", 0, &[("0", "0,0"), ("0.04", "0,0"), ("-0.04", "-0,0"), ("0.05", "0,1"), ("-1.45", "-1,5"), ("6.38", "6,4"), ("999.94", "999,9"), ("999.95", "1000,0"), ("1234.5", "1234,5"), ("1234567.89", "1234567,9")]),
        // Format_Prec11Std2CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,2><Comma,,>", 0, &[("0", "0,0"), ("0.04", "0,0"), ("-0.04", "-0,0"), ("0.05", "0,1"), ("-1.45", "-1,5"), ("6.38", "6,4"), ("999.94", "999,9"), ("999.95", "1000,0"), ("1234.5", "1234,5"), ("1234567.89", "1234567,9")]),
        // Format_Prec11Std3CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,3><Comma,,>", 0, &[("0", "0.0 "), ("0.04", "0.0 "), ("-0.04", "0.0-"), ("0.05", "0.1 "), ("-1.45", "1.5-"), ("6.38", "6.4 "), ("999.94", "999.9 "), ("999.95", "1,000.0 "), ("1234.5", "1,234.5 "), ("1234567.89", "1,234,567.9 ")]),
        // Format_Prec11Std4CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,4><Comma,,>", 0, &[("0", "0.0 "), ("0.04", "0.0 "), ("-0.04", "0.0-"), ("0.05", "0.1 "), ("-1.45", "1.5-"), ("6.38", "6.4 "), ("999.94", "999.9 "), ("999.95", "1000.0 "), ("1234.5", "1234.5 "), ("1234567.89", "1234567.9 ")]),
        // Format_Std9CommaComma_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Standard Format,9><Comma,,>", 0, &[("0", "0"), ("0.04", "0,04"), ("-0.04", "-0,04"), ("0.05", "0,05"), ("-1.45", "-1,45"), ("6.38", "6,38"), ("999.94", "999,94"), ("999.95", "999,95"), ("1234.5", "1234,5"), ("1234567.89", "1234567,89")]),
        // Format_Prec11Std0CommaOther_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,0><Comma,;>", 0, &[("0", "0;0"), ("0.04", "0;0"), ("-0.04", "-0;0"), ("0.05", "0;1"), ("-1.45", "-1;5"), ("6.38", "6;4"), ("999.94", "999;9"), ("999.95", "1,000;0"), ("1234.5", "1,234;5"), ("1234567.89", "1,234,567;9")]),
        // Format_Prec11Std0CommaOther_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,0><Comma>", 0, &[("0", "error"), ("0.04", "error"), ("-0.04", "error"), ("0.05", "error"), ("-1.45", "error"), ("6.38", "error"), ("999.94", "error"), ("999.95", "error"), ("1234.5", "error"), ("1234567.89", "error")]),
        // Format_CommaFirstPrec11Std0_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Comma,,><Precision,1:1><Standard Format,0>", 0, &[("0", "0.0"), ("0.04", "0.0"), ("-0.04", "-0.0"), ("0.05", "0.1"), ("-1.45", "-1.5"), ("6.38", "6.4"), ("999.94", "999.9"), ("999.95", "1,000.0"), ("1234.5", "1,234.5"), ("1234567.89", "1,234,567.9")]),
        // Format_CommaFirstPrec11Std0_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Comma,,><Standard Format,0>", 0, &[("0", "0.0"), ("0.04", "0.0"), ("-0.04", "-0.0"), ("0.05", "0.1"), ("-1.45", "-1.5"), ("6.38", "6.4"), ("999.94", "999.9"), ("999.95", "1,000.0"), ("1234.5", "1,234.5"), ("1234567.89", "1,234,567.9")]),
        // Format_Prec11Std0CommaComma_Length12_En (corpus:"LT FCM Tests", GlobalLanguage 1033)
        ("<Precision,1:1><Standard Format,0><Comma,,>", 12, &[("0", "         0,0"), ("0.04", "         0,0"), ("-0.04", "        -0,0"), ("0.05", "         0,1"), ("-1.45", "        -1,5"), ("6.38", "         6,4"), ("999.94", "       999,9"), ("999.95", "     1,000,0"), ("1234.5", "     1,234,5"), ("1234567.89", " 1,234,567,9")]),
    ];

    #[test]
    fn decimal_values_of_the_probe() {
        for (template, length, rows) in CASES {
            for (input, want) in *rows {
                let got = fmt(Value::Decimal(Decimal::from_str(input).unwrap()), *length, template);
                match (*want, got) {
                    ("error", Err(Signal::Error(e))) => assert_eq!(e.code, "InvalidFormatString", "{template} {input}"),
                    (w, Ok(Value::Text(s))) => assert_eq!(s.as_str(), w, "{template} {input}"),
                    (w, other) => panic!("{template} {input}: want {w}, got {other:?}"),
                }
            }
        }
    }

    /// FormatCommaMore.al:620 (Format_Std0CommaComma_OtherTypes_En): an Integer and a BigInteger write their digits, without
    /// grouping and without decimals.
    #[test]
    fn integer_and_biginteger_values_of_the_probe() {
        let cases = [
            (
                Value::Integer(1234),
                "<Precision,1:1><Standard Format,0><Comma,,>",
                "1234",
            ),
            (Value::Integer(1234), "<Standard Format,0><Comma,,>", "1234"),
            (Value::Integer(0), "<Precision,1:1><Standard Format,0><Comma,,>", "0"),
            (
                Value::BigInteger(1234567),
                "<Precision,1:1><Standard Format,0><Comma,,>",
                "1234567",
            ),
            (Value::BigInteger(1234567), "<Standard Format,0><Comma,,>", "1234567"),
        ];
        for (v, template, want) in cases {
            match fmt(v, 0, template) {
                Ok(Value::Text(s)) => assert_eq!(s.as_str(), want, "{template}"),
                other => panic!("{template}: {other:?}"),
            }
        }
    }

    /// Without a `<Comma,x>` element no corpus case pins a negative value that rounds to zero under `<Precision,1:1>`: it stays
    /// refused, as before al-runner issue 6792.
    #[test]
    fn negative_zero_without_comma_is_refused() {
        for std in 0..=4 {
            let template = format!("<Precision,1:1><Standard Format,{std}>");
            match fmt(Value::Decimal(Decimal::from_str("-0.04").unwrap()), 0, &template) {
                Err(Signal::Unsupported(_)) => {}
                other => panic!("{template}: {other:?}"),
            }
        }
    }

    /// A Precision or a Standard Format number the probe does not cover stays refused.
    #[test]
    fn unpinned_shapes_are_refused() {
        for template in [
            "<Precision,3:3><Standard Format,0><Comma,,>",
            "<Standard Format,5><Comma,,>",
            "<Standard Format,1><Comma,,>",
        ] {
            match fmt(Value::Decimal(Decimal::from_str("1.5").unwrap()), 0, template) {
                Err(Signal::Unsupported(_)) => {}
                other => panic!("{template}: {other:?}"),
            }
        }
    }
}

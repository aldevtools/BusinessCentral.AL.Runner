//! `<Standard Format,N>` with a `<Comma,x>` element on a Decimal (al-runner issue 6792). Real BC's values: corpus
//! master 3eb812ed, format-evaluate/FormatCommaMore.al:258-640 (BC 27.5, 28.5 and 29.0 gave the same
//! values; GlobalLanguage 1031 writes what 1033 writes).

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

    /// A Standard Format number no cell covers stays refused; `<Standard Format,1>` alone is corpus PR 2963,
    /// FormatCommaElementWith.al `Std1End`.
    #[test]
    fn an_unmeasured_standard_format_is_refused() {
        let value = || Value::Decimal(Decimal::from_str("1.5").unwrap());
        assert!(matches!(
            fmt(value(), 0, "<Standard Format,5><Comma,,>"),
            Err(Signal::Unsupported(_))
        ));
        match fmt(value(), 0, "<Standard Format,1><Comma,,>") {
            Ok(Value::Text(got)) => assert_eq!(got.as_str(), "1,5"),
            other => panic!("{other:?}"),
        }
    }
}

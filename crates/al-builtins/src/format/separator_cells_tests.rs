//! Format strings under a report format region: the text at Length 0 of corpus PR 2711 (format-evaluate/format-length/
//! FormatLengthNumberRegion.al) for every separator pair; the other lengths are that text fitted (assumption
//! format-length-number-string). Measured on a local BC, da-DK, de-CH, sv-SE, en-GB, de-de, de-DE, fr-FR and en-US.

use super::FormatCtx;
use crate::assumptions::{Assumption, take_hits};
use crate::formatstr::format_with_string;
use crate::value::Value;
use rust_decimal::Decimal;

struct Ctx(Option<&'static str>);

impl FormatCtx for Ctx {
    fn enum_name(&self, _: u32, _: i32) -> String {
        String::new()
    }
    fn region(&self) -> Option<String> {
        self.0.map(str::to_string)
    }
}

/// Every region of the probe with its thousands and decimal separator.
const REGIONS: [(&str, char, char); 8] = [
    ("en-US", ',', '.'),
    ("en-GB", ',', '.'),
    ("de-DE", '.', ','),
    ("de-de", '.', ','),
    ("da-DK", '.', ','),
    ("fr-FR", '\u{a0}', ','),
    ("sv-SE", '\u{a0}', ','),
    ("de-CH", '\u{2019}', '.'),
];

/// The text of one call, `!` for the invalid-format error and the refusal text for anything else.
fn text(v: &Value, length: i32, template: &str, region: Option<&'static str>) -> String {
    match format_with_string(v, length, template, &Ctx(region)) {
        Ok(out) => out,
        Err(e) if e.starts_with(crate::formatstr::INVALID_FORMAT_MARK) => "!".to_string(),
        Err(e) => format!("refused: {e}"),
    }
}

fn fitted(s: &str, length: i32) -> String {
    let cut: String = s.chars().take(length.unsigned_abs() as usize).collect();
    super::pad(cut, length)
}

/// fr-CH is measured on a Decimal only (corpus PR 3028): an Integer and a BigInteger keep the text without a region.
#[test]
fn whole_numbers_keep_their_text_under_fr_ch() {
    for template in [
        "<Integer Thousand>",
        "<Sign><Integer Thousand,12>",
        "<1000Character,.><Integer>",
        "<Precision,1:1><Standard Format,0><Comma,,>",
    ] {
        for v in [Value::Integer(-1234567), Value::BigInteger(-1234567)] {
            take_hits();
            let got = text(&v, 0, template, Some("fr-CH"));
            assert!(take_hits().is_empty(), "{template} is marked");
            assert_eq!(got, text(&v, 0, template, None), "{template}");
        }
    }
    // Served without a region only (corpus PR 2963).
    let semicolon = "<Precision,1:1><Standard Format,0><Comma,;>";
    for v in [Value::Integer(-1234567), Value::BigInteger(-1234567)] {
        assert_eq!(text(&v, 0, semicolon, None), "-1234567");
    }
    let decimal = Value::Decimal(Decimal::from(-1234567));
    assert_eq!(
        text(&decimal, 0, "<Integer Thousand>", Some("fr-CH")),
        "1\u{a0}234\u{a0}567"
    );
}

#[test]
fn region_separators_of_format_strings() {
    let mut wrong = Vec::new();
    for &(template, kind, pattern) in REGION_CELLS {
        let v = match kind {
            'I' => Value::Integer(1234567),
            'W' => Value::Decimal(Decimal::from(1234567)),
            'D' => Value::Decimal("1234567.5".parse::<Decimal>().unwrap()),
            _ => Value::Decimal("-1234.5".parse::<Decimal>().unwrap()),
        };
        for (region, thousands, decimal) in REGIONS {
            let want: String = pattern
                .chars()
                .map(|c| match c {
                    'T' => thousands,
                    'P' => decimal,
                    c => c,
                })
                .collect();
            let plain = text(&v, 0, template, None);
            for length in [0, 5, 14, -5] {
                let want = if want == "!" || length == 0 {
                    want.clone()
                } else {
                    fitted(&want, length)
                };
                take_hits();
                let got = text(&v, length, template, Some(region));
                let hits = take_hits();
                if got != want {
                    wrong.push(format!("{region} {template} {kind} {length}: {got:?}, BC {want:?}"));
                }
                // A region that changes the text runs under the assumption. `<Standard Format,0>` alone does not: it
                // is `Format(value)`, which writes the region without one (`format_value`).
                let marks = template != "<Standard Format,0>";
                if marks && length == 0 && got == want && want != "!" && want != plain && hits.is_empty() {
                    wrong.push(format!("{region} {template} {kind}: unmarked"));
                }
            }
        }
    }
    assert!(wrong.is_empty(), "{} wrong:\n{}", wrong.len(), wrong.join("\n"));
}

#[test]
fn format_strings_with_a_length_of_the_probe() {
    let mut wrong = Vec::new();
    for &(value, length, template, want) in LENGTH_CELLS {
        let v = if value.contains('.') {
            Value::Decimal(value.parse::<Decimal>().unwrap())
        } else {
            Value::Integer(value.parse().unwrap())
        };
        take_hits();
        let got = text(&v, length, template, None);
        let hits = take_hits();
        if got != want {
            wrong.push(format!("{value} {length} {template}: {got:?}, BC {want:?}"));
        }
        // A Decimal cut in a positive length under a `<Comma` string is measured by the open probe only.
        let cuts = length > 0 && text(&v, 0, template, None).chars().count() > length as usize;
        if cuts
            && template.contains("<Comma")
            && !template.starts_with("<Precision,1:1><Standard Format,0>")
            && !hits.contains(&Assumption::FormatLengthNumberString)
        {
            wrong.push(format!("{value} {length} {template}: unmarked"));
        }
    }
    assert!(wrong.is_empty(), "{} wrong:\n{}", wrong.len(), wrong.join("\n"));
}

/// The format string, the value (`I` 1234567, `W` the same as a Decimal, `D` 1234567.5, `N` -1234.5) and the text: `T` is the region's thousands
/// separator, `P` its decimal separator, any other character stands for itself; `!` is the invalid-format error.
const REGION_CELLS: &[(&str, char, &str)] = &[
    ("<Integer Thousand>", 'I', "1T234T567"),
    ("<Integer Thousand>", 'D', "1T234T567"),
    ("<Integer Thousand>", 'N', "1T234"),
    ("<Integer><Decimals>", 'I', "!"),
    ("<Integer><Decimals>", 'D', "1234567P5"),
    ("<Integer><Decimals>", 'N', "1234P5"),
    ("<Integer Thousand><Decimals>", 'I', "!"),
    ("<Integer Thousand><Decimals>", 'D', "1T234T567P5"),
    ("<Integer Thousand><Decimals>", 'N', "1T234P5"),
    ("<Sign><Integer><Decimals><Comma,.>", 'I', "!"),
    ("<Sign><Integer><Decimals><Comma,.>", 'D', "1234567.5"),
    ("<Sign><Integer><Decimals><Comma,.>", 'N', "-1234.5"),
    ("<Sign><Integer><Decimals><Comma,,>", 'I', "!"),
    ("<Sign><Integer><Decimals><Comma,,>", 'D', "1234567,5"),
    ("<Sign><Integer><Decimals><Comma,,>", 'N', "-1234,5"),
    ("<Integer><1000Character,.>", 'I', "1.234.567"),
    ("<Integer><1000Character,.>", 'D', "1.234.567"),
    ("<Integer><1000Character,.>", 'N', "1.234"),
    ("<Integer><1000Character,.><Decimals><Comma,,>", 'I', "!"),
    ("<Integer><1000Character,.><Decimals><Comma,,>", 'D', "1.234.567,5"),
    ("<Integer><1000Character,.><Decimals><Comma,,>", 'N', "1.234,5"),
    ("a.b,c <Integer> d.e,f", 'I', "a.b,c 1234567 d.e,f"),
    ("a.b,c <Integer> d.e,f", 'D', "a.b,c 1234567 d.e,f"),
    ("a.b,c <Integer> d.e,f", 'N', "a.b,c 1234 d.e,f"),
    ("<Sign><Integer><Decimals,3>", 'I', "!"),
    ("<Sign><Integer><Decimals,3>", 'D', "1234567P50"),
    ("<Sign><Integer><Decimals,3>", 'N', "-1234P50"),
    ("<Precision,2:2><Standard Format,0>", 'I', "1234567"),
    ("<Precision,2:2><Standard Format,0>", 'D', "1T234T567P50"),
    ("<Precision,2:2><Standard Format,0>", 'N', "-1T234P50"),
    ("<Integer Thousand><1000Character,,>", 'I', "1,234,567"),
    ("<Integer Thousand><1000Character,,>", 'D', "1,234,567"),
    ("<Integer Thousand><1000Character,,>", 'N', "1,234"),
    ("<Sign><Integer Thousand><Decimals><Comma,.>", 'I', "!"),
    ("<Sign><Integer Thousand><Decimals><Comma,.>", 'D', "1T234T567.5"),
    ("<Sign><Integer Thousand><Decimals><Comma,.>", 'N', "-1T234.5"),
    ("<Precision,1:1><Standard Format,0><Comma,,>", 'I', "1234567"),
    ("<Precision,1:1><Standard Format,0><Comma,,>", 'D', "1T234T567,5"),
    ("<Precision,1:1><Standard Format,0><Comma,,>", 'N', "-1T234,5"),
    ("<Sign><Integer><Decimals,3><Comma,.>", 'I', "!"),
    ("<Sign><Integer><Decimals,3><Comma,.>", 'D', "1234567.50"),
    ("<Sign><Integer><Decimals,3><Comma,.>", 'N', "-1234.50"),
    ("<Standard Format,0>", 'I', "1234567"),
    ("<Standard Format,0>", 'D', "1T234T567P5"),
    ("<Standard Format,0>", 'N', "-1T234P5"),
    // al-runner 8652, BC 28.5 standalone probe: the number elements under every region (`W` is the Decimal 1234567).
    ("<Integer Thousand><Comma,.>", 'I', "1T234T567"),
    ("<Integer Thousand><Comma,.>", 'W', "1T234T567"),
    ("<Integer Thousand><Comma,.>", 'D', "1T234T567"),
    ("<Integer Thousand><Comma,.>", 'N', "1T234"),
    ("<Integer Thousand><Comma,,>", 'I', "1T234T567"),
    ("<Integer Thousand><Comma,,>", 'W', "1T234T567"),
    ("<Integer Thousand><Comma,,>", 'D', "1T234T567"),
    ("<Integer Thousand><Comma,,>", 'N', "1T234"),
    ("<Sign><Integer Thousand><Comma,.>", 'I', "1T234T567"),
    ("<Sign><Integer Thousand><Comma,.>", 'W', "1T234T567"),
    ("<Sign><Integer Thousand><Comma,.>", 'D', "1T234T567"),
    ("<Sign><Integer Thousand><Comma,.>", 'N', "-1T234"),
    ("<Comma,;><Integer Thousand><Decimals>", 'I', "!"),
    ("<Comma,;><Integer Thousand><Decimals>", 'W', "1T234T567"),
    ("<Comma,;><Integer Thousand><Decimals>", 'D', "1T234T567P5"),
    ("<Comma,;><Integer Thousand><Decimals>", 'N', "1T234P5"),
    ("<Integer><1000Character,.><Decimals>", 'I', "!"),
    ("<Integer><1000Character,.><Decimals>", 'W', "1.234.567"),
    ("<Integer><1000Character,.><Decimals>", 'D', "1.234.567P5"),
    ("<Integer><1000Character,.><Decimals>", 'N', "1.234P5"),
    ("<Sign><Integer><1000Character, ><Decimals,3>", 'I', "!"),
    ("<Sign><Integer><1000Character, ><Decimals,3>", 'W', "1 234 567P00"),
    ("<Sign><Integer><1000Character, ><Decimals,3>", 'D', "1 234 567P50"),
    ("<Sign><Integer><1000Character, ><Decimals,3>", 'N', "-1 234P50"),
    ("<Integer Thousand><Comma,.><Decimals>", 'I', "!"),
    ("<Integer Thousand><Comma,.><Decimals>", 'W', "1T234T567"),
    ("<Integer Thousand><Comma,.><Decimals>", 'D', "1T234T567P5"),
    ("<Integer Thousand><Comma,.><Decimals>", 'N', "1T234P5"),
    ("<Integer Thousand><Decimals>", 'W', "1T234T567"),
];

/// Without a region: the value, the length, the format string and the text (assumption format-length-number-string).
const LENGTH_CELLS: &[(&str, i32, &str, &str)] = &[
    ("1234.5", 0, "<Sign><Integer><Decimals,3><Comma,.>", "1234.50"),
    ("1234.5", 3, "<Sign><Integer><Decimals,3><Comma,.>", "123"),
    ("1234.5", 10, "<Sign><Integer><Decimals,3><Comma,.>", "   1234.50"),
    ("1234.5", -3, "<Sign><Integer><Decimals,3><Comma,.>", "123"),
    ("1234.5", -10, "<Sign><Integer><Decimals,3><Comma,.>", "1234.50"),
    ("1234.5", -20, "<Sign><Integer><Decimals,3><Comma,.>", "1234.50"),
    (
        "1234.5",
        20,
        "<Sign><Integer><Decimals,3><Comma,.>",
        "             1234.50",
    ),
    ("1234.5", 0, "<Precision,1:1><Standard Format,1><Comma,,>", "1234,5"),
    ("1234.5", 3, "<Precision,1:1><Standard Format,1><Comma,,>", "123"),
    ("1234.5", 6, "<Precision,1:1><Standard Format,1><Comma,,>", "1234,5"),
    (
        "1234.5",
        14,
        "<Precision,1:1><Standard Format,1><Comma,,>",
        "        1234,5",
    ),
    ("1234.5", -3, "<Precision,1:1><Standard Format,1><Comma,,>", "123"),
    ("1234.5", -6, "<Precision,1:1><Standard Format,1><Comma,,>", "1234,5"),
    ("1234.5", -14, "<Precision,1:1><Standard Format,1><Comma,,>", "1234,5"),
    ("-1234.5", 0, "<Precision,1:1><Standard Format,1><Comma,,>", "-1234,5"),
    ("-1234.5", 3, "<Precision,1:1><Standard Format,1><Comma,,>", "-12"),
    ("-1234.5", 6, "<Precision,1:1><Standard Format,1><Comma,,>", "-1234,"),
    (
        "-1234.5",
        14,
        "<Precision,1:1><Standard Format,1><Comma,,>",
        "       -1234,5",
    ),
    ("-1234.5", -3, "<Precision,1:1><Standard Format,1><Comma,,>", "-12"),
    ("-1234.5", -6, "<Precision,1:1><Standard Format,1><Comma,,>", "-1234,"),
    ("-1234.5", -14, "<Precision,1:1><Standard Format,1><Comma,,>", "-1234,5"),
    ("1234.5", 0, "<Precision,1:1><Standard Format,3><Comma,,>", "1,234.5 "),
    ("1234.5", 3, "<Precision,1:1><Standard Format,3><Comma,,>", "1,2"),
    ("1234.5", 6, "<Precision,1:1><Standard Format,3><Comma,,>", "1,234."),
    (
        "1234.5",
        14,
        "<Precision,1:1><Standard Format,3><Comma,,>",
        "      1,234.5 ",
    ),
    ("1234.5", -3, "<Precision,1:1><Standard Format,3><Comma,,>", "1,2"),
    ("1234.5", -6, "<Precision,1:1><Standard Format,3><Comma,,>", "1,234."),
    ("1234.5", -14, "<Precision,1:1><Standard Format,3><Comma,,>", "1,234.5 "),
    ("-1234.5", 0, "<Precision,1:1><Standard Format,3><Comma,,>", "1,234.5-"),
    ("-1234.5", 3, "<Precision,1:1><Standard Format,3><Comma,,>", "1,2"),
    ("-1234.5", 6, "<Precision,1:1><Standard Format,3><Comma,,>", "1,234."),
    (
        "-1234.5",
        14,
        "<Precision,1:1><Standard Format,3><Comma,,>",
        "      1,234.5-",
    ),
    ("-1234.5", -3, "<Precision,1:1><Standard Format,3><Comma,,>", "1,2"),
    ("-1234.5", -6, "<Precision,1:1><Standard Format,3><Comma,,>", "1,234."),
    (
        "-1234.5",
        -14,
        "<Precision,1:1><Standard Format,3><Comma,,>",
        "1,234.5-",
    ),
    ("1234.5", 0, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5 "),
    ("1234.5", 3, "<Precision,1:1><Standard Format,4><Comma,,>", "123"),
    ("1234.5", 6, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5"),
    (
        "1234.5",
        14,
        "<Precision,1:1><Standard Format,4><Comma,,>",
        "       1234.5 ",
    ),
    ("1234.5", -3, "<Precision,1:1><Standard Format,4><Comma,,>", "123"),
    ("1234.5", -6, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5"),
    ("1234.5", -14, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5 "),
    ("-1234.5", 0, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5-"),
    ("-1234.5", 3, "<Precision,1:1><Standard Format,4><Comma,,>", "123"),
    ("-1234.5", 6, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5"),
    (
        "-1234.5",
        14,
        "<Precision,1:1><Standard Format,4><Comma,,>",
        "       1234.5-",
    ),
    ("-1234.5", -3, "<Precision,1:1><Standard Format,4><Comma,,>", "123"),
    ("-1234.5", -6, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5"),
    ("-1234.5", -14, "<Precision,1:1><Standard Format,4><Comma,,>", "1234.5-"),
    ("1234.5", 0, "<Standard Format,9><Comma,,>", "1234,5"),
    ("1234.5", 3, "<Standard Format,9><Comma,,>", "123"),
    ("1234.5", 6, "<Standard Format,9><Comma,,>", "1234,5"),
    ("1234.5", 14, "<Standard Format,9><Comma,,>", "        1234,5"),
    ("1234.5", -3, "<Standard Format,9><Comma,,>", "123"),
    ("1234.5", -6, "<Standard Format,9><Comma,,>", "1234,5"),
    ("1234.5", -14, "<Standard Format,9><Comma,,>", "1234,5"),
    ("-1234.5", 0, "<Standard Format,9><Comma,,>", "-1234,5"),
    ("-1234.5", 3, "<Standard Format,9><Comma,,>", "-12"),
    ("-1234.5", 6, "<Standard Format,9><Comma,,>", "-1234,"),
    ("-1234.5", 14, "<Standard Format,9><Comma,,>", "       -1234,5"),
    ("-1234.5", -3, "<Standard Format,9><Comma,,>", "-12"),
    ("-1234.5", -6, "<Standard Format,9><Comma,,>", "-1234,"),
    ("-1234.5", -14, "<Standard Format,9><Comma,,>", "-1234,5"),
    ("1234.5", 6, "<Standard Format,2>", "1234.5"),
    ("1234.5", -6, "<Standard Format,2>", "1234.5"),
    ("333", 2, "<Standard Format,0>", "33"),
    ("42", 5, "<Standard Format,0>", "   42"),
    ("123", 3, "<Standard Format,0>", "123"),
    ("1234.5", 4, "<Standard Format,1>", "1234"),
];

/// Padding the decimals to a precision is pinned (corpus:"LT FCM Tests" Format_Prec11Std0CommaComma_En): without a
/// region, or with one whose separators are en-US's, it runs without an assumption.
/// The invalid-format error of a bare `<Decimals>` with `<1000Character>` on an Integer was unmarked before; it stays so.
#[test]
fn a_bare_decimals_error_on_a_whole_number_is_not_assumed() {
    let _ = take_hits();
    let got = text(
        &Value::Integer(1234567),
        0,
        "<Integer><1000Character,.><Decimals>",
        None,
    );
    assert_eq!(got, "!");
    assert_eq!(take_hits(), []);
}

#[test]
fn a_padded_precision_without_another_separator_is_not_assumed() {
    let v = Value::Decimal(Decimal::from(1234));
    for template in [
        "<Precision,1:1><Standard Format,0><Comma,,>",
        "<Precision,2:2><Standard Format,0>",
        "<Precision,2><Standard Format,1>",
    ] {
        for region in [None, Some("en-US")] {
            take_hits();
            text(&v, 0, template, region);
            assert_eq!(take_hits(), [], "{template} {region:?}");
        }
    }
    take_hits();
    assert_eq!(
        text(&v, 0, "<Precision,2:2><Standard Format,0>", Some("de-DE")),
        "1.234,00"
    );
    assert_eq!(take_hits(), [Assumption::FormatLengthNumberString]);
}

/// Under a `<Comma,x>` the text comes from the render without a region: a text the region leaves as it is carries no mark.
#[test]
fn a_comma_element_marks_only_a_changed_text() {
    let five = Value::Decimal(Decimal::from(5));
    let template = "<Precision,2:2><Standard Format,0><Comma,,>";
    for region in [None, Some("de-DE")] {
        take_hits();
        assert_eq!(text(&five, 0, template, region), "5,00");
        assert_eq!(take_hits(), [], "{region:?}");
    }
}

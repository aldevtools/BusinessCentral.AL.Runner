//! Refusals, marks and the strings a neighbor app cannot show (the values: tests/neighbors/format-filler-option-number).

use crate::assumptions::{Assumption, take_hits};
use crate::format::day_from_civil;
use crate::native::Signal;
use crate::native::tests::{call, t};
use crate::value::Value;

/// The text, and whether it rests on `format-filler-element`.
fn fmt(v: &Value, template: &str) -> (Result<String, Signal>, bool) {
    take_hits();
    let r = call("System.Format#2", vec![v.clone(), Value::Integer(0), t(template)]).map(|v| match v {
        Value::Text(s) => s.as_str().to_string(),
        other => panic!("{template}: {other:?}"),
    });
    (r, take_hits().contains(&Assumption::FormatFillerElement))
}

fn date() -> Value {
    Value::Date(day_from_civil(2016, 3, 5), false)
}

fn time() -> Value {
    Value::Time(((9 * 60 + 5) * 60 + 7) * 1000 + 1)
}

/// A string main read right stays a clean pass; a string whose answer changed is marked.
#[test]
fn only_a_changed_answer_is_marked() {
    let d = Value::Decimal(rust_decimal::Decimal::new(12301, 2));
    for (v, template, expected, marked) in [
        (&d, "<Sign><Integer,6><Filler Character,0>", "000123", false),
        (&d, "<Filler Character,#><Integer,6>", "   123", false),
        (
            &d,
            "<Integer,6><Filler Character,0><Filler Character,*>|",
            "***123|",
            false,
        ),
        (
            &d,
            "<Integer,6><Filler Character,0><Decimals,4><Filler Character,0>",
            "000123.010",
            false,
        ),
        (&d, "<Integer,2><Filler Character,*>|<Sign>|", "**||", false),
        (&d, "<Integer,6>|<Filler Character,*>|", "   123||", true),
        (&d, "<Sign,2><Filler Character,0><Integer,5>", "00  123", true),
        (&d, "<Decimals,5><Filler Character,*>", ".01**", true),
        (&date(), "<Day,4><Filler Character,0>", "0005", false),
        (&date(), "<Day,4><Filler Character,*>", "***5", true),
        (&time(), "<Hours24,2><Filler Character,0>", "09", false),
        (&time(), "<Hours24,4><Filler Character,*>", "***9", true),
    ] {
        let (r, hit) = fmt(v, template);
        assert_eq!(r.unwrap(), expected, "{template}");
        assert_eq!(hit, marked, "{template}");
    }
}

/// The filler alone has no element to pad on an Option value either. Another character has no cell.
#[test]
fn a_filler_alone_on_an_option_writes_nothing() {
    let members: std::sync::Arc<[String]> = vec!["Aa".to_string(), "Bb".to_string()].into();
    for v in [
        Value::Option(1, members.clone()),
        Value::Option(1, crate::sysenum::field_class_members()),
    ] {
        let (r, hit) = fmt(&v, "<Filler Character,*>");
        assert_eq!(r.unwrap(), "");
        assert!(hit);
        let (r, hit) = fmt(&v, "<Filler Character,#>");
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
        assert!(!hit);
    }
}

/// Every Option raises on these codes, so on a FieldClass value the error carries no assumption.
#[test]
fn a_code_no_option_takes_raises_unmarked_on_a_field_class() {
    let v = Value::Option(1, crate::sysenum::field_class_members());
    for template in ["<Integer>", "<Sign>", "<Decimals>"] {
        take_hits();
        let r = call("System.Format#2", vec![v.clone(), Value::Integer(0), t(template)]);
        assert!(matches!(r, Err(Signal::Error(_))), "{template}: {r:?}");
        assert!(take_hits().is_empty(), "{template}");
    }
}

/// The comma string has no cell for a Decimal 0. A FieldClass mark on a value that is no option is refused.
#[test]
fn a_zero_decimal_in_the_comma_string_and_a_field_class_of_text_are_refused() {
    let zero = Value::Decimal(rust_decimal::Decimal::ZERO);
    let (r, hit) = fmt(&zero, "<Integer,6><Comma,,><Filler Character,*><Decimals,4>|");
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
    assert!(!hit);
    let r = call("System.FromFieldClass#1", vec![t("FlowField")]);
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

/// The rule for a Date and a Time: numbers pad on the left, names on the right, a text that does not fit stays as the
/// element writes it. `#` is a character like any other.
#[test]
fn a_filler_pads_a_date_or_time_element() {
    for (v, template, expected) in [
        (&date(), "<Year,4><Filler Character,*>", "**16"),
        (&date(), "<Quarter,3><Filler Character,#>|", "##1|"),
        (&date(), "<Day,4><Filler Character,#>|", "###5|"),
        (
            &date(),
            "<Day,3><Filler Character,#><Day,4><Filler Character,#>",
            "##5###5",
        ),
        (&Value::Time(52_547_001), "<Thousands,4><Filler Character,#>", "###0"),
        (&date(), "<Month Text,3><Filler Character,*>|", "Mar|"),
        (&date(), "<Month Text,7><Filler Character,#>|", "March##|"),
        (&date(), "<Month><Filler Character,0>|", "3|"),
        (&time(), "<Seconds,4><Filler Character, >|", "   7|"),
    ] {
        let (r, hit) = fmt(v, template);
        assert_eq!(r.unwrap(), expected, "{template}");
        assert!(hit, "{template}");
    }
}

/// A second `<Integer,N>` was padded with the filler behind the first one before, so a changed text is marked.
#[test]
fn a_second_integer_that_changed_is_marked() {
    let d = Value::Decimal(rust_decimal::Decimal::new(12301, 2));
    let (r, hit) = fmt(&d, "<Integer,6><Filler Character,0><Integer,6>|");
    assert_eq!(r.unwrap(), "000123   123|");
    assert!(hit);
    // Main padded the second element of a two digit string with the first filler too.
    let (r, hit) = fmt(&Value::Integer(5), "<Integer,2><Filler Character,0>:<Integer,2>");
    assert_eq!(r.unwrap(), "05: 5");
    assert!(hit);
}

/// These keep main's refusal: a DateTime, 0T, two fillers in a row, and a filler of two characters.
#[test]
fn unmeasured_dates_and_times_are_refused() {
    let dt = Value::DateTime(i64::from(day_from_civil(2016, 3, 5) - 1) * 86_400_000 + 32_707_001);
    for (v, template) in [
        (&dt, "<Day,4><Filler Character,*>"),
        (&Value::Time(0), "<Hours24,4><Filler Character,*>"),
        (&date(), "<Day,4><Filler Character,#><Filler Character,*>"),
        // Two characters after the comma are no filler (a local BC raises the invalid-format error).
        (&date(), "<Day,4><Filler Character,xy>|"),
        (&time(), "<Hours24,4><Filler Character,xy>|"),
    ] {
        let (r, hit) = fmt(v, template);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{template}: {r:?}");
        assert!(!hit, "{template}");
    }
}

/// A Decimal field with fewest places (DecimalPlaces 2:5) and a filler after `<Decimals,N>` has no cell: main's text stays.
#[test]
fn decimals_of_a_field_with_fewest_places_keep_their_zeros() {
    struct Ctx;
    impl crate::format::FormatCtx for Ctx {
        fn enum_name(&self, _: u32, _: i32) -> String {
            unreachable!()
        }
    }
    take_hits();
    let d = Value::Decimal(rust_decimal::Decimal::new(1, 0));
    let text = "<Integer><Decimals,5><Filler Character,*>";
    let places = (2, false, false);
    let r = crate::formatstr::format_with_field_places(&d, 0, text, places, &Ctx);
    assert_eq!(r.unwrap(), "1.0000");
    assert!(take_hits().is_empty());
}

/// A `<Precision,..>` in the string: `<Decimals,N>` keeps its zeros.
#[test]
fn decimals_beside_a_precision_keep_their_zeros() {
    let d = Value::Decimal(rust_decimal::Decimal::new(12301, 2));
    let (r, hit) = fmt(&d, "<Integer><Precision,2:2><Decimals,5><Filler Character,*>");
    assert_eq!(r.unwrap(), "123.0100");
    assert!(!hit);
}

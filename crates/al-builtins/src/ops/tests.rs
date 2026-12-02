#[test]
fn two_bytes_compare_as_the_general_path_compares_them() {
    for a in 0..=u8::MAX {
        for b in [0, 1, 127, 128, 254, 255, a] {
            let (l, r) = (Value::Byte(a), Value::Byte(b));
            assert_eq!(super::compare(&l, &r).ok(), super::compare_general(&l, &r).ok());
        }
    }
}

#[test]
fn a_dotnet_enum_converts_to_its_number_in_an_integer_and_a_biginteger() {
    // corpus:"LT SG DotNet Enum Integer"/SG_DotNetEnum_IntoInteger SG_DotNetEnum_IntoInteger.
    use crate::value::{DotNetKind, DotNetObject};
    use std::rc::Rc;
    let e = |n: i64| {
        Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Enum {
            clr_type: "System.DayOfWeek".into(),
            name: "Wednesday".into(),
            ordinal: n,
        })))
    };
    assert!(matches!(super::convert(e(3), &RtType::Integer), Ok(Value::Integer(3))));
    assert!(matches!(
        super::convert(e(256), &RtType::BigInteger),
        Ok(Value::BigInteger(256))
    ));
    // Beyond the Integer range is not pinned.
    assert!(matches!(
        super::convert(e(1 << 40), &RtType::Integer),
        Err(Signal::Unsupported(_))
    ));
    assert!(matches!(
        super::convert(e(3), &RtType::Decimal),
        Err(Signal::Unsupported(_))
    ));
}

#[test]
fn text_keys_are_equal_without_trailing_blanks_and_ordered_by_case_last() {
    use super::text_key_order;
    use std::cmp::Ordering::{Equal, Greater, Less};
    // corpus:"LT RcA GetFind"/Get_Text_Key: 'abc ' is the key 'abc', 'ABC' is another one.
    assert_eq!(text_key_order("abc", "abc  "), Equal);
    assert_ne!(text_key_order("abc", "ABC"), Equal);
    assert_eq!(text_key_order("abc", "ABC"), Less);
    // :Find_Text_Key_Case_Insensitive: 'abc' < 'abc x' < 'ABD' = 'abd' (case last) < 'b'.
    assert_eq!(text_key_order("abc x", "ABD"), Less);
    assert_eq!(text_key_order("abd", "ABD"), Less);
    assert_eq!(text_key_order("ABD", "b"), Less);
    assert_eq!(text_key_order("a_b", "a1"), Less);
    assert_eq!(text_key_order("b", "ABD"), Greater);
    // The fast paths: a first difference at a capital or digit, and a text that starts the other.
    assert_eq!(text_key_order("A1", "A10"), Less);
    assert_eq!(text_key_order("A9", "A10"), Greater);
    assert_eq!(text_key_order("ABC", "ABC   "), Equal);
    assert_eq!(text_key_order("ABC   ", "ABC"), Equal);
    assert_eq!(text_key_order("ABC", "ABC X"), Less);
    assert_eq!(text_key_order("ABC X", "ABC"), Greater);
}

use super::*;

// Microsoft test exception (no corpus pin): Match Bank Payments adds the Durations of its telemetry timers.
#[test]
fn two_durations_add_and_subtract_as_milliseconds() {
    let add = arith(Arith::Add, &Value::Duration(1500), &Value::Duration(500)).unwrap();
    assert!(matches!(add, Value::BigInteger(2000)));
    let sub = arith(Arith::Sub, &Value::Duration(500), &Value::Duration(1500)).unwrap();
    assert!(matches!(sub, Value::BigInteger(-1000)));
}

#[test]
fn a_text_with_the_call_stack_marker_is_not_equal_to_the_empty_text() {
    let marked = Value::Text("a\u{FDD0}b".into());
    let empty = Value::Text("".into());
    assert_eq!(compare(&marked, &empty).unwrap(), Ordering::Greater);
    assert_eq!(compare(&empty, &marked).unwrap(), Ordering::Less);
    assert!(compare(&marked, &Value::Text("a".into())).is_err());
}

// The text before the first marker is known: two texts that differ there compare as they do without the marker
// (Microsoft's Error Message Management.ParseErrorText: `if NullJSONTxt <> JSON`, JSON with a marked CallStack;
// Tests-General Journal, ERM General Journal UT, GeneralJournalNumberOfJournalLines and 65 more).
#[test]
fn a_marked_text_that_differs_before_its_marker_compares_exactly() {
    let marked = Value::Text("{\"CallStack\":\"\u{FDD0}\"}".into());
    let null = Value::Text("null".into());
    assert_eq!(compare(&null, &marked).unwrap(), Ordering::Less);
    assert_eq!(compare(&marked, &null).unwrap(), Ordering::Greater);
    let marked = Value::Text("a\u{FDD0}b".into());
    assert_eq!(compare(&marked, &Value::Text("x".into())).unwrap(), Ordering::Less);
    assert_eq!(
        compare(&Value::Code("B\u{FDD1}".into()), &Value::Text("A\u{FDD0}".into())).unwrap(),
        Ordering::Greater
    );
    // A known text that is a proper prefix of the other's known part is the smaller one.
    assert_eq!(
        compare(&Value::Text("ab".into()), &Value::Text("abc\u{FDD0}".into())).unwrap(),
        Ordering::Less
    );
    // Equal up to a marker: the rest is not known.
    assert!(compare(&Value::Text("ab\u{FDD0}".into()), &Value::Text("ab\u{FDD0}".into())).is_err());
    assert!(compare(&Value::Text("ab\u{FDD0}".into()), &Value::Text("abc".into())).is_err());
    assert!(compare(&Value::Text("ab".into()), &Value::Text("ab\u{FDD0}".into())).is_err());
}

#[test]
fn a_date_converts_into_a_text_as_its_default_format() {
    let d = Value::Date(crate::format::day_from_civil(2024, 3, 5), false);
    let want = crate::format::try_format(&d, 0, 0, &Plain).unwrap();
    assert!(matches!(convert(d.clone(), &RtType::Text(None)), Ok(Value::Text(t)) if t.as_str() == want));
    assert!(convert(d, &RtType::Text(Some(3))).is_err());
}

struct Plain;
impl crate::format::FormatCtx for Plain {
    fn enum_name(&self, _: u32, _: i32) -> String {
        String::new()
    }
}

// Base Application's Incoming Document `Get(Format(FieldRef.Value))` hands a Text to an Integer key (Tests-ERM,
// about 400 tests behind the Incoming Doc. Attach. FactBox). A text of digits is the number; other text stays refused.
#[test]
fn a_text_of_digits_converts_into_an_integer_key() {
    let t = |s: &str| convert(Value::Text(s.into()), &RtType::Integer);
    assert!(matches!(t("0"), Ok(Value::Integer(0))));
    assert!(matches!(t(" -12 "), Ok(Value::Integer(-12))));
    assert!(t("1.5").is_err() && t("abc").is_err() && t("").is_err() && t("99999999999").is_err());
    assert!(matches!(
        convert(Value::Code("7".into()), &RtType::BigInteger),
        Ok(Value::BigInteger(7))
    ));
}

/// What Integer arithmetic gives, worked out in 128 bits: the definition the fast path must keep
/// (corpus:"PA Misc Contracts"/Arithmetic_ErrorTexts for the two error texts).
fn integer_reference(op: Arith, a: i32, b: i32) -> Option<Result<i32, (&'static str, &'static str)>> {
    const OVERFLOW: (&str, &str) = ("Arithmetic operation resulted in an overflow.", "AL:Overflow");
    const ZERO: (&str, &str) = ("Attempted to divide by zero.", "AL:DivideByZero");
    let (x, y) = (i128::from(a), i128::from(b));
    let wide = match op {
        Arith::Add => x + y,
        Arith::Sub => x - y,
        Arith::Mul => x * y,
        Arith::IntDiv | Arith::Mod if y == 0 => return Some(Err(ZERO)),
        Arith::IntDiv => x / y,
        // The smallest Integer mod -1 overflows (corpus:"LT ScT Int Arith"/Integer_Overflow `min_mod_neg`).
        Arith::Mod if a == i32::MIN && b == -1 => return Some(Err(OVERFLOW)),
        Arith::Mod => x % y,
        Arith::Div => return None,
    };
    Some(i32::try_from(wide).map_err(|_| OVERFLOW))
}

/// Tiny deterministic generator: the property test needs no crate.
struct Lcg(u64);
impl Lcg {
    fn next(&mut self) -> u64 {
        self.0 = self
            .0
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        self.0 >> 17
    }
    fn i32(&mut self) -> i32 {
        const EDGES: [i32; 8] = [0, 1, -1, 2, -2, i32::MAX, i32::MIN, 46341];
        match self.next() % 4 {
            0 => EDGES[(self.next() % 8) as usize],
            1 => (self.next() % 2001) as i32 - 1000,
            _ => self.next() as u32 as i32,
        }
    }
}

#[test]
fn integer_arithmetic_gives_what_the_definition_gives_for_random_and_edge_operands() {
    let mut rng = Lcg(7);
    let mut cases: Vec<(i32, i32)> = vec![];
    for a in [0, 1, -1, i32::MAX, i32::MIN] {
        for b in [0, 1, -1, i32::MAX, i32::MIN] {
            cases.push((a, b));
        }
    }
    cases.extend((0..20_000).map(|_| (rng.i32(), rng.i32())));
    for (a, b) in cases {
        for op in [Arith::Add, Arith::Sub, Arith::Mul, Arith::IntDiv, Arith::Mod] {
            let got = arith(op, &Value::Integer(a), &Value::Integer(b));
            let want = integer_reference(op, a, b).expect("not a division");
            match (got, want) {
                (Ok(Value::Integer(g)), Ok(w)) => assert_eq!(g, w, "{a} {op:?} {b}"),
                (Err(Signal::Error(e)), Err((message, code))) => {
                    assert_eq!((e.message.as_str(), e.code.as_str()), (message, code), "{a} {op:?} {b}")
                }
                (got, want) => panic!("{a} {op:?} {b}: got {got:?}, want {want:?}"),
            }
        }
    }
}

/// Regression guard (the behavior is unchanged by moving the body out of `arith`): `int_arith`, which the bytecode's
/// typed Integer ops call, gives the definition's results and error texts on the edge grid.
#[test]
fn int_arith_gives_what_the_definition_gives_on_the_edge_grid() {
    let edges = [0, 1, -1, 2, -2, 46341, i32::MAX, i32::MIN];
    for a in edges {
        for b in edges {
            for op in [Arith::Add, Arith::Sub, Arith::Mul, Arith::IntDiv, Arith::Mod] {
                match (
                    int_arith(op, a, b),
                    integer_reference(op, a, b).expect("not a division"),
                ) {
                    (Ok(g), Ok(w)) => assert_eq!(g, w, "{a} {op:?} {b}"),
                    (Err(Signal::Error(e)), Err((m, c))) => {
                        assert_eq!((e.message.as_str(), e.code.as_str()), (m, c), "{a} {op:?} {b}")
                    }
                    (got, want) => panic!("{a} {op:?} {b}: got {got:?}, want {want:?}"),
                }
            }
        }
    }
}

/// Regression guard (a fast path, no new behavior): `convert_plain`, which call arguments, return values and typed
/// assignments go through, gives what `convert` gives: the value, its scale, and the 18 significant digits a
/// longer Decimal keeps (corpus:"LT Literals Risky"/P195_Literal_DecimalTwentyDigits).
#[test]
fn convert_plain_gives_what_convert_gives() {
    use std::str::FromStr;
    let d = |s: &str| Value::Decimal(Decimal::from_str(s).unwrap());
    let values = [
        Value::Integer(0),
        Value::Integer(i32::MIN),
        Value::BigInteger(i64::MAX),
        Value::Boolean(true),
        Value::Null,
        d("2.50"),
        d("-0.000"),
        d("999999999999999999"),
        d("-999999999999999999"),
        d("1000000000000000000"),
        d("123456789012345.12345"),
        d("-12345678901234567890.5"),
        Value::Text("7".into()),
    ];
    let types = [
        RtType::Integer,
        RtType::BigInteger,
        RtType::Decimal,
        RtType::Boolean,
        RtType::Text(None),
        RtType::Variant,
    ];
    for v in &values {
        for t in &types {
            let (got, want) = (convert_plain(v.clone(), t), convert(v.clone(), t));
            match (&got, &want) {
                (Ok(Value::Decimal(g)), Ok(Value::Decimal(w))) => {
                    assert_eq!((g, g.scale()), (w, w.scale()), "{v:?} into {t:?}")
                }
                (Ok(g), Ok(w)) => assert_eq!(format!("{g:?}"), format!("{w:?}"), "{v:?} into {t:?}"),
                (Err(g), Err(w)) => assert_eq!(format!("{g:?}"), format!("{w:?}"), "{v:?} into {t:?}"),
                _ => panic!("{v:?} into {t:?}: got {got:?}, want {want:?}"),
            }
        }
    }
}

#[test]
fn integer_division_with_a_slash_stays_a_decimal() {
    for (a, b) in [(7, 2), (-7, 2), (6, 3), (i32::MIN, -1)] {
        match arith(Arith::Div, &Value::Integer(a), &Value::Integer(b)) {
            Ok(Value::Decimal(d)) => assert_eq!(d, Decimal::from(a) / Decimal::from(b), "{a} / {b}"),
            other => panic!("{a} / {b}: {other:?}"),
        }
    }
    assert!(matches!(
        arith(Arith::Div, &Value::Integer(1), &Value::Integer(0)),
        Err(Signal::Error(_))
    ));
}

#[test]
fn converting_a_value_into_its_own_type_gives_the_value() {
    for i in [0, 1, -1, i32::MAX, i32::MIN] {
        assert!(matches!(convert(Value::Integer(i), &RtType::Integer), Ok(Value::Integer(g)) if g == i));
    }
    for i in [0i64, i64::MAX, i64::MIN] {
        assert!(matches!(convert(Value::BigInteger(i), &RtType::BigInteger), Ok(Value::BigInteger(g)) if g == i));
    }
    for s in ["0", "1.50", "-0.000001", "79228162514264337593543950335"] {
        let d = Decimal::from_str(s).unwrap();
        // The scale is kept: 1.50 stays 1.50.
        match convert(Value::Decimal(d), &RtType::Decimal) {
            Ok(Value::Decimal(g)) => assert_eq!((g, g.scale()), (d, d.scale())),
            other => panic!("{s}: {other:?}"),
        }
    }
}

use std::str::FromStr;

fn d(s: &str) -> Value {
    Value::Decimal(Decimal::from_str(s).unwrap())
}

// corpus:"PU Time Arithmetic Probe": a Time moves by milliseconds and wraps around midnight; 0T cannot be moved.
#[test]
fn time_arithmetic_wraps_and_refuses_the_undefined_time() {
    let noon = Value::Time(43_200_001);
    assert!(matches!(
        arith(Arith::Sub, &noon, &Value::Integer(1000)),
        Ok(Value::Time(43_199_001))
    ));
    // 23:59:59.999 + 1 ms is 00:00:00.
    assert!(matches!(
        arith(Arith::Add, &Value::Time(86_400_000), &Value::Integer(1)),
        Ok(Value::Time(1))
    ));
    assert!(matches!(
        arith(Arith::Sub, &noon, &Value::Duration(3_600_000)),
        Ok(Value::Time(39_600_001))
    ));
    assert!(matches!(
        arith(Arith::Sub, &Value::Time(46_800_001), &noon),
        Ok(Value::Integer(3_600_000))
    ));
    for (op, l, r, text) in [
        (
            Arith::Sub,
            Value::Time(0),
            Value::Integer(1),
            "Adding to an undefined (0T) time.",
        ),
        (
            Arith::Sub,
            Value::Time(0),
            noon.clone(),
            "Subtracting from an undefined (0T) time.",
        ),
        // corpus:"LT PnF Time Arithmetic"/TimeMinusTime.
        (
            Arith::Sub,
            noon.clone(),
            Value::Time(0),
            "Subtracting an undefined (0T) time.",
        ),
    ] {
        let Err(Signal::Error(e)) = arith(op, &l, &r) else {
            panic!("expected an error")
        };
        assert_eq!((e.message.as_str(), e.code.as_str()), (text, "InvalidTime"));
    }
    // 0T - 0T is 0 (corpus:"LT CQ Odd Leads"/Item35_ZeroTimeMinusZeroTime).
    assert!(matches!(
        arith(Arith::Sub, &Value::Time(0), &Value::Time(0)),
        Ok(Value::Integer(0))
    ));
    let Err(Signal::Error(e)) = arith(Arith::Add, &noon, &d("1500.5")) else {
        panic!("expected an error")
    };
    assert_eq!(e.code, "ConversionCast");
}

// corpus:"PX Enum Probe"/EnumToEnum_TargetAllowsAssignment_Ordinals, corpus:"PX Enum Probe"/IntegerToEnum_AssignmentKeyAndSetRange: an Enum of another
// type and an Integer become the target enum's value of that ordinal, a lacking ordinal kept.
#[test]
fn an_enum_of_another_type_and_an_integer_convert_by_ordinal() {
    assert!(matches!(
        convert(Value::Enum(5057, 1), &RtType::Enum(5056)),
        Ok(Value::Enum(5056, 1))
    ));
    assert!(matches!(
        convert(Value::Enum(5057, 7), &RtType::Enum(5056)),
        Ok(Value::Enum(5056, 7))
    ));
    assert!(matches!(
        convert(Value::Enum(5056, 1), &RtType::Enum(5056)),
        Ok(Value::Enum(5056, 1))
    ));
    assert!(matches!(
        convert(Value::Integer(5), &RtType::Enum(5056)),
        Ok(Value::Enum(5056, 5))
    ));
    // A BigInteger goes by ordinal as an Integer does; beyond Integer it raises ConversionCast
    // (types/enum-option/BigIntToEnumOption.al:148-195).
    assert!(matches!(
        convert(Value::BigInteger(5), &RtType::Enum(5056)),
        Ok(Value::Enum(5056, 5))
    ));
    assert!(matches!(
        convert(Value::BigInteger(i64::MAX), &RtType::Enum(5056)),
        Err(Signal::Error(e)) if e.code == "ConversionCast"
            && e.message == "Overflow under conversion of System.Int64 value 9223372036854775807 to System.Int32."
    ));
}

// An Enum value into an Option or an Integer, and a BigInteger into an Option, go by ordinal (corpus:"LT P85 Enum Option Var",
// corpus:"LT BigInt To Option"). Microsoft's tests need them: the FlowField filter
// `"Source Subtype" = field("Document Type")` of Sales Line "Reserved Quantity" (Option column, Enum field),
// `DequeueInteger` of an enqueued enum in Library - Variable Storage, and the loop
// `for FromSalesLineDisc."Sales Type" := ...::Customer to ...::Campaign` in Sales Price Calc. Mgt.
#[test]
fn an_enum_converts_to_an_option_and_an_integer_by_ordinal_and_a_biginteger_to_an_option() {
    let members = || RtType::Option(vec!["A".into(), "B".into(), "C".into()].into());
    assert!(matches!(convert(Value::Enum(37, 2), &members()), Ok(Value::Option(2, m)) if m.len() == 3));
    assert!(matches!(
        convert(Value::Enum(37, 9), &members()),
        Ok(Value::Option(9, _))
    ));
    assert!(matches!(
        convert(Value::Enum(37, 2), &RtType::Integer),
        Ok(Value::Integer(2))
    ));
    assert!(matches!(
        convert(Value::BigInteger(1), &members()),
        Ok(Value::Option(1, _))
    ));
    assert!(matches!(
        convert(Value::BigInteger(0), &members()),
        Ok(Value::Option(0, _))
    ));
    assert!(matches!(
        convert(Value::BigInteger(i64::MAX), &members()),
        Err(Signal::Error(e)) if e.code == "ConversionCast"
    ));
}

// Calendar Management CalcTimeDelta: `Result := EndingTime - StartingTime` into an Integer (about 750 Microsoft tests
// in service and manufacturing set-ups reach it).
#[test]
fn a_duration_converts_to_a_number_of_milliseconds() {
    assert!(matches!(
        convert(Value::Duration(63_565_866), &RtType::Integer),
        Ok(Value::Integer(63_565_866))
    ));
    assert!(matches!(
        convert(Value::Duration(-5), &RtType::BigInteger),
        Ok(Value::BigInteger(-5))
    ));
    assert!(matches!(convert(Value::Duration(7), &RtType::Decimal), Ok(Value::Decimal(d)) if d == Decimal::from(7)));
    assert!(matches!(
        convert(Value::Duration(i64::MAX), &RtType::Integer),
        Err(Signal::Error(_))
    ));
    // Beyond Integer raises ConversionCast (corpus:"LT P85 Duration Convert"/DateTimeMinusDateTime_To_Integer).
}

// Calendar Management: `Time + Decimal` with a whole Decimal (about 820 Microsoft tests through the service set-up).
#[test]
fn a_whole_decimal_moves_a_time_like_an_integer() {
    let t = |ms: i64| Value::Time(ms + 1);
    let dec = |n: i64| Value::Decimal(Decimal::from(n));
    assert!(matches!(arith(Arith::Add, &t(5000), &dec(1000)), Ok(Value::Time(6001))));
    assert!(matches!(arith(Arith::Add, &dec(1000), &t(5000)), Ok(Value::Time(6001))));
    assert!(matches!(arith(Arith::Sub, &t(5000), &dec(1000)), Ok(Value::Time(4001))));
    assert!(matches!(arith(Arith::Add, &t(5000), &dec(0)), Ok(Value::Time(5001))));
}

/// `ItemTrackingCode.Get(Serial)` with a Boolean for a Code key (Microsoft's Tests-SCM kitting tests): the Boolean
/// converts as `Format` writes it. Not pinned (assumption `boolean-to-text-as-format`).
#[test]
fn a_boolean_converts_to_text_and_code_as_format_writes_it() {
    let c = convert(Value::Boolean(true), &RtType::Code(Some(10))).unwrap();
    assert_eq!(crate::native::text_of(&c).unwrap().to_string(), "YES");
    let t = convert(Value::Boolean(false), &RtType::Text(None)).unwrap();
    assert_eq!(crate::native::text_of(&t).unwrap().to_string(), "No");
}

#[test]
fn convert_numeric() {
    assert!(matches!(convert(Value::Integer(2), &RtType::Decimal), Ok(Value::Decimal(x)) if x == Decimal::from(2)));
    assert!(matches!(
        convert(Value::Integer(2), &RtType::BigInteger),
        Ok(Value::BigInteger(2))
    ));
    assert!(matches!(convert(d("2"), &RtType::Integer), Ok(Value::Integer(2))));
    // A Decimal with a fraction does not convert into an Integer, it is not rounded (corpus:"PR Decimal Integer Probe").
    let Err(Signal::Error(e)) = convert(d("2.5"), &RtType::Integer) else {
        panic!("2.5 into an Integer must raise");
    };
    assert_eq!(e.code, "ConversionCast");
}

// corpus the file header of corpus:"CFM Validation Tests": `exit(60 * 60 * 1000)` from a
// procedure returning Duration; a Duration is a count of milliseconds.
#[test]
fn whole_numbers_convert_to_a_duration_in_milliseconds() {
    assert!(matches!(
        convert(Value::Integer(3_600_000), &RtType::Duration),
        Ok(Value::Duration(3_600_000))
    ));
    assert!(matches!(
        convert(Value::BigInteger(5), &RtType::Duration),
        Ok(Value::Duration(5))
    ));
    assert!(matches!(
        convert(d("1500"), &RtType::Duration),
        Ok(Value::Duration(1500))
    ));
    assert!(matches!(
        convert(d("1.5"), &RtType::Duration),
        Err(Signal::Error(e)) if e.code == "ConversionCast"
    ));
}

// corpus record/TestCalcFormulaValidationTests.Codeunit.al:60,129: `1 * OneHour()` and
// `10 * OneHour()` with a Duration in milliseconds.
#[test]
fn a_whole_number_times_a_duration_is_a_number_of_milliseconds() {
    let hour = Value::Duration(3_600_000);
    assert!(matches!(
        arith(Arith::Mul, &Value::Integer(10), &hour),
        Ok(Value::BigInteger(36_000_000))
    ));
    assert!(matches!(
        arith(Arith::Mul, &hour, &Value::Integer(2)),
        Ok(Value::BigInteger(7_200_000))
    ));
    assert!(
        matches!(
            arith(Arith::Mul, &hour, &Value::Duration(2)),
            Err(Signal::Unsupported(_))
        ),
        "other Duration arithmetic is not pinned"
    );
}

/// Duration `/`, `div` and `mod` with a whole number, and Duration / Duration, as corpus
/// corpus:"LT P85 Duration Arith"/Duration_Arithmetic pins them (D1 = 90000 ms, D2 = 30000 ms).
/// A number `FieldRef.Value()` returns, into a record's Text or Code field, is its Format text (corpus:"LT VarNum FieldRef"; a BigInteger has
/// no thousands separator in Format); into a Text variable an Integer raises TypeConversion (corpus:"LT VaT Compare" af117).
#[test]
fn a_variant_number_becomes_text_in_a_field_and_raises_in_a_variable() {
    use crate::value::RtType as T;
    struct NoEnums;
    impl crate::format::FormatCtx for NoEnums {
        fn enum_name(&self, _: u32, _: i32) -> String {
            String::new()
        }
    }
    let got = number_into_text_field(&Value::BigInteger(2645), &T::Text(Some(250)), &NoEnums);
    assert!(matches!(&got, Some(Ok(Value::Text(t))) if &**t == "2645"), "{got:?}");
    let got = number_into_text_field(&Value::Integer(7), &T::Code(Some(20)), &NoEnums);
    assert!(matches!(&got, Some(Ok(Value::Code(t))) if &**t == "7"), "{got:?}");
    assert!(number_into_text_field(&Value::Boolean(true), &T::Text(None), &NoEnums).is_none());
    let Err(Signal::Error(e)) = convert(Value::Integer(5), &T::Text(Some(10))) else {
        panic!("an Integer into a Text variable raises");
    };
    assert_eq!(e.code, "TypeConversion");
}

#[test]
fn a_duration_divides_and_takes_the_remainder_by_a_whole_number() {
    let d1 = Value::Duration(90_000);
    assert!(matches!(
        arith(Arith::Div, &d1, &Value::Integer(4)),
        Ok(Value::Decimal(x)) if x == Decimal::from(22_500)
    ));
    assert!(matches!(
        arith(Arith::IntDiv, &d1, &Value::Integer(7)),
        Ok(Value::Decimal(x)) if x == Decimal::from(12_857)
    ));
    assert!(matches!(
        arith(Arith::Mod, &d1, &Value::Integer(7)),
        Ok(Value::BigInteger(1))
    ));
    assert!(matches!(
        arith(Arith::Div, &d1, &Value::Duration(30_000)),
        Ok(Value::Decimal(x)) if x == Decimal::from(3)
    ));
    // The division never raises; only the assignment into a Duration does (corpus:"LT P85 Duration Arith"/Duration_Arithmetic, af291).
    let q = arith(Arith::Div, &d1, &Value::Integer(7));
    assert!(
        matches!(&q, Ok(Value::Decimal(x)) if x.to_string() == "12857.1428571428571"),
        "{q:?}"
    );
    let q = arith(Arith::Div, &d1, &Value::BigInteger(4));
    assert!(matches!(q, Ok(Value::Decimal(x)) if x == Decimal::from(22_500)));
    let Err(Signal::Error(e)) = convert(q_of(&d1, 7), &RtType::Duration) else {
        panic!("a fraction of a millisecond raises on assignment into a Duration");
    };
    assert_eq!(e.code, "ConversionCast");
    assert_eq!(
        e.message,
        "Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 12857.1428571428571 to System.Int64."
    );
}

fn q_of(d: &Value, k: i32) -> Value {
    match arith(Arith::Div, d, &Value::Integer(k)) {
        Ok(v) => v,
        Err(e) => panic!("{e:?}"),
    }
}

#[test]
fn a_decimal_with_a_fraction_into_a_duration_raises() {
    // types/duration/D_Duration.al:211-212, 217-218 (af186, af191).
    for (d, text) in [(Decimal::new(25007, 1), "2500.7"), (Decimal::new(-25007, 1), "-2500.7")] {
        let Err(Signal::Error(e)) = convert(Value::Decimal(d), &RtType::Duration) else {
            panic!("{text} into a Duration raises");
        };
        assert_eq!(e.code, "ConversionCast");
        assert_eq!(
            e.message,
            format!(
                "Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value {text} to System.Int64."
            )
        );
    }
    assert!(matches!(
        convert(Value::Decimal(Decimal::new(225000, 1)), &RtType::Duration),
        Ok(Value::Duration(22_500))
    ));
}

#[test]
fn a_duration_divided_by_a_decimal_is_a_decimal() {
    // Microsoft's Calculate Routing Line CalcDuration divides a Time difference by CalendarMgt.TimeFactor (a Decimal);
    // the quotient need not be whole, so it cannot be a Duration (assumption duration-divided-by-decimal).
    let q = arith(
        Arith::Div,
        &Value::Duration(26_820_000),
        &Value::Decimal(Decimal::from(60_000)),
    );
    assert!(matches!(q, Ok(Value::Decimal(x)) if x == Decimal::from(447)), "{q:?}");
    let q = arith(
        Arith::Div,
        &Value::Duration(30_000),
        &Value::Decimal(Decimal::from(60_000)),
    );
    assert!(matches!(q, Ok(Value::Decimal(x)) if x == Decimal::new(5, 1)), "{q:?}");
}

#[test]
fn convert_option_to_integer_and_integer_to_duration() {
    // corpus:"Test Json Complete" JsonObject_GetOption_ReturnsInteger: `Opt: Integer; Opt := JObj.GetOption('o')`;
    // JsonArray_GetDuration_ReturnsDuration: `Dur: Duration; Dur := 86400000`.
    assert!(matches!(
        convert(Value::Option(2, std::sync::Arc::from(vec![])), &RtType::Integer),
        Ok(Value::Integer(2))
    ));
    assert!(matches!(
        convert(Value::Integer(86_400_000), &RtType::Duration),
        Ok(Value::Duration(86_400_000))
    ));
    assert!(matches!(
        convert(Value::BigInteger(5), &RtType::Duration),
        Ok(Value::Duration(5))
    ));
}

#[test]
fn convert_text_and_code() {
    // Doc (Code data type): converted to upper case, leading and trailing spaces removed.
    assert!(matches!(convert(Value::Text(" ab ".into()), &RtType::Code(None)), Ok(Value::Code(ref s)) if s == "AB"));
    assert!(matches!(convert(Value::Code("AB".into()), &RtType::Text(None)), Ok(Value::Text(ref s)) if s == "AB"));
    // corpus:"PA Scalar Contracts"/CodeAssign_UpperAndTrim: a text past the declared length raises.
    let Err(Signal::Error(e)) = convert(Value::Text("abc".into()), &RtType::Text(Some(2))) else {
        panic!("a text longer than its type must raise");
    };
    assert_eq!(e.code, "StringLengthExceeded");
    assert!(matches!(
        convert(Value::Text("a".into()), &RtType::Char),
        Ok(Value::Char(97))
    ));
}

#[test]
fn variant_slots_keep_the_value() {
    assert!(matches!(
        convert(Value::Integer(3), &RtType::Variant),
        Ok(Value::Integer(3))
    ));
    assert!(matches!(
        convert(Value::Code("X".into()), &RtType::Variant),
        Ok(Value::Code(_))
    ));
}

#[test]
fn same_type_is_identity() {
    assert!(matches!(
        convert(Value::Boolean(true), &RtType::Boolean),
        Ok(Value::Boolean(true))
    ));
    assert!(matches!(
        convert(Value::Date(5, false), &RtType::Date),
        Ok(Value::Date(5, false))
    ));
}

/// corpus:"LT Dur Div Duration": `div` and `mod` of two Durations count milliseconds, truncating
/// toward zero, and the remainder takes the sign of the dividend.
#[test]
fn div_and_mod_of_two_durations() {
    let d = |a: i64, b: i64, op| arith(op, &Value::Duration(a), &Value::Duration(b));
    let n = |v: Result<Value, Signal>| match v {
        Ok(Value::BigInteger(x)) => Decimal::from(x),
        other => panic!("{other:?}"),
    };
    assert_eq!(n(d(100_000, 30_000, Arith::IntDiv)), Decimal::from(3));
    assert_eq!(n(d(30_000, 90_000, Arith::IntDiv)), Decimal::from(0));
    assert_eq!(n(d(-100_000, 30_000, Arith::IntDiv)), Decimal::from(-3));
    assert_eq!(n(d(100_000, -30_000, Arith::IntDiv)), Decimal::from(-3));
    assert_eq!(n(d(100_000, 30_000, Arith::Mod)), Decimal::from(10_000));
    assert_eq!(n(d(30_000, 90_000, Arith::Mod)), Decimal::from(30_000));
    assert_eq!(n(d(-100_000, 30_000, Arith::Mod)), Decimal::from(-10_000));
    assert_eq!(n(d(100_000, -30_000, Arith::Mod)), Decimal::from(10_000));
    assert!(matches!(d(1, 0, Arith::Mod), Err(Signal::Error(_))));
}

#[test]
fn arithmetic_with_promotion() {
    assert!(matches!(
        arith(Arith::Add, &Value::Integer(2), &Value::Integer(3)),
        Ok(Value::Integer(5))
    ));
    assert!(
        matches!(arith(Arith::Add, &Value::Integer(2), &d("0.5")), Ok(Value::Decimal(x)) if x == Decimal::from_str("2.5").unwrap())
    );
    assert!(
        matches!(arith(Arith::Div, &Value::Integer(7), &Value::Integer(2)), Ok(Value::Decimal(x)) if x == Decimal::from_str("3.5").unwrap())
    );
    assert!(matches!(
        arith(Arith::IntDiv, &Value::Integer(7), &Value::Integer(2)),
        Ok(Value::Integer(3))
    ));
    assert!(matches!(
        arith(Arith::Mod, &Value::Integer(7), &Value::Integer(2)),
        Ok(Value::Integer(1))
    ));
    assert!(
        matches!(arith(Arith::Add, &Value::Text("a".into()), &Value::Code("B".into())), Ok(Value::Text(ref s)) if s == "aB")
    );
    assert!(matches!(
        arith(Arith::Add, &Value::Date(10, false), &Value::Integer(2)),
        Ok(Value::Date(12, false))
    ));
    assert!(matches!(
        arith(
            Arith::Add,
            &Value::Date(10, false),
            &Value::Decimal(rust_decimal::Decimal::from(3))
        ),
        Ok(Value::Date(13, false))
    ));
    assert!(
        arith(
            Arith::Add,
            &Value::Date(10, false),
            &Value::Decimal(rust_decimal::Decimal::new(25, 1))
        )
        .is_err()
    );
    assert!(matches!(
        arith(Arith::Sub, &Value::Date(10, false), &Value::Date(4, false)),
        Ok(Value::Integer(6))
    ));
}

// corpus:"Test Duration Contracts" and corpus:"Test DateTime Contracts"/Duration_OneDayIs86400000Milliseconds, corpus:"Test DateTime Contracts"/DateTime_Plus_Duration_AdvancesTime, corpus:"Test DateTime Contracts"/DateTime_Minus_DateTime_GivesDuration.
#[test]
fn datetime_and_duration_arithmetic() {
    let dt = |n: i64| Value::DateTime(n);
    let dur = |n: i64| Value::Duration(n);
    assert!(matches!(
        arith(Arith::Add, &dt(1_000), &dur(3_600_000)),
        Ok(Value::DateTime(3_601_000))
    ));
    assert!(matches!(
        arith(Arith::Add, &dur(3_600_000), &dt(1_000)),
        Ok(Value::DateTime(3_601_000))
    ));
    assert!(matches!(
        arith(Arith::Sub, &dt(3_601_000), &dur(3_600_000)),
        Ok(Value::DateTime(1_000))
    ));
    assert!(matches!(
        arith(Arith::Sub, &dt(3_601_000), &dt(1_000)),
        Ok(Value::Duration(3_600_000))
    ));
    // 0DT moved by a Duration raises DateInvalid (corpus:"LT Y65 Undefined Arith"); a Duration taken from a
    // DateTime is not pinned.
    assert!(matches!(arith(Arith::Add, &dt(0), &dur(1)), Err(Signal::Error(_))));
    // One undefined side raises DateInvalid, both a 0 Duration (corpus:"LT Y62 Undefined Date").
    assert!(matches!(arith(Arith::Sub, &dt(5), &dt(0)), Err(Signal::Error(_))));
    assert!(matches!(arith(Arith::Sub, &dt(0), &dt(0)), Ok(Value::Duration(0))));
    assert!(matches!(
        arith(Arith::Sub, &dur(5), &dt(5)),
        Err(Signal::Unsupported(_))
    ));
}

// fieldref/..., record/TestRecordGetBySystemId*.al: a Text assigns into a Guid, with or without braces.
#[test]
fn a_text_converts_to_a_guid() {
    let g = |s: &str| convert(Value::Text(s.into()), &RtType::Guid);
    assert!(matches!(g("00000000-0000-0000-0000-000000000000"), Ok(Value::Guid(x)) if x == [0; 16]));
    let braced = g("{11111111-2222-3333-4444-555555555555}").unwrap();
    let plain = g("11111111-2222-3333-4444-555555555555").unwrap();
    assert!(matches!((&braced, &plain), (Value::Guid(a), Value::Guid(b)) if a == b && a[0] == 0x11 && a[15] == 0x55));
    assert!(matches!(g("not a guid"), Err(Signal::Error(_))));
    assert!(matches!(
        convert(
            Value::Code("11111111-1111-1111-1111-111111111111".into()),
            &RtType::Guid
        ),
        Ok(Value::Guid(_))
    ));
}

#[test]
fn division_by_zero_and_overflow_raise_the_pinned_errors() {
    // corpus:"PA Misc Contracts"/Arithmetic_ErrorTexts.
    let Err(Signal::Error(e)) = arith(Arith::Div, &Value::Integer(1), &Value::Integer(0)) else {
        panic!("1 / 0 must raise");
    };
    assert_eq!(
        (e.message.as_str(), e.code.as_str()),
        ("Attempted to divide by zero.", "AL:DivideByZero")
    );
    let Err(Signal::Error(e)) = arith(Arith::Add, &Value::Integer(i32::MAX), &Value::Integer(1)) else {
        panic!("an Integer overflow must raise");
    };
    assert_eq!(
        (e.message.as_str(), e.code.as_str()),
        ("Arithmetic operation resulted in an overflow.", "AL:Overflow")
    );
}

#[test]
fn comparisons() {
    assert_eq!(compare(&Value::Integer(1), &d("1.0")).unwrap(), Ordering::Equal);
    assert_eq!(compare(&Value::Integer(1), &Value::Integer(2)).unwrap(), Ordering::Less);
    assert_eq!(
        compare(&Value::Text("a".into()), &Value::Text("a".into())).unwrap(),
        Ordering::Equal
    );
    assert_eq!(
        compare(&Value::Code("A".into()), &Value::Text("A".into())).unwrap(),
        Ordering::Equal
    );
    assert_eq!(
        compare(&Value::Boolean(false), &Value::Boolean(true)).unwrap(),
        Ordering::Less
    );
    assert_eq!(
        compare(&Value::Enum(0, 7), &Value::Enum(0, 7)).unwrap(),
        Ordering::Equal
    );
    assert!(compare(&Value::Integer(1), &Value::Text("1".into())).is_err());
    // corpus:"Test Json Complete" JsonObject_GetDuration_ReturnsDuration: `Dur > 0`.
    assert_eq!(
        compare(&Value::Duration(3_600_000), &Value::Integer(0)).unwrap(),
        Ordering::Greater
    );
    assert_eq!(
        compare(&Value::Integer(0), &Value::Duration(5)).unwrap(),
        Ordering::Less
    );
}

/// Every sort comparator must be a total order (a violation panics `slice::sort` in std: "user-provided comparison function does
/// not correctly implement a total order"). Checks antisymmetry over all pairs and transitivity over all triples of a generated set.
fn check_total_order(name: &str, texts: &[String], cmp: &dyn Fn(&str, &str) -> Ordering) {
    let n = texts.len();
    let mut m = vec![Ordering::Equal; n * n];
    for i in 0..n {
        for j in 0..n {
            m[i * n + j] = cmp(&texts[i], &texts[j]);
        }
    }
    for i in 0..n {
        assert_eq!(
            m[i * n + i],
            Ordering::Equal,
            "{name}: {:?} not equal to itself",
            texts[i]
        );
        for j in 0..n {
            assert_eq!(
                m[i * n + j],
                m[j * n + i].reverse(),
                "{name}: antisymmetry {:?} vs {:?}",
                texts[i],
                texts[j]
            );
        }
    }
    for i in 0..n {
        for j in 0..n {
            let ij = m[i * n + j];
            if ij == Ordering::Greater {
                continue;
            }
            for k in 0..n {
                let jk = m[j * n + k];
                if jk == Ordering::Greater {
                    continue;
                }
                let ik = m[i * n + k];
                let want_eq = ij == Ordering::Equal && jk == Ordering::Equal;
                let ok = if want_eq {
                    ik == Ordering::Equal
                } else {
                    ik == Ordering::Less
                };
                assert!(
                    ok,
                    "{name}: transitivity {:?} {ij:?} {:?} {jk:?} {:?} but {ik:?}",
                    texts[i], texts[j], texts[k]
                );
            }
        }
    }
}

fn generated_texts() -> Vec<String> {
    texts_over(&["", " ", "-", "0", "1", "9", "A", "a", "B", "_"])
}

/// Punctuation, accents and characters without a collation weight.
fn exotic_texts() -> Vec<String> {
    texts_over(&["", " ", "-", "1", "A", "a", ".", "ä", "å", "ß"])
}

fn texts_over(alphabet: &[&str]) -> Vec<String> {
    let mut out: Vec<String> = vec![String::new()];
    let mut layer = vec![String::new()];
    for _ in 0..3 {
        let mut next = Vec::new();
        for t in &layer {
            for c in &alphabet[1..] {
                next.push(format!("{t}{c}"));
            }
        }
        out.extend(next.iter().cloned());
        layer = next;
    }
    for t in [
        "-5",
        "3",
        "1A",
        " 2",
        "A-B",
        "007",
        "00",
        "-0",
        "+5",
        "12345678901234567890123",
        "012345678901234567890123",
        "99999999999999999999999",
        "-12345678901234567890123",
        "ä",
        "Ä",
        "a ",
        "A  ",
    ] {
        out.push(t.to_string());
    }
    out.sort();
    out.dedup();
    out
}

#[test]
fn text_key_order_is_a_total_order() {
    check_total_order("text_key_order", &generated_texts(), &|a, b| text_key_order(a, b));
}

#[test]
fn key_orders_are_total_over_punctuation_accents_and_unweighted_characters() {
    check_total_order("text_key_order(exotic)", &exotic_texts(), &|a, b| text_key_order(a, b));
    check_total_order("code_key_order(exotic)", &exotic_texts(), &|a, b| code_key_order(a, b));
    // The capital Æ of a Text key sorts as AE (assumption `text-key-ae-sorts-as-ae`); the order stays total next to the
    // letters it expands to, the small æ and an unweighted letter.
    let ae = texts_over(&["", " ", "-", "A", "E", "e", "Æ", "æ", "ø"]);
    check_total_order("text_value_key_order(Æ)", &ae, &|a, b| {
        crate::collation::text_value_key_order(a, b, true)
    });
}

#[test]
fn code_key_order_is_a_total_order() {
    check_total_order("code_key_order", &generated_texts(), &|a, b| code_key_order(a, b));
}

#[test]
fn compare_order_of_codes_is_a_total_order() {
    check_total_order("compare_order(Code, Code)", &generated_texts(), &|a, b| {
        compare_order(&Value::Code(a.into()), &Value::Code(b.into())).unwrap_or_else(|_| a.cmp(b))
    });
}

#[test]
fn compare_key_value_of_codes_and_texts_is_a_total_order() {
    check_total_order("compare_key_value(Code)", &generated_texts(), &|a, b| {
        compare_key_value(&Value::Code(a.into()), &Value::Code(b.into())).unwrap()
    });
    check_total_order("compare_key_value(Text)", &generated_texts(), &|a, b| {
        compare_key_value(&Value::Text(a.into()), &Value::Text(b.into())).unwrap()
    });
}
// corpus:"W7 Scalars"/TextToGuid_AssignmentForms: texts into a Guid.
#[test]
fn texts_into_a_guid() {
    let into = |t: &str| convert(Value::Text(t.into()), &RtType::Guid);
    let g = into("0a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d").unwrap();
    assert!(matches!(&g, Value::Guid(b) if b[0] == 0x0a && b[15] == 0x5d), "{g:?}");
    for bad in [
        "",
        "   ",
        "hello",
        "{0a1b2c3d-4e5f-6a7b-8c9d-0e1f2a3b4c5d",
        "0a1b2c3d-4e5f-6a7b-8c9d-0e1f2a3b4c5g",
    ] {
        assert!(
            matches!(into(bad), Err(Signal::Error(ref e)) if e.code == "InvalidGuidFormat"),
            "{bad}"
        );
    }
}
#[test]
fn a_big_integer_beyond_an_integer_is_the_conversion_error() {
    // corpus:"LT ScT BigInt Arith"/BigInteger_MixedInteger.
    match convert(Value::BigInteger(-3_000_000_000), &RtType::Integer) {
        Err(Signal::Error(e)) => {
            assert_eq!(
                e.message,
                "Overflow under conversion of System.Int64 value -3000000000 to System.Int32."
            );
            assert_eq!(e.code, "ConversionCast");
        }
        other => panic!("{other:?}"),
    }
}
#[test]
fn keys_that_do_not_compare_refuse_instead_of_counting_as_different() {
    // al-runner issue 7644: a failed comparison was "not the same key".
    use super::compare_keys;
    let pk = |v: Value| vec![Value::Code("A".into()), v];
    assert!(compare_keys(&pk(Value::Integer(1)), &pk(Value::Integer(1))).unwrap());
    assert!(!compare_keys(&pk(Value::Integer(1)), &pk(Value::Integer(2))).unwrap());
    assert!(!compare_keys(&[Value::Integer(1)], &pk(Value::Integer(1))).unwrap());
    let unknown = Value::Unknown("a column nothing pins".into());
    assert!(matches!(
        compare_keys(&pk(unknown), &pk(Value::Integer(1))),
        Err(Signal::Unsupported(_))
    ));
    // A Guid against a text that holds none raises InvalidGuidFormat in AL; between two keys it refuses.
    assert!(matches!(
        compare_keys(&[Value::Guid([1; 16])], &[Value::Code("X".into())]),
        Err(Signal::Unsupported(_))
    ));
}
#[test]
fn a_key_takes_the_scalar_kinds_and_refuses_a_marked_text_and_an_unknown_column() {
    use super::key_orderable;
    for v in [
        Value::Integer(1),
        Value::Code("A".into()),
        Value::Text("a".into()),
        Value::Guid([0; 16]),
        Value::Date(5, false),
        Value::Enum(3, 1),
    ] {
        assert!(key_orderable(&v).is_ok(), "{v:?}");
    }
    let marked = format!("a{}", crate::native::CALL_STACK_MARK);
    for v in [
        Value::Text(marked.as_str().into()),
        Value::Unknown("not pinned".into()),
        Value::Null,
    ] {
        assert!(key_orderable(&v).is_err(), "{v:?}");
    }
}
#[test]
fn an_option_against_a_big_integer_and_an_enum_against_an_integer() {
    // corpus:"LT P79 Big Option Compare"; corpus:"LT P79 Accepted Shapes"/EnumEqualsInteger.
    let b = Value::Option(
        1,
        std::sync::Arc::from(vec!["A".to_string(), "B".to_string(), "C".to_string()]),
    );
    use super::{compare, compare_operator};
    use std::cmp::Ordering;
    assert_eq!(compare(&b, &Value::BigInteger(4_294_967_296)).unwrap(), Ordering::Less);
    assert_eq!(compare(&Value::BigInteger(1), &b).unwrap(), Ordering::Equal);
    assert_eq!(
        compare_operator(&Value::Enum(7, 5), &Value::Integer(5), false).unwrap(),
        Ordering::Equal
    );
    assert_ne!(
        compare_operator(&Value::Integer(0), &Value::Enum(7, 5), false).unwrap(),
        Ordering::Equal
    );
}

//! Tests of `ops::compare` on texts that hold a marker (`native::TEXT_MARKS`).

use super::*;
use std::cmp::Ordering;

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

// The size text of a placeholder output (`placeholder_output::size_text`): no evidence measures a comparison of it. A join with
// `+` keeps it a size text (issue 11423, point 3), so what it joins to is still refused where it is seen.
#[test]
fn a_size_text_refuses_a_comparison_and_stays_one_in_a_join() {
    let size = crate::placeholder_output::size(&"pdf".into());
    let _ = size; // makes `sizes_made` true
    let t = Value::Text(crate::native::SIZE_TEXT_MARK.to_string().into());
    let empty = Value::Text("".into());
    assert!(compare(&t, &empty).is_err());
    assert!(compare(&empty, &t).is_err());
    let joined = arith(Arith::Add, &t, &Value::Text("tail".into())).unwrap();
    assert!(crate::placeholder_output::is_size_text(&joined));
    assert!(compare(&joined, &empty).is_err());
    assert!(arith(Arith::Mul, &t, &empty).is_err());
}

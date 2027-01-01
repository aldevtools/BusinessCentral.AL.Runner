//! Tests of `ops::convert_plain`: its direct conversions answer what `convert` answers.
use super::*;

/// A BigInteger into an Integer and the reverse, at the ends of both ranges, errors included.
#[test]
fn a_whole_number_converts_as_the_general_path_converts_it() {
    let (min, max) = (i64::from(i32::MIN), i64::from(i32::MAX));
    for n in [
        0,
        1,
        -1,
        16807,
        min - 1,
        min,
        min + 1,
        max - 1,
        max,
        max + 1,
        i64::MIN,
        i64::MAX,
    ] {
        let mut cases = vec![(Value::BigInteger(n), RtType::Integer)];
        if let Ok(n) = i32::try_from(n) {
            cases.push((Value::Integer(n), RtType::BigInteger));
        }
        for (v, t) in cases {
            let (fast, general) = (convert_plain(v.clone(), &t), convert(v.clone(), &t));
            assert_eq!(format!("{fast:?}"), format!("{general:?}"), "{v:?} into {t:?}");
        }
    }
}

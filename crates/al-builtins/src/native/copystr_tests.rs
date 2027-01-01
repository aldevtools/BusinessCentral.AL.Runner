//! `CopyStr` reads the text in place and gives an ASCII result its flags: against a cut of the UTF-16 units, which is what
//! the call answered before. The measured values are the corpus cases named at `copystr_of`.
use super::*;
use crate::native::tests::call;
use crate::text::Txt;

fn copy(whole: Value, pos: i64, len: Option<i64>) -> Result<Value, Signal> {
    let mut args = vec![whole, Value::BigInteger(pos)];
    args.extend(len.map(Value::BigInteger));
    call("Text.CopyStr#1", args)
}

fn error_of(r: Result<Value, Signal>) -> String {
    match r {
        Err(Signal::Error(e)) => format!("{} {}", e.code, e.message),
        other => panic!("{other:?}"),
    }
}

#[test]
fn copystr_cuts_the_units_of_the_text() {
    let lone = Txt::from_units(&[0x61, 0xD83D, 0x62]);
    let texts: [Txt; 5] = ["".into(), "abcdef".into(), "aéπb".into(), "a😀b".into(), lone];
    for t in &texts {
        let units = t.units();
        for pos in 1..=8i64 {
            for len in [
                None,
                Some(0),
                Some(1),
                Some(2),
                Some(6),
                Some(9),
                Some(2_147_483_648 - pos),
            ] {
                for whole in [Value::Text(t.clone()), Value::Code(t.clone())] {
                    let start = (pos as usize - 1).min(units.len());
                    let end = len.map_or(units.len(), |n| (start + n as usize).min(units.len()));
                    let Ok(Value::Text(got)) = copy(whole, pos, len) else {
                        panic!("{t:?} {pos} {len:?}");
                    };
                    let expected = Txt::from_units(&units[start..end]);
                    assert_eq!(got.units(), expected.units(), "{t:?} {pos} {len:?}");
                    assert_eq!(got.lone_units(), expected.lone_units());
                    assert_eq!(got.is_ascii(), expected.is_ascii());
                    assert_eq!(got.has_marker(), expected.has_marker());
                }
            }
        }
    }
}

#[test]
fn copystr_outside_the_range_raises_the_same_for_every_text() {
    for t in ["", "abcdef", "a😀b"] {
        let whole = || Value::Text(t.into());
        for (pos, len, expected) in [
            (
                0,
                None,
                "parameter 2 is outside of the permitted range. The current value is: 0. The permitted range is: from 1 to 2048.",
            ),
            (
                -3,
                Some(1),
                "parameter 2 is outside of the permitted range. The current value is: -3. The permitted range is: from 1 to 2,147,483,647.",
            ),
            (
                1,
                Some(-1),
                "parameter 3 is outside of the permitted range. The current value is: -1. The permitted range is: from 0 to 2,147,483,647.",
            ),
            (
                3,
                Some(2_147_483_647),
                "parameter 3 is outside of the permitted range. The current value is: 2,147,483,647. The permitted range is: from 0 to 2,147,483,645.",
            ),
        ] {
            assert_eq!(
                error_of(copy(whole(), pos, len)),
                format!("OutsidePermittedRange The value of COPYSTR {expected}")
            );
        }
    }
}

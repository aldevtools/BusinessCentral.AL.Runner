//! `<Comma,x>` in a format string (al-runner issues 10006 and 10007): the cells of corpus PR 1842 (open;
//! format-evaluate/format-comma/, codeunits 74380-74384, BC 27.5, 28.5 and 29.0 gave the same values) that the pinned
//! strings of `comma_template`, `time_comma` and the `<Precision,A:B>` gate refuse. Assumption `format-comma-point`.
//!
//! The rule the cells show, one for every type:
//! - A `<Comma,x>` element with exactly one character x writes nothing. The text is the text of the string without its
//!   `<Comma,..>` elements, with its decimal point (the one `<Decimals>` or `<Second dec.>` writes) written as x. With two
//!   elements the last one wins (FormatCommaDecimal.al:63). Where the element stands does not matter (:87).
//! - `<Comma>`, `<Comma,>` and `<Comma,..>` are the invalid-format error (FormatCommaDecimal.al:33, :63;
//!   FormatCommaDateTime.al:32; FormatCommaDateTimeValue.al:82).
//! - The language does not change the text (FormatCommaLanguage.al:31-515, GlobalLanguage 1031 and 1036).
//!
//! Entry: [`serve`], only for the measured (type, string, language) rows of [`CELLS`], Length 0, no field places, no report
//! region, and no closing date. Everything else keeps main's path.

use super::{INVALID_FORMAT_MARK, format_pieces, write_point};
use crate::format::FormatCtx;
use crate::value::Value;
use rust_decimal::{Decimal, RoundingStrategy};

/// The value types of the probe.
#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Decimal,
    Integer,
    BigInteger,
    Date,
    Time,
    DateTime,
}

const NUMBERS: &[Kind] = &[Kind::Decimal, Kind::Integer, Kind::BigInteger];
const EN: &[i32] = &[1033];
const ALL: &[i32] = &[1033, 1031, 1036];
const DE_FR: &[i32] = &[1031, 1036];

macro_rules! p23 {
    () => {
        "<Precision,2:3><Sign><Integer><Decimals>"
    };
}
macro_rules! ymd {
    () => {
        "<Year4>-<Month,2>-<Day,2>"
    };
}
macro_rules! hms {
    () => {
        "<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2>"
    };
}

/// The measured rows main refuses: the types, the exact format string and the languages it was measured under.
const CELLS: &[(&[Kind], &str, &[i32])] = &[
    // FormatCommaDecimal.al:33-117 and FormatCommaInteger.al:32-740 (1234.5678, negatives, zero, whole numbers, 0.5, 0.0005,
    // 99999.9996, 1234567.891; Integer and BigInteger 1234, -1234, 0 and the maximum).
    (NUMBERS, concat!(p23!(), "<Comma,.>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,,>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma, >"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,x>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,;>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma>"), ALL),
    (NUMBERS, concat!(p23!(), "<Comma,>"), EN),
    (NUMBERS, concat!(p23!(), "<Comma,..>"), EN),
    (NUMBERS, concat!(p23!(), "<Comma,.><Comma,,>"), EN),
    (NUMBERS, concat!(p23!(), "<Comma,.>X"), EN),
    (NUMBERS, concat!("<Comma,.>", p23!()), EN),
    (NUMBERS, "<Precision,2:3><Comma,.><Sign><Integer><Decimals>", EN),
    (NUMBERS, "<Precision,2:3><Sign><Comma,.><Integer><Decimals>", EN),
    (NUMBERS, "<Precision,2:3><Sign><Integer><Comma,.><Decimals>", EN),
    (NUMBERS, "<Precision,2:3><Sign><Integer><Comma,.>", EN),
    (NUMBERS, "<Precision,2:3><Comma,.>", EN),
    (NUMBERS, "<Precision,2:3><Standard Format,0><Comma,.>", EN),
    (
        NUMBERS,
        "<Precision,2:3><Sign><Integer Thousand><Decimals><Comma,.>",
        EN,
    ),
    (NUMBERS, "<Precision,1:4><Sign><Integer><Decimals><Comma,.>", EN),
    (NUMBERS, "<Precision,0:0><Sign><Integer><Decimals><Comma,.>", EN),
    (&[Kind::BigInteger], "<Decimals><Comma,.>", EN),
    // FormatCommaLanguage.al:31-200: the string without the element, under 1031 and 1036.
    (&[Kind::Decimal], p23!(), DE_FR),
    // FormatCommaDateTime.al:32-195 (2024-03-05 and 0D).
    (&[Kind::Date], concat!(ymd!(), "<Comma,.>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,,>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma, >"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,x>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,;>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma>"), ALL),
    (&[Kind::Date], concat!(ymd!(), "<Comma,.><Comma,,>"), EN),
    (&[Kind::Date], concat!(ymd!(), "<Comma,.>Z"), EN),
    (&[Kind::Date], concat!("<Comma,.>", ymd!()), EN),
    (&[Kind::Date], "<Year4><Comma,.>-<Month,2>-<Day,2>", EN),
    (&[Kind::Date], "<Year4>-<Month,2><Comma,.>-<Day,2>", EN),
    (&[Kind::Date], "<Day,2><Comma,,><Month,2>", EN),
    (&[Kind::Date], "<Standard Format,0><Comma,.>", ALL),
    (&[Kind::Date], "<Standard Format,1><Comma,.>", EN),
    (&[Kind::Date], "<Standard Format,9><Comma,.>", EN),
    (&[Kind::Date, Kind::Time, Kind::DateTime], "<Comma>", EN),
    // FormatCommaDateTime.al:196-630 (14:30:59.123, 14:30:59, 09:05:00.050, 00:00:00, 23:59:59.999).
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma>"), ALL),
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma,.><Comma,,>"), EN),
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma,.><Thousands>"), EN),
    (&[Kind::Time], concat!(hms!(), "<Second dec.><Comma,.>Z"), EN),
    // FormatCommaDateTimeValue.al:32-600 (2024-03-05 14:30:59.123, 0, 50 and 999 ms, midnight, 0DT).
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma>"),
        ALL,
    ),
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.>Z"),
        ALL,
    ),
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.><Comma,,>"),
        EN,
    ),
    (
        &[Kind::DateTime],
        concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.><Thousands>"),
        EN,
    ),
];

/// The `<Precision,A:B>` pairs of the rows that the pinned gate in `numeric_of` does not take.
const PRECISION_PAIRS: &[(u32, u32)] = &[(2, 3), (1, 4)];

fn kind(v: &Value) -> Option<Kind> {
    Some(match v {
        Value::Decimal(_) => Kind::Decimal,
        Value::Integer(_) => Kind::Integer,
        Value::BigInteger(_) => Kind::BigInteger,
        Value::Date(_, false) => Kind::Date,
        Value::Time(_) => Kind::Time,
        Value::DateTime(_) => Kind::DateTime,
        _ => return None,
    })
}

/// The entry predicate: a measured row, Length 0, a value without field places, the session's own region.
fn measured(v: &Value, length: i32, template: &str, places: (u32, bool), ctx: &dyn FormatCtx) -> bool {
    let Some(k) = kind(v) else { return false };
    length == 0
        && places == (0, false)
        && ctx.region().is_none()
        && ctx.region_unpinned().is_none()
        && CELLS
            .iter()
            .any(|(kinds, t, langs)| *t == template && kinds.contains(&k) && langs.contains(&ctx.language()))
        && !negative_to_zero(v, template)
}

/// A negative Decimal that `<Precision,A:B>` rounds to zero: no cell has one (the probe's negatives are -0.5 and -1234.5678).
fn negative_to_zero(v: &Value, template: &str) -> bool {
    let Value::Decimal(d) = v else { return false };
    let Some(max) = template
        .split_once("<Precision,")
        .and_then(|(_, r)| r.split_once('>'))
        .and_then(|(p, _)| p.split_once(':'))
        .and_then(|(_, b)| b.parse::<u32>().ok())
    else {
        return false;
    };
    d.is_sign_negative()
        && !d.is_zero()
        && d.round_dp_with_strategy(max, RoundingStrategy::MidpointAwayFromZero) == Decimal::ZERO
}

/// `Format(v, 0, template)` for a measured row, else `None` (main's path answers or refuses it).
pub(super) fn serve(
    v: &Value,
    length: i32,
    template: &str,
    places: (u32, bool),
    ctx: &dyn FormatCtx,
) -> Option<Result<String, String>> {
    if !measured(v, length, template, places, ctx) {
        return None;
    }
    crate::assumptions::assume(crate::assumptions::Assumption::FormatCommaPoint);
    let invalid = || Err(format!("{INVALID_FORMAT_MARK}{template}"));
    let mut stripped = String::new();
    let mut point = '.';
    let mut rest = template;
    while let Some(at) = rest.find("<Comma") {
        stripped.push_str(&rest[..at]);
        let Some(close) = rest[at..].find('>') else {
            return Some(invalid());
        };
        let mut arg = rest[at + "<Comma".len()..at + close].chars();
        let (Some(','), Some(c), None) = (arg.next(), arg.next(), arg.next()) else {
            return Some(invalid());
        };
        point = c;
        rest = &rest[at + close + 1..];
    }
    stripped.push_str(rest);
    Some(format_pieces(v, 0, &stripped, places, PRECISION_PAIRS, ctx).map(|out| write_point(out, point)))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::assumptions::{Assumption, clear_hits, take_hits};

    /// A session with a language and, optionally, a report format region.
    struct Session(i32, Option<&'static str>);
    impl FormatCtx for Session {
        fn enum_name(&self, _: u32, _: i32) -> String {
            String::new()
        }
        fn language(&self) -> i32 {
            self.0
        }
        fn region(&self) -> Option<String> {
            self.1.map(str::to_string)
        }
    }

    fn run(
        v: &Value,
        length: i32,
        template: &str,
        places: (u32, bool),
        ctx: &Session,
    ) -> Option<Result<String, String>> {
        clear_hits();
        let r = serve(v, length, template, places, ctx);
        assert_eq!(
            take_hits().is_empty(),
            r.is_none(),
            "{template}: flagged exactly when served"
        );
        r
    }

    fn dec(s: &str) -> Value {
        Value::Decimal(s.parse().unwrap())
    }

    /// The reporters' strings (FormatCommaDecimal.al:33, :147; FormatCommaDateTimeValue.al:32) run flagged.
    #[test]
    fn the_reported_strings_run_flagged() {
        let en = Session(1033, None);
        let p23 = "<Precision,2:3><Sign><Integer><Decimals><Comma,.>";
        assert_eq!(run(&dec("12.5"), 0, p23, (0, false), &en), Some(Ok("12.50".into())));
        let semi = "<Precision,2:3><Sign><Integer><Decimals><Comma,;>";
        assert_eq!(
            run(&dec("-1234.5678"), 0, semi, (0, false), &en),
            Some(Ok("-1234;568".into()))
        );
        let bare = "<Precision,2:3><Sign><Integer><Decimals><Comma>";
        assert_eq!(
            run(&dec("1"), 0, bare, (0, false), &en),
            Some(Err(format!("{INVALID_FORMAT_MARK}{bare}")))
        );
        let iso = concat!(ymd!(), "T", hms!(), "<Second dec.><Comma,.>Z");
        let day = i64::from(crate::format::day_from_civil(2024, 3, 5));
        let dt = Value::DateTime((day - 1) * 86_400_000 + (14 * 3600 + 30 * 60 + 59) * 1000 + 123 + 1);
        assert_eq!(
            run(&dt, 0, iso, (0, false), &en),
            Some(Ok("2024-03-05T14:30:59.123Z".into()))
        );
        assert_eq!(take_hits(), Vec::<Assumption>::new());
    }

    /// The facts the entry reads besides the row: a length, field places, a report region, a language the row was not
    /// measured under, a negative value that rounds to zero and a closing date keep main's path.
    #[test]
    fn unmeasured_facts_keep_mains_path() {
        let en = Session(1033, None);
        let p23 = "<Precision,2:3><Sign><Integer><Decimals><Comma,.>";
        assert_eq!(run(&dec("1234.5678"), 10, p23, (0, false), &en), None);
        assert_eq!(run(&dec("1234.5678"), 0, p23, (2, false), &en), None);
        assert_eq!(
            run(&dec("1234.5678"), 0, p23, (0, false), &Session(1033, Some("de-DE"))),
            None
        );
        assert_eq!(run(&dec("1234.5678"), 0, p23, (0, false), &Session(1053, None)), None);
        assert_eq!(run(&dec("-0.0004"), 0, p23, (0, false), &en), None);
        let dated = "<Year4>-<Month,2>-<Day,2><Comma,.>";
        let day = crate::format::day_from_civil(2024, 3, 5);
        assert_eq!(
            run(&Value::Date(day, false), 0, dated, (0, false), &en),
            Some(Ok("2024-03-05".into()))
        );
        assert_eq!(run(&Value::Date(day, true), 0, dated, (0, false), &en), None);
        let en_only = "<Precision,2:3><Sign><Integer><Decimals><Comma,.>X";
        assert_eq!(
            run(&dec("1234.5678"), 0, en_only, (0, false), &Session(1031, None)),
            None
        );
    }
}

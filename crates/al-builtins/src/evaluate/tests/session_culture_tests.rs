//! The de-DE session-culture tests of `Evaluate` (ADR-012 amendment 2026-12-08, al-runner issue 10456): the cells a
//! real de-DE session measured on 2026-12-08/09.

use super::*;

/// `--culture de-DE` (ADR-012 amendment 2026-12-08, al-runner issue 10456): the Decimal forms a real de-DE
/// session produced on 2026-12-08 are served, the measured error raises the pinned German text, and every other
/// form refuses through the culture owner.
fn de_read(ctx: &mut crate::native::tests::TestCtx, target: Value, text: &str) -> Result<(Value, Value), Signal> {
    let mut a = [target, Value::Text(text.into())];
    let call = evaluate_with_max(ctx, &mut a, false, None, false, Place::Variable)?;
    Ok((call, a[0].clone()))
}

/// [`de_read`] with a format number, the call's third argument.
fn de_read_number(
    ctx: &mut crate::native::tests::TestCtx,
    target: Value,
    text: &str,
    number: i32,
) -> Result<(Value, Value), Signal> {
    let mut a = [target, Value::Text(text.into()), Value::Integer(number)];
    let call = evaluate_with_max(ctx, &mut a, false, None, false, Place::Variable)?;
    Ok((call, a[0].clone()))
}

#[test]
fn a_de_de_session_reads_the_measured_decimal_forms() {
    let mut ctx = crate::native::tests::TestCtx::with_culture("de-DE", 1031);
    let dec =
        |ctx: &mut crate::native::tests::TestCtx, text: &str| match de_read(ctx, Value::Decimal(Decimal::ZERO), text) {
            Ok((Value::Boolean(true), Value::Decimal(d))) => Some(d),
            Ok((Value::Boolean(false), _)) => None,
            _ => panic!("{text}: the read answered neither a value nor false"),
        };
    let half = Decimal::new(5, 1);
    assert_eq!(dec(&mut ctx, "-0,5"), Some(-half));
    assert_eq!(dec(&mut ctx, "0,5"), Some(half));
    assert_eq!(dec(&mut ctx, "12,5"), Some(Decimal::new(125, 1)));
    assert_eq!(dec(&mut ctx, "125"), Some(Decimal::new(125, 0)));
    assert_eq!(dec(&mut ctx, "1.234,5"), Some(Decimal::new(12345, 1)));
    assert_eq!(dec(&mut ctx, "1,5e3"), Some(Decimal::new(1500, 0)));
    assert_eq!(dec(&mut ctx, "+0,5"), Some(half));
    // The point is the group separator: `0.5` is 5 and `-0.5` is -5.
    assert_eq!(dec(&mut ctx, "0.5"), Some(Decimal::new(5, 0)));
    assert_eq!(dec(&mut ctx, "-0.5"), Some(Decimal::new(-5, 0)));
    // The measured error `1,5.5` (2026-12-08): with the result used it is false and leaves the pinned German
    // Decimal text as the last error; as a statement it raises the same text.
    assert_eq!(dec(&mut ctx, "1,5.5"), None);
    assert_eq!(
        crate::native::Ctx::last_error(&ctx).message,
        "Der Wert \u{201e}1,5.5\u{201c} kann nicht in Typ Decimal ausgewertet werden."
    );
    ctx.result_ignored = true;
    let mut a = [Value::Decimal(Decimal::ZERO), Value::Text("1,5.5".into())];
    let raised = evaluate_with_max(&mut ctx, &mut a, false, None, false, Place::Variable);
    ctx.result_ignored = false;
    match raised {
        Err(Signal::Error(e)) => assert_eq!(
            e.message,
            "Der Wert \u{201e}1,5.5\u{201c} kann nicht in Typ Decimal ausgewertet werden."
        ),
        _ => panic!("1,5.5 as a statement did not raise the German Decimal text"),
    }
    // A text outside the measured number shapes refuses, the empty text and `$5` included: no probe measured a
    // Decimal error text for it. The other malformed shapes (`-1,5.5`, `+1,5.5`, `1.234,5.5`, `.1,5.5`,
    // `1..2,5.5`, `1,5.5.5`) refuse instead of taking the measured error.
    for text in [
        "12.5pt",
        "$5",
        "",
        " 12,5",
        "1;5",
        "1 5",
        "-1,5.5",
        "+1,5.5",
        "1.234,5.5",
        ".1,5.5",
        "1..2,5.5",
        "1,5.5.5",
        "1,55.5",
        "1,55555.5",
        "12,5.5",
        "12345,5.5",
        "1,5.55",
        "1,5.55555",
    ] {
        assert!(
            matches!(
                de_read(&mut ctx, Value::Decimal(Decimal::ZERO), text),
                Err(Signal::Unsupported(_))
            ),
            "text {text}"
        );
    }
    // The culture-free targets are served through the en-US paths (measured 2026-12-09): a Char, an Integer,
    // a BigInteger and a Guid. The full path is what `de_read` exercises.
    assert!(matches!(
        de_read(&mut ctx, Value::Char(0), "A"),
        Ok((Value::Boolean(true), Value::Char(65)))
    ));
    assert!(matches!(
        de_read(&mut ctx, Value::Integer(0), "123"),
        Ok((Value::Boolean(true), Value::Integer(123)))
    ));
    assert!(matches!(
        de_read(&mut ctx, Value::BigInteger(0), "123"),
        Ok((Value::Boolean(true), Value::BigInteger(123)))
    ));
    assert!(de_read(&mut ctx, Value::Guid([0; 16]), "11223344-5566-7788-99aa-bbccddeeff00").is_ok());
    assert!(matches!(
        de_read(&mut ctx, Value::Text(String::new().into()), "x"),
        Err(Signal::Unsupported(_))
    ));
    // A digits-only Decimal is still served and carries the de-DE entry (review point 7).
    crate::assumptions::clear_hits();
    assert!(matches!(
        de_read(&mut ctx, Value::Decimal(Decimal::ZERO), "125"),
        Ok((Value::Boolean(true), Value::Decimal(d))) if d == Decimal::new(125, 0)
    ));
    assert!(crate::assumptions::take_hits().contains(&crate::assumptions::Assumption::SessionCultureDeEvaluateDecimal));
    // A Decimal format number other than 0 is not measured, also not for a culture-free digits text: the format
    // check comes before the digits path (review point 1).
    for text in ["125", "12,5"] {
        assert!(
            matches!(
                de_read_number(&mut ctx, Value::Decimal(Decimal::ZERO), text, 9),
                Err(Signal::Unsupported(_))
            ),
            "text {text}"
        );
    }
}

/// de-DE Date, Time and DateTime forms of 2026-12-08; every other form refuses.
#[test]
fn a_de_de_session_reads_the_measured_date_time_and_datetime_forms() {
    let mut ctx = crate::native::tests::TestCtx::with_culture("de-DE", 1031);
    let day = crate::format::day_from_civil(2024, 12, 31);
    for text in ["31.12.2024", "31-12-2024", "2024-12-31", "12/31/2024", "31/12/2024"] {
        assert!(
            matches!(de_read(&mut ctx, Value::Date(0, false), text), Ok((Value::Boolean(true), Value::Date(d, false))) if d == day),
            "{text}"
        );
    }
    // The dotted two-digit-year forms the assumption names: the year pivots at 50, a two-digit year takes a one- or
    // two-digit day and month, and a one-digit year only the measured two-digit day and month (`01.10.2`). The dash
    // (`01-10-22`) and slash (`01/10/22`) two-digit-year forms, a three-digit year (`01.10.022`) and the
    // year-one-digit forms the assumption does not name (`1.10.2`, `1.1.2`, `01.1.2`, `0.0.2`) refuse (review round 4).
    for (text, y, m, d) in [
        ("01.10.22", 2022, 10, 1),
        ("1.10.22", 2022, 10, 1),
        ("1.1.22", 2022, 1, 1),
        ("01.1.22", 2022, 1, 1),
        ("01.10.2", 2002, 10, 1),
        ("01.10.49", 2049, 10, 1),
        ("01.10.50", 1950, 10, 1),
        ("01.10.99", 1999, 10, 1),
        ("01.10.00", 2000, 10, 1),
    ] {
        let want = crate::format::day_from_civil(y, m, d);
        assert!(
            matches!(de_read(&mut ctx, Value::Date(0, false), text), Ok((Value::Boolean(true), Value::Date(got, false))) if got == want),
            "{text}"
        );
    }
    // A dotted two-digit-year text with an invalid value carries the same measured German Date error as the four-digit
    // form.
    assert!(matches!(
        de_read(&mut ctx, Value::Date(0, false), "31.02.22"),
        Ok((Value::Boolean(false), _))
    ));
    assert_eq!(
        crate::native::Ctx::last_error(&ctx).message,
        "Das Format Date \u{201e}31.02.22\u{201c} stimmt nicht mit den Datumseinstellungen Ihres Ger\u{e4}ts \u{fc}berein.\\Stellen Sie sicher, dass Tag, Monat und Jahr die richtige Reihenfolge aufweisen und das richtige Trennzeichen verwendet wird (z. b. - oder /). Alternativ k\u{f6}nnen Sie das Format \u{201e}jjjj-mm-tt\u{201c} verwenden."
    );
    for text in [
        "T",
        "W",
        "C12/31/24",
        "05/03/2024",
        "01.10.022",
        "01-10-22",
        "01/10/22",
        "1.10.2",
        "1.1.2",
        "01.1.2",
        "0.0.2",
        "",
    ] {
        assert!(
            matches!(
                de_read(&mut ctx, Value::Date(0, false), text),
                Err(Signal::Unsupported(_))
            ),
            "text {text}"
        );
    }
    let ms = 9 * 3_600_000 + 5 * 60_000 + 7 * 1000;
    for text in ["09:05:07", "9:5:7", "090507"] {
        assert!(
            matches!(de_read(&mut ctx, Value::Time(0), text), Ok((Value::Boolean(true), Value::Time(t))) if t == ms + 1),
            "{text}"
        );
    }
    let stamp = (i64::from(day) - 1) * 86_400_000 + ms + 1;
    for text in ["31.12.2024 09:05:07", "12/31/2024 09:05:07"] {
        assert!(
            matches!(de_read(&mut ctx, Value::DateTime(0), text), Ok((Value::Boolean(true), Value::DateTime(t))) if t == stamp),
            "{text}"
        );
    }
    assert!(matches!(
        de_read(&mut ctx, Value::Time(0), "09:05"),
        Err(Signal::Unsupported(_))
    ));
    // A non-zero format number is not measured for a Date, a Time or a DateTime (review round 2).
    for (target, text) in [
        (Value::Date(0, false), "31.12.2024"),
        (Value::Time(0), "09:05:07"),
        (Value::DateTime(0), "31.12.2024 09:05:07"),
    ] {
        assert!(
            matches!(de_read_number(&mut ctx, target, text, 9), Err(Signal::Unsupported(_))),
            "{text}"
        );
    }
}

/// The session culture is its own value: a session language of 1031 (what AL `GlobalLanguage(1031)` sets) does
/// not change the reader, and a culture no probe measured refuses (ADR-012 amendment rules 2 and 3).
#[test]
fn the_session_culture_is_not_the_global_language() {
    // en-US with GlobalLanguage 1031 keeps the en-US reader: `12,5` is 125 (corpus:"LT P175 Eval Dec De" pins it).
    let mut en = crate::native::tests::TestCtx::default();
    en.language = Some(1031);
    assert!(matches!(
        de_read(&mut en, Value::Decimal(Decimal::ZERO), "12,5"),
        Ok((Value::Boolean(true), Value::Decimal(d))) if d == Decimal::new(125, 0)
    ));
    // fr-FR is accepted at the command line but not measured: every culture-dependent target refuses, naming the
    // builtin and the culture, and culture-free values keep their path.
    let mut fr = crate::native::tests::TestCtx::with_culture("fr-FR", 1036);
    assert!(matches!(
        de_read(&mut fr, Value::Decimal(Decimal::ZERO), "12,5"),
        Err(Signal::Unsupported(_))
    ));
    assert!(matches!(
        de_read(&mut fr, Value::Date(0, false), "31.12.2024"),
        Err(Signal::Unsupported(_))
    ));
    // No target but the measured four is served under a culture, so even a Text refuses.
    assert!(matches!(
        de_read(&mut fr, Value::Text(String::new().into()), "x"),
        Err(Signal::Unsupported(_))
    ));
}

/// A date-shaped and time-shaped text with an invalid date part in a de-DE Date Evaluate (measured 2026-12-09):
/// false with the plain Date template and the full input; a valid date with a time part refuses.
#[test]
fn a_de_de_date_evaluate_names_the_full_date_and_time_text_error() {
    let mut ctx = crate::native::tests::TestCtx::with_culture("de-DE", 1031);
    assert!(matches!(
        de_read(&mut ctx, Value::Date(0, false), "00.00.0000 00:00:00"),
        Ok((Value::Boolean(false), _))
    ));
    assert_eq!(
        crate::native::Ctx::last_error(&ctx).message,
        "Das Format Date \u{201e}00.00.0000 00:00:00\u{201c} stimmt nicht mit den Datumseinstellungen Ihres Ger\u{e4}ts \u{fc}berein.\\Stellen Sie sicher, dass Tag, Monat und Jahr die richtige Reihenfolge aufweisen und das richtige Trennzeichen verwendet wird (z. b. - oder /). Alternativ k\u{f6}nnen Sie das Format \u{201e}jjjj-mm-tt\u{201c} verwenden."
    );
    assert!(matches!(
        de_read(&mut ctx, Value::Date(0, false), "31.12.2024 09:05:07"),
        Err(Signal::Unsupported(_))
    ));
    // A suffix that is no de-DE time keeps the refusal.
    assert!(matches!(
        de_read(&mut ctx, Value::Date(0, false), "00.00.0000 25:00:00"),
        Err(Signal::Unsupported(_))
    ));
}

/// The measured de-DE Date and DateTime error texts of 2026-12-09 (not corpus-pinned).
#[test]
fn a_de_de_session_raises_the_measured_temporal_error_texts() {
    let mut ctx = crate::native::tests::TestCtx::with_culture("de-DE", 1031);
    let entity = "Das Format Date \u{201e}00.00.0000\u{201c} stimmt nicht mit den Datumseinstellungen Ihres Ger\u{e4}ts \u{fc}berein.\\Stellen Sie sicher, dass Tag, Monat und Jahr die richtige Reihenfolge aufweisen und das richtige Trennzeichen verwendet wird (z. b. - oder /). Alternativ k\u{f6}nnen Sie das Format \u{201e}jjjj-mm-tt\u{201c} verwenden.";
    // With the result used, Evaluate answers false and leaves the measured text as the last error.
    assert!(matches!(
        de_read(&mut ctx, Value::Date(0, false), "00.00.0000"),
        Ok((Value::Boolean(false), _))
    ));
    assert_eq!(crate::native::Ctx::last_error(&ctx).message, entity);
    assert!(matches!(
        de_read(&mut ctx, Value::DateTime(0), "00.00.0000 00:00:00"),
        Ok((Value::Boolean(false), _))
    ));
    assert_eq!(
        crate::native::Ctx::last_error(&ctx).message,
        "Der Wert \u{201e}00.00.0000 00:00:00\u{201c} kann nicht in Typ DateTime ausgewertet werden."
    );
    // As a statement it raises the same text.
    ctx.result_ignored = true;
    match de_read(&mut ctx, Value::Date(0, false), "00.00.0000") {
        Err(Signal::Error(e)) => assert_eq!(e.message, entity),
        _ => panic!("statement date error: the read did not raise"),
    }
}

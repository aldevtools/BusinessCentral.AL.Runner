//! The error of the statement `Evaluate` for a clock text that is rejected after a date, into a DateTime, format number 0:
//! `The date is not valid.` or the type's own error. BC's choice follows no rule found so far, so this is the list of the
//! measured texts (FMEvalTimeForms.al, corpus PR 2990). A text is served when it has the shape of a listed one.
//!
//! A shape ignores the casing of AM or PM and keeps only the range of a number. Both are measured over every listed text:
//! no casing and no other first number of the same length and range changed an answer (hours 0, 5, 9, 12, 13, 18 and 23,
//! and 24 and 99 above the clock).

/// The measured error of the statement form.
#[derive(Debug, PartialEq, Eq)]
pub(super) enum StatementError {
    DateInvalid,
    Type,
}

/// The error of the statement form for `clock`, or `None` when no measured text has its shape.
pub(super) fn statement_error(clock: &str) -> Option<StatementError> {
    let wanted = shape(clock);
    let listed = |texts: &str| texts.split('|').any(|text| shape(text) == wanted);
    if listed(DATE_INVALID) {
        Some(StatementError::DateInvalid)
    } else {
        listed(TYPE_ERROR).then_some(StatementError::Type)
    }
}

/// `clock` in upper case with each run of digits replaced by its class, digit for digit: the first run is an hour up to 12
/// (`L`), from 13 to 23 (`H`) or above (`X`); a later run is below 60 (`M`) or above (`X`); a run of three or more digits is
/// `N`. Blanks, separators and the AM or PM spelling stay as written.
fn shape(clock: &str) -> String {
    let upper = clock.trim_matches(' ').to_ascii_uppercase();
    let mut shape = String::with_capacity(upper.len());
    let mut rest = upper.as_str();
    let mut first = true;
    while let Some(next) = rest.chars().next() {
        let digits = rest.bytes().take_while(u8::is_ascii_digit).count();
        if digits == 0 {
            shape.push(next);
            rest = &rest[next.len_utf8()..];
            continue;
        }
        let class = match rest[..digits].parse::<u8>() {
            _ if digits > 2 => 'N',
            Ok(0..=12) if first => 'L',
            Ok(13..=23) if first => 'H',
            Ok(0..=59) if !first => 'M',
            _ => 'X',
        };
        shape.extend(std::iter::repeat_n(class, digits));
        rest = &rest[digits..];
        first = false;
    }
    shape
}

/// The measured texts with `The date is not valid.`.
pub(super) const DATE_INVALID: &str = "\
13 pm|13  PM|13.05 PM|13.05PM|13 05 PM|13,05 PM|13.5 PM|13:5 PM|13 5 6 PM|13:05 PM|13:05:06 PM|\
13:05:06.789 PM|23.59.59 PM|13 05 06 PM|13..05 PM|13. 05 PM|13..05..06 PM|13.05 06 PM|13 05.06 PM|13.05,06 PM|\
13,05.06 PM|13,05 06 PM|13,05,06 PM|..13 PM|. 13 PM|,13 PM|,13.05 PM|.13  PM|.13:00 PM|.13:05:06 PM|.12 PM|\
.12.34 PM|.13.34 PM|13PM|.13 PM|12:00. PM|12:00, PM|13:00. PM|13:00, PM|9:05. PM|9:05, PM|12:00. AM|12:00. A|\
12:00.PM|12:00.. PM|12:00 . PM|12:00:00. PM|13:00:00. PM|13:00:00.000. PM|12:00:00.000. PM|.13:00. PM|\
.12:00. PM|.9 PM|,11 PM|.11:00 PM|.12 AM|PM 13:00|PM 12:00.|PM 13 PM|12:00.|12:00,|13:00.|13:00,|12:00:00.|\
9:05.|12:00..|12:00 .|.12:00|.13:00|.12:00.|.13:00.|12:00, AM|12:00, A|9:05. AM|9:05. A|12:00:00. AM|\
12:00:00, PM|13:00:00, PM|13:00. A|12:00.  PM|12:00.. AM|12:00 , PM|12:00:00.. PM|12:00., PM|12:00,. PM|\
12:00. . PM|23:00 A|.9 AM|,12 AM|..11 PM|. 11 PM|,9.05 PM|.9.05 PM|.9:05 PM|.9:05:06 PM|.11 05 PM|.9:05 AM|\
.12:00 AM|.12:00, PM|.12:00. AM|,12:00. PM|.9:05. PM|.12:00:00. PM|..12:00. PM|. 12:00. PM|., 12 PM|.11pm|\
PM 12:00|PM 9:05|PM 13:00.|PM 13:00,|PM 12:00,|PM 9:05.|PM 13:00:00|PM 12:00:00.|PM 13 AM|PM 12 PM|PM 9 PM|\
PM  13:00|PM .13:00|13:05 pm|13:05:06 pm|13:05 Pm|12:00. pm|12:00. Pm|12:00. am|12:00. a|.9 pm|0:00. PM|00:00. PM|\
.0 PM|PM 0:00";

/// The measured texts with the type's own error. Texts the other readers reject by themselves (`:13 PM`) are not listed.
pub(super) const TYPE_ERROR: &str = "\
13 p|13.05 P|13:00 P|13:05:06 P|13 A|13-05 PM|13;05 PM|13.05.06.789 PM|13.05.06.7 PM|13:05.06 PM|13.05:06 PM|\
13 05:06 PM|13:05 06 PM|13:05,06 PM|13 05 06 789 PM|13.05.06.7890 PM|130.5 PM|1305.06 PM|13005 PM|2305 PM|\
13.60 PM|13 60 PM|13.05.99 PM|13.005 PM|13.05.006 PM|13: PM|13.05. PM|;13 PM|.13|.34 PM|24.00|12.60|12.34.|\
.34|12.|24|0090.5|1234567.8|240.00|2400.00|12.999|9.5.6.7890|12.34,789|24.00 PM|9.60 PM|24:00 PM|9:60 PM|\
9. PM|905 PM|PM 9.05|24 PM|13 AM|1300 AM|1300PM|130000 PM|130000.5 PM|1300000 PM|13:60 PM|1300.5 PM|13. PM|\
PM 13|14,60 PM|.13:60 PM|12:60 PM|12.60 PM|12,60 PM|.12:60 PM|13:00:60 PM|13,00,60 PM|12:00:60 PM|12.00.60 PM|\
12,00,60 PM|13, PM|12. PM|12, PM|12: PM|13:00: PM|13.PM|.13. PM|,13, PM|12.34.56.|.12.34|12-34-56-|;34|,12,34|\
12.34.56.789.|12.34.56 .|.12|.12.34.56|12.34.60|24-00|12-60|12-34-60|12-|12-34-|24;00|12;60|12;34;60|12;|\
12;34;|24:00|12:60|12:34:60|24 00|12 60|12 34 60|24,00|12,60|12,34,60|,34|12,|12,34,|13.05 AM|13.05.06 AM|\
13:05 AM|13:05:06 AM|13; PM|13- PM|12; PM|12- PM|9: PM|9, PM|13. P|13. AM|13. A|12. P|12. AM|13: P|13: AM|\
12: P|12: AM|13, P|12:PM|24. PM|24: PM|13.. PM|13 . PM|13 , PM|12:00: PM|12:00; PM|12:00- PM|13:00; PM|\
13:00- PM|9:05: PM|12:00. P|12:00: P|12:00: AM|12:00: A|13:00. P|13:00. AM|13:00: P|13:00: AM|12:00:PM|\
12:60. PM|13:60: PM|12:00 : PM|24:00. PM|12.00. PM|12.00: PM|12.00, PM|12.00; PM|13.05: PM|13.05, PM|\
13.05- PM|9.05. PM|9.05: PM|13 05. PM|13 05: PM|12 00. PM|13,05. PM|13,05, PM|12,00. PM|13;05. PM|13-05. PM|\
13:00.05. PM|13.05. P|13.05. AM|12.00. P|12:00:00: PM|13:00:00: PM|13.05.06. PM|12.00.00. PM|13:00:00.000: PM|\
1300. PM|1200: PM|13:00.000. PM|.13: PM|.13, PM|.12. PM|.12: PM|.9. PM|,13. PM|,13: PM|;13. PM|;13: PM|\
;12. PM|;12 PM|. 13. PM|..13. PM|.13:00: PM|.12:00: PM|;13:00: PM|;13:00. PM|;12:00. PM|.13.05. PM|.12.05. PM|\
;13.05. PM|,13:00: PM|.13 P|.13 AM|.13. P|.12:00. P|;13. P|PM 13.|PM 9.05.|PM .13|PM .13.|PM 13. PM|\
PM 12:00. PM|PM 13 .|12:00;|12:00-|.9|,13|13.|9.|12:00, P|9:05. P|12:00:00. P|13:00, AM|12:00.. P|12:60, PM|\
12:00.: PM|12:00:. PM|12.00. AM|12.00. A|12, AM|12. A|.12 A|.9 A|.13 A|.12 P|.9 P|.13:00 AM|.;12 PM|;.12 PM|\
.:12 PM|PM 13.05|PM 13 05|PM 13 P|PM 13:00 PM|PM 24:00|PM 13:60|PM .11|PM 13.00.00|PM 13;00|\
PM 13-00|PM 13 A|12:00. p|.9 p|00:60 PM";

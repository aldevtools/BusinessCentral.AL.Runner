//! The letters of a date formula in the global language: `Format(DateFormula, 0, 0)` and `Format(DateFormula, 0, 1)` print them,
//! Evaluate reads a formula without angle brackets in them (corpus:"LT Y62 DateFormula Format", codeunit
//! 93262, writer Y62; the same on the BC Linux legs and the SaaS sandbox).
//!
//! [`LANGUAGES`] holds the letters of the five measured languages, one row each. The lists of texts below say which formula and
//! which call the corpus measures: [`format_call_text`] and [`measured_evaluate`] serve a call as corpus:"LT GL Date Formula"
//! makes it; [`format_zero`], [`format_one`] and the rest of [`evaluate`] serve every caller, for fewer texts.

use crate::native::{Ctx, Signal, raise, unsupported};
use crate::value::Value;

/// The letters of a date formula in one language.
struct Letters {
    language: i32,
    /// The letters of D, W, M, Q and Y, in the order of [`UNITS`].
    units: [char; 5],
    /// The letter of C, the current period.
    current: char,
    /// The word of WD, the weekday.
    weekday: &'static str,
}

const UNITS: [char; 5] = ['D', 'W', 'M', 'Q', 'Y'];

/// Every letter is what `Format(DF)` shows in the cells of corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_Danish1030,
/// corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_German1031,
/// corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_French1036,
/// corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_Norwegian1044 and
/// corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_Swedish1053.
const LANGUAGES: [Letters; 5] = [
    Letters {
        language: 1030,
        units: ['D', 'U', 'M', 'K', 'Å'],
        current: 'L',
        weekday: "UD",
    },
    Letters {
        language: 1031,
        units: ['T', 'W', 'M', 'Q', 'J'],
        current: 'L',
        weekday: "WT",
    },
    Letters {
        language: 1036,
        units: ['J', 'S', 'M', 'T', 'A'],
        current: 'F',
        weekday: "JS",
    },
    Letters {
        language: 1044,
        units: ['D', 'U', 'M', 'K', 'Å'],
        current: 'N',
        weekday: "UD",
    },
    Letters {
        language: 1053,
        units: ['D', 'V', 'M', 'K', 'Å'],
        current: 'L',
        weekday: "VD",
    },
];

fn letters(language: i32) -> Option<&'static Letters> {
    LANGUAGES.iter().find(|l| l.language == language)
}

impl Letters {
    /// The formula `english` (English letters, no brackets) in the letters of the language. `None` when it holds a letter that
    /// is none of a formula.
    fn own_text(&self, english: &str) -> Option<String> {
        self.translate(english, "WD", self.weekday, |c| {
            if c == 'C' {
                return Some(self.current);
            }
            UNITS.iter().position(|u| *u == c).map(|i| self.units[i])
        })
    }

    /// The formula `own` (upper-case letters of the language, no brackets) in English letters. `None` when it holds a letter the
    /// language does not use in a formula.
    fn english_text(&self, own: &str) -> Option<String> {
        self.translate(own, self.weekday, "WD", |c| {
            if c == self.current {
                return Some('C');
            }
            self.units.iter().position(|u| *u == c).map(|i| UNITS[i])
        })
    }

    fn translate(
        &self,
        text: &str,
        weekday: &str,
        weekday_out: &str,
        letter: impl Fn(char) -> Option<char>,
    ) -> Option<String> {
        let mut out = String::with_capacity(text.len());
        let mut rest = text;
        while let Some(c) = rest.chars().next() {
            if let Some(after) = rest.strip_prefix(weekday) {
                out.push_str(weekday_out);
                rest = after;
                continue;
            }
            out.push(if c.is_alphabetic() { letter(c)? } else { c });
            rest = &rest[c.len_utf8()..];
        }
        Some(out)
    }
}

/// The global language of a call as corpus:"LT GL Date Formula" makes it: the language in force is the GlobalLanguage and no
/// format region is. `None` in a report that sets another language or a region, which no cell covers.
fn measured_language(ctx: &dyn Ctx) -> Option<i32> {
    let global = ctx.session_locale()?.0;
    let measured =
        ctx.language() == global && ctx.region_unpinned().is_none() && crate::format::region_in_force(ctx).is_none();
    measured.then_some(global)
}

/// `Format(DF)` of the stored formula `formula` under the five languages, for the formulas whose text is a cell of
/// corpus:"LT GL Date Formula": the ones its `FormatAfterEvaluate9` tests store, `1Y` (the value a rejected Evaluate leaves), and
/// `1D` and `CM` from its `DateFormula_Evaluate` tests (`CM` under 1030, 1031 and 1053 only). `None` leaves the call to
/// [`format_zero`]. Only the `Format` builtin asks, with neither length nor format number: another reader of a DateFormula
/// (StrSubstNo, a page control, a key text) is not measured.
pub(crate) fn format_call_text(formula: &str, ctx: &dyn Ctx) -> Option<String> {
    let language = measured_language(ctx)?;
    let text = crate::datefns::formula_text(formula);
    let measured = match text.as_str() {
        "CM+1D" | "1Y+1M+1D" | "-CW" | "WD1" | "-1D" | "1M" | "1W" | "1Q" | "CQ+1Q" | "CY" | "CD" | "1Y" | "1D" => true,
        "CM" => matches!(language, 1030 | 1031 | 1053),
        _ => false,
    };
    letters(language).filter(|_| measured)?.own_text(&text)
}

/// The formula `text` (English letters, no brackets) in the letters of `language`, as format 1 prints it: `-1U`, `-1Å`, `LM+1D`
/// and `+LÅ-24M` under 1030 (DateFormulaFormat_Std1And2_Danish), `-1W`, `-1M`, `-1J` and `LM+1T` under 1031
/// (DateFormulaFormat_Std1_German). Format 1 in English and the empty formula in any language print the text as it is
/// (DateFormulaFormat_Std1_English). Q, WD and every other language are not measured with format 1: the error.
pub(crate) fn format_one(text: &str, language: i32) -> Result<String, String> {
    if language == 1033 || text.is_empty() {
        return Ok(text.to_string());
    }
    let Some(own) = letters(language).filter(|_| matches!(language, 1030 | 1031)) else {
        return Err(format!(
            "Format of a DateFormula with standard format 1 in the language {language} (not pinned)"
        ));
    };
    own.own_text(text)
        .filter(|_| !text.contains('Q') && !text.contains("WD"))
        .ok_or_else(|| {
            format!("Format of the date formula `{text}` in the language {language}: a letter of it is not pinned")
        })
}

/// Format 0 for every caller. It is format 1 in English and in Danish (DateFormulaFormat_Std0And9_English, _Std1And2_Danish).
/// Else the measured formulas under 1030 and 1031 (corpus:"LT GL Date Formula"/DateFormula_Evaluate_Danish1030,
/// corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_Danish1030, corpus:"LT GL Date Formula"/DateFormula_Evaluate_German1031,
/// corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_German1031) and a German one of only W and M, which are the English
/// letters. [`format_call_text`] serves more for the `Format` builtin.
pub(crate) fn format_zero(text: &str, language: i32) -> Result<String, String> {
    if language == 1033 || text.is_empty() || language == 1030 && !text.contains('Q') && !text.contains("WD") {
        return format_one(text, language);
    }
    let served = match language {
        1030 => matches!(text, "1Q" | "WD1"),
        1031 => {
            matches!(text, "1D" | "1Y" | "1Q" | "-1D" | "CM+1D" | "1Y+1M+1D" | "-CW" | "WD1")
                || text.chars().all(|c| !c.is_ascii_alphabetic() || matches!(c, 'W' | 'M'))
        }
        _ => false,
    };
    letters(language)
        .filter(|_| served)
        .and_then(|own| own.own_text(text))
        .ok_or_else(|| {
            format!("Format of a DateFormula with standard format 0 in the language {language} (not pinned)")
        })
}

/// A formula without angle brackets that Evaluate reads in `language`, in English letters: `Ok(None)` when the text needs no
/// change (English, or a text in brackets, which is always English: DateFormulaFormat_Std1And2_Danish evaluates `<-1W>` under
/// 1030). Under 1030 the Danish letters read (`-1U` is -1W, `-1Å` -1Y, `LM+1D` CM+1D, DateFormulaFormat_Std1_Danish_EvaluateBack);
/// `K`, the English letters W, Y, C and Q, and another language with letters, are not pinned for every caller and text.
pub(crate) fn evaluate_text(text: &str, language: i32) -> Result<Option<String>, String> {
    let t = text.trim();
    if language == 1033 || t.starts_with('<') || !t.chars().any(char::is_alphabetic) {
        return Ok(None);
    }
    if language != 1030 {
        return Err(format!(
            "Evaluate of the date formula `{text}` without brackets in the language {language} (not pinned)"
        ));
    }
    let upper: String = t
        .chars()
        .map(|c| {
            if c.is_alphabetic() {
                c.to_uppercase().next().unwrap_or(c)
            } else {
                c
            }
        })
        .collect();
    letters(1030)
        .filter(|_| !upper.contains('K'))
        .and_then(|danish| danish.english_text(&upper))
        .map(Some)
        .ok_or_else(|| {
            format!("Evaluate of the date formula `{text}` under language 1030: a letter of it is not pinned")
        })
}

/// How an `Evaluate` into a DateFormula is called.
#[derive(Clone, Copy)]
pub(crate) struct EvaluateCall {
    pub ret_used: bool,
    /// The target is a variable of the routine's `var` section or a `var` parameter, the source is a Text, and a format number
    /// is given only when it is 9: the calls of corpus:"LT GL Date Formula"/TryEvaluate and corpus:"LT GL Date Formula"/TryEvaluate9.
    pub measured_form: bool,
}

/// The texts of corpus:"LT GL Date Formula"/EvaluateTexts, read under each language.
const EVALUATE_TEXTS: [&str; 27] = [
    "1D", "1W", "1M", "1Q", "1Y", "1U", "1K", "1Å", "1T", "1J", "1S", "1A", "1V", "1Ä", "CM", "LM", "AM", "CW", "LU",
    "CY", "LÅ", "LJ", "WD1", "UD1", "WT1", "-1D", "1Y+1M",
];
/// The texts of corpus:"LT GL Date Formula"/FormatAfterEvaluate9 without brackets, read with format number 9.
const EVALUATE_NINE_TEXTS: [&str; 14] = [
    "CM+1D", "1Y+1M+1D", "-CW", "WD1", "-1D", "1M", "1W", "1Q", "CQ+1Q", "CY", "1U", "1T", "1Å", "1J",
];

/// A call as corpus:"LT GL Date Formula" makes it, with the result used, of one of its texts: `Some(Some(english))` for a text
/// read, `Some(None)` for a text rejected (the variable keeps its value), `None` for every other call. Without a format number
/// the text is read in the letters of the language (the `DateFormula_Evaluate` tests), with number 9 in the English ones (the
/// `DateFormula_FormatAfterEvaluate9` tests). Under 1033 only `1Ä` needs this: [`crate::datefns::evaluate_formula`] reads the others.
fn measured_evaluate(text: &str, ctx: &dyn Ctx, number: i64, call: EvaluateCall) -> Option<Option<String>> {
    if !(call.measured_form && call.ret_used) {
        return None;
    }
    let language = measured_language(ctx)?;
    if language == 1033 {
        return (number == 0 && text == "1Ä").then_some(None);
    }
    let own = letters(language)?;
    match number {
        // `AM` holds two French letters, but no number: rejected (corpus:"LT GL Date Formula"/DateFormula_Evaluate_French1036#'AM').
        0 if text == "AM" => Some(None),
        0 if EVALUATE_TEXTS.contains(&text) => Some(own.english_text(text)),
        9 if EVALUATE_NINE_TEXTS.contains(&text) => {
            let english = text
                .chars()
                .all(|c| !c.is_alphabetic() || c == 'C' || UNITS.contains(&c));
            Some(english.then(|| text.to_string()))
        }
        _ => None,
    }
}

/// `Evaluate(DateFormula, text, 9)` under 1030 of a text without brackets that has a Danish letter (U, Å or L in either case). Format number 9 reads the English letters: the pinned texts
/// `1U` and `1Å`, with the result used (corpus:"LT GL Date Formula"/TryEvaluate9), give false and leave the
/// variable (corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_Danish1030). `None` for every other language, number and text (main's reading); every other text with a Danish
/// letter and the statement form refuse.
fn danish_letter_number_nine(
    text: &str,
    language: i32,
    number: i64,
    ret_used: bool,
) -> Option<Result<crate::datefns::Evaluated, crate::native::Signal>> {
    let danish_letter = |c: char| matches!(c.to_uppercase().next(), Some('U' | 'Å' | 'L'));
    let t = text.trim();
    if !(language == 1030 && number == 9) || t.starts_with('<') || !t.chars().any(danish_letter) {
        return None;
    }
    if ret_used && matches!(text, "1U" | "1Å") {
        return Some(Ok(crate::datefns::Evaluated::Rejected(None)));
    }
    Some(Err(crate::native::Signal::unsupported(format!(
        "Evaluate of the date formula `{text}` with format number 9 under language 1030 (not measured for this text or form)"
    ))))
}

/// The Evaluate cells without a format number, with the result used, that every target reads
/// (corpus:"LT GL Date Formula"/DateFormula_Evaluate_Danish1030, corpus:"LT GL Date Formula"/DateFormula_Evaluate_German1031):
/// `Some(Some(english))` for a text read, `Some(None)` for a text rejected (the variable keeps its value), `None` for every
/// other text. [`measured_evaluate`] reads more texts for the measured call.
fn reported_evaluate(text: &str, language: i32) -> Option<Option<String>> {
    let served = match language {
        1030 => matches!(text, "1K" | "1W" | "1Q" | "1Y" | "CW" | "AM"),
        1031 => matches!(text, "1T" | "1W" | "1M" | "1J" | "1Q" | "1D" | "1Y" | "CW"),
        _ => false,
    };
    letters(language).filter(|_| served).map(|own| own.english_text(text))
}

/// The texts pinned with `Evaluate(DF, text, 9)` under 1030 and 1031, which read the English letters
/// (corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_Danish1030 for 1030, corpus:"LT GL Date Formula"/DateFormula_FormatAfterEvaluate9_German1031 for 1031). Under 1030 `1D`, `1M` and the
/// empty text take the path of [`evaluate_text`].
fn reported_number_nine(text: &str, language: i32) -> bool {
    match language {
        1030 => matches!(text, "CM+1D" | "1Y+1M+1D" | "-CW" | "WD1"),
        1031 => matches!(text, "1M" | "-1D" | "CM+1D" | "1Y+1M+1D" | "-CW" | "WD1"),
        _ => false,
    }
}

/// `Evaluate` of a DateFormula text in the language in force (see [`evaluate_text`]) with format `number`.
pub(crate) fn evaluate(
    text: &str,
    ctx: &dyn Ctx,
    number: i64,
    call: EvaluateCall,
) -> Result<crate::datefns::Evaluated, Signal> {
    if let Some(read) = measured_evaluate(text, ctx, number, call) {
        return match read {
            Some(english) => crate::datefns::evaluate_formula(&english),
            None => Ok(crate::datefns::Evaluated::Rejected(None)),
        };
    }
    let (language, ret_used) = (ctx.language(), call.ret_used);
    if let Some(read) = danish_letter_number_nine(text, language, number, ret_used) {
        return read;
    }
    if number == 9 && reported_number_nine(text, language) {
        return crate::datefns::evaluate_formula(text);
    }
    if let Some(read) = reported_evaluate(text, language).filter(|_| number == 0) {
        if !ret_used {
            return Err(crate::native::Signal::unsupported(format!(
                "Evaluate of the date formula `{text}` under language {language} as a statement (only the result is measured)"
            )));
        }
        return match read {
            Some(english) => crate::datefns::evaluate_formula(&english),
            None => Ok(crate::datefns::Evaluated::Rejected(None)),
        };
    }
    match evaluate_text(text, language) {
        // A Danish letter is no unit in English: `-1Å` evaluates to false under 1033 (DateFormulaFormat_Std1_Danish_EvaluateBack
        // `en:No|`).
        Ok(None) if language == 1033 && text.contains(['Å', 'å']) => Ok(crate::datefns::Evaluated::Rejected(None)),
        Ok(None) => crate::datefns::evaluate_formula(text),
        Ok(Some(english)) => crate::datefns::evaluate_formula(&english),
        Err(why) => Err(crate::native::Signal::unsupported(why)),
    }
}

/// CalcDate with a Text or Code formula, with or without a base date, under GlobalLanguage 1030, 1031, 1036, 1044 or 1053
/// (corpus:"LT GL Date Formula"; the errors at corpus:"LT GL Date Formula"/CalcDate_LocalLetters1_Danish1030, corpus:"LT GL Date Formula"/CalcDate_LocalLetters1_German1031, corpus:"LT GL Date Formula"/CalcDate_LocalLetters1_French1036, corpus:"LT GL Date Formula"/CalcDate_LocalLetters1_Norwegian1044, corpus:"LT GL Date Formula"/CalcDate_LocalLetters1_Swedish1053 and
/// corpus:"LT GL Date Formula"/CalcDate_LocalLetters2_Danish1030, corpus:"LT GL Date Formula"/CalcDate_LocalLetters2_German1031, corpus:"LT GL Date Formula"/CalcDate_LocalLetters2_French1036, corpus:"LT GL Date Formula"/CalcDate_LocalLetters2_Norwegian1044, corpus:"LT GL Date Formula"/CalcDate_LocalLetters2_Swedish1053, the text `1D` at corpus:"LT GL Date Formula"/CalcDate_Units_Danish1030, corpus:"LT GL Date Formula"/CalcDate_Units_German1031, corpus:"LT GL Date Formula"/CalcDate_Units_French1036, corpus:"LT GL Date Formula"/CalcDate_Units_Norwegian1044, corpus:"LT GL Date Formula"/CalcDate_Units_Swedish1053): the answer the language gives before or instead of the English
/// reading, or `None` to keep it. `unit_error`: the English reading raised the should-include-a-time-unit error; it has no answer
/// for `<1Å>`, which is measured under 1033 too (corpus:"LT GL Date Formula"/CalcDate_LocalLetters1_English1033) and answered here
/// where [`measured_language`] holds and the base is a plain date. Measured: a
/// formula `<1X>` with X one of U, K, Å, T, J, Z raises the language's text that lists the English units; the text `1D` without
/// brackets reads the language's letters, the next day under 1030, 1044 and 1053, the language's text that lists its own units
/// under 1031 and 1036. Every other text without brackets that has a letter refuses; a bracketed formula keeps the English reading.
/// `text_base`: the base date where the formula is a Text value and a base date is given, the only call pinned (corpus:"LT GL Date Formula"/TryCalcDate); a Code formula or a call
/// without a base date refuses where the language would answer.
pub(crate) fn calcdate_text(
    formula: &str,
    ctx: &dyn Ctx,
    unit_error: bool,
    text_base: Option<&Value>,
) -> Option<Result<Value, Signal>> {
    let language = ctx.language();
    let ring_measured = || matches!(text_base, Some(Value::Date(1.., false))) && measured_language(ctx).is_some();
    let unit_error = unit_error || formula == "<1Å>" && ring_measured();
    let answer = language_answer(formula, language, unit_error)?;
    if text_base.is_some() {
        return Some(answer);
    }
    Some(unsupported(format!(
        "CalcDate of `{formula}` under GlobalLanguage {language} with a Code formula or without a base date (not pinned)"
    )))
}

fn language_answer(formula: &str, language: i32, unit_error: bool) -> Option<Result<Value, Signal>> {
    if language == 1033 && unit_error && formula == "<1Å>" {
        return Some(raise(crate::datefns::unit_error_text("1Å"), "Evaluate"));
    }
    if letters(language).is_none() || !formula.chars().any(char::is_alphabetic) {
        return None;
    }
    if let Some(f) = formula.strip_prefix('<').and_then(|f| f.strip_suffix('>')) {
        let measured = matches!(f, "1U" | "1K" | "1Å" | "1T" | "1J" | "1Z");
        if !(unit_error && measured) {
            return None;
        }
        let message = match language {
            1030 => format!(
                "Der skal indgå en tidsenhed i datoformlen '{f}'.\\\\Tidsenheder kan være: D,WD,W,M,Q eller Y.\\C betyder den aktuelle tidsenhed baseret på dato, kan specificeres som et præfiks for tidsenheden."
            ),
            1031 => format!(
                "Die Datumsformel \u{201e}{f}\u{201c} muss eine Zeiteinheit enthalten.\\\\Mögliche Zeiteinheiten: D,WD,W,M,Q oder Y.\\C, die laufende Zeiteinheit basierend auf dem Datum, kann als Präfix der Zeiteinheit angegeben werden."
            ),
            1036 => format!(
                "La formule de date \u{ab}\u{a0}{f}\u{a0}\u{bb} devrait inclure une unité de temps.\\\\Les unités de temps peuvent être\u{a0}: D,WD,W,M,Q ou Y.\\C, signifiant unité de temps actuelle basée sur la date, peut être spécifié comme préfixe de l\u{2019}unité de temps."
            ),
            1044 => format!(
                "Datoformelen {f} må inneholde en tidsenhet.\\\\Tidsenheter kan være: D,WD,W,M,Q eller Y.\\C, som betyr nåværende tidsenhet basert på dato, kan angis som et prefiks til tidsenheten."
            ),
            _ => format!(
                "Datumformeln '{f}' ska inkludera en tidsenhet.\\\\Tidsenheter kan vara: D,WD,W,M,Q eller Y.\\C, avser aktuell tidsenhet baserad på datum och kan anges som ett prefix till tidsenheten."
            ),
        };
        return Some(raise(message, "Evaluate"));
    }
    if formula != "1D" {
        return Some(unsupported(format!(
            "CalcDate of `{formula}` without angle brackets under GlobalLanguage {language} (not measured for this text)"
        )));
    }
    let f = formula;
    match language {
        1031 => Some(raise(
            format!(
                "Die Datumsformel \u{201e}{f}\u{201c} muss eine Zeiteinheit enthalten.\\\\Mögliche Zeiteinheiten: T,WT,W,M,Q oder J.\\L, die laufende Zeiteinheit basierend auf dem Datum, kann als Präfix der Zeiteinheit angegeben werden."
            ),
            "Evaluate",
        )),
        1036 => Some(raise(
            format!(
                "La formule de date \u{ab}\u{a0}{f}\u{a0}\u{bb} devrait inclure une unité de temps.\\\\Les unités de temps peuvent être\u{a0}: J,JS,S,M,T ou A.\\F, signifiant unité de temps actuelle basée sur la date, peut être spécifié comme préfixe de l\u{2019}unité de temps."
            ),
            "Evaluate",
        )),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::native::tests::TestCtx;

    #[test]
    fn danish_and_german_letters() {
        assert_eq!(format_one("+CY-24M", 1030).unwrap(), "+LÅ-24M");
        assert_eq!(format_one("CM+1D", 1031).unwrap(), "LM+1T");
        assert!(format_one("-1Q", 1030).is_err());
        assert_eq!(evaluate_text("LM+1D", 1030).unwrap().as_deref(), Some("CM+1D"));
        assert_eq!(evaluate_text("<-1W>", 1030).unwrap(), None);
        assert!(evaluate_text("-1W", 1030).is_err());
        assert!(evaluate_text("2K+1D", 1030).is_err());
    }

    // The weekday word is read and written as one word: French writes `JS`, not the letters of W and D in that order.
    #[test]
    fn every_language_reads_back_the_letters_it_writes() {
        for own in &LANGUAGES {
            for english in ["1D", "1W", "1M", "1Q", "1Y", "CD", "-CW", "CQ+1Q", "WD1"] {
                let shown = own.own_text(english).unwrap();
                assert_eq!(own.english_text(&shown).as_deref(), Some(english), "{}", own.language);
            }
        }
        assert_eq!(letters(1036).unwrap().own_text("WD1").as_deref(), Some("JS1"));
        assert_eq!(letters(1053).unwrap().own_text("WD1").as_deref(), Some("VD1"));
    }

    // corpus:"LT GL Date Formula"/CalcDate_Units_German1031 pins `1D` under 1031 only for a Text formula with a base date (corpus:"LT GL Date Formula"/TryCalcDate).
    #[test]
    fn the_language_answer_needs_a_text_formula_with_a_base_date() {
        let calc = |formula: &str, language: i32, unit_error: bool, text_with_base: bool| {
            let mut ctx = TestCtx::default();
            ctx.language = Some(language);
            calcdate_text(
                formula,
                &ctx,
                unit_error,
                text_with_base.then_some(&Value::Date(738_000, false)),
            )
        };
        assert!(matches!(calc("1D", 1031, false, true), Some(Err(Signal::Error(_)))));
        assert!(matches!(
            calc("1D", 1031, false, false),
            Some(Err(Signal::Unsupported(_)))
        ));
        assert!(matches!(
            calc("<1U>", 1030, true, false),
            Some(Err(Signal::Unsupported(_)))
        ));
        // Out of scope: a formula without a letter keeps main's reading.
        assert!(calc("-1", 1031, false, false).is_none());
    }
}

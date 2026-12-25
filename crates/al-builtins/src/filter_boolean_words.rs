//! The words a Boolean filter accepts in the session language (al-runner issue 7195).
//!
//! `SetFilter` on a Boolean field takes the session language's words for true and false, the words `true`, `false`, `1` and
//! `0`, in any case (corpus:"LT WF3 Bool Filter", the same on the three supported majors):
//! - English (1033): `Yes`/`No` (also record/TestFilterTextBooleanFindContracts.al:103);
//! - German (1031): `Ja`/`Nein`; the English `Yes` and `no` are refused (:164-174 WF3_Words_German);
//! - French (1036): `Oui`/`Non`, and `no` too; `Yes`, `Ja` and `Nein` are refused (:184-194 WF3_Words_French).
//!
//! Any other language is not pinned and is refused by the parser; under Danish, Norwegian and Swedish (1030, 1044, 1053) al-vm
//! answers the whole texts [`measured_filter_text`] lists. `Evaluate` into a Boolean reads its words here too
//! ([`evaluate_boolean_word`]).

/// The words of the session language for true and false, besides `true`, `false`, `1` and `0` (lower case).
fn language_words(language: Option<i32>) -> Option<(&'static [&'static str], &'static [&'static str])> {
    Some(match language {
        None | Some(1033) => (&["yes", "true", "1"], &["no", "false", "0"]),
        Some(1031) => (&["ja", "true", "1"], &["nein", "false", "0"]),
        Some(1036) => (&["oui", "true", "1"], &["non", "no", "false", "0"]),
        _ => return None,
    })
}

/// `Some(value)` for an accepted word, `None` for a word the language does not accept, `Err` for a language not pinned.
pub(crate) fn boolean_filter_word(language: Option<i32>, text: &str) -> Result<Option<bool>, String> {
    let word = text.to_lowercase();
    let Some((yes, no)) = language_words(language) else {
        return Err(format!(
            "a Boolean filter value under GlobalLanguage {} (the words of that language are not pinned)",
            language.unwrap_or(1033)
        ));
    };
    Ok(if yes.contains(&word.as_str()) {
        Some(true)
    } else if no.contains(&word.as_str()) {
        Some(false)
    } else {
        None
    })
}

/// Whether BC reads `text`, one of [`EVALUATE_TEXTS`] or [`FILTER_TEXTS`], as a Boolean under GlobalLanguage 1030, 1031, 1036, 1044
/// or 1053: the language's own words, `true`, `1`, `False` and `0`, and two texts that are no word of the language, `No` under 1036
/// and `Nei` under 1031 (corpus:"LT GL Boolean Words", corpus:"LT GL Filter Language" BoolFilter_*). Not a rule for other texts.
fn measured_value(language: i32, text: &str) -> Option<bool> {
    let (yes, no): (&[&str], &[&str]) = match language {
        1030 | 1053 => (&["Ja", "ja", "JA"], &["Nej"]),
        1031 => (&["Ja", "ja", "JA"], &["Nein", "Nei"]),
        1036 => (&["Oui"], &["Non", "No"]),
        1044 => (&["Ja", "ja", "JA"], &["Nei"]),
        _ => return None,
    };
    if matches!(text, "true" | "1") || yes.contains(&text) {
        Some(true)
    } else if matches!(text, "False" | "0") || no.contains(&text) {
        Some(false)
    } else {
        None
    }
}

/// The filter texts measured under 1030, 1044 and 1053 (corpus:"LT GL Filter Language"/BooleanWords,
/// corpus:"LT GL Filter Language"/BooleanForeignWords); `Ja|Nej` is measured there too.
const FILTER_TEXTS: [&str; 12] = [
    "Ja", "ja", "Nej", "Nei", "true", "False", "1", "0", "Yes", "No", "Oui", "Sand",
];

/// What a Boolean filter makes of a whole text as written.
#[derive(Debug, PartialEq)]
pub enum FilterText {
    /// The rows with one of these values.
    Values(Vec<bool>),
    /// The language does not accept this word of the text.
    Rejected(&'static str),
}

/// The whole Boolean filter texts under 1030, 1044 and 1053, as written (corpus:"LT GL Filter Language"/BoolFilter_Words_Danish1030,
/// BoolFilter_Words_Norwegian1044, BoolFilter_Words_Swedish1053 and the BoolFilter_ForeignWords_* tests); `None` for every other
/// text and language. The parser does not read them ([`boolean_filter_word`] refuses these languages): only al-vm's
/// `measured_boolean_filter`, which knows the caller and the arguments, does.
pub fn measured_filter_text(language: i32, text: &str) -> Option<FilterText> {
    if !matches!(language, 1030 | 1044 | 1053) {
        return None;
    }
    if text == "Ja|Nej" {
        return Some(match measured_value(language, "Nej") {
            Some(no) => FilterText::Values(vec![true, no]),
            None => FilterText::Rejected("Nej"),
        });
    }
    let word = FILTER_TEXTS.into_iter().find(|w| *w == text)?;
    Some(measured_value(language, word).map_or(FilterText::Rejected(word), |b| FilterText::Values(vec![b])))
}

/// What `Evaluate` into a Boolean makes of a text under a language other than English.
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) enum EvaluateWord {
    Value(bool),
    Rejected,
    /// A text no corpus case pins in that language.
    NotPinned,
}

/// The call of an `Evaluate` into a Boolean, as far as the measured texts depend on it.
#[derive(Clone, Copy)]
pub(crate) struct EvaluateCall {
    /// The call's result is used.
    pub ret_used: bool,
    /// Two arguments, the text a Text value, the target a Boolean of the routine's `var` section or a `var` parameter
    /// (`System.EvaluateBooleanVariable#1`): the calls of corpus:"LT GL Boolean Words"/TryEvaluate and
    /// corpus:"LT GL Boolean Words"/TryEvaluateRaise (a `var` parameter) and of corpus:"LT EL Evaluate Language"/Words (a local).
    pub measured: bool,
}

/// The words corpus:"LT GL Boolean Words"/Run evaluates.
const EVALUATE_TEXTS: [&str; 17] = [
    "Ja", "ja", "JA", "Nej", "Nei", "Nein", "Yes", "No", "yes", "Oui", "Non", "Sand", "Falsk", "true", "False", "1",
    "0",
];

/// The languages corpus:"LT GL Boolean Words" measures, besides English.
fn measured_language(language: i32) -> bool {
    matches!(language, 1030 | 1031 | 1036 | 1044 | 1053)
}

/// The answer corpus:"LT GL Boolean Words" pins for `text` as written, `None` where it pins none. Under 1030, 1031 and 1036 the
/// words are read alike with the result used and as a statement (corpus:"LT EL Evaluate Language" EL_Words_* and EL_Errors_* for
/// `Yes`, `Ja` and `Oui`), where a rejected one raises the error corpus:"LT GL Boolean Words"/TryEvaluateRaise pins for `Maybe`.
/// Under 1044 and 1053 `Maybe` is the only text measured as a statement. How the error writes the empty text is not measured.
fn measured_evaluate(language: i32, text: &str, call: EvaluateCall) -> Option<EvaluateWord> {
    let listed = match text {
        "" => call.ret_used,
        "Maybe" => !call.ret_used,
        _ => (call.ret_used || !matches!(language, 1044 | 1053)) && EVALUATE_TEXTS.contains(&text),
    };
    (call.measured && measured_language(language) && listed)
        .then(|| measured_value(language, text).map_or(EvaluateWord::Rejected, EvaluateWord::Value))
}

/// Whether the statement `Evaluate(B, text)` raises the error of the language ([`measured_evaluate`]).
pub(crate) fn measured_statement_error(language: i32, text: &str, call: EvaluateCall) -> bool {
    !call.ret_used && measured_evaluate(language, text, call) == Some(EvaluateWord::Rejected)
}

/// `Evaluate(Boolean, Text)` in the measured call as [`measured_evaluate`] answers it. Any other call and text under
/// GlobalLanguage 1030, 1031, 1036, 1043 or 2067 (`None` for another language), with blanks
/// around the text dropped and any case; 1044 and 1053 only as measured, with the result used
/// ([`norwegian_swedish_word`]) (corpus:"LT EL Evaluate Language" EL_Words_*, EL_Errors_*, the same on the
/// three supported majors). The language's own words are `Ja`/`Nein` (1031), `Oui`/`Non` and `No` (1036), `Ja`/`Nej` (1030)
/// and `Ja`/`Nee` (1043, 2067); `true`, `false`, `1`, `0` and `N` (false) read in all of them. `Y`, `Yes`, and the words of
/// the other languages are rejected, except `No`, which French reads as false. Texts outside that list are not pinned,
/// except the German ones corpus:"LT WC Unpinned Singles"/WC_Evaluate_Boolean_German, corpus:"LT WC Unpinned Singles"/WC_Evaluate_RecordId_OptionKey pins (`vielleicht`, `Wahr`, `Falsch`, `x`).
pub(crate) fn evaluate_boolean_word(language: i32, text: &str, call: EvaluateCall) -> Option<EvaluateWord> {
    if let Some(answer) = measured_evaluate(language, text, call) {
        return Some(answer);
    }
    if matches!(language, 1044 | 1053) {
        // The statement form of every text but `Maybe` is not measured. The English words refuse, as the form with the result used
        // rejects them; every other text keeps the English reading, and its error under these languages refuses (evaluate.rs).
        if !call.ret_used {
            let word = text.trim();
            let english = word.eq_ignore_ascii_case("yes") || word.eq_ignore_ascii_case("no");
            return english.then_some(EvaluateWord::NotPinned);
        }
        return Some(norwegian_swedish_word(language, text));
    }
    let (yes, no): (&[&str], &[&str]) = match language {
        1031 => (&["ja"], &["nein"]),
        1036 => (&["oui"], &["non", "no"]),
        1030 => (&["ja"], &["nej"]),
        1043 | 2067 => (&["ja"], &["nee"]),
        _ => return None,
    };
    let word = text.trim_matches(' ').to_lowercase();
    let w = word.as_str();
    Some(if matches!(w, "true" | "1") || yes.contains(&w) {
        EvaluateWord::Value(true)
    } else if matches!(w, "false" | "0" | "n") || no.contains(&w) {
        EvaluateWord::Value(false)
    } else if matches!(w, "yes" | "no" | "y" | "ja" | "nee" | "nein" | "nej" | "oui" | "non")
        // The empty text and a blank in German (corpus:"LT FM Eval Boolean"/Evaluate_Boolean_de_1, corpus PR 1256).
        || (language == 1031 && w.is_empty())
        || (language == 1031 && matches!(w, "vielleicht" | "wahr" | "falsch" | "x"))
    {
        EvaluateWord::Rejected
    } else {
        EvaluateWord::NotPinned
    })
}

/// `Evaluate(Boolean, Text)` under 1044 and 1053 with the result used, into another target than the measured one: `Ja`, `true`, `1`,
/// `False`, `Yes` and the language's own `Nei` (1044) or `Nej` (1053) read as in the measured call. Every other text is not
/// answered here.
fn norwegian_swedish_word(language: i32, w: &str) -> EvaluateWord {
    match (w, measured_value(language, w)) {
        ("Ja" | "true" | "1" | "False" | "Nei" | "Nej", Some(b)) => EvaluateWord::Value(b),
        ("Yes", _) => EvaluateWord::Rejected,
        _ => EvaluateWord::NotPinned,
    }
}

#[cfg(test)]
mod tests {
    use super::boolean_filter_word as w;

    #[test]
    fn english_words() {
        assert_eq!(w(Some(1033), "Yes"), Ok(Some(true)));
        assert_eq!(w(Some(1033), "no"), Ok(Some(false)));
        assert_eq!(w(Some(1033), "Ja"), Ok(None));
    }

    #[test]
    fn german_words() {
        assert_eq!(w(Some(1031), "ja"), Ok(Some(true)));
        assert_eq!(w(Some(1031), "Nein"), Ok(Some(false)));
        assert_eq!(w(Some(1031), "False"), Ok(Some(false)));
        assert_eq!(w(Some(1031), "Yes"), Ok(None));
        assert_eq!(w(Some(1031), "no"), Ok(None));
    }

    #[test]
    fn french_words() {
        assert_eq!(w(Some(1036), "Oui"), Ok(Some(true)));
        assert_eq!(w(Some(1036), "no"), Ok(Some(false)));
        assert_eq!(w(Some(1036), "Yes"), Ok(None));
        assert_eq!(w(Some(1036), "Nein"), Ok(None));
    }

    #[test]
    fn other_languages_are_refused() {
        assert!(w(Some(1043), "Ja").is_err());
    }

    // Only the whole texts the corpus measures, as written; the parser reads no word under these languages.
    #[test]
    fn filter_texts_as_measured() {
        use super::{FilterText, measured_filter_text as f};
        let values = |v: &[bool]| Some(FilterText::Values(v.to_vec()));
        assert_eq!(f(1030, "ja"), values(&[true]));
        assert_eq!(f(1044, "Nei"), values(&[false]));
        assert_eq!(f(1053, "Ja|Nej"), values(&[true, false]));
        assert_eq!(f(1044, "Ja|Nej"), Some(FilterText::Rejected("Nej")));
        assert_eq!(f(1053, "Nei"), Some(FilterText::Rejected("Nei")));
        for other in ["JA", "nej", " Ja", "Nej|Ja", "Ja|Nei", "<>Nej", "TRUE", "Maybe", ""] {
            for language in [1030, 1044, 1053] {
                assert_eq!(f(language, other), None, "{language} {other}");
            }
        }
        for language in [1031, 1033, 1036, 1043] {
            assert_eq!(f(language, "Ja"), None);
        }
        assert!(w(Some(1030), "Ja").is_err());
    }

    use super::EvaluateWord::*;

    fn e(language: i32, text: &str) -> Option<super::EvaluateWord> {
        call(language, text, true, false)
    }

    fn call(language: i32, text: &str, ret_used: bool, measured: bool) -> Option<super::EvaluateWord> {
        super::evaluate_boolean_word(language, text, super::EvaluateCall { ret_used, measured })
    }

    // The new texts are answered in the measured call only; `Maybe` only as a statement, the empty text only with the result used.
    #[test]
    fn evaluate_texts_need_the_measured_call() {
        for (language, text, answer) in [
            (1031, "Nei", Value(false)),
            (1030, "Nei", Rejected),
            (1036, "Falsk", Rejected),
            (1044, "JA", Value(true)),
            (1053, "0", Value(false)),
        ] {
            assert_eq!(call(language, text, true, true), Some(answer), "{language} {text}");
            if !matches!(language, 1044 | 1053) {
                assert_eq!(call(language, text, false, true), Some(answer), "{language} {text}");
            }
            assert_eq!(call(language, text, true, false), Some(NotPinned), "{language} {text}");
        }
        for language in [1030, 1031, 1036, 1044, 1053] {
            assert_eq!(call(language, "Maybe", false, true), Some(Rejected));
            assert_eq!(call(language, "Maybe", true, true), Some(NotPinned));
            assert_eq!(call(language, "", true, true), Some(Rejected));
            assert_eq!(call(language, "nei", true, true), Some(NotPinned));
        }
        assert_eq!(call(1036, "", false, true), Some(NotPinned));
        assert_eq!(call(1044, "", false, true), None);
        assert_eq!(call(1043, "Nei", true, true), Some(NotPinned));
        assert_eq!(call(1033, "Nei", true, true), None);
    }

    // Under 1044 and 1053 an English word is no word of the language: the statement form, which is not measured for it, refuses
    // instead of reading it as English. Every other text but `Maybe` keeps the English reading.
    #[test]
    fn english_words_as_a_statement_under_norwegian_and_swedish() {
        for language in [1044, 1053] {
            for measured in [true, false] {
                for text in ["No", "yes", "Yes", "NO"] {
                    assert_eq!(
                        call(language, text, false, measured),
                        Some(NotPinned),
                        "{language} {text}"
                    );
                }
                for text in ["Ja", "Nei", "Nej", "true", "0"] {
                    assert_eq!(call(language, text, false, measured), None, "{language} {text}");
                }
            }
        }
    }

    #[test]
    fn evaluate_words_by_language() {
        assert_eq!(e(2067, " ja "), Some(Value(true)));
        assert_eq!(e(2067, "Nee"), Some(Value(false)));
        assert_eq!(e(2067, "Nein"), Some(Rejected));
        assert_eq!(e(1031, "N"), Some(Value(false)));
        assert_eq!(e(1031, "No"), Some(Rejected));
        assert_eq!(e(1036, "No"), Some(Value(false)));
        assert_eq!(e(1036, "Yes"), Some(Rejected));
        assert_eq!(e(1030, "Nej"), Some(Value(false)));
        assert_eq!(e(1030, "Y"), Some(Rejected));
        assert_eq!(e(1030, "t"), Some(NotPinned));
        assert_eq!(e(1033, "Yes"), None);
    }
}

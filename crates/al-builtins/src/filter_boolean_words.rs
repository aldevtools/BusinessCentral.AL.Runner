//! The words a Boolean filter accepts in the session language (al-runner issue 7195).
//!
//! `SetFilter` on a Boolean field takes the session language's words for true and false, the words `true`, `false`, `1` and
//! `0`, in any case (corpus:"LT WF3 Bool Filter", the same on the three supported majors):
//! - English (1033): `Yes`/`No` (also record/TestFilterTextBooleanFindContracts.al:103);
//! - German (1031): `Ja`/`Nein`; the English `Yes` and `no` are refused (:164-174 WF3_Words_German);
//! - French (1036): `Oui`/`Non`, and `no` too; `Yes`, `Ja` and `Nein` are refused (:184-194 WF3_Words_French).
//!
//! Any other language is not pinned and is refused by the parser; under Danish (1030) al-vm answers the whole texts
//! [`danish_filter_text`] lists.

/// The words of the session language for true and false, besides `true`, `false`, `1` and `0` (lower case).
fn language_words(language: Option<i32>) -> Option<(&'static [&'static str], &'static [&'static str])> {
    Some(match language {
        None | Some(1033) => (&["yes", "true", "1"], &["no", "false", "0"]),
        Some(1031) => (&["ja", "true", "1"], &["nein", "false", "0"]),
        Some(1036) => (&["oui", "true", "1"], &["non", "no", "false", "0"]),
        _ => return None,
    })
}

/// Whether the corpus pins the words of `language` for a Boolean filter.
pub fn words_pinned(language: Option<i32>) -> bool {
    language_words(language).is_some()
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

/// The whole Boolean filter texts under 1030, as written (corpus:"LT GL Filter Language"/BoolFilter_Words_Danish1030, corpus:"LT GL Filter Language"/BoolFilter_ForeignWords_Danish1030):
/// `Some(Some(value))` for `Ja` (true) and `Nej` (false), `Some(None)` for `Yes`, which the
/// language does not accept, `None` for every other text. The parser does not read them ([`boolean_filter_word`] refuses 1030):
/// only al-vm's `danish_boolean_filter`, which knows the caller and the arguments, does.
pub fn danish_filter_text(text: &str) -> Option<Option<bool>> {
    match text {
        "Ja" => Some(Some(true)),
        "Nej" => Some(Some(false)),
        "Yes" => Some(None),
        _ => None,
    }
}

/// What `Evaluate` into a Boolean makes of a text under a language other than English.
#[derive(Debug, PartialEq)]
pub(crate) enum EvaluateWord {
    Value(bool),
    Rejected,
    /// A text no corpus case pins in that language.
    NotPinned,
}

/// `Evaluate(Boolean, Text)` under GlobalLanguage 1030, 1031, 1036, 1043 or 2067 (`None` for another language), with blanks
/// around the text dropped and any case; 1044 and 1053 only as measured, with the result used (`ret_used`,
/// [`norwegian_swedish_word`]) (corpus:"LT EL Evaluate Language" EL_Words_*, EL_Errors_*, the same on the
/// three supported majors). The language's own words are `Ja`/`Nein` (1031), `Oui`/`Non` and `No` (1036), `Ja`/`Nej` (1030)
/// and `Ja`/`Nee` (1043, 2067); `true`, `false`, `1`, `0` and `N` (false) read in all of them. `Y`, `Yes`, and the words of
/// the other languages are rejected, except `No`, which French reads as false. Texts outside that list are not pinned,
/// except the German ones corpus:"LT WC Unpinned Singles"/WC_Evaluate_Boolean_German, corpus:"LT WC Unpinned Singles"/WC_Evaluate_RecordId_OptionKey pins (`vielleicht`, `Wahr`, `Falsch`, `x`).
pub(crate) fn evaluate_boolean_word(language: i32, text: &str, ret_used: bool) -> Option<EvaluateWord> {
    if matches!(language, 1044 | 1053) {
        // The statement form is not measured: `Yes`, which the measured form rejects, refuses; every other text keeps the English
        // reading, and its error under these languages refuses (evaluate.rs).
        if !ret_used {
            return (text == "Yes").then_some(EvaluateWord::NotPinned);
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

/// `Evaluate(Boolean, Text)` under 1044 and 1053 with the result used, the texts as written
/// (corpus:"LT GL Boolean Words"/TryEvaluate of the words at corpus:"LT GL Boolean Words"/Run, asserted at corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Norwegian1044 for 1044 and corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Swedish1053
/// for 1053): `Ja`, `true` and `1` are true, `False` and the language's own `Nei` (1044) or `Nej` (1053) false, `Yes` is
/// rejected. Every other text, another case and a blank around the word, is not answered here.
fn norwegian_swedish_word(language: i32, w: &str) -> EvaluateWord {
    let no = if language == 1044 { "Nei" } else { "Nej" };
    if matches!(w, "Ja" | "true" | "1") {
        EvaluateWord::Value(true)
    } else if w == "False" || w == no {
        EvaluateWord::Value(false)
    } else if w == "Yes" {
        EvaluateWord::Rejected
    } else {
        EvaluateWord::NotPinned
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

    // Only the whole texts Ja, Nej and Yes as written are answered (corpus:"LT GL Filter Language"/BoolFilter_Words_Danish1030, corpus:"LT GL Filter Language"/BoolFilter_ForeignWords_Danish1030); the parser
    // reads no word under 1030.
    #[test]
    fn danish_texts_as_measured() {
        use super::danish_filter_text as d;
        assert_eq!(d("Ja"), Some(Some(true)));
        assert_eq!(d("Nej"), Some(Some(false)));
        assert_eq!(d("Yes"), Some(None));
        for other in ["JA", "nej", " Ja", "Ja|Nej", "true", "No"] {
            assert_eq!(d(other), None, "{other}");
        }
        assert!(w(Some(1030), "Ja").is_err());
    }

    use super::EvaluateWord::*;

    fn e(language: i32, text: &str) -> Option<super::EvaluateWord> {
        super::evaluate_boolean_word(language, text, true)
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

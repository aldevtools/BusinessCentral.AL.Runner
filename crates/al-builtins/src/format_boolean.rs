//! `Format` of a Boolean in the standard formats 0, 1, 2 and 9 and the global language.

use crate::format::FormatFail;

/// Format 2 is `1` / `0`, format 9 `true` / `false`; the others the words of the global language: English `Yes` / `No`; German
/// after GlobalLanguage(1031) `Ja` / `Nein` (misc/lt-probes-needed-3/PnC*: Identity_GlobalLanguage_SetsAndRestores `set_ok = Ja`,
/// ObjectId_WithAnotherGlobalLanguage `set 1031 ok = Ja`, P142_Date_Language); French after GlobalLanguage(1036) `Oui` / `Non`
/// (corpus:"LT P142 ToText Lang"/P142_Boolean_Language); Danish after GlobalLanguage(1030) `Ja` for true
/// (corpus:"LT Y62 DateFormula Format"/DateFormulaFormat_Std1_Danish_EvaluateBack `da:Ja`), false `Nej`; Dutch (1043, 2067)
/// `Ja` / `Nee` (corpus:"LT EL Evaluate Language" EL_Errors_*). Norwegian and Swedish (1044, 1053) as measured (below); the
/// words of the other languages are English, as before.
pub(crate) fn boolean_text(b: bool, standard: i32, language: i32) -> Result<String, FormatFail> {
    Ok(match (standard, b) {
        (2, true) => "1".into(),
        (2, false) => "0".into(),
        (9, b) => b.to_string(),
        (_, true) if matches!(language, 1031 | 1030 | 1043 | 2067) => "Ja".into(),
        (_, false) if language == 1031 => "Nein".into(),
        // corpus:"LT EL Evaluate Language" EL_Errors_DAN_1030, EL_Errors_NLD_1043, EL_Errors_NLB_2067.
        (_, false) if language == 1030 => "Nej".into(),
        (_, false) if matches!(language, 1043 | 2067) => "Nee".into(),
        // corpus:"LT EL Evaluate Language"/WA_BlankEnum1_ES_1034 WA_BlankEnum1_ES_1034 (`Sí` for true; the word for false is not pinned).
        (_, true) if language == 1034 => "Sí".into(),
        (_, false) if language == 1034 => {
            return Err(FormatFail::Unsupported(
                "Format of false under GlobalLanguage 1034 (only the word for true is pinned)".into(),
            ));
        }
        // Norwegian and Swedish true in standard format 0 is `Ja` (corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Norwegian1044,
        // corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Swedish1053); false and standard format 1 are pinned for the Format call
        // (`format::boolean_call_text`) and for GetFilter ([`own_word`]) only.
        (0, true) if matches!(language, 1044 | 1053) => "Ja".into(),
        (_, _) if matches!(language, 1044 | 1053) => {
            return Err(FormatFail::Unsupported(format!(
                "Format of {b} with standard format {standard} under GlobalLanguage {language} (measured for a Format call and GetFilter)"
            )));
        }
        (_, true) if language == 1036 => "Oui".into(),
        (_, false) if language == 1036 => "Non".into(),
        (_, true) => "Yes".into(),
        (_, false) => "No".into(),
    })
}

/// The word of Norwegian (1044) or Swedish (1053) for `b`, `None` for another language. Only a caller whose shape the corpus
/// measures asks for it; every other one goes through [`boolean_text`].
pub fn own_word(b: bool, language: i32) -> Option<&'static str> {
    match (language, b) {
        (1044 | 1053, true) => Some("Ja"),
        (1044, false) => Some("Nei"),
        (1053, false) => Some("Nej"),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::boolean_text;

    // The shared text keeps refusing a false: only the callers the corpus measures ask for `own_word`.
    #[test]
    fn norwegian_and_swedish_false_is_refused_for_every_other_caller() {
        for language in [1044, 1053] {
            assert!(boolean_text(false, 0, language).is_err());
            assert_eq!(boolean_text(true, 0, language).unwrap(), "Ja");
        }
    }

    // corpus:"LT EL Evaluate Language"/WA_BlankEnum1_ES_1034 WA_BlankEnum1_ES_1034: true is `Sí` under 1034; false is not pinned.
    #[test]
    fn spanish_true_is_si_and_false_is_refused() {
        assert_eq!(boolean_text(true, 0, 1034).unwrap(), "Sí");
        assert!(boolean_text(false, 0, 1034).is_err());
        assert_eq!(boolean_text(true, 9, 1034).unwrap(), "true");
    }
}

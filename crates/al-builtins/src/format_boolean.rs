//! `Format` of a Boolean in the standard formats 0, 1, 2 and 9 and the global language.

use crate::assumptions::{Assumption, assume};
use crate::format::{FormatCtx, FormatFail, region_in_force};

/// [`boolean_text`] in the session of `ctx`: after `CurrReport.Language := 3079` alone, true in standard format 0 is `Ja` (corpus
/// PR 2444 "LT RLN Tests" RLN_AloneRun_*_Language3079, `b=Ja`). False and standard format 1 are not measured: refused, but a
/// report started by Run keeps the English word it had before.
pub(crate) fn boolean_text_in(b: bool, standard: i32, ctx: &dyn FormatCtx) -> Result<String, FormatFail> {
    if ctx.measured_report_language() == Some(3079) && region_in_force(ctx).is_none() && !matches!(standard, 2 | 9) {
        if b && standard == 0 {
            assume(Assumption::ReportLanguageEveryStart);
            return Ok("Ja".into());
        }
        if !ctx.report_by_run() {
            return Err(FormatFail::Unsupported(format!(
                "Format of {b} with standard format {standard} after CurrReport.Language := 3079 (only true in format 0 is measured)"
            )));
        }
    }
    boolean_text(b, standard, ctx.language())
}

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
        // corpus:"LT EL Evaluate Language"/WA_BlankEnum1_ES_1034 WA_BlankEnum1_ES_1034 (`Sí` for true; the word for false is not pinned).
        (_, true) if language == 1034 => "Sí".into(),
        (_, false) if language == 1034 => {
            return Err(FormatFail::Unsupported(
                "Format of false under GlobalLanguage 1034 (only the word for true is pinned)".into(),
            ));
        }
        // Norwegian and Swedish true in standard format 0 is `Ja` (corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Norwegian1044,
        // corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Swedish1053); false and standard format 1 are pinned for the Format call
        // (`format::boolean_call_text`) and for GetFilter only.
        (_, _) if matches!(language, 1044 | 1053) && (standard, b) != (0, true) => {
            return Err(FormatFail::Unsupported(format!(
                "Format of {b} with standard format {standard} under GlobalLanguage {language} (measured for a Format call and GetFilter)"
            )));
        }
        (_, b) => own_word(b, language).unwrap_or(if b { "Yes" } else { "No" }).into(),
    })
}

/// The words of a language for true and false: the one table that `Format`, `Evaluate` and the Boolean filters read. German,
/// French, Dutch and Danish as cited at [`boolean_text`] (Danish and Dutch false: corpus:"LT EL Evaluate Language"
/// EL_Errors_DAN_1030, EL_Errors_NLD_1043, EL_Errors_NLB_2067); Norwegian and Swedish
/// corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Norwegian1044, corpus:"LT GL Boolean Words"/Boolean_FormatEvaluate_Swedish1053.
pub(crate) fn own_words(language: i32) -> Option<(&'static str, &'static str)> {
    Some(match language {
        1030 | 1053 => ("Ja", "Nej"),
        1031 => ("Ja", "Nein"),
        1036 => ("Oui", "Non"),
        1043 | 2067 => ("Ja", "Nee"),
        1044 => ("Ja", "Nei"),
        _ => return None,
    })
}

/// The word of [`own_words`] for `b`. Under 1044 and 1053 only a caller whose shape the corpus measures asks for the word of
/// false; every other one goes through [`boolean_text`].
pub(crate) fn own_word(b: bool, language: i32) -> Option<&'static str> {
    own_words(language).map(|(yes, no)| if b { yes } else { no })
}

/// The word `Format` writes in a report document (`format::in_document`): also the words of 2060, 4108 and 2055, which are
/// measured there only (assumption `report-document-culture-pairs`, corpus PR 3087). `Evaluate`, the filters and
/// GlobalLanguage read [`own_words`], which does not have them.
pub(crate) fn document_word(b: bool, language: i32) -> Option<&'static str> {
    let words_of = match language {
        2060 | 4108 => 1036,
        2055 => 1031,
        other => other,
    };
    own_word(b, words_of)
}

#[cfg(test)]
mod tests {
    use super::{boolean_text, boolean_text_in};

    // corpus PR 2444 "LT RLN Tests" RLN_AloneRun_*_Language3079 measures true in format 0 only.
    #[test]
    fn true_after_report_language_3079_is_ja_and_false_is_refused_except_under_run() {
        struct Report {
            by_run: bool,
        }
        impl crate::format::FormatCtx for Report {
            fn enum_name(&self, _: u32, _: i32) -> String {
                unreachable!()
            }
            fn language(&self) -> i32 {
                3079
            }
            fn measured_report_language(&self) -> Option<i32> {
                Some(3079)
            }
            fn report_by_run(&self) -> bool {
                self.by_run
            }
        }
        for by_run in [false, true] {
            let ctx = Report { by_run };
            assert_eq!(boolean_text_in(true, 0, &ctx).unwrap(), "Ja");
            assert_eq!(boolean_text_in(false, 9, &ctx).unwrap(), "false");
            assert_eq!(boolean_text_in(false, 0, &ctx).is_ok(), by_run);
            assert_eq!(boolean_text_in(true, 1, &ctx).is_ok(), by_run);
        }
    }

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

//! `Evaluate` of a blank text into an Option field that declares an OptionCaption or OptionCaptionML: which member it names.

use super::unsupported;
use crate::native::Signal;

/// How the call names the field, and where its captions come from.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum CaptionSource {
    /// The field named directly, with a plain OptionCaption.
    Plain,
    /// The field named directly, with an OptionCaptionML.
    Ml,
    /// A FieldRef on a field with a plain OptionCaption.
    FieldRef,
}

/// The facts of the call that the blank-text shapes read.
pub(super) struct BlankCall<'a> {
    /// The text as given, before blanks were trimmed.
    pub text: &'a str,
    pub source: CaptionSource,
    /// The result of `Evaluate` is used.
    pub ret_used: bool,
    /// GlobalLanguage.
    pub language: i32,
    /// The format number.
    pub number: i32,
}

/// A member that a blank text does not name although its name or its caption is blank.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Unnamed {
    /// Named `""`, with the caption `''`.
    NoNameNoCaption,
    /// Named `""`, with a caption that is not blank.
    NoName,
    /// With a name that is not blank and the caption `''`.
    NoCaption,
}

/// A blank text (its trimmed form is empty) into an Option field with captions `captions` and members `names`: the position of
/// the member it names, `None` when it names none (the text is rejected).
/// The members with a blank name or a blank caption decide:
/// - none: rejected (corpus:"LT P131 Eval Opt"/P131_EvaluateOption_FieldCaptionsDifferentWords, a field without a blank member rejects `''`);
/// - the first of them named `" "` with the caption `' '`: that member (corpus:"LT P131 Eval Opt"/P131_EvaluateOption_FieldWithCaptions, `''` and `' '`;
///   OptionEvaluateCaptions.al:192 BlanksAndPrefixes, a TAB alone);
/// - under GlobalLanguage 1033, with format number 0, for the texts `''`, `' '`, `'  '` and a TAB with the result used and `''` as a
///   statement, into a field named directly with a plain OptionCaption: one such member, which [`names_it`] says is named, is named; members
///   that are not named, alone or together as [`rejection_measured`] lists, reject the text, as a statement with the error that
///   lists [`error_options`];
/// - a first member with a name that is not blank and the caption `' '`, the only such member, under GlobalLanguage 1033, 1034 and
///   2067 with the result used, into a field named directly with a plain OptionCaption ([`first_member_measured`]): that member;
/// - the same rejection for members of the kind [`Unnamed::NoNameNoCaption`] of a field with an OptionCaptionML
///   (corpus:"LT OBC Evaluate More"/OBC_More_ReporterCaptionML), and through a FieldRef with the result used
///   (corpus:"LT OBC Evaluate More"/OBC_More_ReporterFieldRef).
///
/// Every other shape refuses.
pub(super) fn blank_text(names: &[String], captions: &[&str], call: &BlankCall) -> Result<Option<usize>, Signal> {
    // One caption per member: the lowering passes no captions otherwise (al-sema `lower/stmt.rs` `option_field_captions`), a
    // FieldRef refuses such a field first, and OptionCaptionML is counted by `evaluate::option_field`.
    debug_assert_eq!(captions.len(), names.len());
    let blank: Vec<usize> = (0..names.len())
        .filter(|&i| names[i].trim().is_empty() || captions[i].trim().is_empty())
        .collect();
    let Some(&first) = blank.first() else {
        return Ok(None);
    };
    if names[first] == " " && captions[first] == " " {
        return Ok(Some(first));
    }
    if blank == [0] && !names[0].trim().is_empty() && captions[0] == " " && first_member_measured(call) {
        return Ok(Some(0));
    }
    let statement_measured = call.source != CaptionSource::FieldRef && call.text.is_empty();
    let measured_call = call.language == 1033
        && call.number == 0
        && matches!(call.text, "" | " " | "  " | "\t")
        && (call.ret_used || statement_measured);
    if measured_call {
        if call.source == CaptionSource::Plain && blank.len() == 1 && names_it(&names[first], captions[first]) {
            return Ok(Some(first));
        }
        let unnamed: Option<Vec<Unnamed>> = blank.iter().map(|&i| unnamed(&names[i], captions[i])).collect();
        if unnamed.is_some_and(|kinds| rejection_measured(kinds, call.source)) {
            if call.ret_used {
                return Ok(None);
            }
            return crate::native::raise(
                format!(
                    "'{}' is not an option. The existing options are: {}",
                    call.text,
                    error_options(names, captions)
                ),
                "InvalidOptionString",
            );
        }
    }
    unsupported(
        "Evaluate of a blank text into an Option field with this mix of blank member names and captions (not pinned)",
    )
}

/// The calls measured for a field whose first member, named `None` with the caption `' '`, is the only one with a blank caption: the
/// texts `''`, `' '` and `'  '` without a format number, and `' '` with format number 9 (corpus:"LT NB Evaluate"/NB_Option_ES_1034,
/// corpus:"LT NB Evaluate"/NB_Option_NLB_2067, corpus:"LT NB Evaluate"/NB_Option_ENU_1033).
fn first_member_measured(call: &BlankCall) -> bool {
    call.source == CaptionSource::Plain
        && call.ret_used
        && matches!(call.language, 1033 | 1034 | 2067)
        && matches!((call.number, call.text), (0, "" | " " | "  ") | (9, " "))
}

/// Whether a blank text is measured as rejected by a field whose blank members are `kinds`, in member order. Into a field named
/// directly with a plain OptionCaption, members of one kind (corpus:"LT OBC Evaluate"/OBC_Option_Reporter and
/// corpus:"LT OBC Evaluate"/OBC_Option_FirstEmpty, corpus:"LT OBC Evaluate"/OBC_Option_EmptyNamedCap,
/// corpus:"LT OBC Evaluate"/OBC_Option_NamedEmptyCap) and two mixes, each in the order measured
/// (corpus:"LT OBC Evaluate More"/OBC_More_MixNoneEmpty, corpus:"LT OBC Evaluate More"/OBC_More_MixEmptyNone). With an
/// OptionCaptionML or through a FieldRef, only the members of the reporter's field.
fn rejection_measured(mut kinds: Vec<Unnamed>, source: CaptionSource) -> bool {
    use Unnamed::{NoCaption, NoName, NoNameNoCaption};
    kinds.dedup();
    match source {
        CaptionSource::Plain => {
            matches!(kinds[..], [_] | [NoCaption, NoName] | [NoNameNoCaption, NoCaption])
        }
        CaptionSource::Ml | CaptionSource::FieldRef => kinds == [NoNameNoCaption],
    }
}

/// The options the error of a rejected blank text lists: each member's caption, and its name where the caption is `''`
/// (corpus:"LT OBC Evaluate"/OBC_Option_NamedEmptyCap: `None,A cap,B cap` for `None,A,B` with `',A cap,B cap'`); a member named `""` lists `""`, as
/// the OptionCaption does. [`blank_text`] reaches it only when no caption is blank without being empty; the error of a text that
/// is not blank (`option_field`) lists the same (corpus:"LT OBC Evaluate More"/OBC_More_TextStatements, with a caption `' '` kept).
pub(super) fn error_options(names: &[String], captions: &[&str]) -> String {
    let options: Vec<&str> = names
        .iter()
        .zip(captions)
        .map(|(name, &caption)| if caption.is_empty() { name.as_str() } else { caption })
        .collect();
    options.join(",")
}

/// Whether a blank text names the member with this name and caption, when no other member has a blank name or caption: named
/// `""` with the caption `' '` (corpus:"LT OBC Evaluate"/OBC_Option_EmptySpaceCapMid), named `" "` with the caption `''`
/// (corpus:"LT OBC Evaluate"/OBC_Option_SpaceEmptyCap), or with a name that is not blank and the caption `' '`
/// (corpus:"LT OBC Evaluate"/OBC_Option_NamedSpaceCapMid).
fn names_it(name: &str, caption: &str) -> bool {
    match caption {
        " " => name.is_empty() || !name.trim().is_empty(),
        "" => name == " ",
        _ => false,
    }
}

/// The kind of a member with a blank name or caption that a blank text does not name; `None` for every other pair.
fn unnamed(name: &str, caption: &str) -> Option<Unnamed> {
    match (name, caption) {
        ("", "") => Some(Unnamed::NoNameNoCaption),
        ("", _) if !caption.trim().is_empty() => Some(Unnamed::NoName),
        (_, "") if !name.trim().is_empty() => Some(Unnamed::NoCaption),
        _ => None,
    }
}

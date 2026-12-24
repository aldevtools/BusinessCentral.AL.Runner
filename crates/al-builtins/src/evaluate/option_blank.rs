//! `Evaluate` of a blank text into an Option field that declares an OptionCaption or OptionCaptionML: which member it names.

use super::unsupported;
use crate::assumptions::{Assumption, assume};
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

/// A blank text (its trimmed form is empty) into an Option field with captions `captions` and members `names`: the position of
/// the member it names, `None` when it names none (the text is rejected).
/// The members with a blank name or a blank caption decide:
/// - none: rejected (corpus:"LT P131 Eval Opt"/P131_EvaluateOption_FieldCaptionsDifferentWords, a field without a blank member rejects `''`);
/// - the first of them named `" "` with the caption `' '`: that member (corpus:"LT P131 Eval Opt"/P131_EvaluateOption_FieldWithCaptions, `''` and `' '`;
///   OptionEvaluateCaptions.al:192 BlanksAndPrefixes, a TAB alone). At another place, or with another blank member after it, it runs
///   on the assumption `option-blank-text-blank-captions` in the calls of the next point;
/// - under GlobalLanguage 1033, with format number 0, for the texts `''`, `' '`, `'  '` and a TAB with the result used and `''` as a
///   statement, into a field named directly with a plain OptionCaption: the member [`named_member`] gives; when it gives none, the
///   text is rejected, as a statement with the error that lists [`listed_captions`]. The members [`pinned_members`] lists are
///   pinned, all others run on the assumption `option-blank-text-blank-captions`;
/// - a first member with a name that is not blank and the caption `' '`, the only such member, under GlobalLanguage 1033, 1034 and
///   2067 with the result used, into a field named directly with a plain OptionCaption ([`first_member_measured`]): that member;
/// - the same rejection for the members of the reporter's field with an OptionCaptionML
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
    let statement_measured = call.source != CaptionSource::FieldRef && call.text.is_empty();
    let measured_call = call.language == 1033
        && call.number == 0
        && matches!(call.text, "" | " " | "  " | "\t")
        && (call.ret_used || statement_measured);
    if names[first] == " " && captions[first] == " " {
        // Pinned as the only blank member, in the first place. Other calls keep main's answer.
        if measured_call && call.source == CaptionSource::Plain && blank != [0] {
            assume(Assumption::OptionBlankTextBlankCaptions);
        }
        return Ok(Some(first));
    }
    if blank == [0] && !names[0].trim().is_empty() && captions[0] == " " && first_member_measured(call) {
        return Ok(Some(0));
    }
    let kinds: Option<Vec<(Place, Content, Content)>> = blank
        .iter()
        .map(|&i| {
            Some((
                Place::of(i, names.len()),
                Content::of(&names[i])?,
                Content::of(captions[i])?,
            ))
        })
        .collect();
    let Some(kinds) = kinds.filter(|_| measured_call) else {
        return not_pinned();
    };
    if call.source != CaptionSource::Plain {
        if kinds != REPORTER {
            return not_pinned();
        }
    } else if !pinned_members(&kinds) {
        assume(Assumption::OptionBlankTextBlankCaptions);
    }
    let named = named_member(names, captions);
    if named.is_some() || call.ret_used {
        return Ok(named);
    }
    crate::native::raise(
        format!(
            "'{}' is not an option. The existing options are: {}",
            call.text,
            error_options(names, captions)
        ),
        "InvalidOptionString",
    )
}

fn not_pinned() -> Result<Option<usize>, Signal> {
    unsupported(
        "Evaluate of a blank text into an Option field with this mix of blank member names and captions (not pinned)",
    )
}

/// The member a blank text names: the first whose listed caption ([`listed_captions`]) is `' '`, or else the first named `" "`
/// (the assumption `option-blank-text-blank-captions`: every kind of blank member at every position, and every pair of kinds).
fn named_member(names: &[String], captions: &[&str]) -> Option<usize> {
    listed_captions(names, captions)
        .position(|caption| caption == " ")
        .or_else(|| names.iter().position(|name| name == " "))
}

/// Where a member stands in its field.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Place {
    First,
    Middle,
    Last,
}

impl Place {
    fn of(position: usize, members: usize) -> Place {
        match position {
            0 => Place::First,
            p if p + 1 == members => Place::Last,
            _ => Place::Middle,
        }
    }
}

/// The name or the caption of a member.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Content {
    Empty,
    Blank,
    Filled,
}

impl Content {
    /// `None` for a text of blanks other than one space, which no test measures.
    fn of(text: &str) -> Option<Content> {
        match text {
            "" => Some(Content::Empty),
            " " => Some(Content::Blank),
            _ if text.trim().is_empty() => None,
            _ => Some(Content::Filled),
        }
    }
}

/// The blank members of the field of al-runner issue 8354, `First,Second,Third,,,Skip` (corpus:"LT OBC Evaluate"/OBC_Option_Reporter).
const REPORTER: [(Place, Content, Content); 2] = [(Place::Middle, Content::Empty, Content::Empty); 2];

/// Whether the pinned corpus holds a field with these blank members (place, name, caption).
fn pinned_members(blank: &[(Place, Content, Content)]) -> bool {
    use Content::{Blank, Empty, Filled};
    use Place::{First, Middle};
    blank == REPORTER
        || matches!(
            blank,
            // corpus:"LT OBC Evaluate"/OBC_Option_FirstEmpty, corpus:"LT OBC Evaluate"/OBC_Option_EmptyNamedCap
            [(First, Empty, Empty | Filled)]
                // corpus:"LT OBC Evaluate"/OBC_Option_SpaceEmptyCap, corpus:"LT OBC Evaluate"/OBC_Option_NamedEmptyCap
                | [(First, Blank | Filled, Empty)]
                // corpus:"LT OBC Evaluate"/OBC_Option_EmptySpaceCapMid, corpus:"LT OBC Evaluate"/OBC_Option_NamedSpaceCapMid
                | [(Middle, Empty | Filled, Blank)]
                // corpus:"LT OBC Evaluate More"/OBC_More_MixNoneEmpty
                | [(First, Filled, Empty), (Middle, Empty, Filled)]
                // corpus:"LT OBC Evaluate More"/OBC_More_MixEmptyNone
                | [(First, Empty, Empty), (Middle, Filled, Empty)]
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

/// The options the error of a rejected blank text lists: each member's caption, and its name where the caption is `''`
/// (corpus:"LT OBC Evaluate"/OBC_Option_NamedEmptyCap: `None,A cap,B cap` for `None,A,B` with `',A cap,B cap'`); a member named `""` lists `""`, as
/// the OptionCaption does. [`blank_text`] reaches it only when no caption is blank without being empty; the error of a text that
/// is not blank (`option_field`) lists the same (corpus:"LT OBC Evaluate More"/OBC_More_TextStatements, with a caption `' '` kept).
pub(super) fn error_options(names: &[String], captions: &[&str]) -> String {
    listed_captions(names, captions).collect::<Vec<_>>().join(",")
}

/// The caption of each member, its name where the caption is `''`.
fn listed_captions<'a>(names: &'a [String], captions: &'a [&'a str]) -> impl Iterator<Item = &'a str> {
    names
        .iter()
        .zip(captions)
        .map(|(name, &caption)| if caption.is_empty() { name.as_str() } else { caption })
}

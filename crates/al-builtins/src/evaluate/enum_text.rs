//! `Evaluate` into an Enum.

use super::{Parsed, Place, unsupported};
use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, Signal};
use crate::value::Value;

/// An enum reads an ordinal (also one no member has), a member name in any case or a caption, with format 0 and with format 9
/// (corpus:"Probe Type Forms"/Enum_Evaluate_Forms, BC 27.5; the InitValue of a field reads a name the same way,
/// corpus:"BEI Blank Enum Init Tests"/EvaluateMatchesBlankMemberAndRejectsNonMember). A text that is none of these is rejected. `place`: the target the lowering
/// chose the id for (an Enum variable of the routine's `var` section, an Enum field named directly, or another place).
/// `number`: the format number.
pub(super) fn enum_text(
    c: &mut dyn Ctx,
    id: &u32,
    text: &crate::text::Txt,
    place: Place,
    number: i64,
) -> Result<Parsed, Signal> {
    let Some(members) = c.enum_members(*id) else {
        return unsupported("Evaluate into an Enum without its members");
    };
    // White space around the text is ignored (corpus:"W7 Evaluate Probes"/EvaluateIntoAnEnum_DefaultFormat,
    // ` Second ` gives Second).
    let original = text.clone();
    // NUL alone reads as the empty text (corpus:"LT FM Eval Enum"/Evaluate_Enum_3, corpus PR 1256).
    let text = if text.as_str() == "\0" { "" } else { text.trim() };
    let digits = text.strip_prefix('+').unwrap_or(text);
    let ordinal = (!digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit()))
        .then(|| digits.parse::<i32>().ok())
        .flatten();
    // A sign is allowed before the digits and an ordinal no member has is kept, with format 9 too
    // (corpus:"LT P86 Eval Enum": `+5`, `00`, `11`).
    // The captions a translation file could change in the language in force are refused (ADR-053 step 1).
    if let Some(why) = c.enum_caption_refused(*id, None) {
        return unsupported(why);
    }
    let captions = c.enum_captions(*id);
    // Under a translation file (ADR-053 step 2) a translated caption, a member name and the source caption of a value the
    // file leaves untranslated are accepted; the source caption of a translated value is not
    // (corpus:"LT TA Xliff Tests"/TA_Enum_Format_And_Evaluate: `Vrijgegeven` true|1, `Released` false|0, `Rel` true|1, `Finished` true|2
    // under 1043; al-runner issue 5772 under 2067). The ordinal step: the ordinal of a value reads that
    // value (corpus:"RX Xl Status Ext Tests"/Evaluate_Dutch: `10` true|10 under 1043, an extension value); the step reads no
    // caption and no declaring app, so a base value and an enum no extension extends compose from it. An ordinal no value
    // has, and the error a rejected text raises, are not pinned (ADR-053 P11).
    let mut forced = None;
    let source = c.enum_source_captions(*id);
    let translated_file = source.is_some();
    if let Some(source) = source {
        let translated = captions.iter().find(|(o, n)| {
            !text.is_empty() && n.eq_ignore_ascii_case(text) && source.iter().any(|(so, sn)| so == o && sn != n)
        });
        if let Some((o, _)) = translated {
            forced = Some(*o);
        } else if ordinal.is_some_and(|v| !members.iter().any(|(o, _)| *o == v)) {
            return unsupported(format!(
                "Evaluate of the ordinal `{text}`, which no value has, into an Enum whose captions a translation file changes (not pinned)"
            ));
        }
    }
    let found = forced
        .or(ordinal)
        .or_else(|| {
            members
                .iter()
                // A blank member matches the blank text (corpus:"BEI Blank Enum Init Tests":
                // EvaluateMatchesBlankMemberAndRejectsNonMember).
                // A value named `""` reads the blank text only while no Caption replaces its (empty) name; a value named `" "`
                // reads it with or without a Caption (corpus:"LT OB Enum" EnumBlank_FQCap_Evaluate
                // `ev_empty` No, EnumBlank_QS2Cap_Evaluate `ev_empty` Yes|2).
                .find(|(o, n)| {
                    n.trim().eq_ignore_ascii_case(text)
                        && (!n.is_empty() || !captions.iter().any(|(co, cap)| co == o && !cap.is_empty()))
                })
                .map(|(o, _)| *o)
        })
        .or_else(|| {
            captions
                .iter()
                .find(|(_, n)| !text.is_empty() && n.eq_ignore_ascii_case(text))
                .map(|(o, _)| *o)
        });
    let found = match found {
        None if text.is_empty() => {
            named_blank_caption(c, *id, &members, &captions, &original, translated_file, (place, number))?
        }
        found => found,
    };
    if found.is_none() && translated_file && !c.ret_used() {
        return unsupported(format!(
            "the error of Evaluate of `{text}` into an Enum whose captions a translation file changes (not pinned)"
        ));
    }
    Ok(match found {
        Some(o) => Parsed::Value(Value::Enum(*id, o)),
        None if c.ret_used() => Parsed::Rejected,
        // The error names every member by its caption, in ordinal order, and quotes the text as given.
        None => {
            let options: Vec<String> = members
                .iter()
                .map(|(o, n)| {
                    captions
                        .iter()
                        .find(|(co, _)| co == o)
                        .map_or(n.clone(), |(_, cap)| cap.clone())
                })
                .collect();
            return crate::native::raise(
                format!(
                    "'{original}' is not an option. The existing options are: {}",
                    options.join(",")
                ),
                "InvalidOptionString",
            );
        }
    })
}

/// A blank text that matched no member name: the member with a name and a blank Caption it names, if any. With no such member it
/// names none (corpus:"BEI Blank Enum Init Tests": EvaluateMatchesBlankMemberAndRejectsNonMember). With such members, no
/// member with a blank name, no translation file and every such Caption `' '` or `''`, it names the first of them:
/// on the shapes of [`blank_measured`], and on the wider ones of [`blank_assumed`] on the assumption
/// [`Assumption::EnumBlankTextNamedBlankCaption`]. Every other shape refuses.
fn named_blank_caption(
    c: &dyn Ctx,
    id: u32,
    members: &[(i32, String)],
    captions: &[(i32, String)],
    original: &crate::text::Txt,
    translated_file: bool,
    (place, number): (Place, i64),
) -> Result<Option<i32>, Signal> {
    let caption = |o: i32| captions.iter().find(|(co, _)| *co == o).map(|(_, cap)| cap.as_str());
    let named: Vec<(usize, &str)> = (0..members.len())
        .filter(|&i| !members[i].1.trim().is_empty())
        .filter_map(|i| Some((i, caption(members[i].0)?)))
        .filter(|(_, cap)| cap.trim().is_empty())
        .collect();
    let Some(&(first, _)) = named.first() else {
        return Ok(None);
    };
    let no_blank_name = members.iter().all(|(_, n)| !n.trim().is_empty());
    let measured_captions = named.iter().all(|(_, cap)| matches!(*cap, " " | ""));
    if no_blank_name && measured_captions && !translated_file {
        let call = BlankCall {
            place,
            number,
            captions: named.iter().map(|(_, cap)| *cap).collect(),
            first_member: first == 0,
            ascending: named.windows(2).all(|w| members[w[0].0].0 < members[w[1].0].0),
            extended: c.enum_extended(id),
            language: c.language(),
            text: original.as_str(),
            ret_used: c.ret_used(),
        };
        if blank_measured(&call) {
            return Ok(Some(members[first].0));
        }
        if blank_assumed(&call) {
            assume(Assumption::EnumBlankTextNamedBlankCaption);
            return Ok(Some(members[first].0));
        }
    }
    unsupported("Evaluate of a blank text into an Enum whose member has a name and a blank caption (not pinned)")
}

/// The facts of an `Evaluate` of a blank text into an Enum that [`blank_measured`] and [`blank_assumed`] read.
struct BlankCall<'a> {
    place: Place,
    /// The format number.
    number: i64,
    /// The Captions of the members with a name and a blank Caption, in the order of the program.
    captions: Vec<&'a str>,
    /// The first of these members is the first member of the enum.
    first_member: bool,
    /// The ordinals of these members ascend.
    ascending: bool,
    /// An enumextension of the program extends the enum.
    extended: bool,
    language: i32,
    text: &'a str,
    ret_used: bool,
}

/// Whether the corpus pins that the first member with a name and a blank Caption is named, for an enum that no enumextension
/// extends:
/// - without a format number, under GlobalLanguage 1033, for the texts `''`, `' '`, `'  '` and a TAB with the result used and `''` as a statement, into an Enum
///   variable or an Enum field: one such member with the Caption `''` (corpus:"LT OBC Evaluate"/OBC_Enum_Last,
///   corpus:"LT OBC Evaluate"/OBC_Enum_EmptyMid, corpus:"LT OBC Evaluate"/OBC_Enum_Field) or `' '`
///   (corpus:"LT OBC Evaluate"/OBC_Enum_SpaceMid, corpus:"LT OBC Evaluate More"/OBC_More_EnumFieldSpaceMid), and two of them, `''`
///   before `' '` (corpus:"LT OBC Evaluate"/OBC_Enum_TwoBlank, corpus:"LT OBC Evaluate More"/OBC_More_EnumFieldTwoBlank);
/// - under GlobalLanguage 1033, 1034 and 2067, into an Enum variable whose first member is the only one, for the texts `''`, `' '`
///   and `'  '` with the result used (corpus:"LT NB Evaluate"/NB_Space_ES_1034, corpus:"LT NB Evaluate"/NB_Empty_ES_1034 and
///   the tests beside them), and when its Caption is `' '` for `' '` as a statement and with format number 9 and the result used
///   (corpus:"LT NB Evaluate"/NB_Space_ES_1034, corpus:"LT NB Evaluate"/NB_CaptionML_ES_1034 and the tests beside them).
fn blank_measured(call: &BlankCall) -> bool {
    if call.extended {
        return false;
    }
    let one_or_two = match call.captions[..] {
        ["" | " "] => true,
        ["", " "] => call.ascending,
        _ => false,
    };
    let any_place = one_or_two && call.place != Place::Other && call.language == 1033 && blank_text_measured(call);
    let first_only = call.place == Place::Variable
        && call.captions.len() == 1
        && call.first_member
        && matches!(call.language, 1033 | 1034 | 2067)
        && match (call.number, call.ret_used) {
            (0, true) => matches!(call.text, "" | " " | "  "),
            (0, false) | (9, true) => call.text == " " && call.captions == [" "],
            _ => false,
        };
    any_place || first_only
}

/// The texts measured without a format number under GlobalLanguage 1033 wherever the member stands.
fn blank_text_measured(call: &BlankCall) -> bool {
    call.number == 0 && matches!(call.text, "" | " " | "  " | "\t") && (call.ret_used || call.text.is_empty())
}

/// The shapes beyond [`blank_measured`] that the assumption [`Assumption::EnumBlankTextNamedBlankCaption`] serves: an enum that an
/// enumextension extends, other lists of blank Captions in an Enum variable, and the statement form with the Caption `' '` for the
/// texts `''` and `'  '`.
fn blank_assumed(call: &BlankCall) -> bool {
    let place = call.place == Place::Variable || (call.place == Place::Field && call.captions == [""]);
    let first_only = call.place == Place::Variable
        && call.number == 0
        && call.captions.len() == 1
        && call.first_member
        && matches!(call.language, 1033 | 1034 | 2067)
        && matches!(call.text, "" | " " | "  ")
        && (call.ret_used || call.captions == [" "]);
    (place && call.language == 1033 && blank_text_measured(call)) || first_only
}

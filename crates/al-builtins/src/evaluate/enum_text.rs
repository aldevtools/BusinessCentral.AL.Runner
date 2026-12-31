//! `Evaluate` into an Enum.

use super::{Parsed, Place, unsupported};
use crate::assumptions::{Assumption, HitBits, add_hit_bits, assume, with_marks_apart};
use crate::native::{Ctx, EnumCaptionFile, Signal, unpinned_text_error};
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
    let read = CaptionsRead::of(c, *id)?;
    let found = named_member(text, ordinal, &members, &read.in_force, read.source.as_deref());
    if read.marks != HitBits::EMPTY {
        add_hit_bits(read.marks_of_answer(c, *id, (text, ordinal), &members, found));
    }
    let no_value_has_it = ordinal.is_some_and(|v| found == Some(v) && !members.iter().any(|(o, _)| *o == v));
    if no_value_has_it && read.file.is_some_and(|f| f != EnumCaptionFile::EnUsOnly) {
        if !ordinal_of_no_value_assumed(c, read.file, place, number) {
            return unsupported(format!(
                "Evaluate of the ordinal `{text}`, which no value has, into an Enum whose captions a translation file changes (not pinned)"
            ));
        }
        assume(Assumption::XliffCaptionWithoutUnit);
    }
    // Where only the en-US file changes a caption, a blank text and the error of a rejected text read the source captions, as
    // without the file: no probe measures them there.
    let (captions, translated_file) = match (&read.file, &read.source) {
        (Some(EnumCaptionFile::EnUsOnly), Some(source)) => (source, false),
        (file, _) => (&read.in_force, file.is_some()),
    };
    let found = match found {
        None if text.is_empty() => {
            named_blank_caption(c, *id, &members, captions, &original, translated_file, (place, number))?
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
        // The source caption that an en-US unit replaces: `Evaluate` answers false for it, and a statement whose `Evaluate` answers
        // false raises this code (corpus:"LT FM Eval Enum"/Evaluate_Enum_2 `abc|st`). Under 1031 BC writes the words in German
        // with the captions in force (corpus PR 2733, TlCaptionEvaluate.al:1324); the runner has no German text.
        None if read
            .source
            .as_deref()
            .is_some_and(|source| named_member(text, ordinal, &members, source, None).is_some()) =>
        {
            return Err(Signal::Error(Box::new(unpinned_text_error(
                "InvalidOptionString",
                "corpus PR 2733: the error of Evaluate into an Enum whose captions the en-US file changes",
            ))));
        }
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

/// The captions `Evaluate` compares with, as the translation files leave them.
struct CaptionsRead {
    in_force: Vec<(i32, String)>,
    /// The declared captions, where a translation file changes one.
    source: Option<Vec<(i32, String)>>,
    /// The file that changes them; `Some` where `source` is.
    file: Option<EnumCaptionFile>,
    /// The marks of the read, taken off the run: the caller puts them back on an answer that rests on them.
    marks: HitBits,
}

impl CaptionsRead {
    fn of(c: &dyn Ctx, id: u32) -> Result<Self, Signal> {
        let (read, marks) = with_marks_apart(|| match c.enum_caption_refused(id, None) {
            Some(why) => Err(why),
            None => {
                let source = c.enum_source_captions(id);
                let file = source.is_some().then(|| c.enum_caption_file(id));
                Ok((c.enum_captions(id), source, file))
            }
        });
        match read {
            Ok((in_force, source, file)) => Ok(Self {
                in_force,
                source,
                file,
                marks,
            }),
            Err(why) => {
                add_hit_bits(marks);
                unsupported(why)
            }
        }
    }

    /// The marks that the answer `found` of `Evaluate` rests on. An answer that the en-US file changes keeps every mark of the
    /// read. Every other answer keeps the marks of the files of the language in force; the mark of an irregular file only where
    /// that file decides the caption that gives the answer, or where the text is rejected.
    fn marks_of_answer(
        &self,
        c: &dyn Ctx,
        id: u32,
        (text, ordinal): (&str, Option<i32>),
        members: &[(i32, String)],
        found: Option<i32>,
    ) -> HitBits {
        let source = self.source.as_deref().unwrap_or(&self.in_force);
        let (captions, marks): (Vec<_>, Vec<_>) = source
            .iter()
            .map(|(v, caption)| {
                let (unit, marks) = with_marks_apart(|| c.enum_caption_of_language(id, *v));
                ((*v, unit.unwrap_or_else(|| caption.clone())), marks)
            })
            .unzip();
        if named_member(text, ordinal, members, &captions, Some(source)) != found {
            return self.marks;
        }
        let all = marks.iter().fold(HitBits::EMPTY, |all, m| all | *m);
        let Some(value) = found else {
            return all;
        };
        let without_irregular = all.without(HitBits::EMPTY.with(Assumption::XliffIrregularBody));
        // An ordinal or a member name answers without a caption.
        if named_member(text, ordinal, members, &[], None) == found {
            return without_irregular;
        }
        let own = captions.iter().position(|(v, _)| *v == value).map(|i| marks[i]);
        without_irregular | own.unwrap_or(HitBits::EMPTY)
    }
}

/// The value `text` names. Under a translation file (ADR-053 step 2; `source`: the declared captions) a translated caption, a
/// member name and the source caption of a value the file leaves untranslated are accepted; the source caption of a
/// translated value is not (corpus:"LT TA Xliff Tests"/TA_Enum_Format_And_Evaluate: `Vrijgegeven` true|1, `Released`
/// false|0, `Rel` true|1, `Finished` true|2 under 1043; al-runner issue 5772 under 2067). The ordinal step: the ordinal of a
/// value reads that value (corpus:"RX Xl Status Ext Tests"/Evaluate_Dutch: `10` true|10 under 1043, an extension value); the
/// step reads no caption and no declaring app, so a base value and an enum no extension extends compose from it.
fn named_member(
    text: &str,
    ordinal: Option<i32>,
    members: &[(i32, String)],
    captions: &[(i32, String)],
    source: Option<&[(i32, String)]>,
) -> Option<i32> {
    let captioned = |v: &&(i32, String)| !text.is_empty() && v.1.eq_ignore_ascii_case(text);
    let translated =
        |v: &&(i32, String)| captioned(v) && source.is_some_and(|s| s.iter().any(|(o, n)| *o == v.0 && *n != v.1));
    let member = || {
        members.iter().find(|(o, n)| {
            // A blank member matches the blank text (corpus:"BEI Blank Enum Init Tests":
            // EvaluateMatchesBlankMemberAndRejectsNonMember).
            // A value named `""` reads the blank text only while no Caption replaces its (empty) name; a value named `" "`
            // reads it with or without a Caption (corpus:"LT OB Enum" EnumBlank_FQCap_Evaluate
            // `ev_empty` No, EnumBlank_QS2Cap_Evaluate `ev_empty` Yes|2).
            n.trim().eq_ignore_ascii_case(text)
                && (!n.is_empty() || !captions.iter().any(|(co, cap)| co == o && !cap.is_empty()))
        })
    };
    let value = |v: &(i32, String)| v.0;
    captions
        .iter()
        .find(translated)
        .map(value)
        .or(ordinal)
        .or_else(|| member().map(value))
        .or_else(|| captions.iter().find(captioned).map(value))
}

/// Whether an ordinal no value has is read as it is where the file of the language in force changes a caption (assumption
/// `xliff-caption-without-unit`): under 1031, into an Enum variable, without a format number and with the result used. The
/// error a rejected text raises there is not pinned (ADR-053 P11).
fn ordinal_of_no_value_assumed(c: &dyn Ctx, file: Option<EnumCaptionFile>, place: Place, number: i64) -> bool {
    file == Some(EnumCaptionFile::OfLanguage)
        && c.language() == 1031
        && place == Place::Variable
        && number == 0
        && c.ret_used()
}

/// A blank text that matched no member name: the member with a name and a blank Caption it names, if any. With no such member it
/// names none (corpus:"BEI Blank Enum Init Tests": EvaluateMatchesBlankMemberAndRejectsNonMember). With such members, no
/// member with a blank name, no translation file and every such Caption `' '` or `''`, it names the first of them:
/// on the shapes of [`blank_measured`], and on the wider ones of [`blank_assumed`] and [`blank_any_target`] on the
/// assumption [`Assumption::EnumBlankTextNamedBlankCaption`]. Every other shape refuses.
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
        if blank_assumed(&call) || blank_any_target(&call) {
            assume(Assumption::EnumBlankTextNamedBlankCaption);
            return Ok(Some(members[first].0));
        }
    }
    unsupported("Evaluate of a blank text into an Enum whose member has a name and a blank caption (not pinned)")
}

/// The facts of an `Evaluate` of a blank text into an Enum that [`blank_measured`], [`blank_assumed`] and
/// [`blank_any_target`] read.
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
/// - without a format number, under GlobalLanguage 1033, for the texts `''`, `' '`, `'  '` and a TAB with the result used and `''`
///   as a statement, into an Enum variable or an Enum field: one such member with the Caption `''` (corpus:"LT OBC Evaluate"/OBC_Enum_Last,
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
    let variable_or_field = matches!(call.place, Place::Variable | Place::Field);
    let any_place = one_or_two && variable_or_field && call.language == 1033 && blank_text_measured(call);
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

/// The blank texts measured under GlobalLanguage 1033 wherever the member stands, without a format number.
fn blank_text(call: &BlankCall) -> bool {
    call.number == 0 && matches!(call.text, "" | " " | "  " | "\t")
}

/// [`blank_text`], with the result used or, for `''`, as a statement.
fn blank_text_measured(call: &BlankCall) -> bool {
    blank_text(call) && (call.ret_used || call.text.is_empty())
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

/// The shapes of corpus PR 2936 (LTNBEvaluate.Codeunit.al, `NB_BlankInto_*`), served on the assumption
/// [`Assumption::EnumBlankTextNamedBlankCaption`]: the kind of target decides nothing. Into an Enum variable of any kind or a
/// record field, without a format number, under GlobalLanguage 1033, for the texts `''`, `' '`, `'  '` and a TAB, with the result
/// used or as a statement, one member with a name and a blank Caption of an enum that no enumextension extends is named. As a
/// statement, the Caption `''` on a later member is measured for the text `''` only.
fn blank_any_target(call: &BlankCall) -> bool {
    let caption = match call.captions[..] {
        [" "] => true,
        [""] => call.ret_used || call.first_member || call.text.is_empty(),
        _ => false,
    };
    matches!(call.place, Place::Variable | Place::Field | Place::Target)
        && !call.extended
        && call.language == 1033
        && blank_text(call)
        && caption
}

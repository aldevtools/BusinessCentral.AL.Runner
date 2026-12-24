//! `Evaluate` into an Option field whose OptionCaption a translation file of its app changes (ADR-053 step 2): the text the
//! Evaluate reads in the language in force (`translated_member_text`), and the shapes it reads against the translated captions
//! itself under the probe language (`field`, fifth argument `option_captions::TRANSLATABLE`).

use super::unsupported;
use crate::format::under_probe_language;
use crate::native::{Ctx, Signal};
use crate::value::Value;

/// The text an Evaluate into an Option field reads when a translation file gives its OptionCaption as `captions` (the field's
/// member names `members` and source OptionCaption `source`, comma separated): a translated caption becomes its member's
/// name, and a member name that is also its source caption stays (corpus:"LT TA Xliff Tests"/TA_Captions_And_Options: `Tweede`
/// true|1, `Alpha` true|0 under 1043). Refused: a caption list of another length than the members, and any other text (a
/// member name that is not its source caption, the source caption, an ordinal: not pinned there).
pub fn translated_member_text(
    value: &Value,
    captions: &[String],
    members: &str,
    source: &str,
) -> Result<Value, Signal> {
    let Value::Text(text) = value else {
        return unsupported("an Evaluate text of this kind read against translated option captions (not pinned)");
    };
    let names: Vec<&str> = members.split(',').collect();
    let source: Vec<&str> = source.split(',').collect();
    if captions.len() != names.len() || source.len() != names.len() {
        return unsupported("an OptionCaption translated with another number of entries than the members (not pinned)");
    }
    let t = text.trim();
    let by_caption = captions.iter().position(|c| !t.is_empty() && c.eq_ignore_ascii_case(t));
    let by_name = names.iter().position(|n| !t.is_empty() && n.eq_ignore_ascii_case(t));
    match (by_caption, by_name) {
        (Some(i), None) => Ok(Value::Text(names[i].to_string().into())),
        (None, Some(j)) if names[j].eq_ignore_ascii_case(source[j]) => Ok(value.clone()),
        _ => unsupported(format!(
            "Evaluate of `{t}` into an Option field whose OptionCaption a translation file changes (only a translated caption, or a member name that is its source caption, is pinned)"
        )),
    }
}

/// `Evaluate` into an Option field with a plain OptionCaption of table `a[5]`, field `a[6]` (`a[..4]` as for
/// `option_captions` without a fifth argument). Under [`crate::format::TRANSLATED_CAPTIONS_PROBE_LANGUAGE`], when a translation file gives
/// the field's captions, three shapes main refused read the translated captions (assumption `xliff-evaluate-option-translated`,
/// corpus PR 1862 TranslatedCaptionsDa.al EvaluateIntoOption, the field set to Draft first): a member name in any case that
/// no caption names (`Posted`, `posted`: true, 1), an ordinal of a member that nothing else names (`1`: true, 1), and a text only
/// a source caption names (`Posted Cap`, `Draft Cap`: false, the field unchanged). Each needs format 0, the result used and a
/// text that is not blank. Every other shape and language is main's answer: the text read as `translated_member_text` gives
/// it, against the source captions.
pub(super) fn field(c: &mut dyn Ctx, a: &mut [Value], named: super::Named) -> Result<Value, Signal> {
    let (Some(Value::Integer(table)), Some(Value::Integer(field))) = (a.get(5).cloned(), a.get(6).cloned()) else {
        return unsupported("Evaluate into an Option field without its table and field numbers");
    };
    let translated = match under_probe_language(c.language()) {
        true => c.translated_option_caption(table, field)?,
        false => None,
    };
    let Some(list) = translated else {
        return super::option_field(c, &mut a[..4], named);
    };
    let (Some(text), Some(Value::Text(source)), Value::Option(_, names)) =
        (crate::native::text_of(&a[1]), a.get(3).cloned(), a[0].clone())
    else {
        return unsupported("Evaluate into an Option field without its captions");
    };
    let captions: Vec<String> = list.split(',').map(str::to_string).collect();
    let sources: Vec<&str> = source.split(',').collect();
    let t = text.trim();
    let served = matches!(a.get(2), Some(Value::Integer(0)))
        && c.ret_used()
        && !t.is_empty()
        && captions.len() == names.len()
        && sources.len() == names.len();
    let at = |list: &[String]| list.iter().position(|x| x.eq_ignore_ascii_case(t));
    let by_caption = at(&captions);
    let by_name = at(&names);
    let by_source = sources.iter().position(|x| x.eq_ignore_ascii_case(t));
    let ordinal = (t.bytes().all(|b| b.is_ascii_digit()))
        .then(|| t.parse::<usize>().ok())
        .flatten()
        .filter(|n| *n < names.len());
    // `Some(Some(i))`: member i; `Some(None)`: false, the field unchanged; `None`: main's answer.
    let answer = match (by_caption, by_name, ordinal, by_source) {
        (None, Some(i), None, None) | (None, None, Some(i), None) => Some(Some(i)),
        (None, None, None, Some(_)) => Some(None),
        _ => None,
    };
    match (served, answer) {
        (true, Some(member)) => {
            crate::assumptions::assume(crate::assumptions::Assumption::XliffEvaluateOptionTranslated);
            match member {
                Some(i) => {
                    a[0] = Value::Option(i as i32, names);
                    Ok(Value::Boolean(true))
                }
                None => Ok(Value::Boolean(false)),
            }
        }
        _ => {
            a[1] = translated_member_text(&a[1], &captions, &names.join(","), &source)?;
            super::option_field(c, &mut a[..4], named)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::evaluate::option_captions::TRANSLATABLE;
    use crate::native::tests::TestCtx;

    /// The lowering always gives the table and field numbers after `TRANSLATABLE`; without them the Evaluate is refused, not
    /// read as a field without translated captions.
    #[test]
    fn an_evaluate_without_its_table_and_field_numbers_is_refused() {
        let mut ctx = TestCtx::default();
        let mut a = [
            Value::Integer(0),
            Value::Text("Posted".into()),
            Value::Integer(0),
            Value::Text("Draft,Posted".into()),
            Value::Integer(TRANSLATABLE),
        ];
        match field(&mut ctx, &mut a, super::super::Named::Directly) {
            Err(Signal::Unsupported(m)) => assert!(m.contains("without its table and field numbers"), "{m}"),
            other => panic!("{other:?}"),
        }
    }
}

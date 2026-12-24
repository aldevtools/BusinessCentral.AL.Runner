//! `Evaluate` into an Option field whose OptionCaption a translation file of its app changes (ADR-053 step 2): the text the
//! Evaluate reads in the language in force (`translated_member_text`), and the Evaluate that reads the captions in force
//! itself (`field`, fifth argument `option_captions::TRANSLATABLE`).

use super::unsupported;
use crate::conv::option_field_variant::{captions_or_main, member_texts};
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
/// `option_captions` without a fifth argument). Where the captions in force (`Ctx::option_captions_in_force`) are not the
/// source captions, a caption in force, a member name and an ordinal name their member, and every other text gives false,
/// the field unchanged (assumption `translated-option-fieldref-value-text`, corpus PR 2594
/// TranslatedOptionCaptionEvaluateDa.al). Three of these shapes keep the id of the earlier measurement
/// `xliff-evaluate-option-translated` (corpus PR 1862 TranslatedCaptionsDa.al EvaluateIntoOption). The new rule needs
/// format 0, the result used and a text that is not blank; every other form is [`by_translated_names`].
pub(super) fn field(c: &mut dyn Ctx, a: &mut [Value], named: super::Named) -> Result<Value, Signal> {
    let (Some(Value::Integer(table)), Some(Value::Integer(field))) = (a.get(5).cloned(), a.get(6).cloned()) else {
        return unsupported("Evaluate into an Option field without its table and field numbers");
    };
    let (Some(text), Some(Value::Text(source)), Value::Option(_, names)) =
        (crate::native::text_of(&a[1]), a.get(3).cloned(), a[0].clone())
    else {
        return unsupported("Evaluate into an Option field without its captions");
    };
    let t = text.trim();
    let form = matches!(a.get(2), Some(Value::Integer(0))) && c.ret_used() && !t.is_empty();
    let sources: Vec<&str> = source.split(',').collect();
    let source_texts = member_texts(&names, &source);
    let shown = match form && !source.is_empty() {
        true => captions_or_main(c, table, field),
        false => None,
    };
    let Some(shown) = shown.filter(|s| s.texts.len() == names.len() && s.texts[..] != source_texts[..]) else {
        return by_translated_names(c, a, named, (table, field), &names, &source);
    };
    let at = |list: &[String]| list.iter().position(|x| x.eq_ignore_ascii_case(t));
    let by_caption = at(&shown.texts);
    let by_name = at(&names);
    let by_source = sources.iter().position(|x| x.eq_ignore_ascii_case(t));
    let ordinal = (t.bytes().all(|b| b.is_ascii_digit()))
        .then(|| t.parse::<usize>().ok())
        .flatten()
        .filter(|n| *n < names.len());
    let member = match (by_caption, by_name, ordinal) {
        (Some(i), None, None) | (None, Some(i), None) | (None, None, Some(i)) => Some(i),
        (Some(i), Some(j), None) if i == j => Some(i),
        (None, None, None) => None,
        // A text that names two members, by caption, name or ordinal: not measured.
        _ => return by_translated_names(c, a, named, (table, field), &names, &source),
    };
    // The earlier measurement's shapes: a member name or ordinal that nothing else names, and a source caption only.
    let earlier = sources.len() == names.len()
        && by_caption.is_none()
        && match member {
            Some(_) => by_source.is_none(),
            None => by_source.is_some(),
        };
    if earlier {
        crate::assumptions::assume(crate::assumptions::Assumption::XliffEvaluateOptionTranslated);
    }
    // The pinned read: a translated caption, or a member name that is its source caption, of a plain field.
    let plain = shown.pinned
        && sources.len() == names.len()
        && sources.iter().all(|s| !s.is_empty())
        && match (member, by_caption) {
            (Some(_), Some(_)) => by_name.is_none(),
            (Some(i), None) => by_name == Some(i) && by_source == Some(i),
            (None, _) => false,
        };
    if !shown.pinned || !(plain || earlier) {
        crate::assumptions::assume(crate::assumptions::Assumption::TranslatedOptionFieldrefValueText);
    }
    match member {
        Some(i) => {
            a[0] = Value::Option(i as i32, names);
            Ok(Value::Boolean(true))
        }
        None => Ok(Value::Boolean(false)),
    }
}

/// The Evaluate where the captions in force are the source captions, or in a form the captions were not measured in: under
/// a language with a translation unit ([`Ctx::translated_option_caption`]) the text is read as [`translated_member_text`]
/// gives it, then against the source captions.
fn by_translated_names(
    c: &mut dyn Ctx,
    a: &mut [Value],
    named: super::Named,
    (table, field): (i32, i32),
    names: &[String],
    source: &str,
) -> Result<Value, Signal> {
    if let Some(list) = c.translated_option_caption(table, field)? {
        let captions: Vec<String> = list.split(',').map(str::to_string).collect();
        a[1] = translated_member_text(&a[1], &captions, &names.join(","), source)?;
    }
    super::option_field(c, &mut a[..4], named)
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

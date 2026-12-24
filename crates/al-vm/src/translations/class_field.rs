//! The caption of a table field in the session language (`FieldCaption`, `FieldRef.Caption`, the error texts), with or without
//! a `CaptionClass` (al-runner issue 11286, assumption `caption-class-field-language`): a CaptionClass result that is not
//! empty wins in every language, also over `CaptionML`; an empty result and the empty property leave the field's own caption
//! (`field_own_caption`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;

/// Set on a translated-caption lookup: the Caption is the fallback of a CaptionClass, or is not.
pub(crate) const UNDER_CLASS: bool = true;

impl Session {
    /// Whether a translated caption refuses the read of CaptionClass field `pos` without this module: only then is the
    /// CaptionClass result a new answer that carries the assumption. A table whose own app ships no file of the language
    /// and that only other apps' extensions translate is read without it (corpus:"LT R7187 Page Caption"/R7187_SalesLineCaptionClassField_Dutch).
    pub(crate) fn class_caption_was_refused(&self, t: &al_data::TableDef, pos: usize) -> bool {
        self.field_caption_translation(t, pos, false).is_err()
    }

    /// The caption of field `pos` in the session language without its CaptionClass: the unit of its Caption, the entry of its
    /// CaptionML, else the name, also translated by a unit.
    pub(crate) fn field_own_caption(&self, t: &al_data::TableDef, pos: usize) -> Result<String, Signal> {
        match self.field_caption_translation_of(t, pos, true, UNDER_CLASS) {
            Err(why) => unsupported(why),
            Ok(Some(text)) => Ok(text),
            Ok(None) if t.fields[pos].id >= 2_000_000_000 && self.field_property(t, pos, "Caption").is_none() => {
                unsupported(format!("the caption of system field {}", t.fields[pos].name))
            }
            Ok(None) => {
                let written = self.field_caption(t, pos);
                let ml = (self.field_property(t, pos, "CaptionML"))
                    .filter(|_| self.field_property(t, pos, "Caption").is_none());
                let entry = ml.map(|ml| al_builtins::format::caption_ml_text(&ml, self.global_language()));
                // A language that is not measured keeps the ENU entry.
                let Some(Ok(entry)) = entry else {
                    return Ok(written);
                };
                let caption = entry.unwrap_or_else(|| t.fields[pos].name.clone());
                if caption != written {
                    assume(Assumption::CaptionClassFieldLanguage);
                }
                Ok(caption)
            }
        }
    }

    /// `FieldCaption` / `FieldRef.Caption`: refused for a system field whose caption the corpus does not pin. `rec` is the
    /// record whose caption is read; without one (a query column) a CaptionClass expression is refused. An expression runs
    /// once per read, with the record that reads it (corpus:"LT QD CaptionClass Areas" Expression_PerRead_CallCount,
    /// Expression_ChangesRec), and its result is read as a literal of the same text (Expressions_FieldCaption).
    pub(crate) fn field_caption_checked(
        &mut self,
        t: &al_data::TableDef,
        pos: usize,
        rec: Option<&Rc<RefCell<RecordState>>>,
    ) -> Result<String, Signal> {
        if let Some(why) = self.field_caption_class_refusal(t, pos) {
            return unsupported(why);
        }
        let Some(raw) = self.field_property(t, pos, "CaptionClass") else {
            return self.field_own_caption(t, pos);
        };
        let literal = crate::recmeta::string_literal(&raw);
        let expression = literal.is_none();
        let class = match literal {
            Some(class) => class,
            None => self.field_caption_class_value(t, pos, rec, &raw)?,
        };
        let listens = self.after_resolve_subscribed();
        let result = match class.strip_prefix("3,") {
            // FieldCaption raises no CaptionClassTranslate of UI Helper Triggers (corpus:"LT W Pt Observe"/Captions `fieldcap` log=[]).
            Some(text) if text.is_empty() || !listens => text.to_string(),
            Some(_) if !expression => self.caption_class_translate_silent(&class)?,
            _ => self.caption_class_translate(&class)?,
        };
        let comma = class.contains(',');
        // What the corpus pins: `3,`, an empty expression, the empty answer to an own area of an expression
        // (corpus:"CCA Own Area Tests"/OwnArea_FieldCaption_TextForms), and a text with no comma of an expression, or of a
        // literal while a subscriber listens (corpus:"LT WC Ext Caption Resolve").
        let pinned = match (result.is_empty(), expression) {
            (true, true) => {
                class.is_empty()
                    || class == "3,"
                    || comma
                        && matches!(
                            crate::recmeta::expression_class(&class),
                            crate::recmeta::ExprCaption::Plain
                        )
            }
            (true, false) => class == "3,",
            (false, true) => comma || result == class,
            (false, false) => comma || listens,
        };
        if !pinned || self.class_caption_was_refused(t, pos) {
            assume(Assumption::CaptionClassFieldLanguage);
        }
        match result.is_empty() {
            true => self.field_own_caption(t, pos),
            false => Ok(result),
        }
    }

    /// The name the relation, `FieldError` and `TestField` (blank and mismatch) error texts give field `pos`: a
    /// CaptionClass field's caption as `FieldCaption` reads it, for every kind of class (corpus-pr2612:"LT CapErr Caption").
    /// A read the runner refuses keeps `declared`, main's answer.
    pub(crate) fn error_text_name(
        &mut self,
        t: &al_data::TableDef,
        pos: usize,
        rec: &Rc<RefCell<RecordState>>,
        declared: String,
    ) -> Result<String, Signal> {
        if self.field_property(t, pos, "CaptionClass").is_none() {
            return Ok(declared);
        }
        match self.field_caption_checked(t, pos, Some(rec)) {
            Ok(name) => {
                if name != declared {
                    assume(Assumption::CaptionClassFieldLanguage);
                }
                Ok(name)
            }
            Err(Signal::Unsupported(_)) => Ok(declared),
            Err(e) => Err(e),
        }
    }
}

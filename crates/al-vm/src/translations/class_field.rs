//! The caption of a field with a `CaptionClass` under a session language (al-runner issue 11286, assumption
//! `caption-class-field-language`): the CaptionClass result wins over the Caption and its translation; an empty result or
//! an empty property leaves the field's translated Caption.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::unsupported;

/// Set on a translated-caption lookup: the Caption is the fallback of a CaptionClass, or is not.
pub(crate) const UNDER_CLASS: bool = true;

impl Session {
    /// Whether field `pos` declares a `CaptionClass` and no `CaptionML` (the pair is not measured).
    pub(crate) fn caption_class_field(&self, t: &al_data::TableDef, pos: usize) -> bool {
        self.field_property(t, pos, "CaptionClass").is_some() && self.field_property(t, pos, "CaptionML").is_none()
    }

    /// Whether a translated caption refuses the read of CaptionClass field `pos` without this module: only then is the
    /// CaptionClass result a new answer that carries the assumption. A table whose own app ships no file of the language
    /// and that only other apps' extensions translate is read without it (corpus:"LT R7187 Page Caption"/R7187_SalesLineCaptionClassField_Dutch).
    pub(crate) fn class_caption_was_refused(&self, t: &al_data::TableDef, pos: usize) -> bool {
        self.field_caption_translation(t, pos, false).is_err()
    }

    /// The Caption of CaptionClass field `pos` in the session's language.
    pub(crate) fn field_fallback_caption(&self, t: &al_data::TableDef, pos: usize) -> Result<String, Signal> {
        match self.field_caption_translation_of(t, pos, true, UNDER_CLASS) {
            Err(why) => unsupported(why),
            Ok(Some(text)) => Ok(text),
            Ok(None) => Ok(self.field_caption(t, pos)),
        }
    }

    /// `FieldCaption` / `FieldRef.Caption`: refused for a system field whose caption the corpus does not pin. `rec` is the
    /// record whose caption is read; without one (a query column) a CaptionClass expression is refused.
    pub(crate) fn field_caption_checked(
        &mut self,
        t: &al_data::TableDef,
        pos: usize,
        rec: Option<&Rc<RefCell<RecordState>>>,
    ) -> Result<String, Signal> {
        if !self.caption_class_field(t, pos) {
            return self.field_caption_resolved(t, pos, rec);
        }
        let caption = self.in_current_language_cache(|s| s.field_caption_resolved(t, pos, rec))?;
        let new_answer = self.class_caption_was_refused(t, pos);
        let caption = match caption.is_empty() {
            true => self.field_fallback_caption(t, pos)?,
            false => caption,
        };
        if new_answer {
            assume(Assumption::CaptionClassFieldLanguage);
        }
        Ok(caption)
    }

    /// BC translates a field's CaptionClass anew under a new language: what the session kept for other languages is set
    /// aside for the read and put back after it.
    pub(crate) fn in_current_language_cache<T>(&mut self, read: impl FnOnce(&mut Self) -> T) -> T {
        let language = self.global_language();
        let (current, other): (Vec<_>, Vec<_>) = std::mem::take(&mut self.caption_translations)
            .into_iter()
            .partition(|(_, l, _)| *l == language);
        self.caption_translations = current;
        if !other.is_empty() {
            assume(Assumption::CaptionClassFieldLanguage);
        }
        let result = read(self);
        self.caption_translations.extend(other);
        result
    }

    /// The name the relation, `FieldError` and `TestField` (blank and mismatch) error texts give field `pos`: a
    /// CaptionClass field's caption as `FieldCaption` reads it. A read the runner refuses keeps the Caption,
    /// but for a literal text with no comma.
    pub(crate) fn error_text_name(
        &mut self,
        t: &al_data::TableDef,
        pos: usize,
        rec: &Rc<RefCell<RecordState>>,
        declared: String,
    ) -> Result<String, Signal> {
        if !self.caption_class_field(t, pos) {
            return Ok(declared);
        }
        match self.field_caption_checked(t, pos, Some(rec)) {
            Ok(name) => {
                if name != declared {
                    assume(Assumption::CaptionClassFieldLanguage);
                }
                Ok(name)
            }
            // A literal text with no comma and no subscriber: the caption read is refused, the error texts name the text
            // itself (corpus-pr2612:"LT CapLang Caption").
            Err(Signal::Unsupported(_)) => match self
                .field_property(t, pos, "CaptionClass")
                .and_then(|v| crate::recmeta::string_literal(&v))
            {
                Some(class) if !class.is_empty() && !class.contains(',') => {
                    assume(Assumption::CaptionClassFieldLanguage);
                    Ok(class)
                }
                _ => Ok(declared),
            },
            Err(e) => Err(e),
        }
    }
}

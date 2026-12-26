//! The caption in force: the one owner of the rule every reader of a caption asks under GlobalLanguage 1031.
//!
//! A caption reads the unit of the language's own file, else the unit of the en-US file, else the source text, asked per text
//! (assumption `xliff-caption-without-unit`; measured on BC 28.5 for table, field, option, enum, page and control captions).
//! Entry point: `caption_in_force`. `Format(RecordId, 0, 1)` alone never reads the unit of the language in force
//! (`record_id_caption_text`).

use super::*;
use crate::translations::{literal_caption_only, loses_unit, translates_into, unit_text};
use al_builtins::assumptions::{Assumption, add_hit_bits, assume, with_marks_apart};

/// The answer of `read`, whose marks stay only where it is another text than `plain`, the caller's answer without a
/// translation file: the same text rests on no assumption.
pub(crate) fn marked_where_it_differs(plain: &str, read: impl FnOnce() -> Option<String>) -> Option<String> {
    let (text, marks) = with_marks_apart(read);
    if text.as_deref().is_some_and(|t| t != plain) {
        add_hit_bits(marks);
    }
    text
}

impl Session {
    /// The text a caption with source text `source` and XLIFF unit `xliff` of app `app` reads in the language in force:
    /// `Ok(None)` for `source` itself, `Err` the reason the read is refused (`app_translation`).
    pub(crate) fn caption_in_force(
        &self,
        app: usize,
        xliff: &str,
        source: &str,
        what: &dyn Fn() -> String,
    ) -> Result<Option<String>, String> {
        Ok(self
            .app_translation(app, xliff, what)?
            .or_else(|| self.enu_without_unit(app, xliff, source)))
    }

    /// The second half of [`Self::caption_in_force`], for a caller that knows the file of 1031 has no unit: the unit of the
    /// en-US file. `None`: the source stands, also in an app that ships no file of 1031 and in every other
    /// language, unless BC drops the language's file that has the unit (assumption `xliff-irregular-body`).
    pub(crate) fn enu_without_unit(&self, app: usize, xliff: &str, source: &str) -> Option<String> {
        let a = self.engine.program.apps.get(app)?;
        let language = al_builtins::format::FormatCtx::language(self);
        if !(language == 1031 && translates_into(a, 1031) || loses_unit(a, language, xliff)) {
            return None;
        }
        let text = self.enu_unit(app, xliff, source).filter(|t| t != source)?;
        assume(Assumption::XliffCaptionWithoutUnit);
        Some(text)
    }

    /// [`Self::enu_without_unit`] of the literal `Caption` of object `o` (a page or a table).
    pub(crate) fn object_caption_without_unit(&self, o: &al_ir::Object) -> Option<String> {
        let source = crate::pages::unquote(literal_caption_only(o)?);
        self.enu_without_unit(o.app as usize, &object_caption_unit(o)?, &source)
    }

    /// The target of unit `xliff` in app `app`'s en-US file; `None` without exactly one readable file of that culture, or
    /// without the unit (the source text then holds). A unit that repeats `source` gives that text whatever its state says,
    /// so it carries no `xliff-unit-state`. An irregular body is an assumption (`xliff-irregular-body`) only of another text.
    pub(crate) fn enu_unit(&self, app: usize, xliff: &str, source: &str) -> Option<String> {
        let a = self.engine.program.apps.get(app).filter(|a| a.translations)?;
        let mut enu = a
            .translation_heads()
            .iter()
            .enumerate()
            .filter(|(_, f)| f.target_language.eq_ignore_ascii_case("en-US"))
            .map(|(i, _)| i)
            .filter(|&i| {
                let lost = a.translation_file(i).lost(xliff);
                if lost.is_some_and(|text| text != source) {
                    assume(Assumption::XliffIrregularBody);
                }
                a.translation_file(i).dropped.is_none()
            });
        let (Some(i), None) = (enu.next(), enu.next()) else {
            return None;
        };
        let file = a.translation_file(i);
        if file.error.is_some() {
            return None;
        }
        let text = match file.unit(xliff) {
            Some((text, _)) if text == source => return Some(text.to_string()),
            unit => unit_text(unit).ok().flatten()?,
        };
        if file.irregular {
            assume(Assumption::XliffIrregularBody);
        }
        Some(text)
    }
}

/// The XLIFF id of the `Caption` of object `o`; `None` for a kind that has no XLIFF name.
pub(crate) fn object_caption_unit(o: &al_ir::Object) -> Option<String> {
    Some(format!(
        "{} - {}",
        al_ir::xliff_part(al_ir::xliff_object_kind(o.kind)?, &o.name),
        al_ir::xliff_part("Property", "Caption")
    ))
}

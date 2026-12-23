//! `Caption()` of a TestPage control under a language other than 1033, when the page's app ships a translation file
//! (ADR-053 step 2, al-runner issue 7187).

use super::*;

/// What a control's caption read does under the language in force.
pub(super) enum ControlCaption {
    /// Not decided here: the caller keeps its refusal check and its other rules.
    Legacy,
    /// The caption a translation file gives.
    Text(String),
    /// The source caption stands: no unit gives another one.
    Source,
    /// A CaptionClass field's control whose caption read a translation file refuses without the class: `text` is the
    /// caption when the class gives none of its own, else the source field's.
    RefusedOnMain { text: Option<String>, why: String },
}

impl Session {
    /// The translated caption of control `idx`, read from the app that wrote it:
    /// - a control with its own `Caption` (no `CaptionClass` on it or on its source field) reads that app's unit, the source
    ///   `Caption` without one: `Page <page> - Control <control> - Property Caption` of the page's app for a control of a page
    ///   no extension extends, `PageExtension <ext> - Control <control> - Property Caption` for a control an extension adds,
    ///   `PageExtension <ext> - Change <control> - Property Caption` for a caption one extension's `modify` sets;
    /// - a field control with no `Caption` of its own takes the caption of its source field, translated as `FieldCaption`
    ///   does (`field_caption_translation`).
    ///
    /// A page an extension extends is decided here only when its app does not translate into the language and no
    /// extension's file leaves the culture in doubt (`only_foreign_translating_extensions`).
    ///
    /// corpus:"LT R7187 Page Caption"/R7187_PageControlCaptions_Dutch, corpus:"LT R7187 Page Caption"/R7187_PageControlCaptions_English (own `Caption` 'Row id' with a unit: `Rij-id`;
    /// the field control of "LT R7144 Row"."No.": `Rijnummer`, the field's unit) under 1043 with an nl-NL file.
    /// corpus:"LPX Base Page Caption"/LPX_ExtendedPage_ControlCaptions_Dutch (Base Application's Payment Methods under 1043, extended by an
    /// app with an nl-NL file, al-runner issue 7327): its field controls keep the Base Application captions, a `modify`
    /// caption with a unit reads it (`LPX type gewijzigd`) and one without keeps its source (`LPX No Modified`), an added
    /// control's caption likewise (`LPX toegevoegd`, `LPX Added No Unit`), an added field control without one takes the
    /// field's (`Direct Debit`); corpus:"LPX Base Page Caption"/LPX_ActionOnlyExtensionAndPlainPage_ControlCaptions_Dutch, a page an extension extends with an action only keeps its captions.
    /// Any other control stays `Legacy`: a control with no caption, a `CaptionClass` or a `CaptionML`, the own caption of a
    /// page an extension extends, a caption two extensions set or one extension sets on another one's control.
    pub(super) fn control_caption_translation(&mut self, st: &St, idx: usize) -> Result<ControlCaption, Signal> {
        if al_builtins::format::FormatCtx::language(self) == 1033 {
            return Ok(ControlCaption::Legacy);
        }
        let engine = self.engine();
        let page = st.borrow().object as usize;
        let po = &engine.program.objects[page];
        let ctl = &page_of(&engine, st).controls[idx];
        if po.kind != ir::ObjKind::Page || ctl.prop("captionclass").is_some() {
            return Ok(ControlCaption::Legacy);
        }
        let extended = self.extended(page);
        if extended && (ctl.prop("captionml").is_some() || !self.only_foreign_translating_extensions(page)) {
            return Ok(ControlCaption::Legacy);
        }
        match ctl.prop("caption") {
            Some(ir::PropVal::Lit(_)) => return self.own_caption_translation(st, idx, extended),
            Some(_) => return Ok(ControlCaption::Legacy),
            None => {}
        }
        // No Caption of its own: the source field's.
        let ir::Binding::Field(pos) = ctl.binding else {
            return Ok(ControlCaption::Legacy);
        };
        if !self.has_source(st) {
            return Ok(ControlCaption::Legacy);
        }
        let table = self.page_rec(st).borrow().table as usize;
        let Some(table_id) = engine.program.objects[table].id else {
            return Ok(ControlCaption::Legacy);
        };
        let Some(def) = self.table_def(table_id) else {
            return Ok(ControlCaption::Legacy);
        };
        if self.caption_class_field(&def, pos) {
            // Where a translation could have changed the Caption, the class read gets the same flag FieldCaption gets. An
            // empty CaptionClass property leaves the translated Caption; any other class decides the caption itself.
            if let Err(why) = self.field_caption_translation(&def, pos, false) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CaptionClassFieldLanguage);
                let class = self.field_property(&def, pos, "CaptionClass");
                if class
                    .and_then(|v| crate::recmeta::string_literal(&v))
                    .is_some_and(|c| c.is_empty())
                {
                    let text = Some(self.field_fallback_caption(&def, pos)?);
                    return Ok(ControlCaption::RefusedOnMain { text, why });
                }
                return Ok(ControlCaption::RefusedOnMain { text: None, why });
            }
            return Ok(ControlCaption::Source);
        }
        if self.field_property(&def, pos, "Caption").is_none() {
            return Ok(ControlCaption::Legacy);
        }
        match self.field_caption_translation(&def, pos, false) {
            Ok(Some(t)) => Ok(ControlCaption::Text(t)),
            Ok(None) => Ok(ControlCaption::Source),
            Err(why) => unsupported(why),
        }
    }

    /// The caption a SetValue on control `idx` reads for its error texts. Under a language that translates a CaptionClass
    /// field, Business Central words a whole error raised after this read in that language
    /// (corpus-pr2612:"LT CapErr Caption"), which is not served: such an error keeps the refusal of the caption read
    /// (`failed_write`). An error raised before it (a part's row saved first) reaches the test.
    pub(super) fn write_caption(&mut self, st: &St, idx: usize) -> Result<String, Signal> {
        let caption = self.control_caption(st, idx)?;
        if let ControlCaption::RefusedOnMain { why, .. } = self.control_caption_translation(st, idx)? {
            st.borrow_mut().write_caption_refusal = Some(why);
        }
        Ok(caption)
    }

    /// What a failed SetValue raises (`write_caption`).
    pub(super) fn failed_write(st: &St, error: Signal) -> Signal {
        match (&error, st.borrow_mut().write_caption_refusal.take()) {
            (Signal::Error(_) | Signal::Unsupported(_), Some(why)) => Signal::unsupported(why),
            _ => error,
        }
    }

    /// The sentence of an entry `named` that control `idx` of type `ty` cannot take. A `3,` class leaves a Boolean no
    /// caption to name (corpus-pr2612:"LT CapErr Caption").
    pub(super) fn unacceptable_value(&self, st: &St, idx: usize, ty: &RtType, named: &str, caption: &str) -> String {
        if caption.is_empty() && matches!(ty, RtType::Boolean) && self.shows_empty_class_text(st, idx) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::CaptionClassFieldLanguage);
            return format!("Your entry of '{named}' is not an acceptable Boolean value.");
        }
        format!("Your entry of '{named}' is not an acceptable value for '{caption}'.")
    }

    /// Whether control `idx` shows a field whose CaptionClass is `3,`, the class with the empty text.
    fn shows_empty_class_text(&self, st: &St, idx: usize) -> bool {
        let ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[idx].binding else {
            return false;
        };
        if !self.has_source(st) {
            return false;
        }
        let table = self.page_rec(st).borrow().table as usize;
        let id = self.engine().program.objects[table].id;
        id.and_then(|id| self.table_def(id)).is_some_and(|def| {
            let class = self.field_property(&def, pos, "CaptionClass");
            class
                .and_then(|v| crate::recmeta::string_literal(&v))
                .is_some_and(|c| c == "3,")
        })
    }

    /// [`Self::control_caption_translation`] of a control with its own literal `Caption`, on a page an extension extends
    /// (`extended`) or not.
    fn own_caption_translation(&mut self, st: &St, idx: usize, extended: bool) -> Result<ControlCaption, Signal> {
        let engine = self.engine();
        let objects = &engine.program.objects;
        let po = &objects[st.borrow().object as usize];
        let ctl = &page_of(&engine, st).controls[idx];
        let unit = |owner: &str, kind: &str, control: &str| {
            format!(
                "{owner} - {} - {}",
                ir::xliff_part(kind, control),
                ir::xliff_part("Property", "Caption")
            )
        };
        let (app, xliff) = match (ctl.owner, ctl.caption_modifies.as_slice()) {
            (None, []) if !extended => (po.app, unit(&ir::xliff_part("Page", &po.name), "Control", &ctl.name)),
            // The unit names the control as the `modify` writes it; a name written in another case is not pinned.
            (None, [(e, written)]) if *written == ctl.name => {
                let ext = &objects[*e];
                (
                    ext.app,
                    unit(&ir::xliff_part("PageExtension", &ext.name), "Change", written),
                )
            }
            (Some(e), []) => {
                let ext = &objects[e];
                (
                    ext.app,
                    unit(&ir::xliff_part("PageExtension", &ext.name), "Control", &ctl.name),
                )
            }
            _ => return Ok(ControlCaption::Legacy),
        };
        // Whether a control's Caption beats its source field's CaptionClass is not pinned; the source caption path refuses it
        // (`control_caption_plain`), with or without a unit.
        let over_class = self.control_field(st, idx).is_some_and(|f| {
            f.caption_class_refusal.is_some()
                || f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("captionclass"))
        });
        if over_class {
            return Ok(ControlCaption::Source);
        }
        let what = || format!("the caption of control {} of page {}", ctl.name, po.name);
        match self.app_translation(app as usize, &xliff, &what) {
            Ok(Some(t)) => Ok(ControlCaption::Text(t)),
            Ok(None) => Ok(ControlCaption::Source),
            Err(why) => unsupported(why),
        }
    }
}

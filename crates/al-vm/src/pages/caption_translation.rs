//! `Caption()` of a TestPage control under a language other than 1033, when the page's app ships a translation file
//! (ADR-053 step 2, al-runner issue 7187).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// What a control's caption read does under the language in force.
pub(super) enum ControlCaption {
    /// Not decided here: the caller keeps its refusal check and its other rules.
    Legacy,
    /// The caption a translation file gives.
    Text(String),
    /// The source caption stands: no unit gives another one.
    Source,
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
        if ctl.prop("captionml").is_some() {
            return Ok(ControlCaption::Source);
        }
        match ctl.prop("caption") {
            Some(ir::PropVal::Lit(_)) => return self.own_caption_translation(st, idx, extended),
            Some(_) => return Ok(ControlCaption::Legacy),
            None => {}
        }
        // No Caption of its own: the source field's.
        let Some((def, pos)) = self.control_table_field(st, idx) else {
            return Ok(ControlCaption::Legacy);
        };
        let declared = self.field_property(&def, pos, "Caption").is_some();
        if !declared && def.fields[pos].id >= 2_000_000_000 {
            return Ok(ControlCaption::Legacy);
        }
        let refused = match declared {
            true => self.field_caption_translation(&def, pos, false).is_err(),
            false => self.control_caption_refusal(st, idx).is_some(),
        };
        let caption = self.field_own_caption(&def, pos)?;
        if refused {
            assume(Assumption::CaptionClassFieldLanguage);
        }
        Ok(ControlCaption::Text(caption))
    }

    /// The table and the position of the source field of control `idx`.
    fn control_table_field(&self, st: &St, idx: usize) -> Option<(std::sync::Arc<al_data::TableDef>, usize)> {
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return None;
        };
        if !self.has_source(st) {
            return None;
        }
        let table = self.page_rec(st).borrow().table as usize;
        let def = self.table_def(engine.program.objects[table].id?)?;
        Some((def, pos))
    }

    /// The CaptionClass of the source field of control `idx`, as written; the empty property is none.
    pub(super) fn source_class(&self, st: &St, idx: usize) -> Option<String> {
        let field = self.control_field(st, idx)?;
        let (_, raw) = (field.properties.iter()).find(|(k, _)| k.eq_ignore_ascii_case("captionclass"))?;
        (crate::recmeta::string_literal(raw).as_deref() != Some("")).then(|| raw.trim().to_string())
    }

    /// Why a translation file refuses the caption of control `idx`, whose source field has a CaptionClass, without the rule
    /// that the class result wins (`caption-class-field-language`). `None`: the read never needed that rule.
    fn class_control_refusal(&mut self, st: &St, idx: usize) -> Option<String> {
        if self.global_language() == 1033 {
            return None;
        }
        let page = st.borrow().object as usize;
        let is_page = self.engine.program.objects[page].kind == ir::ObjKind::Page;
        if !is_page || self.extended(page) && !self.only_foreign_translating_extensions(page) {
            return self.control_caption_refusal(st, idx);
        }
        let (def, pos) = self.control_table_field(st, idx)?;
        self.field_caption_translation(&def, pos, false).err()
    }

    /// Runs `f` in the language page `st` was opened in: a page keeps the captions of that language until it closes, whatever
    /// GlobalLanguage changed to since (assumption `caption-class-field-language`).
    pub(super) fn in_open_language<T>(&mut self, st: &St, f: impl FnOnce(&mut Self) -> T) -> T {
        let opened = st.borrow().open_language;
        match opened.filter(|l| *l != self.global_language()) {
            Some(language) => {
                assume(Assumption::CaptionClassFieldLanguage);
                self.in_language(language, f)
            }
            None => f(self),
        }
    }

    /// The control's caption, in the language the page was opened in. A control with its own CaptionClass is read in the
    /// session language (what a change does to it is not measured).
    pub(super) fn control_caption(&mut self, st: &St, idx: usize) -> Result<String, Signal> {
        let own_class = page_of(&self.engine(), st).controls[idx].prop("captionclass").is_some();
        match own_class {
            true => self.control_caption_in_force(st, idx),
            false => self.in_open_language(st, |s| match s.source_class(st, idx).is_some() {
                true => s.control_caption_plain(st, idx),
                false => s.control_caption_in_force(st, idx),
            }),
        }
    }

    /// The control's caption with no CaptionClass of its own. The source field's CaptionClass wins, also over the control's own
    /// Caption and CaptionML, and an empty result is the empty text (corpus:"LT QD CaptionClass Areas" Page_ControlCaptions
    /// `exprEmpty`, `expr3`; the rest: assumption `caption-class-field-language`). Without one, or with the empty property: the own
    /// `Caption`, the own `CaptionML`, else the source field's own caption, else its name.
    pub(super) fn control_caption_plain(&mut self, st: &St, idx: usize) -> Result<String, Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let field = self.control_field(st, idx);
        if let Some(why) = field.as_ref().and_then(|f| f.caption_class_refusal.clone()) {
            return unsupported(why);
        }
        if let Some(raw) = self.source_class(st, idx) {
            let over_own = ctl.prop("caption").is_some() || ctl.prop("captionml").is_some();
            if over_own || self.class_control_refusal(st, idx).is_some() {
                assume(Assumption::CaptionClassFieldLanguage);
            }
            return self.source_class_caption(st, idx, &raw);
        }
        if let Some(ir::PropVal::Lit(c)) = ctl.prop("caption") {
            return Ok(unquote(c));
        }
        if let Some(ir::PropVal::Lit(ml)) = ctl.prop("captionml") {
            assume(Assumption::CaptionClassFieldLanguage);
            if let Ok(Some(caption)) = al_builtins::format::caption_ml_text(ml, self.global_language()) {
                return Ok(caption);
            }
            // A language or a list the probe has no cell for keeps the source field's caption, or the control's name.
        }
        let Some((def, pos)) = self.control_table_field(st, idx) else {
            return Ok(ctl.name.clone());
        };
        let declares = |k: &str| self.field_property(&def, pos, k).is_some();
        if declares("CaptionClass") || declares("CaptionML") {
            assume(Assumption::CaptionClassFieldLanguage);
        }
        Ok(self.field_caption(&def, pos))
    }

    /// The caption the source field's CaptionClass `raw` gives control `idx`.
    fn source_class_caption(&mut self, st: &St, idx: usize, raw: &str) -> Result<String, Signal> {
        // An expression ran when the page filled (`fill_field_caption_expressions`); the read takes that caption and runs nothing
        // (corpus:"LT QD CaptionClass Areas" Page_ControlCaptions `exprId_again`).
        let Some(class) = crate::recmeta::string_literal(raw) else {
            let filled = st.borrow().field_captions.iter().find(|(i, ..)| *i == idx).cloned();
            return match filled {
                Some((_, caption, own_area)) => {
                    if own_area {
                        self.note_own_area_expression(st)?;
                    }
                    Ok(caption)
                }
                None => unsupported(
                    "Caption() of a control over a field whose CaptionClass is an expression, before the page filled a row",
                ),
            };
        };
        if class == "3," {
            assume(Assumption::CaptionClassFieldLanguage);
            return Ok(String::new());
        }
        if !super::format::raises_resolve(&class) {
            if !class.contains(',') {
                assume(Assumption::CaptionClassFieldLanguage);
                return self.caption_class_translate(&class);
            }
            return self.caption_class_text(st, &class);
        }
        // The first read resolves it when the open did not (`resolve_literal_field_classes_at_open`); later reads take that caption
        // and raise nothing (corpus:"REC LiteralFieldCapti Tests"/LiteralFieldCaptionReadsUseOneResolution).
        self.note_literal_read(st, idx, &class);
        let prior = st.borrow().control_captions.iter().find(|(i, ..)| *i == idx).cloned();
        if let Some((_, _, caption)) = prior {
            self.note_translation_read(&class);
            return Ok(caption);
        }
        let caption = self.caption_class_text(st, &class)?;
        st.borrow_mut().control_captions.push((idx, class, caption.clone()));
        Ok(caption)
    }

    /// The caption a SetValue on control `idx` reads for its error texts. Under a language that translates a CaptionClass
    /// field, Business Central words a whole error raised after this read in that language
    /// (corpus-pr2612:"LT CapErr Caption"), which is not served: such an error keeps the refusal of the caption read
    /// (`failed_write`). An error raised before it (a part's row saved first) reaches the test.
    pub(super) fn write_caption(&mut self, st: &St, idx: usize) -> Result<String, Signal> {
        let caption = self.control_caption(st, idx)?;
        if self.source_class(st, idx).is_some() {
            let why = self.class_control_refusal(st, idx);
            st.borrow_mut().write_caption_refusal = why;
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
            assume(Assumption::CaptionClassFieldLanguage);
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
        let what = || format!("the caption of control {} of page {}", ctl.name, po.name);
        match self.app_translation(app as usize, &xliff, &what) {
            Ok(Some(t)) => Ok(ControlCaption::Text(t)),
            Ok(None) => Ok(ControlCaption::Source),
            Err(why) => unsupported(why),
        }
    }
}

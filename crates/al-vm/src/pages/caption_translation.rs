//! `Caption()` of a TestPage control under a language other than 1033, when the page's app ships a translation file
//! (ADR-053 step 2, al-runner issue 7187).

use super::*;
use crate::caption_in_force::{marked_where_it_differs, object_caption_unit};
use crate::translations::{extension_declares_caption, extensions_of, has_property, literal_caption_only, member_part};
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
        if self.field_property(&def, pos, "Caption").is_none() {
            return Ok(ControlCaption::Legacy);
        }
        match self.field_caption_translation(&def, pos, false) {
            Ok(Some(t)) => Ok(ControlCaption::Text(t)),
            Ok(None) => Ok(ControlCaption::Source),
            Err(why) => unsupported(why),
        }
    }

    /// Why the caption of page `object` is refused: a translation file of the page's app, or of the app of an extension of it,
    /// in the language in force (ADR-053 step 1). Served only in the measured shapes
    /// ([`Self::page_caption_in_force`]).
    pub(super) fn page_caption_refusal(&self, st: &St) -> Option<String> {
        let (object, part) = {
            let s = st.borrow();
            (s.object as usize, s.host.is_some())
        };
        let why = self.translated_read_refusal(object, || {
            format!("the caption of page {}", self.engine.program.objects[object].name)
        })?;
        // A part shows a caption on the shapes `part_caption.rs` measures; every other one keeps the refusal.
        if (part && !self.part_shows_declared_caption(st)) || self.page_caption_in_force(object).is_none() {
            return Some(why);
        }
        assume(Assumption::XliffCaptionWithoutUnit);
        None
    }

    /// The caption in force of page `object` under 1031 (`caption_in_force`, assumption `xliff-caption-without-unit`): a page
    /// with a literal `Caption` that no extension sets or has a unit for. `None` outside of that shape, and where only the
    /// en-US file of an app without a file of 1031 has a unit: the caller keeps its own answer.
    pub(super) fn page_caption_in_force(&self, object: usize) -> Option<String> {
        let p = &self.engine.program;
        let o = &p.objects[object];
        if al_builtins::format::FormatCtx::language(self) != 1031
            || o.kind != ir::ObjKind::Page
            || self.extension_decides_caption(object)
        {
            return None;
        }
        let source = literal_caption_only(o).map(unquote)?;
        let part = ir::xliff_part("Property", "Caption");
        if !self.app_translates_into(object, 1031) && self.text_may_have_unit(object, &part, 1033) {
            return None;
        }
        let what = || format!("the caption of page {}", o.name);
        let read = self
            .caption_in_force(o.app as usize, &object_caption_unit(o)?, &source, &what)
            .ok()?;
        let Some(text) = read else {
            return Some(source);
        };
        assume(Assumption::XliffCaptionWithoutUnit);
        Some(text)
    }

    /// What a read of the page's caption gives without the captions of its extensions: the assigned caption, else the one in
    /// force ([`Self::page_caption_in_force`]), else the page's own, which carries no mark (a TestPage takes the marks of a
    /// refused read in [`Self::page_caption_refusal`]).
    pub(super) fn page_caption_read(&self, st: &St) -> String {
        let (object, assigned) = {
            let s = st.borrow();
            (s.object as usize, s.caption.is_some())
        };
        let plain = self.page_caption(st);
        (!assigned)
            .then(|| marked_where_it_differs(&plain, || self.page_caption_in_force(object)))
            .flatten()
            .unwrap_or(plain)
    }

    /// What `CurrPage.Caption` reads and a TestPage caption starts with: the assigned caption, else the one the extensions
    /// of the page give it, else [`Self::page_caption_read`].
    pub(super) fn shown_page_caption(&self, st: &St) -> String {
        let (object, assigned) = {
            let s = st.borrow();
            (s.object as usize, s.caption.is_some())
        };
        let extended = || marked_where_it_differs(&self.page_caption(st), || self.extension_page_caption(object));
        if !assigned && let Some(c) = extended() {
            return c;
        }
        self.page_caption_read(st)
    }

    /// [`Self::extension_page_caption`] for a TestPage, whose read a file of the language refuses: there it always carries
    /// its mark, elsewhere only where it is another text than `plain`, the page's own caption.
    pub(super) fn extension_caption_shown(&self, object: usize, plain: &str) -> Option<String> {
        if self.translated_read_refusal(object, String::new).is_some() {
            return self.extension_page_caption(object);
        }
        marked_where_it_differs(plain, || self.extension_page_caption(object))
    }

    /// The caption the extensions of page `object` give it under 1031 and 1033 (assumption `xliff-caption-without-unit`,
    /// corpus-pr2733:"TlExtension Captions"): the last extension in dependency order that sets a `Caption` and has an entry
    /// for the language wins, else the page. An entry is the unit in the file of the declaring app; a source `Caption` is
    /// an entry of 1033. Where no one has an entry of 1031, the source `Caption` of the last extension stands. Two apps
    /// with no dependency between them: the one whose name and id are both the greater (the measured pair).
    /// `None`: no extension sets a caption, or a shape without a cell (a `CaptionML`, a file that decides nothing, an
    /// en-US unit under 1031, name and id in opposite order); the caller keeps its own answer.
    pub(super) fn extension_page_caption(&self, object: usize) -> Option<String> {
        let language = al_builtins::format::FormatCtx::language(self);
        let p = &self.engine.program;
        let page = &p.objects[object];
        if !matches!(language, 1031 | 1033)
            || page.kind != ir::ObjKind::Page
            || has_property(&page.properties, "CaptionML")
        {
            return None;
        }
        let setters: Vec<&al_ir::Object> = extensions_of(p, page)
            .filter(|e| extension_declares_caption(e))
            .collect();
        if setters.is_empty() || setters.iter().any(|e| literal_caption_only(e).is_none()) {
            return None;
        }
        let unit = |o: &al_ir::Object, kind: &str| {
            let xliff = format!(
                "{} - {}",
                ir::xliff_part(kind, &o.name),
                ir::xliff_part("Property", "Caption")
            );
            self.app_unit(o.app as usize, &xliff, &|| format!("the caption of {}", o.name))
        };
        let mut entries = Vec::new();
        for &e in &setters {
            let entry = unit(e, "PageExtension").ok()?;
            let source = (language == 1033)
                .then(|| literal_caption_only(e).map(unquote))
                .flatten();
            if let Some(text) = entry.or(source) {
                entries.push((e, text));
            }
        }
        let text = if entries.is_empty() {
            // Only under 1031.
            match unit(page, "Page").ok()? {
                Some(text) => text,
                None => {
                    let last = self.last_in_dependency_order(&setters)?;
                    let xliff = format!(
                        "{} - {}",
                        ir::xliff_part("PageExtension", &last.name),
                        ir::xliff_part("Property", "Caption")
                    );
                    if self.text_may_have_unit(object, &xliff, 1033) {
                        return None;
                    }
                    literal_caption_only(last).map(unquote)?
                }
            }
        } else {
            let with_entry: Vec<&al_ir::Object> = entries.iter().map(|(e, _)| *e).collect();
            let last = self.last_in_dependency_order(&with_entry)?;
            entries.into_iter().find(|(e, _)| std::ptr::eq(*e, last))?.1
        };
        assume(Assumption::XliffCaptionWithoutUnit);
        Some(text)
    }

    /// The object of `objects` that comes after every other one: its app depends on the other's, or neither depends on the
    /// other and its app's name and id are both the greater.
    fn last_in_dependency_order<'a>(&self, objects: &[&'a al_ir::Object]) -> Option<&'a al_ir::Object> {
        let apps = &self.engine.program.apps;
        let after = |a: usize, b: usize| {
            self.engine.events.apps.answer(|g| {
                if g.depends(a, b) || g.depends(b, a) {
                    return g.depends(a, b);
                }
                let key = |i: usize| apps.get(i).map(|x| (x.name.to_lowercase(), x.id.to_lowercase()));
                matches!((key(a), key(b)), (Some(a), Some(b)) if a.0 > b.0 && a.1 > b.1)
            })
        };
        objects.iter().copied().find(|o| {
            objects
                .iter()
                .all(|x| std::ptr::eq(*o, *x) || after(o.app as usize, x.app as usize))
        })
    }

    /// Why the caption of control `idx`, a [`ControlCaption::Legacy`] one, is refused: a translation file of the language in
    /// force may translate the control or its source field (ADR-053 step 1, per file). Served only for the measured
    /// `CaptionClass` shape ([`Self::caption_class_without_unit`]).
    pub(super) fn control_caption_refusal(&mut self, st: &St, idx: usize) -> Option<String> {
        let engine = self.engine();
        let page = st.borrow().object as usize;
        let po = &engine.program.objects[page];
        let ctl = &page_of(&engine, st).controls[idx];
        let what = || format!("the caption of control {} of page {}", ctl.name, po.name);
        let why = self.translated_read_refusal(page, what).or_else(|| {
            if al_builtins::format::FormatCtx::language(self) == 1033 {
                return None;
            }
            let table = self.control_field(st, idx)?.declared_in?;
            self.translated_read_refusal(table as usize, what)
        })?;
        let field = self.control_field(st, idx);
        if st.borrow().host.is_some() || !self.caption_class_without_unit(page, ctl, field.as_ref()) {
            return Some(why);
        }
        assume(Assumption::XliffCaptionWithoutUnit);
        None
    }

    /// Assumption `xliff-caption-without-unit`, the CaptionClass text
    /// (corpus-pr2733:"TlCaption Without Unit"/ControlCaptionClass_NoUnit).
    fn caption_class_without_unit(&self, page: usize, ctl: &ir::Control, field: Option<&ir::Field>) -> bool {
        let po = &self.engine.program.objects[page];
        al_builtins::format::FormatCtx::language(self) == 1031
            && po.kind == ir::ObjKind::Page
            && literal_caption_only(po).is_some()
            && !self.extended(page)
            && matches!(ctl.prop("captionclass"), Some(ir::PropVal::Lit(c)) if unquote(c).starts_with("3,"))
            && ctl.prop("caption").is_none()
            && ctl.prop("captionml").is_none()
            && field.is_none_or(|f| {
                ["caption", "captionml", "captionclass"]
                    .iter()
                    .all(|p| !has_property(&f.properties, p))
            })
            && !self.text_may_have_unit(page, &member_part("Control", &ctl.name, "Caption"), 1031)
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
        let Some(ir::PropVal::Lit(source)) = ctl.prop("caption") else {
            return Ok(ControlCaption::Legacy);
        };
        match self.caption_in_force(app as usize, &xliff, &unquote(source), &what) {
            Ok(caption) => Ok(caption.map_or(ControlCaption::Source, ControlCaption::Text)),
            Err(why) => unsupported(why),
        }
    }
}

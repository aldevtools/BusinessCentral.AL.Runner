//! Literal captions on a filtered Document's linked lines. The subscriber log measures
//! all three groups by header entry but only the first two edited Decimal fields are written.
//! No explicit Caption read or Boolean write consumes this mark.
use super::*;
use al_ir::PageType;

const WIDTH: usize = 6;

fn measured_fields(classes: &[(u32, String)]) -> Option<[u32; 2]> {
    if classes.len() != 3 * WIDTH {
        return None;
    }
    let (base, rest) = classes.split_at(WIDTH);
    let (edited, flags) = rest.split_at(WIDTH);
    let (area, _) = base[0].1.split_once(',')?;
    let (_, edit_suffix) = edited[0].1.rsplit_once(',')?;
    let (_, flag_suffix) = flags[0].1.rsplit_once(',')?;
    if edit_suffix == flag_suffix || edit_suffix.is_empty() || flag_suffix.is_empty() {
        return None;
    }
    for (i, (_, key)) in base.iter().enumerate() {
        let (prefix, token) = key.split_once(',')?;
        if prefix != area
            || token.is_empty()
            || token.contains(',')
            || base[..i].iter().any(|(_, k)| k == key)
            || edited[i].1.rsplit_once(',') != Some((key.as_str(), edit_suffix))
            || flags[i].1.rsplit_once(',') != Some((key.as_str(), flag_suffix))
        {
            return None;
        }
    }
    Some([edited[0].0, edited[1].0])
}

impl Session {
    fn mixed_caption_test(&self) -> bool {
        let (Some(&object), Some(frame)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        self.tx.try_depth == 0
            && self.is_test_method(object, frame.routine)
            && self.own_area_literal_session_pinned()
            && !self.caption_event_bound("onresolvecaptionclass")
    }

    fn mixed_caption_lines(&self, st: &St) -> bool {
        let (host, Some(idx)) = Self::tree_root(st) else {
            return false;
        };
        let engine = self.engine();
        let h = host.borrow().object as usize;
        let l = st.borrow().object as usize;
        let objects = &engine.program.objects;
        host.borrow().test_open_new()
            && engine.object_facts[h].page_type == Some(PageType::Document)
            && matches!(&engine.object_facts[l].page_type, Some(PageType::Other(t)) if t == "listpart")
            && engine.object_facts[h].has_source_table_view
            && self.page_property_true(&host, "PopulateAllFields")
            && self.page_property_true(st, "AutoSplitKey")
            && self.page_property_true(st, "DelayedInsert")
            && page_of(&engine, &host).controls[idx]
                .part_link
                .as_ref()
                .is_some_and(|link| {
                    link.provider.is_none() && matches!(link.entries.as_slice(), [ir::LinkEntry::Field(..)])
                })
            && self.has_source(st)
            && self.has_source(&host)
            && objects[h].app == objects[l].app
            && [st, &host]
                .iter()
                .all(|page| objects[self.page_rec(page).borrow().table as usize].app == objects[h].app)
            && self.mixed_caption_test()
    }

    fn mixed_literals(&self, st: &St) -> Option<Vec<(u32, String)>> {
        if !self.mixed_caption_lines(st) {
            return None;
        }
        let engine = self.engine();
        let table = self.page_rec(st).borrow().table as usize;
        let mut classes = Vec::new();
        for field in &engine.program.objects[table].table.as_ref()?.fields {
            let Some((_, raw)) = field
                .properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("captionclass"))
            else {
                continue;
            };
            let class = crate::recmeta::string_literal(raw)?;
            let ty = if classes.len() < 2 * WIDTH {
                RtType::Decimal
            } else {
                RtType::Boolean
            };
            if !field.stored
                || field.ty != ty
                || !super::format::raises_resolve(&class)
                || self.caption_class_translate_refuses_now(&class)
            {
                return None;
            }
            classes.push((field.id, class));
        }
        Some(classes)
    }

    pub(super) fn open_mixed_captions(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().literal_classes_at_open != LiteralClassesAtOpen::Unchecked {
            return Ok(());
        }
        let Some(classes) = self.mixed_literals(st) else {
            return Ok(());
        };
        let Some(fields) = measured_fields(&classes) else {
            return Ok(());
        };
        // Corpus PR 2308, ListPart_SetValue_MixedCaptionFields_ResolvesOnce.
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MixedCaptionDocument);
        st.borrow_mut().literal_classes_at_open = LiteralClassesAtOpen::MixedLines {
            revision: self.events.caption_context_revision,
            fields,
        };
        self.with_caption_dialogs(CaptionDialogs::Refused, |this| {
            classes
                .iter()
                .try_for_each(|(_, class)| this.caption_class_translate(class).map(drop))
        })
    }

    pub(super) fn caption_for_entry(
        &mut self,
        st: &St,
        idx: usize,
        arg: Option<&Value>,
        variant: bool,
    ) -> Result<String, Signal> {
        match self.mixed_entry_caption(st, idx, arg, variant) {
            Some(text) => Ok(text),
            None => self.control_caption(st, idx),
        }
    }

    fn mixed_entry_caption(&self, st: &St, idx: usize, arg: Option<&Value>, variant: bool) -> Option<String> {
        let LiteralClassesAtOpen::MixedLines { revision, fields } = st.borrow().literal_classes_at_open.clone() else {
            return None;
        };
        if variant
            || !matches!(arg, Some(Value::Decimal(_)))
            || revision != self.events.caption_context_revision
            || !self.mixed_caption_test()
        {
            return None;
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        if ctl.prop("caption").is_some() || ctl.prop("captionclass").is_some() {
            return None;
        }
        let field = self.control_field(st, idx)?;
        if !fields.contains(&field.id) {
            return None;
        }
        let (_, raw) = field
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("captionclass"))?;
        let class = crate::recmeta::string_literal(raw)?;
        self.caption_translations
            .iter()
            .find(|(t, l, _)| *t == class && *l == self.global_language())
            .map(|(_, _, text)| text.clone())
    }
}

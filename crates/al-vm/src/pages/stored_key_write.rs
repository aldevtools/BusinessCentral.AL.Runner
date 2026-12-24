//! `TestField.SetValue` on the primary key field of a row the page has loaded: BC changes nothing.
//!
//! The control keeps its value and nothing is raised, also for a text longer than the field (assumption
//! `testpage-stored-key-setvalue`, corpus-pr2506:"TVM Tests", corpus-pr2631:"TVM Tests"; corpus:"RBK Rename Blank Shapes"/PageClose_FromBlank). The
//! deciding fact is the key: a field outside it is written.
//!
//! Only the measured shapes are served; every other one keeps the ordinary write. The page is one the test opened (not a
//! part), a Card or List with a row under the cursor that is stored as Rec holds it, and no pending edit, new row or
//! built-in mode switch. It has no extension, no `CurrPage.Editable` call, no subscriber to its events and no property
//! beyond the plain ones. Over a stored table it has no trigger; over a temporary one only OnOpenPage, which left the
//! view as it was. A Card with parts is open in View mode, and each part is shown, a temporary ListPart with no
//! link, plain properties, the measured triggers, and no extension, subscriber or `CurrPage.Editable` call. The key is a single Code field with no property
//! on it, its control or their groups beyond names and captions, and no validate trigger, subscriber or TableRelation.
//!
//! Entry point: `stored_key_write_ignored` (by `test_control_op` in `controls.rs`).

use al_ir::PageType;

use super::*;

/// The control, group and field properties the measured pages and tables carry; any other one is not measured.
const INERT: [&str; 4] = ["applicationarea", "caption", "tooltip", "dataclassification"];

/// The same for the page's own properties.
const PAGE_INERT: [&str; 6] = [
    "pagetype",
    "sourcetable",
    "sourcetabletemporary",
    "applicationarea",
    "usagecategory",
    "caption",
];

/// Every page event a subscriber could run code on before or after the write; none is measured.
const PAGE_EVENTS: [&str; 8] = [
    "onopenpageevent",
    "onaftergetrecordevent",
    "onaftergetcurrrecordevent",
    "onnewrecordevent",
    "oninsertrecordevent",
    "onmodifyrecordevent",
    "onqueryclosepageevent",
    "onclosepageevent",
];

/// The triggers of the part the measured cells carry.
const PART_TRIGGERS: [&str; 4] = ["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"];

fn plain_properties(engine: &Engine, object: usize) -> bool {
    engine.program.objects[object]
        .properties
        .iter()
        .all(|(k, _)| PAGE_INERT.iter().any(|i| k.eq_ignore_ascii_case(i)))
}

fn inert<'a>(mut names: impl Iterator<Item = &'a String>) -> bool {
    names.all(|n| INERT.iter().any(|i| n.eq_ignore_ascii_case(i)))
}

impl Session {
    pub(super) fn stored_key_write_ignored(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        if !self.measured_key_page(st)? {
            return Ok(false);
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ctl = &page.controls[idx];
        let ir::Binding::Field(pos) = ctl.binding else {
            return Ok(false);
        };
        let mut groups = std::iter::successors(ctl.parent, |p| page.controls[*p].parent);
        if ctl.trigger("onvalidate").is_some()
            || !ctl.ext_triggers.is_empty()
            || !inert(ctl.props.iter().map(|(k, _)| k))
            || !groups.all(|g| inert(page.controls[g].props.iter().map(|(k, _)| k)))
        {
            return Ok(false);
        }
        let table = self.table(&self.page_rec(st))?;
        // The declaration with its triggers and relation; table extensions' `modify` triggers are on it too.
        let Some(field) = engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(pos))
        else {
            return Ok(false);
        };
        if table.keys.first().map(Vec::as_slice) != Some(&[pos][..])
            || !matches!(field.ty, RtType::Code(_))
            || field.relation
            || !self
                .control_field(st, idx)
                .is_some_and(|f| inert(f.properties.iter().map(|(k, _)| k)))
            || field.on_validate.is_some()
            || !field.ext_before_validate.is_empty()
            || !field.ext_after_validate.is_empty()
        {
            return Ok(false);
        }
        let page_object = st.borrow().object as usize;
        for event in ["onbeforevalidateevent", "onaftervalidateevent"] {
            if self.listened(&table, event, Some(&field.name))?
                || self.has_listeners(page_object, event, Some(&ctl.name))?
                || self.has_listeners(page_object, event, Some(&field.name))?
            {
                return Ok(false);
            }
        }
        // Last, as it reads the table: code that changed Rec without storing it, or a row deleted since it was loaded.
        let rec = self.page_rec(st);
        self.row_stored_unchanged(&rec)
    }

    /// A part of the written page as measured: a temporary ListPart, shown by a part control with no link or other
    /// property, with no extension, no `CurrPage.Editable` call, no subscriber and only the measured triggers.
    fn measured_part(&mut self, engine: &Engine, host: &ir::Page, control: usize, child: &St) -> Result<bool, Signal> {
        let object = child.borrow().object as usize;
        let part = page_of(engine, child);
        if !std::iter::successors(Some(control), |p| host.controls[*p].parent)
            .all(|p| inert(host.controls[p].props.iter().map(|(k, _)| k)))
            || engine.object_facts[object].page_type != Some(PageType::from_text("listpart"))
            || !plain_properties(engine, object)
            || !part.extensions.is_empty()
            || part.dropped_parts != 0
            || !part.triggers.iter().all(|(t, _)| PART_TRIGGERS.contains(&t.as_str()))
            || child.borrow().open_editable != OpenEditable::Unset
            || !self.page_rec(child).borrow().temporary
        {
            return Ok(false);
        }
        for event in PAGE_EVENTS {
            if self.has_listeners(object, event, None)? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// The page half of the gate: the page, its state and the row it holds.
    fn measured_key_page(&mut self, st: &St) -> Result<bool, Signal> {
        let (parts, view) = {
            let s = st.borrow();
            let pending = |p: &PageState| p.dirty || p.left_opened_shape || p.editable_off || p.editable_set_after_open;
            if s.host.is_some()
                || s.cursor != Cursor::Row
                || !s.opened_by_test
                || s.caught_by_trap
                || s.mode_switched_since_open
                || s.modal
                || s.open_editable != OpenEditable::Unset
                || pending(&s)
                || s.parts.iter().any(|(_, c)| pending(&c.borrow()))
            {
                return Ok(false);
            }
            // A hidden part opens and runs its triggers too; none is measured.
            if !s.hidden_parts.is_empty() {
                return Ok(false);
            }
            (s.parts.clone(), s.mode == PageMode::View)
        };
        if !self.has_source(st) || self.is_request_page(st) {
            return Ok(false);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let rec = self.page_rec(st);
        let (temporary, untouched_view) = {
            let r = rec.borrow();
            let untouched = r.filters.is_empty() && r.key == 0 && r.ascending && r.marks.is_empty() && !r.marked_only;
            (r.temporary, untouched)
        };
        let measured_kind = match engine.object_facts[object].page_type {
            Some(PageType::Card) => parts.is_empty() || view,
            Some(PageType::List) => parts.is_empty(),
            _ => false,
        };
        // A temporary page's OnOpenPage fills the table; a filter or another key it leaves behind is not measured.
        let triggers_measured = match temporary {
            true => untouched_view && page.triggers.iter().all(|(t, _)| t.as_str() == "onopenpage"),
            false => page.triggers.is_empty(),
        };
        // `dropped_parts` counts the system parts and user controls the part lists leave out.
        // A page property such as ModifyAllowed or Editable changes what the ordinary write does; none is measured.
        if !measured_kind
            || !triggers_measured
            || !page.extensions.is_empty()
            || page.dropped_parts != 0
            || !plain_properties(&engine, object)
        {
            return Ok(false);
        }
        for (control, child) in &parts {
            if !self.measured_part(&engine, page, *control, child)? {
                return Ok(false);
            }
        }
        for event in PAGE_EVENTS {
            if self.has_listeners(object, event, None)? {
                return Ok(false);
            }
        }
        Ok(true)
    }
}

//! `TestField.SetValue` on the primary key field of a row the page has loaded: BC changes nothing.
//!
//! The control keeps its value and nothing is raised, also for a text longer than the field (assumption
//! `testpage-stored-key-setvalue`, corpus-pr2506:"TVM Tests", corpus-pr2631:"TVM Tests"; corpus:"RBK Rename Blank Shapes"/PageClose_FromBlank). The
//! deciding fact is the key: a field outside it is written.
//!
//! Only the measured shapes are served; every other one keeps the ordinary write. Measured: a single Code key; a Card or
//! List over a stored or temporary table, or a ListPart over a temporary one on a Card; a row under the cursor; a page the test opened with
//! OpenView or OpenEdit; no edit pending on the page, its host or parts; no new row or built-in mode switch since it
//! opened; no page property beyond the plain ones; no
//! page trigger beyond the ones measured for that kind of page (`*_TRIGGERS`); a `CurrPage.Editable` call only as measured on
//! a stored Card without parts (in OnInit, or `true` in OnOpenPage); no property on the field,
//! the control or its groups beyond names and captions; no validate trigger, validate subscriber or TableRelation. Table
//! modify and rename triggers do not run for the ignored write.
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

// The page triggers measured, by the kind of page that carried them.
const CARD_TRIGGERS: [&str; 6] = [
    "oninit",
    "onopenpage",
    "onaftergetrecord",
    "onaftergetcurrrecord",
    "onmodifyrecord",
    "onqueryclosepage",
];
const LIST_TRIGGERS: [&str; 5] = [
    "onopenpage",
    "onaftergetrecord",
    "onaftergetcurrrecord",
    "onmodifyrecord",
    "onqueryclosepage",
];
const PART_TRIGGERS: [&str; 4] = ["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"];
/// A page over a temporary table, and a page with parts.
const OTHER_TRIGGERS: [&str; 1] = ["onopenpage"];
/// Page extension triggers, measured on a stored Card only.
const EXT_TRIGGERS: [&str; 2] = ["onopenpage", "onmodifyrecord"];

fn inert<'a>(mut names: impl Iterator<Item = &'a String>) -> bool {
    names.all(|n| INERT.iter().any(|i| n.eq_ignore_ascii_case(i)))
}

impl Session {
    pub(super) fn stored_key_write_ignored(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let top = host.clone().unwrap_or_else(|| st.clone());
        {
            let s = st.borrow();
            let t = top.borrow();
            let opened = t.opened_by_test && !t.caught_by_trap && !t.mode_switched_since_open;
            // `CurrPage.Editable(false)` after OnInit is not measured (OnInit, and `true` in OnOpenPage, are).
            let pending = |p: &PageState| p.dirty || p.left_opened_shape || p.editable_off || p.editable_set_after_open;
            if s.cursor != Cursor::Row
                || !opened
                || t.modal
                || t.host.is_some()
                || pending(&t)
                || t.parts.iter().any(|(_, c)| !Rc::ptr_eq(c, st) && pending(&c.borrow()))
                || pending(&s)
            {
                return Ok(false);
            }
        }
        if !self.has_source(st) || self.is_request_page(st) {
            return Ok(false);
        }
        let engine = self.engine();
        let page_type = |p: &St| engine.object_facts[p.borrow().object as usize].page_type.clone();
        // A page property such as ModifyAllowed or Editable changes what the ordinary write does; none is measured.
        // Page triggers and `CurrPage.Editable` calls outside the measured ones keep the ordinary write too.
        let plain = |this: &Self, p: &St| {
            let object = &engine.program.objects[p.borrow().object as usize];
            let page = page_of(&engine, p);
            let (part, has_parts, open_editable) = {
                let s = p.borrow();
                (s.host.is_some(), !s.parts.is_empty(), s.open_editable)
            };
            let stored_alone = !part && !has_parts && !this.page_rec(p).borrow().temporary;
            let card = page_type(p) == Some(PageType::Card);
            let triggers: &[&str] = match () {
                _ if part => &PART_TRIGGERS,
                _ if !stored_alone => &OTHER_TRIGGERS,
                _ if card => &CARD_TRIGGERS,
                _ => &LIST_TRIGGERS,
            };
            // Measured in OnInit and OnOpenPage of a stored Card without parts.
            (open_editable == OpenEditable::Unset || stored_alone && card)
                && object
                    .properties
                    .iter()
                    .all(|(k, _)| PAGE_INERT.iter().any(|i| k.eq_ignore_ascii_case(i)))
                && page.triggers.iter().all(|(t, _)| triggers.contains(&t.as_str()))
                && page
                    .ext_triggers
                    .iter()
                    .all(|(t, ..)| stored_alone && card && EXT_TRIGGERS.contains(&t.as_str()))
        };
        let measured_page = match &host {
            None => plain(self, st) && matches!(page_type(st), Some(PageType::Card | PageType::List)),
            Some(h) => {
                let controls = &page_of(&engine, h).controls;
                page_type(h) == Some(PageType::Card)
                    && self.has_source(h)
                    && plain(self, h)
                    && plain(self, st)
                    && h.borrow()
                        .parts
                        .iter()
                        // The part control and every group around it.
                        .any(|(c, child)| {
                            Rc::ptr_eq(child, st)
                                && std::iter::successors(Some(*c), |p| controls[*p].parent)
                                    .all(|p| inert(controls[p].props.iter().map(|(k, _)| k)))
                        })
                    && page_type(st) == Some(PageType::from_text("listpart"))
                    && self.page_rec(st).borrow().temporary
            }
        };
        let page = page_of(&engine, st);
        let ctl = &page.controls[idx];
        let ir::Binding::Field(pos) = ctl.binding else {
            return Ok(false);
        };
        let mut groups = std::iter::successors(ctl.parent, |p| page.controls[*p].parent);
        if !measured_page
            || ctl.trigger("onvalidate").is_some()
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
        Ok(true)
    }
}

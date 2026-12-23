//! `TestField.SetValue` on the primary key field of a row the page has loaded: BC changes nothing.
//!
//! The control keeps its value and nothing is raised, also for a text longer than the field, on OpenView, OpenEdit and a
//! page run with RunPageMode = View, over a stored or temporary source, on a Card, a List or a part (assumption
//! `testpage-stored-key-setvalue`, corpus-pr2506:"TVM Tests"; corpus:"RBK Rename Blank Shapes"/PageClose_FromBlank). The deciding fact is the key: a field outside it is written.
//! Shapes the probe does not measure keep the ordinary write: a composite or non-Code key (a composite one shows the value
//! and renames nothing, not served), a key with a validate trigger or subscriber (it runs), a TableRelation, a new row (also once the page stored it).
//!
//! Entry point: `stored_key_write_ignored` (by `test_control_op` in `controls.rs`).

use super::*;

impl Session {
    pub(super) fn stored_key_write_ignored(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        {
            let s = st.borrow();
            // A row the page started itself (OpenNew, New()) stays unmeasured after it is stored: `draft_start` holds then.
            let started = |p: &PageState| p.draft || p.draft_start.is_some();
            let host_is_new = s
                .host
                .as_ref()
                .and_then(|(h, _)| h.upgrade())
                .is_some_and(|h| started(&h.borrow()));
            if started(&s) || s.cursor != Cursor::Row || s.typed_before_key || s.lookup_setting_value || host_is_new {
                return Ok(false);
            }
        }
        if !self.has_source(st) || self.is_request_page(st) {
            return Ok(false);
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let ir::Binding::Field(pos) = ctl.binding else {
            return Ok(false);
        };
        if ctl.trigger("onvalidate").is_some()
            || !ctl.ext_triggers.is_empty()
            || ["editable", "tablerelation", "valuesallowed"]
                .iter()
                .any(|p| ctl.prop(p).is_some())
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

//! `TestField.SetValue` on the primary key field of a row the page has loaded: BC changes nothing.
//!
//! The control keeps its value and nothing is raised, also for a text longer than the field (assumption
//! `testpage-stored-key-setvalue`, corpus-pr2506:"TVM Tests", corpus-pr2631:"TVM Tests", corpus-pr2702:"TVS Tests",
//! corpus-pr2730:"TVR Tests", corpus-pr2767:"TVE Tests"). A new or edited host row, a sibling part's pending edit and a part's pending row under a host
//! key are saved as before any write. One rule on the row the page is left on: it holds a stored row (loaded, or inserted by
//! the page), not a blank new line nor a blank key on a page in create mode that has parts or on the Card
//! of `blank_key_retyped.rs`, and the control shows its single Code
//! primary key.
//! The assumption is marked at the write, or, where only a later call could show what it left, at that call
//! (`key_write_unseen_until_a_later_call`).
//! Page triggers and what they left, properties, extensions, subscribers, `CurrPage.Editable`, pending edits and the way
//! the row was reached make no difference (the same cells). A part counts in the content area of a Card or Document host. A field outside the
//! key is written. Not measured, so written as before: a composite key, a key of another type, a validate
//! trigger or subscriber or TableRelation on the key, a property on the key, its control or their groups beyond names and
//! captions, a lookup page, a request page, other page types and other hosts.
//! The same rule keeps a Card host's key between two part filters
//! (corpus-pr2673:"LT PFU Tests"/OpenEdit_Card_HostSetValueNoBetweenFilters and its five siblings).
//!
//! Entry point: `ignore_stored_key_write` (by `test_control_op` in `controls.rs`).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_ir::PageType;

use super::*;

/// The control, group and field properties the measured pages and tables carry; any other one is not measured.
const INERT: [&str; 4] = ["applicationarea", "caption", "tooltip", "dataclassification"];

fn inert<'a>(mut names: impl Iterator<Item = &'a String>) -> bool {
    names.all(|n| INERT.iter().any(|i| n.eq_ignore_ascii_case(i)))
}

impl Session {
    /// Whether the write is one BC ignores; if so, does what BC does for it all the same.
    pub(super) fn ignore_stored_key_write(
        &mut self,
        st: &St,
        idx: usize,
        value: Option<&Value>,
    ) -> Result<bool, Signal> {
        if !self.stored_key_write_ignored(st, idx)? {
            return Ok(false);
        }
        // Before the saves, so that a test which catches one of their errors is flagged too.
        // Where nothing can see yet what the write left, the mark waits for the call that can (`see_unseen_key_write`).
        if self.key_write_unseen_until_a_later_call(st, idx, value)? {
            st.borrow_mut().unseen_key_write = true;
        } else {
            assume(Assumption::TestpageStoredKeySetvalue);
        }
        // A control write ends the shape `next_held_row_read` reads in, as in `set_value_reading_held_row`.
        st.borrow_mut().next_held_row = None;
        if st.borrow().host.is_some() {
            self.save_unsaved_host_first(st)?;
            self.save_sibling_parts(st)?;
        }
        // A stored host's pending edit, or a part's pending row under a host key, is saved as before any write.
        self.save_before_host_edit(st)?;
        // A header reread a part's DrillDown left runs, and the focus moves to the control, as for any SetValue.
        self.refresh_host_before_set_value(st, idx, PageMethod::SetValue)?;
        self.activate_for_set_value(st, idx)?;
        Ok(true)
    }

    /// Whether only a later call on the page could show what the ignored write left: a page the test opened itself, over a
    /// temporary source with no parts, with no page code but OnOpenPage, no modify or rename code on the table, a temporary
    /// table no other variable shares and a value the key holds. The database is untouched, so
    /// a test that writes and only closes ends alike either way (corpus:"LT PnG Temp Source"/NewRowOfTheTemporarySource
    /// pins that the write raises nothing).
    fn key_write_unseen_until_a_later_call(
        &mut self,
        st: &St,
        idx: usize,
        value: Option<&Value>,
    ) -> Result<bool, Signal> {
        // A text longer than the key raises in the ordinary write and not here: the write itself shows that.
        let fits = matches!(
            (self.control_field(st, idx).map(|f| f.ty.clone()), value),
            (Some(RtType::Code(max)), Some(Value::Text(v) | Value::Code(v)))
                if max.is_none_or(|m| v.chars().count() <= m as usize)
        );
        if !fits {
            return Ok(false);
        }
        {
            let s = st.borrow();
            if !s.opened_by_test
                || s.modal
                || s.caught_by_trap
                || s.host.is_some()
                || !s.parts.is_empty()
                || !s.hidden_parts.is_empty()
            {
                return Ok(false);
            }
        }
        // A temporary table that a variable outside the page shares (`Copy(x, true)`, either way) is read without a page
        // call.
        if self
            .page_rec(st)
            .borrow()
            .temp_id
            .as_ref()
            .is_some_and(|t| t.sharers() > 1)
        {
            return Ok(false);
        }
        if !self.page_rec(st).borrow().temporary || self.declares_record_trigger(st, &["onmodify", "onrename"]) {
            return Ok(false);
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        if page.triggers.iter().any(|(n, _)| n != "onopenpage") || !page.ext_triggers.is_empty() {
            return Ok(false);
        }
        let object = st.borrow().object as usize;
        for event in [
            "onopenpageevent",
            "onqueryclosepageevent",
            "onclosepageevent",
            "onmodifyrecordevent",
            "oninsertrecordevent",
            "onaftergetrecordevent",
            "onaftergetcurrrecordevent",
        ] {
            if self.has_listeners(object, event, None)? {
                return Ok(false);
            }
        }
        let table = self.table(&self.page_rec(st))?;
        for when in ["onbefore", "on", "onafter"] {
            for op in ["modify", "rename"] {
                if !self.ext_triggers(&table, &format!("{when}{op}")).is_empty() {
                    return Ok(false);
                }
            }
        }
        for event in [
            "onbeforemodifyevent",
            "onaftermodifyevent",
            "onbeforerenameevent",
            "onafterrenameevent",
        ] {
            if self.listened(&table, event, None)? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// The test makes call `method` on `st`: any call but `Close` can show what an ignored key write left, so the write's
    /// assumption is marked now.
    pub(super) fn see_unseen_key_write(st: &St, method: PageMethod) {
        if method != PageMethod::Close && std::mem::take(&mut st.borrow_mut().unseen_key_write) {
            assume(Assumption::TestpageStoredKeySetvalue);
        }
    }

    fn stored_key_write_ignored(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        {
            let s = st.borrow();
            // A blank new line takes the key (corpus-pr2702:"TVS Tests"); a lookup page is not measured.
            if s.cursor != Cursor::Row || s.draft || s.lookup {
                return Ok(false);
            }
        }
        if !self.has_source(st) || self.is_request_page(st) {
            return Ok(false);
        }
        let engine = self.engine();
        // A part is measured in the content area of a Card and a Document host (corpus-pr2702:"TVS Tests",
        // corpus-pr2730:"TVR Tests"). In the FactBoxes BC shows the typed key and stores nothing
        // (corpus-pr2767:"TVE Tests"/TestField_SetValue_FactBoxListPart_PartKey_Other_ShowsKeyStoresNothing), so the write is not ignored there.
        let host = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, i)| h.upgrade().map(|h| (h, *i)));
        if host.is_some_and(|(h, i)| {
            let h = h.borrow();
            h.lookup
                || engine.program.objects[h.object as usize]
                    .page
                    .as_ref()
                    .is_some_and(|p| p.controls[i].factbox)
                || !matches!(
                    engine.object_facts[h.object as usize].page_type,
                    Some(PageType::Card | PageType::Document)
                )
        }) {
            return Ok(false);
        }
        let page_type = engine.object_facts[st.borrow().object as usize].page_type.clone();
        if !matches!(
            page_type,
            Some(PageType::Card | PageType::List | PageType::Document | PageType::Worksheet)
        ) && ![
            Some(PageType::from_text("listpart")),
            Some(PageType::from_text("cardpart")),
        ]
        .contains(&page_type)
        {
            return Ok(false);
        }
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
        // Last, as it reads the table: a row deleted since the page read it is not measured. Rec's other fields may differ
        // from the row (a trigger changed them without storing them).
        let rec = self.page_rec(st);
        // A row stored with a blank key is a stored row too: BC drops the key typed next
        // (corpus:"LT Part Link Unsaved Host"/PYB_NoPart_DescrFirstThenKey). On a new record's page with parts it is the ordinary write, where the parts
        // read after the key
        // (corpus:"LT PV Provider Matrix"/Provider_PartsAddedByPageExtensionInFactBoxes_OpenNew,
        // `parts.rs` `stored_blank_key_retyped`).
        let blank = matches!(&rec.borrow().fields[pos], Value::Code(k) if k.is_empty());
        if blank && st.borrow().mode == PageMode::New && page.controls.iter().any(|c| c.kind == ir::ControlKind::Part) {
            return Ok(false);
        }
        // The Card without parts keeps its own pinned route (`blank_key_retyped.rs`).
        if blank && self.takes_key_typed_on_stored_blank_row(st, pos)? {
            return Ok(false);
        }
        Ok(self.stored_row(&rec)?.is_some())
    }
}

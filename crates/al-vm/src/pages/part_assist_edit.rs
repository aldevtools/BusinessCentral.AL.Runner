//! AssistEdit on the primary-key control of an empty linked CardPart.
//!
//! Measured shape (pages/parts/TestCardPartAssistEditKey.al:11-38, fixtures TestCardPartAssistEditKey1Fixture*.al): a CardPart
//! with InsertAllowed = false, a stored source table keyed by one Code field, no OnAfterGetRecord or OnAfterGetCurrRecord, no
//! page extension and no subscriber, on a Document the test opened with OpenEdit (:52) linked by one `field(...)` entry on
//! that key; AssistEdit reads the filter's key in Rec before the row exists (:17-18). The part lands on the row
//! the trigger inserted only when Rec equals that stored row.
//!
//! Corpus PR 2105, pages/parts/TestOpenNewCardPartAssistEdit.al:146,166. A saved OpenNew Document uses the
//! same seed when the link matches its current field. The only other page trigger measured on the part and its
//! extension is OnAfterGetCurrRecord.
//! Its returned Rec can differ from the stored image; a shared non-null SystemId proves the trigger returned the row.

use super::*;
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;

pub(super) struct LinkedAssistSeed {
    field: usize,
    key: Value,
    blank: Value,
    saved_open_new: bool,
}

impl Session {
    pub(super) fn seed_empty_card_part_assist_edit(
        &mut self,
        st: &St,
        control: usize,
        method: PageMethod,
    ) -> Result<Option<LinkedAssistSeed>, Signal> {
        if method != PageMethod::AssistEdit {
            return Ok(None);
        }
        let engine = self.engine();
        let Some((host, part)) = st.borrow().host.clone() else {
            return Ok(None);
        };
        let Some(host) = host.upgrade() else {
            return Ok(None);
        };
        let host_open_edit = host.borrow().test_open_edit();
        let host_saved_open_new = {
            let state = host.borrow();
            state.open
                && state.opened_by_test
                && state.mode == PageMode::New
                && state.draft_from_open
                && !state.modal
                && state.host.is_none()
                && state.cursor == Cursor::Row
                && !state.draft
        };
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let part_matches_open_new = host_saved_open_new
            && !engine.events.any_subscriber_of(object)
            && page.triggers.iter().all(|(name, _)| name == "onaftergetcurrrecord")
            && page
                .ext_triggers
                .iter()
                .all(|(name, _, _)| name == "onaftergetcurrrecord");
        let matches_pin = host_open_edit
            && self.unextended_unsubscribed(st)
            && !self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord");
        if st.borrow().cursor != Cursor::None
            || st.borrow().draft
            || !self.has_source(st)
            || !(matches_pin || part_matches_open_new)
            || engine.object_facts[st.borrow().object as usize].page_type_lower() != "cardpart"
            || !effective_prop(&engine, st.borrow().object as usize, "InsertAllowed")?
                .is_some_and(|value| value.trim().eq_ignore_ascii_case("false"))
            || engine.object_facts[host.borrow().object as usize].page_type != Some(ir::PageType::Document)
        {
            return Ok(None);
        }
        let ir::Binding::Field(field) = page_of(&engine, st).controls[control].binding else {
            return Ok(None);
        };
        let Some(link) = &page_of(&engine, &host).controls[part].part_link else {
            return Ok(None);
        };
        let [ir::LinkEntry::Field(target, host_field)] = link.entries.as_slice() else {
            return Ok(None);
        };
        if link.provider.is_some() || link.view.is_some() || *target != field {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        if rec.borrow().temporary || self.table(&rec)?.keys[0].as_slice() != [field] {
            return Ok(None);
        }
        let (key, blank) = {
            let r = rec.borrow();
            let Value::Code(blank) = &r.fields[field] else {
                return Ok(None);
            };
            if !blank.is_empty() {
                return Ok(None);
            }
            let Some(key) = r.filters.iter().find_map(|f| match &f.expr {
                FilterExpr::Range(Some(Value::Code(a)), Some(Value::Code(b)))
                    if f.field == field && f.group == super::parts::LINK_GROUP && a == b && !a.is_empty() =>
                {
                    Some(Value::Code(a.clone()))
                }
                _ => None,
            }) else {
                return Ok(None);
            };
            (key, Value::Code(blank.clone()))
        };
        if part_matches_open_new {
            let header = self.page_rec(&host);
            if !Self::same_key(
                &header.borrow().fields[*host_field..=*host_field],
                std::slice::from_ref(&key),
            ) {
                return Ok(None);
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OpenNewDocumentLinkedAssistEdit);
        }
        rec.borrow_mut().fields[field] = key.clone();
        Ok(Some(LinkedAssistSeed {
            field,
            key,
            blank,
            saved_open_new: part_matches_open_new,
        }))
    }

    pub(super) fn finish_empty_card_part_assist_edit(
        &mut self,
        st: &St,
        linked_key: Option<LinkedAssistSeed>,
        completed: bool,
    ) -> Result<(), Signal> {
        if !completed {
            st.borrow_mut().refresh.cancel();
        }
        let Some(LinkedAssistSeed {
            field,
            key,
            blank,
            saved_open_new,
        }) = linked_key
        else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if st.borrow().cursor != Cursor::None
            || !Self::same_key(&rec.borrow().fields[field..=field], std::slice::from_ref(&key))
        {
            return Ok(());
        }
        // The pin returns the stored image. On the saved OpenNew path the stored SystemId also identifies the
        // returned row when its buffer differs. A trigger that left only the seeded key has no such identity.
        if completed
            && self.view_row_count(st)? == 1
            && let Some(stored) = self.stored_row(&rec)?
            && (Self::same_but_unwritten_blobs(&rec.borrow().fields, &stored)
                || (saved_open_new && self.linked_assist_returned_row(&rec, &stored)?))
        {
            st.borrow_mut().cursor = Cursor::Row;
            self.set_xrec_fields(st, stored);
        } else {
            rec.borrow_mut().fields[field] = blank;
        }
        Ok(())
    }
}

impl Session {
    fn linked_assist_returned_row(&self, rec: &Rec, stored: &[Value]) -> Result<bool, Signal> {
        let table = self.table(rec)?;
        let Some(id) = table.fields.iter().position(|f| f.id == 2_000_000_000) else {
            return Ok(false);
        };
        let row = rec.borrow();
        Ok(matches!((&row.fields[id], &stored[id]),
            (Value::Guid(buffer), Value::Guid(saved)) if buffer == saved && *buffer != [0; 16]))
    }
}

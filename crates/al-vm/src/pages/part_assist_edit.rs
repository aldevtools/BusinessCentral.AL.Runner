//! AssistEdit on the primary-key control of an empty linked CardPart.
//!
//! Measured shape (pages/parts/TestCardPartAssistEditKey.al:11-38, fixtures TestCardPartAssistEditKey1Fixture*.al): a CardPart
//! with InsertAllowed = false, a stored source table keyed by one Code field, no OnAfterGetRecord or OnAfterGetCurrRecord, no
//! page extension and no subscriber, on a Document the test opened with OpenEdit (:52) linked by one `field(...)` entry on
//! that key; AssistEdit reads the filter's key in Rec before the row exists (:17-18). The part lands on the row
//! the trigger inserted only when Rec equals that stored row. Other shapes keep main's result.

use super::*;
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;
use al_builtins::value::BufferAssumption;
use std::slice;

/// The link key the AssistEdit trigger of an empty CardPart reads on Rec.
pub(super) struct SeededKey {
    field: usize,
    key: Value,
    /// What Rec held before, and the assumption a read of it marks.
    before: Value,
    mark: Option<BufferAssumption>,
}

impl Session {
    pub(super) fn seed_empty_card_part_assist_edit(
        &mut self,
        st: &St,
        control: usize,
        method: PageMethod,
    ) -> Result<Option<SeededKey>, Signal> {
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
        if st.borrow().cursor != Cursor::None
            || st.borrow().draft
            || !self.has_source(st)
            || !self.unextended_unsubscribed(st)
            || self.declares(st, "onaftergetrecord")
            || self.declares(st, "onaftergetcurrrecord")
            || engine.object_facts[st.borrow().object as usize].page_type_lower() != "cardpart"
            || !effective_prop(&engine, st.borrow().object as usize, "InsertAllowed")?
                .is_some_and(|value| value.trim().eq_ignore_ascii_case("false"))
            || engine.object_facts[host.borrow().object as usize].page_type != Some(ir::PageType::Document)
            || !host.borrow().test_open_edit()
        {
            return Ok(None);
        }
        let ir::Binding::Field(field) = page_of(&engine, st).controls[control].binding else {
            return Ok(None);
        };
        let Some(link) = &page_of(&engine, &host).controls[part].part_link else {
            return Ok(None);
        };
        if link.provider.is_some()
            || link.view.is_some()
            || !matches!(link.entries.as_slice(), [ir::LinkEntry::Field(target, _)] if *target == field)
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        if rec.borrow().temporary || self.table(&rec)?.keys[0].as_slice() != [field] {
            return Ok(None);
        }
        // Rec holds the key already where the part's landing on no row put it (`empty_part_landing.rs`), else it is blank.
        let (key, before) = {
            let r = rec.borrow();
            let Value::Code(before) = &r.fields[field] else {
                return Ok(None);
            };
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
            let before = Value::Code(before.clone());
            if !matches!(&before, Value::Code(c) if c.is_empty())
                && !Self::same_values(slice::from_ref(&before), slice::from_ref(&key))
            {
                return Ok(None);
            }
            (key, before)
        };
        let mut r = rec.borrow_mut();
        r.fields[field] = key.clone();
        // This shape is pinned (TestCardPartAssistEditKey.al:52).
        let mark = r.buffer_assumption.take();
        Ok(Some(SeededKey {
            field,
            key,
            before,
            mark,
        }))
    }

    pub(super) fn finish_empty_card_part_assist_edit(
        &mut self,
        st: &St,
        linked_key: Option<SeededKey>,
        completed: bool,
    ) -> Result<(), Signal> {
        if !completed {
            st.borrow_mut().refresh.cancel();
        }
        let Some(SeededKey {
            field,
            key,
            before,
            mark,
        }) = linked_key
        else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if st.borrow().cursor != Cursor::None
            || !Self::same_key(&rec.borrow().fields[field..=field], slice::from_ref(&key))
        {
            return Ok(());
        }
        // The trigger inserted the row and returned it in Rec (the repro's `Rec := Detail`): Rec equals the stored row. A trigger
        // that inserted the row and left Rec holding only the seeded key keeps the key Rec held before.
        if completed
            && self.view_row_count(st)? == 1
            && let Some(stored) = self.stored_row(&rec)?
            && Self::same_but_unwritten_blobs(&rec.borrow().fields, &stored)
        {
            st.borrow_mut().cursor = Cursor::Row;
            self.set_xrec_fields(st, stored);
        } else {
            let mut r = rec.borrow_mut();
            r.fields[field] = before;
            r.buffer_assumption = mark;
        }
        Ok(())
    }
}

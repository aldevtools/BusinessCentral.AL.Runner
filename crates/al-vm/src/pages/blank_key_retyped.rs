//! A key typed on a row that a field outside the key stored with a blank key, on a Card with no open part (hidden ones
//! count) or a host with parts
//! linked on the key, where BC writes and then drops it.
//!
//! BC drops the key: the card shows the blank key again, nothing is renamed, and the edit still waiting is saved at Close
//! (corpus:"LT Part Link Unsaved Host"/PYB_NoPart_DescrFirstThenKey `db_after_code` `1 [|]`,
//! `code_value` `[]`, `db_after_close` `1 [|d1]`). Without parts it is pinned for that card only: a Card with no
//! SourceTableView, a field typed before the key. Other pages with a stored single Code key ignore the write before it
//! happens (`stored_key_write.rs`, which leaves these shapes here), except a page in create mode that declares a part:
//! there the write is the ordinary one, also where nothing drops the key.

use super::*;

impl Session {
    /// Whether a blank-key row of this page is the Card shape above, so the write of its key field `pos` runs and is
    /// dropped here.
    pub(super) fn takes_key_typed_on_stored_blank_row(&mut self, st: &St, pos: usize) -> Result<bool, Signal> {
        let shape = {
            let s = st.borrow();
            s.open
                && s.host.is_none()
                && Self::open_parts_with_hidden(st).is_empty()
                && !s.draft
                && s.cursor == Cursor::Row
                && s.typed_before_key
        };
        if !shape || !self.has_source(st) || !self.is_card(st) {
            return Ok(false);
        }
        let facts = &self.engine.object_facts[st.borrow().object as usize];
        Ok(!facts.has_source_table_view && self.table(&self.page_rec(st))?.keys[0].contains(&pos))
    }

    /// `pos`: the field the test just set. Answers whether the card dropped the key.
    pub(super) fn drop_key_typed_on_stored_blank_row(&mut self, st: &St, pos: usize) -> Result<bool, Signal> {
        if !self.takes_key_typed_on_stored_blank_row(st, pos)? {
            return Ok(false);
        }
        self.revert_key_typed_on_stored_row(st, pos)?;
        Ok(true)
    }

    /// A key typed on a host row that a field outside the key stored with a blank key, with parts linked on the key: the same
    /// (corpus:"LT New Line Stamps Filters"/PartB_OpenNewHeader_TypeThenNo `typed` `|A|A`, `close` ok, `db.first` `|A|A|x`;
    /// corpus:"LT New Line Stamps Filters"/PYB_OpenNew_TypeThenNo_Steps `after_no.card` `[|B]` and `after_close.headers` `1 [|B]`: the card shows the blank key,
    /// the parts keep the blank link value, the edit waiting is saved at Close).
    pub(super) fn revert_key_typed_on_stored_row(&mut self, st: &St, pos: usize) -> Result<(), Signal> {
        let old = self.page_xrec_fields(st);
        if let Some(v) = old.get(pos) {
            self.page_rec(st).borrow_mut().fields[pos] = v.clone();
        }
        Ok(())
    }
}

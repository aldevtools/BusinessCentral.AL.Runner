//! The insert a top-level card makes as soon as the key is typed after `TestPage.OpenNew`, for the xRec of the insert triggers of
//! the table extensions of Location (assumption `xrec-ext-triggers-page-caller`, `records/page_insert_xrec.rs`; corpus probe
//! `XRecPageCallerTests.al` `Card_OpenNew_*`, `CardDef_OpenNew_OnNewRecord`, `CardTrig_OpenNew_OnInsertRecord_Modifies`).
//!
//! The page's facts, each by equality: the page is open in mode New on a draft row, is a Card with no part, no host and a
//! source table, and the row's whole primary key is typed (the probe's rows all insert with the key `XPC1`; a card that
//! inserts before the key is typed, as the runtime's model does after a Name typed first, keeps the refusing xRec). The record
//! side adds the table and the call site. A list, a part, an action and the insert that `Close` makes for a pending row keep
//! the refusing xRec.

use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// `Insert(true)` of the page's `rec`, as the page makes it when the key is typed on the draft row of a card opened with
    /// OpenNew, with the extensions' insert triggers getting the page's xRec when the shape is the measured one.
    pub(super) fn insert_typed_card_row(&mut self, st: &St, rec: &Rec) -> Result<Value, Signal> {
        let caller = {
            let s = st.borrow();
            let card = s.open && s.mode == PageMode::New && s.draft && s.host.is_none() && s.parts.is_empty();
            drop(s);
            (card && self.has_source(st) && self.is_card(st) && self.key_typed(rec))
                .then(|| self.card_insert_caller(rec, self.page_xrec_fields(st)))
                .flatten()
        };
        let outer = std::mem::replace(&mut self.pages.card_insert, caller);
        let inserted = self.record_op(RecordOp::Insert, rec, &mut [Value::Boolean(true)]);
        self.pages.card_insert = outer;
        inserted
    }
}

impl Session {
    /// No field of the primary key of `rec`'s table holds its type's default value.
    fn key_typed(&self, rec: &Rec) -> bool {
        let Ok(table) = self.table(rec) else {
            return false;
        };
        let r = rec.borrow();
        table.keys[0].iter().all(|&k| {
            let blank = Value::default_for(&table.fields[k].ty);
            !Self::same_values(std::slice::from_ref(&r.fields[k]), std::slice::from_ref(&blank))
        })
    }
}

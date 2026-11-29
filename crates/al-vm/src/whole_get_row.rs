//! The row a plain `Get` read whole, as a later partial `Get` of the same row by a fresh record sees it: BC hands that row
//! back fully loaded, so `AreFieldsLoaded` of a field the `SetLoadFields` left out reads Yes (record/filters/
//! ByValueOwnTableViewFacts.al:1024-1038 `LoadFields_GetAfterEarlierFullGet`, against :991-1005
//! `LoadFields_GetRowNotReadBefore` and :1007-1022 `_GetAfterSelectLatestVersion` for a row no read had read whole; the
//! same in a table procedure's local record after the test's full Get, :758-776 `Table_SetLoadFieldsBeforeRead` and
//! :779-797 `Ext_SetLoadFieldsBeforeRead`, `caller before: AreFieldsLoaded(Kind)=Yes`).
//!
//! The entry is one allowlist, each fact as the cells have it: both reads are a `Get` of AL code on a Record (not a
//! RecordRef, not `GetBySystemId`, not by a RecordId), every primary-key field given, a key value no SQL column rounds, a
//! database record of the current company; the partial read's record holds no buffer yet (a fresh variable), and no store
//! operation of any kind (a read, a write, a commit, a rollback) ran between the end of the whole read and the start of the
//! partial one (`al_data::memory::store_ops`), with no `SelectLatestVersion` between either. Every other shape keeps main's
//! answer (partial.rs): a whole read by a Find or a RecordRef, a partial Find, anything that ran between, a record that
//! held a buffer before. Entry points: `Session::start_plain_get` (`records/op_inner.rs`, the Get), `note_whole_get` and
//! `whole_get_hit` (`load`, `partial.rs`), `drop_whole_get` (`hostvalues.rs`, SelectLatestVersion).

use crate::Session;
use crate::records::Rec;
use al_builtins::value::Value;
use std::rc::Rc;

/// The last plain whole `Get` and the `Get` that runs now.
#[derive(Default)]
pub(crate) struct WholeGetRow {
    /// The store operations when the `Get` that runs now started, when it is a plain one.
    plain_get_at: Option<u64>,
    /// The row the last plain `Get` read whole (table object, primary key) and the store operations at its end.
    last: Option<(u32, Rc<[Value]>, u64)>,
}

impl Session {
    /// A `Get` starts; `plain`: every primary-key field given, not by a RecordId, no key value a SQL column rounds.
    pub(crate) fn start_plain_get(&mut self, plain: bool) {
        self.whole_get_row.plain_get_at = plain.then(al_data::memory::store_ops);
    }

    /// The store operations at the start of the read `load` takes now, when it is a plain `Get` (only the Get of
    /// `records/op_inner.rs` starts one; `GetBySystemId` does not) of a database record of the current company, from a
    /// Record.
    fn plain_get_read(&mut self, rec: &Rec, via_get: bool) -> Option<u64> {
        let at = self.whole_get_row.plain_get_at.take();
        let r = rec.borrow();
        (via_get && !self.through_recordref && !r.temporary && r.temp_id.is_none() && r.company.is_none())
            .then_some(at)
            .flatten()
    }

    /// `load` read `pk` of `rec` whole: remember it when the read is a plain `Get`.
    pub(crate) fn note_whole_get(&mut self, rec: &Rec, via_get: bool, pk: &Rc<[Value]>) {
        let plain = self.plain_get_read(rec, via_get).is_some();
        let table = rec.borrow().table;
        self.whole_get_row.last = plain.then(|| (table, pk.clone(), al_data::memory::store_ops()));
    }

    /// Whether the partial read `load` takes now of `pk` into `rec` gets the row whole: a plain `Get` into a record with no
    /// buffer, of the row the last plain whole `Get` read, with no store operation between.
    pub(crate) fn whole_get_hit(&mut self, rec: &Rec, via_get: bool, pk: &[Value]) -> bool {
        let at = self.plain_get_read(rec, via_get);
        let last = self.whole_get_row.last.take();
        let r = rec.borrow();
        matches!((at, last), (Some(at), Some((table, row, end)))
            if end == at && table == r.table && row.len() == pk.len() && row.iter().zip(pk).all(|(a, b)| a.identical(b)) && r.load.buffer.is_none())
    }

    /// `SelectLatestVersion` ran: no later partial read gets the row whole (not measured).
    pub(crate) fn drop_whole_get(&mut self) {
        self.whole_get_row.last = None;
    }
}

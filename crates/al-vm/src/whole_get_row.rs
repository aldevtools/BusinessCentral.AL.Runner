//! The row a plain `Get` read whole, as a later partial `Get` of the same row by a fresh record sees it: BC hands that row
//! back fully loaded, so `AreFieldsLoaded` of a field the `SetLoadFields` left out reads Yes (record/filters/
//! ByValueOwnTableViewFacts.al:1024-1038 `LoadFields_GetAfterEarlierFullGet`, against :991-1005
//! `LoadFields_GetRowNotReadBefore` and :1007-1022 `_GetAfterSelectLatestVersion` for a row no read had read whole; the
//! same in a table procedure's local record after the test's full Get, :758-776 `Table_SetLoadFieldsBeforeRead` and
//! :779-797 `Ext_SetLoadFieldsBeforeRead` with `Prepare`, :112-116, `caller before: AreFieldsLoaded(Kind)=Yes`).
//!
//! The entry is one allowlist (`get_role`), each fact as the cells have it: both reads are a `Get` of AL code on a
//! Record (not through a RecordRef, not `GetBySystemId`, not by a RecordId) of a table whose primary key is one Code
//! field (`"No."`, :61), that key value given, into a database record of the current company that never called
//! ChangeCompany and holds no buffer yet, with no filter, mark, MarkedOnly, key, sort or SetAutoCalcFields set; the whole read with no `SetLoadFields`, the
//! partial one after `SetLoadFields` of one stored Decimal field outside the key (`Amount`, :62); the row found by both;
//! and no store operation of any kind (a read, a write, a commit, a rollback) between the end of the whole read and the
//! start of the partial one (`al_data::memory::store_ops`), with no `SelectLatestVersion` between either. Every other
//! shape keeps main's answer (partial.rs). Entry points: `Session::start_plain_get` (`records/op_inner.rs`, the Get),
//! `note_whole_get` and `whole_get_hit` (`load`, `partial.rs`), `drop_whole_get` (`hostvalues.rs`, SelectLatestVersion).

use crate::Session;
use crate::records::Rec;
use al_builtins::value::{RecordState, RtType, Value};
use al_data::TableDef;
use std::rc::Rc;

/// Which of the two measured reads a `Get` is.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Role {
    /// No `SetLoadFields`: the read that leaves the row whole.
    Whole,
    /// `SetLoadFields` of the one field the cells name.
    Partial,
}

/// The last plain whole `Get` and the `Get` that runs now.
#[derive(Default)]
pub(crate) struct WholeGetRow {
    /// The store operations when the `Get` that runs now started, and its role, when it is a measured one.
    plain_get_at: Option<(u64, Role)>,
    /// The row the last measured whole `Get` read (table object, primary key) and the store operations at its end.
    last: Option<(u32, Rc<[Value]>, u64)>,
}

/// The role of a `Get` of `r` (`plain`: by a key value, not a RecordId, every key field given, no value a SQL column
/// rounds), or `None` for a shape no cell measures.
fn get_role(r: &RecordState, t: &TableDef, plain: bool) -> Option<Role> {
    let one_code_key = matches!(t.keys[0].as_slice(), [k] if matches!(t.fields[*k].ty, RtType::Code(_)));
    let fresh = r.load.buffer.is_none()
        && crate::records::XrecView::of(r).untouched()
        && r.auto_calc.is_empty()
        && !r.temporary
        && r.temp_id.is_none()
        && r.company.is_none()
        && !r.change_company_called;
    if !(plain && one_code_key && fresh) {
        return None;
    }
    match r.load.request.as_deref() {
        None => Some(Role::Whole),
        Some([f]) if t.fields[*f].stored && t.fields[*f].ty == RtType::Decimal && !t.keys[0].contains(f) => {
            Some(Role::Partial)
        }
        Some(_) => None,
    }
}

impl Session {
    /// A `Get` of `rec` starts (`plain` as `get_role` reads it).
    pub(crate) fn start_plain_get(&mut self, rec: &Rec, t: &TableDef, plain: bool) {
        let role = get_role(&rec.borrow(), t, plain && !self.through_recordref);
        self.whole_get_row.plain_get_at = role.map(|role| (al_data::memory::store_ops(), role));
    }

    /// The store operations at the start of the read `load` takes now, when it is a measured `Get` of this `role` (only the
    /// Get of `records/op_inner.rs` starts one).
    fn plain_get_read(&mut self, via_get: bool, role: Role) -> Option<u64> {
        let at = self.whole_get_row.plain_get_at.take();
        at.filter(|&(_, r)| via_get && r == role).map(|(at, _)| at)
    }

    /// `load` read `pk` of `rec` whole: remember it when the read is a measured whole `Get`.
    pub(crate) fn note_whole_get(&mut self, rec: &Rec, via_get: bool, pk: &Rc<[Value]>) {
        let plain = self.plain_get_read(via_get, Role::Whole).is_some();
        let table = rec.borrow().table;
        self.whole_get_row.last = plain.then(|| (table, pk.clone(), al_data::memory::store_ops()));
    }

    /// Whether the partial read `load` takes now of `pk` into `rec` gets the row whole: a measured partial `Get` of the row
    /// the last measured whole `Get` read, with no store operation between.
    pub(crate) fn whole_get_hit(&mut self, rec: &Rec, via_get: bool, pk: &[Value]) -> bool {
        let at = self.plain_get_read(via_get, Role::Partial);
        let last = self.whole_get_row.last.take();
        let table = rec.borrow().table;
        matches!((at, last), (Some(at), Some((t, row, end)))
            if end == at && t == table && row.len() == pk.len() && row.iter().zip(pk).all(|(a, b)| a.identical(b)))
    }

    /// `SelectLatestVersion` ran: no later partial read gets the row whole (`_GetAfterSelectLatestVersion`, :1007-1022, has
    /// no earlier whole read; one before it is not measured).
    pub(crate) fn drop_whole_get(&mut self) {
        self.whole_get_row.last = None;
    }
}

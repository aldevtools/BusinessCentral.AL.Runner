//! A group 1 entry that holds one value of a Code field of the primary key: what another record of the table reads of it
//! (corpus PR 1873, pages/run-modal/empty-lookup-validate/EmptyLookupValidate.al, and corpus PR 1882, pages/run-modal/
//! empty-lookup-getrecord/GetRecordGlobalFilter.al).
//!
//! The probes set the entry with a Record's `SetRange("No.", 'ORD-X')` in filter group 1 ("No." is a Code field of the
//! primary key: 1873 :1630-:1632 RunModal0_Empty_PkFg1, 1882 :49-:51 and every `KeyFg1` cell). 1873 leaves it set for the
//! rest of the session; 1882 takes it back at the end of each test. While it holds, the probes call on records that hold
//! no group 1 filter: Count of a fresh Record, which skips the rows the entry hides (1882 :1314, `rows` 0 in the Hidden
//! cells), Copy (:1311), Find('=') of a Record copied from one without filters (:1312), GetView(false) (:1313, the view
//! shows no group 1 filter), DeleteAll of a fresh Record (1873 :2080 `Start`), and a page that reads its rows over an empty
//! table (1873 :1650-:1820, every test after RunModal0_Empty_PkFg1). Every other call keeps main's refusal.
//! Entry: [`Session::key_entry_use`] (by `group1_use`), [`Session::key_entry_page_over_empty`] (by the page's row read).

use super::*;
use al_data::Store;

impl Session {
    /// The entry form the probes set: one filter, a Record's SetRange of one Code value on a Code field of the primary key.
    fn key_entry_form(&self, rec: &Rec, e: &Entry) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        e.setter == Some(VarKind::Record) && matches!(&e.filters[..], [f] if one_code_value_in_key(&t, f))
    }

    /// What `rec`, which holds no group 1 filter, reads for `op` while group 1 of its table holds a key entry; `None`: not a
    /// measured call (the caller refuses).
    pub(super) fn key_entry_use(&self, rec: &Rec, e: &Entry, op: Group1Op, args: &[Value]) -> Option<Group1Use> {
        let Group1Op::Record(method) = op else {
            return None;
        };
        let (group, view_measured, temporary) = {
            let r = rec.borrow();
            (r.filter_group, reader_view_measured(&r), r.temporary)
        };
        if temporary || !self.key_entry_form(rec, e) {
            return None;
        }
        // The reader's own filters in the other groups the probe used (1873 :1650-:1820: groups -1, 0, 2 to 7) read no row.
        if matches!(method, RecordOp::SetRange | RecordOp::SetFilter) && (-1..=7).contains(&group) {
            return Some(Group1Use::Own);
        }
        if group != 0 {
            return None;
        }
        let shared = || Group1Use::Shared {
            table: rec.borrow().table,
            filters: e.filters.clone(),
            step: LoopStep::Other,
            asks: None,
        };
        match (method, args) {
            // Neither reads a row: Copy takes the other record's filters (:1311), GetView(false) shows the reader's own
            // view (:1313 `getrecord view` without the group 1 filter).
            (RecordOp::Copy, [_]) | (RecordOp::GetView, [Value::Boolean(false)]) => Some(Group1Use::Own),
            // :1314 Count of a fresh Record: 0 over the hidden row ORD-A (`rows` of every Hidden cell).
            (RecordOp::Count, []) if view_measured => Some(shared()),
            // :1312 Find('=') of a Record copied from GetRecord's record, which holds no filter: no row.
            (RecordOp::Find, [v]) if view_measured && al_builtins::native::text_of(v).as_deref() == Some("=") => {
                Some(shared())
            }
            // 1873 :2080 DeleteAll of a fresh Record in `Start`: ELK Hdr has validate subscribers (`S.BVNo`), none of a
            // delete event.
            (RecordOp::DeleteAll, []) if view_measured && self.delete_runs_no_code(rec) => Some(shared()),
            _ => None,
        }
    }

    /// DeleteAll without RunTrigger runs no code: no subscriber of the table's delete events, its global trigger known off.
    fn delete_runs_no_code(&self, rec: &Rec) -> bool {
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let events = &self.engine.events;
        let object = t.object as usize;
        !events.is_subscribed(object, "onbeforedeleteevent")
            && !events.is_subscribed(object, "onafterdeleteevent")
            && self.global_known_off(&t, GlobalOp::Delete)
    }

    /// A page whose Rec holds no group 1 filter reads its rows while its table holds a key entry and no row: there is no
    /// row to hide (1873 :1650-:1820, the pages opened after RunModal0_Empty_PkFg1 over `Start(false)`). The page does not
    /// stamp the entry's value: :1789 RunModal0_Empty_PkSetFilterEqualRange shows a blank new line.
    pub(crate) fn key_entry_page_over_empty(&mut self, rec: &Rec, table: u32) -> bool {
        let holds_entry = match self.global_group1.filters.read(table) {
            Some(e) => {
                !e.signature.is_empty() && group1_signature(&rec.borrow()).is_empty() && self.key_entry_form(rec, e)
            }
            None => false,
        };
        if !holds_entry || rec.borrow().temporary {
            return false;
        }
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let Ok(cx) = self.cx_for(rec, &t) else {
            return false;
        };
        let Ok(store) = self.store_for(rec) else {
            return false;
        };
        store.count(&cx, &t, &[]).ok() == Some(0)
    }

    /// Runs `ask`, the question of a page's open over an empty view whether the table of its `rec` holds a row. While that
    /// table holds a key entry and `rec` its filter, a call in this session that only the assumption runs does not refuse the question: its answer
    /// is the table's, not a row of the set, and a login subscriber that makes such a call changes no open
    /// (corpus:"ELK Empty Lookup Tests"/RunModal0_Empty_PkFg1; over a row the set hides,
    /// corpus:"GRL Global Filter Tests"/PageVar_Hidden_KeyFg1_Plain_TpCancel). Fact B holds after it as after any such read.
    pub(crate) fn key_entry_open_asks<T>(&mut self, rec: &Rec, ask: impl FnOnce(&mut Self) -> T) -> T {
        let table = rec.borrow().table;
        let holds_entry = (self.global_group1.filters.read(table))
            .is_some_and(|e| e.signature == group1_signature(&rec.borrow()) && self.key_entry_form(rec, e));
        let before = self.global_group1.main_rows.open_asks.replace(holds_entry);
        let answer = ask(self);
        self.global_group1.main_rows.open_asks.set(before);
        answer
    }
}

/// SetRange of one Code value on a Code field of the primary key (`SetRange("No.", 'ORD-X')`, 1873 :1631, 1882 :50).
fn one_code_value_in_key(t: &TableDef, f: &FieldFilter) -> bool {
    let one_code = match &f.expr {
        FilterExpr::Range(Some(Value::Code(a)), Some(Value::Code(b))) => a == b,
        _ => false,
    };
    one_code
        && t.keys.first().is_some_and(|pk| pk.contains(&f.field))
        && t.fields.get(f.field).is_some_and(|d| matches!(d.ty, RtType::Code(_)))
}

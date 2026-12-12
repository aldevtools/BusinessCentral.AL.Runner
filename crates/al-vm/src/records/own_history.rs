//! The history of a record variable's own writes (`RecordState::own_history`, al-builtins `OwnHistory`), the one owner of the
//! rule "this variable inserted the row, and nothing else wrote since" that the Validate cells of corpus PR 1870
//! (`record/validate/XRecRouteMatrixFieldKindsCallersStates.al`) measure (`Session::measured_validate_state` reads it; PR 10433).
//!
//! The variable carries the fact; no log of other writers is rebuilt from the counter alone. A writing record method ends
//! the history when it starts and counts as one of the variable's writes (`end_own_history`); only the Insert that stored a
//! row gives a new one (`note_own_insert`, right after the store call), from what its table held (`own_table_before`):
//! no row (`Insert`: the cells begin with `DeleteAll` on the record, `H.Stored` :193), or the states of corpus PR 2170
//! (`record/validate/XRecOwnHistoryStates.al`, `Surrounded`: the rows of other variables before the variable's first write, a
//! temporary table emptied again). The history holds while the open transaction, the company, the row's key and the store's
//! change counter are those it was born with (`own_step`): the counter moves with every write of the store (another
//! variable, a trigger or subscriber, a RecordRef, the rows of a Rename in other tables), so none of them needs its own
//! note; but a move by single-row Inserts and Modifies of other tables of the database alone, as the open transaction's
//! notes of its writes tell (`only_other_tables_written_since`), is the `Surrounded` cells'. A copy of the record state
//! carries nothing (`OwnHistory::clone`).
//!
//! Entry points: `end_own_history`, `own_table_before` and `note_own_insert` (by `record_op_inner`), `own_step`.

use super::Rec;
use crate::Session;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{OwnHistory, OwnHistoryAt, OwnStep, Value};
use al_data::{AccessContext, TableDef};

/// What the table of an Insert held when it came (`Session::own_table_before`), as far as a cell measured it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum TableBefore {
    /// No row, and (a temporary table) nothing was ever written to its store: the cells of corpus PR 1870.
    Untouched,
    /// A temporary table with no row after rows were inserted and deleted again (`Delete`, `DeleteAll`: corpus PR 2170,
    /// `Tmp_*_InsertAfterOwnRowInsertedAndDeleted`, `Tmp_*_DeleteAllWithRowsThenInsert`).
    EmptiedTemporary,
    /// A database table that held rows: corpus PR 2170, `Db_*_InsertAfterCommittedRow` and `_InsertAfterUncommittedRow`, where
    /// another variable inserted the row and the variable's Insert was its first write.
    RowsOfOthers,
}

/// The history an Insert that stored a row starts, from what its table held (`before`; `None`: a state no cell measured) and
/// whether it was the variable's `first_write`. A write through a RecordRef starts none (the record is the RecordRef's own
/// copy).
fn born(before: Option<TableBefore>, first_write: bool, through_recordref: bool) -> Option<OwnStep> {
    if through_recordref {
        return None;
    }
    match before? {
        TableBefore::Untouched => Some(OwnStep::Insert),
        TableBefore::EmptiedTemporary => Some(OwnStep::Surrounded),
        TableBefore::RowsOfOthers => first_write.then_some(OwnStep::Surrounded),
    }
}

/// The facts the history is checked against now.
struct Now<'a> {
    tx: u64,
    company: &'a Option<String>,
    key: &'a [Value],
    counter: u64,
}

/// The step `h` still stands for now: the open transaction, the company and the key are the ones it was born with, and the
/// store's counter too, or (`only_other_tables`, asked only when it moved) it moved by the Inserts and Modifies of other
/// tables of corpus PR 2170 alone.
fn holds(h: &OwnHistoryAt, now: &Now, only_other_tables: impl FnOnce() -> bool) -> Option<OwnStep> {
    if !(h.tx == now.tx && h.company == *now.company && super::stale_rule::same_key(&h.key, now.key)) {
        return None;
    }
    if h.counter == now.counter {
        return Some(h.step);
    }
    only_other_tables().then_some(OwnStep::Surrounded)
}

impl Session {
    /// A writing method of `rec` starts: whatever it does to the row, the variable's history of it ends (the Insert starts
    /// a new one when it stores its row).
    pub(super) fn end_own_history(method: RecordOp, rec: &Rec) {
        if method.writes() {
            let mut r = rec.borrow_mut();
            let writes = r.own_history.writes.saturating_add(1);
            r.own_history = OwnHistory { at: None, writes };
        }
    }

    /// What the table of `rec` holds as the Insert comes (`None`: a state no cell measured). A temporary table that holds a
    /// row is none.
    pub(super) fn own_table_before(&mut self, rec: &Rec, t: &TableDef, cx: &AccessContext) -> Option<TableBefore> {
        let temporary = rec.borrow().temporary;
        if self.store_of(rec).0.holds_no_row(cx, t) {
            let written = temporary && self.store_changes(rec) != 0;
            return Some(if written {
                TableBefore::EmptiedTemporary
            } else {
                TableBefore::Untouched
            });
        }
        (!temporary).then_some(TableBefore::RowsOfOthers)
    }

    /// The Insert of `rec` stored its row: the variable's history of it starts (`before`: `own_table_before` before the store
    /// call).
    pub(super) fn note_own_insert(&mut self, rec: &Rec, t: &TableDef, before: Option<TableBefore>) {
        let first_write = rec.borrow().own_history.writes == 1;
        let Some(step) = born(before, first_write, self.through_recordref) else {
            return;
        };
        let at = OwnHistoryAt {
            step,
            tx: self.tx.ended,
            company: self.company_of(rec),
            key: t.primary_key(&rec.borrow().fields),
            counter: self.store_changes(rec),
        };
        rec.borrow_mut().own_history.at = Some(at);
    }

    /// The step of own writes the buffer of `rc` stands for: its history, while nothing else changed (see the module).
    pub(super) fn own_step(&self, rc: &Rec) -> Option<OwnStep> {
        let r = rc.borrow();
        let h = r.own_history.at.as_ref()?;
        let t = self.engine.tables.get(r.table as usize)?.as_deref()?;
        let company = self.company_of(rc);
        let key = t.primary_key(&r.fields);
        let now = Now {
            tx: self.tx.ended,
            company: &company,
            key: &key,
            counter: self.store_changes(rc),
        };
        holds(h, &now, || self.only_other_tables_written_since(rc, t, h.counter))
    }

    /// Whether every write since the store's change counter was `counter` was a single-row Insert or Modify of a record of
    /// another table of the database (corpus PR 2170: `Db_*_InsertThenOtherTableWrite`, `Db_*_InsertThenOtherTableModify`),
    /// read from the open transaction's notes of its writes, when every write is noted.
    fn only_other_tables_written_since(&self, rc: &Rec, t: &TableDef, counter: u64) -> bool {
        use crate::state::TxWriteKind::{Insert, Modify};
        matches!(self.store_slot(rc), StoreSlot::Database)
            && self.stale_writes_noted()
            && self
                .tx
                .open
                .writes
                .iter()
                .filter(|w| w.before >= counter)
                .all(|w| matches!(w.kind, Insert | Modify) && w.table != t.object && !w.through_recordref)
    }

    /// The company `rec` reads and writes: its own (`ChangeCompany`), else the session's.
    fn company_of(&self, rec: &Rec) -> Option<String> {
        Some(
            rec.borrow()
                .company
                .clone()
                .unwrap_or_else(|| self.cx.company.to_string()),
        )
    }
}

/// Where the rows of a record's table are (`Session::store_slot`).
pub(super) enum StoreSlot {
    /// The default table connection of a CRM table, by name.
    Crm(String),
    /// A temporary table: its id, and whether its rows are marked not measured (`TempId::rows_unmeasured`).
    Temp(u64, bool),
    Database,
}

impl Session {
    /// The change counter of `rec`'s store: it reads no row, so it is not refused where [`Self::store_for`] is. A temporary
    /// table nothing wrote to has no store yet: its counter is a new store's, 0.
    pub(crate) fn store_changes(&self, rec: &Rec) -> u64 {
        match self.store_slot(rec) {
            StoreSlot::Crm(name) => self.crm_stores.get(&name).map_or(0, |s| s.store.change_counter()),
            StoreSlot::Temp(id, _) => self.temps.get(&id).map_or(0, |s| s.change_counter()),
            StoreSlot::Database => self.store.change_counter(),
        }
    }

    /// Which store holds the rows of `rec`'s table. A CRM table's rows are its default table connection's (crm.rs).
    pub(super) fn store_slot(&self, rec: &Rec) -> StoreSlot {
        if let Some(name) = self.crm_connection_of(rec)
            && self.crm_stores.contains_key(&name)
        {
            return StoreSlot::Crm(name);
        }
        match rec.borrow().temp_id.as_ref().map(|t| (t.id(), t.rows_unmeasured())) {
            Some((id, unmeasured)) => StoreSlot::Temp(id, unmeasured),
            None => StoreSlot::Database,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn at() -> OwnHistoryAt {
        OwnHistoryAt {
            step: OwnStep::Insert,
            tx: 3,
            company: Some("C".into()),
            key: vec![Value::Integer(1)],
            counter: 40,
        }
    }

    /// The step the history stands for when the transaction, company, key and counter are the given ones.
    fn holds_with(tx: u64, company: &str, key: i32, counter: u64) -> Option<OwnStep> {
        holds_when(tx, company, key, counter, false)
    }

    /// As [`holds_with`], `only_other_tables` being the answer of the question asked when the counter moved.
    fn holds_when(tx: u64, company: &str, key: i32, counter: u64, only_other_tables: bool) -> Option<OwnStep> {
        let (company, key) = (Some(company.to_string()), [Value::Integer(key)]);
        holds(
            &at(),
            &Now {
                tx,
                company: &company,
                key: &key,
                counter,
            },
            || only_other_tables,
        )
    }

    /// Only an Insert into a table that held no row, by the variable itself, starts a history.
    #[test]
    fn only_an_insert_by_the_variable_into_a_measured_table_starts_one() {
        use TableBefore::*;
        assert_eq!(born(Some(Untouched), false, false), Some(OwnStep::Insert));
        assert_eq!(born(None, true, false), None, "the table held a row no cell measured");
        assert_eq!(born(Some(Untouched), false, true), None, "a RecordRef's write");
        assert_eq!(born(Some(EmptiedTemporary), false, false), Some(OwnStep::Surrounded));
        assert_eq!(born(Some(RowsOfOthers), true, false), Some(OwnStep::Surrounded));
        assert_eq!(
            born(Some(RowsOfOthers), false, false),
            None,
            "the variable wrote before the Insert"
        );
    }

    /// The history stands for the step it was born with, and for nothing once a fact it was born with changed.
    #[test]
    fn the_history_ends_with_every_fact_it_was_born_with() {
        assert_eq!(holds_with(3, "C", 1, 40), Some(OwnStep::Insert));
        assert_eq!(
            holds_with(4, "C", 1, 40),
            None,
            "a Commit or a rollback ended the transaction"
        );
        assert_eq!(holds_with(3, "C", 1, 41), None, "something wrote to the store");
        assert_eq!(holds_with(3, "C", 2, 40), None, "the buffer holds another key");
        assert_eq!(holds_with(3, "D", 1, 40), None, "another company");
        assert_eq!(
            holds_when(3, "C", 1, 41, true),
            Some(OwnStep::Surrounded),
            "the counter moved by writes of other tables only"
        );
        assert_eq!(holds_when(4, "C", 1, 41, true), None, "the transaction ended");
        assert_eq!(holds_when(3, "C", 2, 41, true), None, "another key");
    }

    const PROGRAM: &str =
        "table 50100 T { fields { field(1; K; Integer) { } field(2; V; Integer) { } } keys { key(PK; K) { } } }
        codeunit 50101 P {
            procedure Insert(var R: Record T; k: Integer) begin R.K := k; R.Insert(); end;
            procedure InsertByValue(R: Record T; k: Integer) begin R.K := k; R.Insert(); end;
            procedure Modify(var R: Record T) begin R.V := 1; R.Modify(); end;
            procedure Find(var R: Record T) begin R.FindFirst(); end;
        }";

    /// A session on `PROGRAM` and its record variables: `call` runs the procedure of that name with the given records by
    /// reference (`var`) as the first arguments.
    struct Run {
        s: Session,
        table: u32,
    }

    impl Run {
        fn new() -> Run {
            let l = al_testkit::compile(PROGRAM);
            let s = Session::new(crate::Engine::new(l.program.clone(), al_testkit::blocked(&l)));
            let table = s.engine.program.objects.iter().position(|o| o.name == "T").unwrap() as u32;
            Run { s, table }
        }

        fn record(&mut self, temporary: bool) -> Rec {
            let st = self.s.fresh_record(self.table, temporary);
            std::rc::Rc::new(std::cell::RefCell::new(st))
        }

        fn call(&mut self, routine: &str, recs: &[&Rec], key: Option<i32>) {
            let o = self
                .s
                .engine
                .program
                .objects
                .iter()
                .position(|o| o.name == "P")
                .unwrap();
            let r = self.s.engine.program.objects[o]
                .routines
                .iter()
                .position(|r| r.name == routine)
                .unwrap();
            let mut args: Vec<Value> = recs.iter().map(|r| Value::Record((*r).clone())).collect();
            args.extend(key.map(Value::Integer));
            let inst = self.s.codeunit_instance(o);
            self.s
                .call(o, r, inst, args)
                .unwrap_or_else(|e| panic!("{routine}: {e:?}"));
        }
    }

    /// A var parameter is the variable itself: the Insert the procedure makes gives the caller's variable the history. A
    /// by-value parameter is a copy: the caller's variable has none. A read leaves it; a Modify ends it.
    #[test]
    fn a_var_parameter_is_the_variable_a_value_parameter_is_a_copy() {
        let mut t = Run::new();
        let (var, copy) = (t.record(false), t.record(false));
        t.call("Insert", &[&var], Some(1));
        assert_eq!(t.s.own_step(&var), Some(OwnStep::Insert));
        t.call("Find", &[&var], None);
        assert_eq!(t.s.own_step(&var), Some(OwnStep::Insert), "a read changes nothing");
        t.call("InsertByValue", &[&copy], Some(2));
        assert_eq!(
            t.s.own_step(&copy),
            None,
            "the copy's Insert is not the caller's variable's"
        );
        t.call("Modify", &[&var], None);
        assert_eq!(t.s.own_step(&var), None, "a write ends it");
        let cloned = var.borrow().clone();
        assert!(cloned.own_history.at.is_none(), "a clone carries none");
    }

    /// Each temporary table has its own store, with its own counter: a write to one never moves another's, and a second
    /// Insert into the same table starts no history. A write to the database moves none of them.
    #[test]
    fn a_temporary_table_has_its_own_store_and_counter() {
        let mut t = Run::new();
        let (a, b, db) = (t.record(true), t.record(true), t.record(false));
        t.call("Insert", &[&a], Some(1));
        assert_eq!(t.s.own_step(&a), Some(OwnStep::Insert));
        assert_eq!(t.s.temps.len(), 1, "the second temporary table has no store yet");
        t.call("Insert", &[&b], Some(1));
        t.call("Insert", &[&db], Some(1));
        assert_eq!(t.s.temps.len(), 2);
        assert_eq!(
            t.s.own_step(&a),
            Some(OwnStep::Insert),
            "writes to other tables left it"
        );
        assert_eq!(t.s.own_step(&b), Some(OwnStep::Insert));
        assert_eq!(t.s.own_step(&db), Some(OwnStep::Insert));
        assert_ne!(t.s.store_changes(&a), t.s.store_changes(&db));
        t.call("Insert", &[&a], Some(2));
        assert_eq!(
            t.s.own_step(&a),
            None,
            "its own second Insert: the table held a row, and the first history ended"
        );
    }

    /// A Commit or a rollback ends the transaction: the history of an Insert before it stands for nothing after it, and the
    /// counter a rollback leaves is never one an earlier state had.
    #[test]
    fn a_commit_and_a_rollback_end_the_history() {
        let mut t = Run::new();
        let (a, b) = (t.record(false), t.record(false));
        t.call("Insert", &[&a], Some(1));
        t.s.commit_as(crate::sequence_start::CommitBy::Statement);
        assert_eq!(t.s.own_step(&a), None, "a Commit");
        t.call("Insert", &[&b], Some(2));
        let counter = t.s.store_changes(&b);
        t.s.rollback_transaction();
        assert_eq!(t.s.own_step(&b), None, "a rollback");
        assert!(t.s.store_changes(&b) >= counter, "the counter does not go back");
    }
}

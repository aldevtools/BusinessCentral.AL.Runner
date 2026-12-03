//! One xRec per operation of a record variable: the owner of the xRec an `Insert`, `Modify`, `Delete` or `Rename` hands every
//! site it runs (corpus PR 1864, record/xrec-whole/XRecWholeTests.al, assumption `xrec-one-per-operation` where not pinned).
//!
//! - Modify from code: xRec is Rec as passed, at the triggers and the events (record/TestXRecContracts.al:69-87,
//!   record/TestTableEventSequenceContracts.al ModifyRenameDelete_EventsAndTrigger), after the missing fields are loaded
//!   (record/events/AfModifyLoadFields.al:92-130).
//! - A table procedure called on Rec (`Rec.Proc()`) while an operation runs keeps main's xRec (`running_call_xrec.rs`; the
//!   chains record/validate/XRecTableProcThroughCodeunit.al:104-124 pins), except from a local procedure a table extension's
//!   insert or delete trigger called (corpus PR 1794, XRecInsDelObjects.al:115): the operation's xRec, flagged.
//! - A Validate is not an operation here: its xRec, and that of a table procedure called while a Validate of the record runs
//!   that started inside the operation, stay on main's path (`nested_validate.rs`, `running_call_xrec.rs`).
//! - Insert and Delete: the same one xRec in the table's trigger, every table extension trigger and the table procedures they
//!   call (XRecWholeTests.al Row_Fresh_InsertTrue:177, Row_Fresh_DeleteTrue:284); the extension triggers' reads run through
//!   the assumption ([`XREC_OF_OPERATION`]).
//! - After a Rename, a table procedure reads the Rename's xRec (the old key) until the next record method on the variable
//!   (XRecWholeTests.al Row_Get_Rename, Tmp_Get_Rename); a read after that method refuses ([`XREC_AFTER_RENAME_TOUCHED`]).
//!
//! State: `Session::xrec_ops` (the operations running now, innermost last; `record_op_with_xrec` truncates it at its one exit) and
//! `Session::xrec_rest` (the xRec a Rename left on a variable). Each entry holds the record `Rc`, so a copy of the record (another
//! `Rc`) never matches: it keeps the blank xRec of a plain call.
//!
//! Not served here, kept on main's path (one hook, `keeps_main_ext_xrec`): the measured shapes whose cells the runner cannot
//! reproduce for another reason.
//!
//! Entry points: `Session::xrec_op_begin`, `Session::xrec_ops_end`, `Session::xrec_for_table_call` (by `table_proc_xrec`),
//! `Session::xrec_note_record_method`, `Session::xrec_after_rename`, `Session::run_ext_insert_delete_trigger`.

use crate::Session;
use crate::records::{BeforeImage, ProcXrec, Rec};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::{Rc, Weak};

/// The `RecordState::unpinned_buffer` mark of an operation's xRec while a table extension's insert or delete trigger runs, and of
/// the xRec a Rename leaves: a read of it runs and flags the test (`xrec-one-per-operation`).
pub(crate) const XREC_OF_OPERATION: &str = "xRec of an Insert or Delete in a table extension trigger, or of a Rename after it: one xRec per operation (assumed)";

/// The `RecordState::unpinned_buffer` reason of the xRec a table procedure gets after a Rename and another record method on the
/// variable: not measured, every read and method refuses.
pub(crate) const XREC_AFTER_RENAME_TOUCHED: &str =
    "xRec in a table procedure after a Rename and another method on the record variable: not measured";

/// An operation running on a record (`Session::xrec_ops`).
pub(crate) struct XrecOpRun {
    rec: Rec,
    xrec: Rec,
    /// The length of `call_stack` when the operation began: a Validate of the record whose trigger runs deeper started inside it.
    depth: usize,
}

/// The xRec a Rename left on a record variable (`Session::xrec_rest`).
pub(crate) struct XrecRest {
    rec: Weak<RefCell<RecordState>>,
    xrec: Rec,
    /// Another record method ran on the variable, or a whole record was written into it, since the Rename.
    touched: bool,
}

impl Session {
    /// Begins an operation on `rec` whose xRec holds `fields` and otherwise `rec`'s state; returns that xRec, which every site
    /// of the operation gets. It ends at `record_op_with_xrec`'s exit ([`Session::xrec_ops_end`]).
    pub(crate) fn xrec_op_begin(&mut self, rec: &Rec, fields: Vec<Value>) -> Rec {
        let xrec = Self::xrec_handle(rec, fields);
        self.xrec_ops.push(XrecOpRun {
            rec: rec.clone(),
            xrec: xrec.clone(),
            depth: self.call_stack.len(),
        });
        xrec
    }

    /// The xRec of a Delete of `rec`: the one the Delete arm began before it read the missing fields of a partial load
    /// (XRecWholeTests.al Row_LoadFields_DeleteTrue), else (a row of a DeleteAll) a new one holding the row as read.
    pub(crate) fn delete_xrec(&mut self, rec: &Rec) -> Rec {
        match self.xrec_of_op(rec) {
            Some(x) => x,
            None => self.xrec_op_begin(rec, rec.borrow().fields.to_vec()),
        }
    }

    /// The xRec of the innermost operation running on `rec`, if any.
    pub(crate) fn xrec_of_op(&self, rec: &Rec) -> Option<Rec> {
        self.xrec_ops
            .iter()
            .rev()
            .find(|o| Rc::ptr_eq(&o.rec, rec))
            .map(|o| o.xrec.clone())
    }

    /// Ends the operations begun since `mark` (the length of `xrec_ops` at the start of `record_op_with_xrec`), on Ok and on Err.
    pub(crate) fn xrec_ops_end(&mut self, mark: usize) {
        self.xrec_ops.truncate(mark);
    }

    /// A Rename of `rec` succeeded with `xrec`: a table procedure called on the variable afterwards reads it (Row_Get_Rename).
    pub(crate) fn xrec_after_rename(&mut self, rec: &Rec, xrec: Rec) {
        self.xrec_rest
            .retain(|r| r.rec.strong_count() > 0 && !std::ptr::eq(r.rec.as_ptr(), Rc::as_ptr(rec)));
        self.xrec_rest.push(XrecRest {
            rec: Rc::downgrade(rec),
            xrec,
            touched: false,
        });
    }

    /// No variable that a Rename left an xRec on still lives.
    pub(crate) fn xrec_rest_idle(&self) -> bool {
        self.xrec_rest.iter().all(|r| r.rec.strong_count() == 0)
    }

    /// A record method runs on `rec`, or a whole record is written into it: the xRec a Rename left is no longer measured.
    pub(crate) fn xrec_note_record_method(&mut self, rec: &Rec) {
        for r in self
            .xrec_rest
            .iter_mut()
            .filter(|r| std::ptr::eq(r.rec.as_ptr(), Rc::as_ptr(rec)))
        {
            r.touched = true;
        }
    }

    /// The xRec a table procedure called on `rec` runs with, when an operation of this module answers: the running operation's
    /// xRec, shared, while a table extension's insert or delete trigger of it runs (the xRec carries [`XREC_OF_OPERATION`], so a
    /// read flags) and the call comes from a local procedure that trigger called (`ext_local`); main's refusing xRec for every
    /// other call while that trigger runs; or the xRec a
    /// Rename left (marked, or refusing once touched). `None`, main's path (`table_proc_xrec` in `nested_validate.rs`), for
    /// every other call while an operation runs on `rec` (the table's own write triggers: main's `running_call_xrec.rs`
    /// `write_trigger_own_call_xrec` answers the chains record/validate/XRecTableProcThroughCodeunit.al:104-124 pins), while a
    /// Validate of `rec` runs that started inside the innermost operation on `rec`, or with no operation on `rec` and no Rename
    /// left: a Validate is not an operation of this module.
    pub(crate) fn xrec_for_table_call(&self, rec: &Rec, ext_local: bool) -> Option<ProcXrec> {
        let op = self.xrec_ops.iter().rev().find(|o| Rc::ptr_eq(&o.rec, rec));
        let handle = Rc::as_ptr(rec) as usize;
        let after = op.map_or(0, |o| o.depth);
        if self
            .validate_sites
            .iter()
            .any(|v| v.handle == handle && (op.is_none() || v.depth > after))
        {
            return None;
        }
        if let Some(o) = op {
            // While a table extension's insert or delete trigger of the operation runs: the chain corpus PR 1794 measures
            // (XRecInsDelObjects.al:115) shares the operation's xRec under `xrec-one-per-operation` (1), the mark flags each
            // read; every other call gets main's refusing xRec (`ext_trigger_xrec.rs`).
            if o.xrec.borrow().unpinned_buffer != Some(XREC_OF_OPERATION) {
                return None;
            }
            return Some(if ext_local {
                ProcXrec::Shared(o.xrec.clone())
            } else {
                ProcXrec::PlainUnpinned(super::XREC_OF_EXT_INSERT_DELETE_TRIGGER)
            });
        }
        let rest = self
            .xrec_rest
            .iter()
            .rev()
            .find(|r| std::ptr::eq(r.rec.as_ptr(), Rc::as_ptr(rec)))?;
        if rest.touched {
            return Some(ProcXrec::PlainUnpinned(XREC_AFTER_RENAME_TOUCHED));
        }
        rest.xrec.borrow_mut().unpinned_buffer = Some(XREC_OF_OPERATION);
        Some(ProcXrec::Shared(rest.xrec.clone()))
    }

    /// The before-image of a Validate of `rec` called in a table procedure (no trigger) that a call on Rec entered with an xRec
    /// of this module ([`Session::xrec_for_table_call`], the innermost `shared_proc_xrec`), so that the Validate gets what it got
    /// on main, where that procedure ran as main's call: under a table extension's insert or delete trigger
    /// ([`XREC_OF_OPERATION`] on the xRec) main's refusing mark (`ext_trigger_xrec.rs`); after a Rename, the blank xRec of
    /// main's plain call. `None`: not such a procedure.
    pub(crate) fn model_proc_validate_image(&mut self, rec: &Rec) -> Option<BeforeImage> {
        let object = *self.frames.last()?;
        let frame = self.call_stack.last()?;
        let routine = self.engine.program.objects[object].routines.get(frame.routine)?;
        if routine.is_trigger {
            return None;
        }
        let inst = rec.borrow().globals.instance(object as u32)?;
        if !std::ptr::eq(Rc::as_ptr(&inst), frame.instance) {
            return None;
        }
        let slot = self.engine.program.objects[object].xrec_slot?;
        let Value::Record(x) = inst.borrow().globals[slot].clone() else {
            return None;
        };
        if !self.shared_proc_xrec.last().is_some_and(|p| Rc::ptr_eq(p, &x)) {
            return None;
        }
        if self
            .xrec_ops
            .iter()
            .any(|o| Rc::ptr_eq(&o.rec, rec) && Rc::ptr_eq(&o.xrec, &x))
        {
            let xs = x.borrow();
            let marked = xs.unpinned_buffer == Some(XREC_OF_OPERATION);
            return marked.then(|| (xs.fields.to_vec(), Some(super::XREC_OF_EXT_INSERT_DELETE_TRIGGER)));
        }
        let rest = self.xrec_rest.iter().any(|r| Rc::ptr_eq(&r.xrec, &x));
        rest.then(|| (self.initial_fields(rec.borrow().table as usize).to_vec(), None))
    }

    /// The xRec the table extension insert or delete triggers of an operation on `rec` get: the operation's `xrec`, or `None`
    /// (main's refusing xRec, `run_ext_trigger_unmeasured_xrec`) for the shapes [`keeps_main_ext_xrec`] names and for an
    /// insert that is no `Record.Insert` of AL code (a RecordRef.Insert: corpus PR 1864 has no such cell).
    pub(crate) fn ext_insert_delete_xrec(&self, t: &TableDef, rec: &Rec, xrec: &Rec, insert: bool) -> Option<Rec> {
        if insert && !self.is_al_record_call(al_builtins::record_op::RecordOp::Insert, rec) {
            return None;
        }
        let o = &self.engine.program.objects[t.object as usize];
        let contact_update = o.id.is_some_and(|id| CONTACT_UPDATE_TABLES.contains(&id))
            && self.of_base_application(o.app)
            && self.table_trigger(t, "OnInsert").is_some();
        (!keeps_main_ext_xrec(insert, contact_update, xrec.borrow().load.partial)).then(|| xrec.clone())
    }

    /// Runs the table extension triggers `name` (an insert or delete trigger) with the operation's `xrec`, marked
    /// [`XREC_OF_OPERATION`] while each runs (XRecWholeTests.al Row_Fresh_InsertTrue:177 `E.BI`, `E.I`, `E.AI`); `None`:
    /// main's refusing xRec.
    pub(crate) fn run_ext_insert_delete_trigger(
        &mut self,
        t: &TableDef,
        name: &str,
        rec: &Rec,
        xrec: Option<&Rec>,
    ) -> Result<(), Signal> {
        let Some(xrec) = xrec else {
            return self.run_ext_trigger_unmeasured_xrec(t, name, rec);
        };
        for (o, r) in self.ext_triggers_in_order(t, name) {
            let before = xrec.borrow_mut().unpinned_buffer.replace(XREC_OF_OPERATION);
            let ran = self.run_trigger(o, r, rec, Some(xrec));
            xrec.borrow_mut().unpinned_buffer = before;
            ran?;
        }
        Ok(())
    }
}

/// The shapes whose table extension insert or delete triggers keep main's refusing xRec, though corpus PR 1864 measures them,
/// because the runner does not reproduce another part of the cell:
/// - an Insert of Base Application's Customer or Vendor ([`CONTACT_UPDATE_TABLES`], by Base Application's app id, the table's
///   own OnInsert declared): that OnInsert runs the contact update, which inserts a Contact in BC's company and none in the
///   runner's (XRecWholeTests.al Cust_Fresh_InsertTrue:7201, BaseApp_CustInsertTrue:10335, Cust_LoadFields_InsertTrue:9048;
///   runner issue 10097). Main refused these cells too;
/// - a Delete of a partially loaded buffer: BC's read of an unloaded field of a copy of the xRec loads it from the row, and
///   raises the JIT error once the row is gone; the runner's RecordRef read loads nothing (Row_LoadFields_DeleteTrue:4962,
///   Cust_LoadFields_DeleteTrue:9145; runner issue 10098). Main refused this shape too (its measured call required a fully
///   loaded record).
pub(crate) const fn keeps_main_ext_xrec(insert: bool, contact_update: bool, partial: bool) -> bool {
    if insert { contact_update } else { partial }
}

/// The Base Application tables whose OnInsert inserts a Contact through the contact update: Customer (18) and Vendor (23)
/// (XRecWholeTests.al BaseApp_CustInsertTrue:10335, BaseApp_VendInsertTrue:10407).
const CONTACT_UPDATE_TABLES: [u32; 2] = [18, 23];

/// A read of an xRec marked [`XREC_OF_OPERATION`]: it runs and flags the test.
pub(crate) fn served_operation_xrec_read() {
    assume(Assumption::XrecOnePerOperation);
}

use al_builtins::native::Signal;

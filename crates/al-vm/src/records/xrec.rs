//! One xRec per operation of a record variable: the owner of the xRec an `Insert`, `Modify`, `Delete` or `Rename` hands every
//! site it runs (corpus PR 1864, record/xrec-whole/XRecWholeTests.al, assumption `xrec-one-per-operation` where not pinned).
//!
//! - Modify from code: xRec is Rec as passed, at the triggers and the events (record/TestXRecContracts.al:69-87,
//!   record/TestTableEventSequenceContracts.al ModifyRenameDelete_EventsAndTrigger), after the missing fields are loaded
//!   (record/events/AfModifyLoadFields.al:92-130).
//! - A table procedure called on the var Rec of a running operation reads that operation's xRec, and its assignment to xRec is
//!   what the trigger reads after (record/validate/XRecTableProcCalls.al, XRecTableProcThroughCodeunit.al "Facts"); on a
//!   by-value copy it reads a blank xRec (XRecTableProcThroughSubscriber.al "by value ... blank xRec (0//)"), as a plain call
//!   does (record/PWTableGlobals.al:196-260).
//! - Insert and Delete: the same one xRec in the table's trigger, every table extension trigger and the table procedures they
//!   call (XRecWholeTests.al Row_Fresh_InsertTrue:177, Row_Fresh_DeleteTrue:284); the extension triggers' reads run through
//!   the assumption ([`XREC_OF_OPERATION`]).
//! - After a Rename, a table procedure reads the Rename's xRec (the old key) until the next record method on the variable
//!   (XRecWholeTests.al Row_Get_Rename, Tmp_Get_Rename); a read after that method refuses ([`XREC_AFTER_RENAME_TOUCHED`]).
//!
//! State: `Session::xrec_ops` (the operations running now, innermost last; `record_op_inner` truncates it at its one exit) and
//! `Session::xrec_rest` (the xRec a Rename left on a variable). Each entry holds the record `Rc`, so a copy of the record (another
//! `Rc`) never matches: it keeps the blank xRec of a plain call.
//!
//! Not served here, kept on main's path (one hook, `keeps_main_ext_xrec`): the measured shapes whose cells the runner cannot
//! reproduce for another reason.
//!
//! Entry points: `Session::xrec_op_begin`, `Session::xrec_ops_end`, `Session::xrec_for_table_call`,
//! `Session::xrec_note_record_method`, `Session::xrec_after_rename`, `Session::run_ext_insert_delete_trigger`.

use crate::Session;
use crate::records::nested_validate::BeforeImage;
use crate::records::{ProcXrec, Rec};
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
    /// of the operation gets. It ends at `record_op_inner`'s exit ([`Session::xrec_ops_end`]).
    pub(crate) fn xrec_op_begin(&mut self, rec: &Rec, fields: Vec<Value>) -> Rec {
        let xrec = Self::xrec_handle(rec, fields);
        self.xrec_op_share(rec, xrec.clone());
        xrec
    }

    /// Begins an operation on `rec` whose xRec is the handle `xrec`, shared with the code that holds it.
    fn xrec_op_share(&mut self, rec: &Rec, xrec: Rec) {
        self.xrec_ops.push(XrecOpRun { rec: rec.clone(), xrec });
    }

    /// Begins the operation of a Validate of `rec` (a record of table `table`) and returns its xRec, which its triggers, its
    /// validate events and the table procedures called on `rec` while it runs get:
    /// - called on its own Rec by a field trigger, or a procedure, of the table or of one of its table extensions, whose xRec is
    ///   the xRec of an operation running on `rec` or the blank xRec of a plain call: that xRec, shared. So a Validate nested in
    ///   a field OnValidate hands on the outer xRec (record/TestXRecContracts.al:133; one handle across the nest,
    ///   record/validate/XRecTableProcThroughSubscriber.al:1042-1083), one in a table procedure a trigger calls the trigger's
    ///   (XRecTableProcThroughCodeunit.al "Facts" bullet 3, OnInsert_RecProcValidates:587), one in a plain table procedure call
    ///   its blank xRec (types/operators-expressions/UpThisField.al:175);
    /// - called by any other code (a test, a codeunit, a subscriber, a page, FieldRef.Validate, a table's insert, modify, delete
    ///   or rename trigger): `before`, `validate_before_image`'s answer, as on main (record/TestXRecContracts.al:190;
    ///   events/table-events/ValidateInValidateSubscriber.al:188-236; XRecWholeTests.al Row_Get_ValidateATwice).
    pub(crate) fn xrec_for_validate(&mut self, rec: &Rec, table: usize, before: &BeforeImage) -> Rec {
        match self.table_code_xrec(rec, table) {
            Some(x) => {
                self.xrec_op_share(rec, x.clone());
                x
            }
            None => {
                let x = Self::validate_xrec_handle(rec, before);
                self.xrec_op_share(rec, x.clone());
                x
            }
        }
    }

    /// The xRec [`Session::xrec_for_validate`] shares: the code running now is a field trigger or a procedure (no other
    /// trigger) of table `table` or of one of its table extensions, on `rec`'s own instance (ADR-021), and its xRec is the xRec
    /// of an operation running on `rec` or the blank xRec of the plain call running now (`plain_proc_xrec`).
    fn table_code_xrec(&self, rec: &Rec, table: usize) -> Option<Rec> {
        let object = *self.frames.last()?;
        let frame = self.call_stack.last()?;
        let routine = self.engine.program.objects[object].routines.get(frame.routine)?;
        if !self.table_or_its_extension(object, table) || (routine.is_trigger && routine.field.is_none()) {
            return None;
        }
        let inst = rec.borrow().globals.instance(object as u32)?;
        if !std::ptr::eq(Rc::as_ptr(&inst), frame.instance) {
            return None;
        }
        let slot = self.engine.program.objects[object].xrec_slot?;
        let Value::Record(x) = &inst.borrow().globals[slot] else {
            return None;
        };
        let handle = Rc::as_ptr(rec) as usize;
        let of_op = self
            .xrec_ops
            .iter()
            .any(|o| Rc::ptr_eq(&o.rec, rec) && Rc::ptr_eq(&o.xrec, x));
        let plain = self
            .plain_proc_xrec
            .last()
            .is_some_and(|(h, d, p)| *h == handle && *d == self.call_stack.len() && Rc::ptr_eq(p, x));
        (of_op || plain).then(|| x.clone())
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

    /// Ends the operations begun since `mark` (the length of `xrec_ops` at the start of `record_op_inner`), on Ok and on Err.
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
    /// xRec, shared (no Validate of the record started inside it), or the xRec a Rename left (marked, or refusing once touched).
    /// `None`: main's path.
    pub(crate) fn xrec_for_table_call(&self, rec: &Rec) -> Option<ProcXrec> {
        if let Some(o) = self.xrec_ops.iter().rev().find(|o| Rc::ptr_eq(&o.rec, rec)) {
            // Its assignment to xRec is what the later sites of the operation read (XRecWholeTests.al Row_Mutate_TableProcInInsert:10164,
            // Row_Mutate_TableProcInModify:10194, Row_Mutate_TableProcInDelete:10226, Row_Mutate_TableProcInRename:10253;
            // under a Validate: record/validate/XRecTableProcCalls.al:186-339, XRecTableProcThroughCodeunit.al
            // `Way3_ProcAssignsXRec_TriggerReadsAfter`).
            return Some(ProcXrec::Shared(o.xrec.clone()));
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

    /// The xRec the table extension insert or delete triggers of an operation get: the operation's `xrec`, or `None` (main's
    /// refusing xRec, `run_ext_trigger_unmeasured_xrec`) for the shapes [`keeps_main_ext_xrec`] names.
    pub(crate) fn ext_insert_delete_xrec(&self, t: &TableDef, xrec: &Rec, insert: bool) -> Option<Rec> {
        let o = &self.engine.program.objects[t.object as usize];
        let contact_update = o.id.is_some_and(|id| CONTACT_UPDATE_TABLES.contains(&id)) && self.of_microsoft_app(o.app);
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
/// - an Insert of Base Application's Customer or Vendor ([`CONTACT_UPDATE_TABLES`]): its OnInsert runs the contact update,
///   which inserts a Contact in BC's company and none in the runner's (XRecWholeTests.al Cust_Fresh_InsertTrue:7201,
///   BaseApp_CustInsertTrue:10335, Cust_LoadFields_InsertTrue:9048; runner issue 10097);
/// - a Delete of a partially loaded buffer: BC's read of an unloaded field of a copy of the xRec loads it from the row, and
///   raises the JIT error once the row is gone; the runner's RecordRef read loads nothing (Row_LoadFields_DeleteTrue:4962,
///   Cust_LoadFields_DeleteTrue:9145; runner issue 10098).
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

//! The xRec a `Rec.Validate` in the page's own OnModifyRecord passes to the table field's OnValidate.
//!
//! While a page saves a changed row, its OnModifyRecord sees Rec as typed and xRec as the row the page read. A `Rec.Validate(Field)`
//! the trigger calls on the page's own Rec hands the field's OnValidate that same xRec, not Rec as it was before the call: the
//! table's trigger reads `xrec=1+1` while Rec holds `2+4+1` (corpus:"LT K12 Formula Tests"/Y7428_T0, corpus:"LT K12 Formula Tests"/Y7428_T1
//! T1, corpus:"LT K12 Formula Tests"/Y7428_T3 T3, corpus:"LT K12 Formula Tests"/Y7428_T4 T4 and corpus:"LT K12 Formula Tests"/Y7428_Direct Direct, the row saved by a move, CurrPage.Update, CurrPage.SaveRecord and a table-bound
//! control; corpus:"LT K12 Formula Tests"/Y7428_Action_AssignUpdateTrue Action_AssignUpdateTrue, corpus:"LT K12 Formula Tests"/Y7428_Action_AssignSave AssignSave, corpus:"LT K12 Formula Tests"/Y7428_Action_ValidateUpdateTrue ValidateUpdateTrue and corpus:"LT K12 Formula Tests"/Y7428_Action_AssignOnly AssignOnly, the change made by an
//! action; corpus:"LT K12 Formula Tests"/Y7428_TypedTwice_And_SameValue TypedTwice_And_SameValue, the second save sees the first save's row; al-runner issue 7428).
//!
//! Pinned: the page's own OnModifyRecord trigger of a ListPlus calls `Rec.Validate(Field)` (no value) on the page's Rec. Where the
//! page's xRec and Rec before the call differ, every other Validate of the page's Rec while OnModifyRecord runs is refused: from
//! another page type, with a value (`Rec.Validate(Field, Value)`), from a page extension's OnModifyRecord, from a procedure of
//! the page the trigger calls, or from a codeunit that takes Rec by var (which xRec real BC passes there is not pinned;
//! docs/probes-needed.md). Where both are the same row, it does not matter which one is passed. Outside OnModifyRecord a Validate
//! keeps the rule of every other record: xRec is the record before the call (`records/nested_validate.rs`
//! `validate_before_image`).
//!
//! In the page's own OnModifyRecord a `Rec.Validate` of the page's Rec passes the page's xRec to the
//! field's OnValidate (al-runner issue 7428). Entry points: `with_modify_record_xrec` (by
//! `save_row`), `modify_record_validate_xrec` (by `validate_before_image` in
//! `records/nested_validate.rs`).

use super::*;
use al_builtins::record_op::RecordOp;

/// The xRec the save of a page hands the table's triggers.
pub(crate) struct SavedRowXRec {
    pub(crate) fields: Vec<Value>,
    /// A procedure of a table extension that the extension's modify trigger calls on Rec reads it under
    /// `xrec-ext-triggers-part-caller` (`records/page_insert_xrec.rs` `page_write_proc_xrec`).
    pub(crate) read_on_rec: bool,
}

/// The save of a page that runs now, with the address of the Rec it writes.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum PageSave {
    /// The client's save before an action: a duplicate Insert left waiting comes out before that write
    /// (`Session::before_row_write`).
    BeforeAction(usize),
    /// The save at `TestPage.Close()` of the edit such a save left when it failed (`records/own_rolled_back_modify.rs`).
    LeftEdit(usize),
}

/// The page's Rec (by address) whose OnModifyRecord runs now, the page object, its OnModifyRecord routine, whether the page is of the
/// pinned type (ListPlus), and the page's xRec record.
pub(crate) struct ModifyRecordXRec {
    rec: usize,
    page: usize,
    trigger: Option<usize>,
    list_plus: bool,
    xrec: Rec,
}

impl Session {
    /// `Modify(true)` of the page's `rec`, the row the page saves: its triggers get the page's xRec.
    pub(super) fn modify_saved_row(&mut self, st: &St, rec: &Rec) -> Result<Value, Signal> {
        let page_type = &self.engine.object_facts[st.borrow().object as usize].page_type;
        // The cells use a stored table: a temporary page keeps the refusal of `XREC_OF_RUNNING_CALL`.
        let own_page = matches!(page_type, Some(al_ir::PageType::Card | al_ir::PageType::List))
            && st.borrow().host.is_none()
            && !rec.borrow().temporary;
        self.pages.page_xrec = Some(SavedRowXRec {
            fields: self.page_xrec_fields(st),
            read_on_rec: own_page || self.linked_list_part(st),
        });
        self.pages.stopped_before_any_write = false;
        let outer = self.pages.page_save;
        if self.saves_before_action(st) {
            self.pages.page_save = Some(PageSave::BeforeAction(Rc::as_ptr(rec) as usize));
        }
        let modified = self.record_op(RecordOp::Modify, rec, &mut [Value::Boolean(true)]);
        self.pages.page_save = outer;
        self.pages.page_xrec = None;
        modified
    }

    /// Runs the OnModifyRecord trigger call `f` of page `st` with the page's xRec noted for `modify_record_validate_xrec`.
    pub(super) fn with_modify_record_xrec<T>(
        &mut self,
        st: &St,
        f: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let engine = self.engine();
        let page = st.borrow().object as usize;
        let entry = self.page_xrec_record(st).map(|xrec| ModifyRecordXRec {
            rec: Rc::as_ptr(&self.page_rec(st)) as usize,
            page,
            trigger: page_of(&engine, st)
                .triggers
                .iter()
                .find(|(n, _)| n == "onmodifyrecord")
                .map(|(_, r)| *r),
            list_plus: matches!(engine.object_facts[page].page_type, Some(al_ir::PageType::ListPlus)),
            xrec,
        });
        let Some(entry) = entry else {
            return f(self);
        };
        self.pages.modify_record_xrec.push(entry);
        let r = f(self);
        self.pages.modify_record_xrec.pop();
        r
    }

    /// The before-image a `Validate` of record `handle` (its address) takes while the page's OnModifyRecord runs: `Ok(Some)` the
    /// page's xRec for the pinned call, `Ok(None)` when `handle` is not that page's Rec or the page's xRec is the row `before`
    /// already holds; any other Validate of the page's Rec there is refused (see the module comment). `with_value`: the Validate
    /// hands a new value.
    pub(crate) fn modify_record_validate_xrec(
        &self,
        handle: usize,
        before: &[Value],
        with_value: bool,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let Some(e) = self.pages.modify_record_xrec.last() else {
            return Ok(None);
        };
        if e.rec != handle {
            return Ok(None);
        }
        let xrec = e.xrec.borrow().fields.clone();
        if Self::same_values(&xrec, before) {
            return Ok(None);
        }
        let own_trigger = self.frames.last() == Some(&e.page)
            && e.trigger.is_some()
            && self.call_stack.last().map(|c| c.routine) == e.trigger;
        if own_trigger && e.list_plus && !with_value {
            return Ok(Some(xrec.into_vec()));
        }
        unsupported(
            "a Validate of the page's Rec while OnModifyRecord runs, other than Rec.Validate(Field) in the OnModifyRecord trigger of a \
             ListPlus (which xRec it passes is not pinned)",
        )
    }
    /// The page's xRec record, `None` on a page without a source table.
    pub(super) fn page_xrec_record(&self, st: &St) -> Option<Rec> {
        if !self.has_source(st) {
            return None;
        }
        let slot = self.engine.program.objects[st.borrow().object as usize].xrec_slot?;
        let inst = st.borrow().instance.clone()?;
        let v = inst.borrow().globals[slot].clone();
        match v {
            Value::Record(x) => Some(x),
            _ => None,
        }
    }
}

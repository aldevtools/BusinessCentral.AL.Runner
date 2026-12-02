//! The two call chains of corpus PR 1837 (open; table-objects/extensions/xrec-insert-delete/XRecChainsTests.al, the subscriber in
//! XRecChainsObjects.al, the extensions and codeunits in XApp A WxcXaObjects.al; assumption `xrec-partner-chains`, al-runner
//! issue 6924), each fact of a measured cell by equality. Every other shape keeps main's answer.
//!
//! Chain A, a field write to the xRec of an `Insert(true)` or `Delete(true)` of a Sales Line (table 37) that
//! `insert_delete_xrec.rs` serves marked `XREC_OF_INSERT_DELETE_CALL` ([`Session::partner_chain_xrec_write`]): the table
//! extension's `OnInsert` or `OnDelete` calls a local procedure of the extension, which calls a procedure of the extension with
//! xRec as a `var` parameter. An assignment to a Text or Decimal field of that parameter changes xRec itself: the codeunit it
//! hands the record to by value, a second procedure and the trigger read the new values, Rec keeps its own
//! (XRecChainsTests.al:344 `A_Insert_VarChangesXRec`, :386 `A_Delete_VarChangesXRec`). An assignment in a codeunit procedure that
//! procedure calls, to its by-value copy, stays in the copy (:276 `A_Insert_CodeunitChangesCopy`, :322
//! `A_Delete_CodeunitChangesCopy`). The triggers after a changed xRec keep main's answer (`LiveCall::changed`).
//!
//! Chain B, the xRec of a table extension procedure that the one subscriber of Customer's `OnBeforeVATRegistrationValidation`
//! calls on its `var Customer` ([`Session::vat_registration_chain`], read by `through_subscriber` in `running_call_xrec.rs`):
//! the Validate of "VAT Registration No." (field 86) runs its OnValidate, which calls `VATRegistrationValidation`, which raises
//! the event; the procedure shares the OnValidate's xRec, the record before the Validate (:406-560). The record untouched
//! since the Validate started (`cell_facts`), the Validate called by the test codeunit's own procedures.

use super::insert_delete_xrec::CallKind;
use super::running_call_xrec::all_params_by_var;
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, hit};
use al_builtins::value::{RtType, Value};
use al_ir::ObjKind;
use std::rc::Rc;

/// Sales Line, the table of chain A (XRecChainsTests.al:55-83 `NewLine`).
const CHAIN_A_TABLE: u32 = 37;

/// Customer, the table of chain B (XRecChainsTests.al:85-103).
const CHAIN_B_TABLE: u32 = 18;

/// The field whose Validate starts chain B: "VAT Registration No." (XRecChainsTests.al:406-560).
const CHAIN_B_FIELD: u32 = 86;

/// The table procedure between the field's OnValidate and the event, and the event (XRecChainsObjects.al:14).
const CHAIN_B_PROCEDURE: &str = "VATRegistrationValidation";
const CHAIN_B_EVENT: &str = "OnBeforeVATRegistrationValidation";

impl Session {
    /// Whether an assignment to field `pos` of `rc` (`base` is the place that holds `rc` in frame `f`, the innermost one) is
    /// a write of chain A: `rc` carries `XREC_OF_INSERT_DELETE_CALL` (the caller checks it), the newest measured call is an
    /// `Insert(true)` or `Delete(true)` of a Sales Line in its measured shape, and below `f` run, on one instance of one
    /// table extension: its `OnInsert` or `OnDelete` trigger, a procedure that is no trigger, a procedure that is no trigger.
    /// - `f` is the last of these, `base` its `var` parameter, `rc` the trigger's xRec (`HandleSalesLineWxc` mode `varchg`,
    ///   WxcXaObjects.al:118-121);
    /// - or `f` is a procedure of a codeunit called directly by it (no trigger, no attribute, no interface, the codeunit neither
    ///   a test codeunit nor SingleInstance), `base` its by-value parameter, `rc` not the trigger's xRec, and the procedure
    ///   below has a `var` parameter of the table (`ReadAndChangeSalesLine`, WxcXaObjects.al:58-65).
    ///
    /// The field is a Text or Decimal field outside the primary key ("Description 2", Quantity). Marks the assumption.
    pub(crate) fn partner_chain_xrec_write(&self, rc: &Rec, pos: usize, base: &al_ir::Place, f: &Frame) -> bool {
        let Some(t) = self.running_ext_trigger() else {
            return false;
        };
        let objects = &self.engine.program.objects;
        let (d, n) = (t.depth, self.call_stack.len());
        if objects[t.table].id != Some(CHAIN_A_TABLE) || self.frames.len() != n || !(n == d + 3 || n == d + 4) {
            return false;
        }
        let trigger = match t.kind {
            CallKind::Insert => "OnInsert",
            CallKind::Delete => "OnDelete",
        };
        let instance = self.call_stack[d].instance;
        let ext_frame = |i: usize, is_trigger: bool| {
            let r = self.routine_at(i).1;
            self.frames[i] == t.ext
                && !self.call_stack[i].event
                && self.call_stack[i].instance == instance
                && r.is_trigger == is_trigger
        };
        let chain = ext_frame(d, true)
            && self.routine_at(d).1.name.eq_ignore_ascii_case(trigger)
            && ext_frame(d + 1, false)
            && ext_frame(d + 2, false);
        let top = self.frames[n - 1] == f.object && self.call_stack[n - 1].routine == f.routine;
        if !chain || !top || !self.chain_a_field(t.table, pos) {
            return false;
        }
        let routine = self.routine_at(n - 1).1;
        let param_by_var = match base {
            al_ir::Place::Local(p) if *p < routine.params => routine.by_var.get(*p).copied(),
            _ => None,
        };
        let measured = if n == d + 3 {
            param_by_var == Some(true) && Rc::ptr_eq(rc, &t.xrec)
        } else {
            let cu = &objects[f.object];
            let caller = self.routine_at(d + 2).1;
            let caller_var_record = (0..caller.params).any(|i| {
                caller.by_var.get(i) == Some(&true)
                    && matches!(caller.locals.get(i).map(|l| &l.ty), Some(RtType::Record(tb, _)) if *tb as usize == t.table)
            });
            cu.kind == ObjKind::Codeunit
                && !Self::is_test_codeunit(cu)
                && !self.engine.object_facts[f.object].single_instance
                && !self.call_stack[n - 1].event
                && !self.iface_frames.contains(&(n - 1))
                && !routine.is_trigger
                && routine.attributes.is_empty()
                && param_by_var == Some(false)
                && !Rc::ptr_eq(rc, &t.xrec)
                && caller_var_record
        };
        measured && hit(Assumption::XrecPartnerChains)
    }

    /// Whether field `pos` of table object `table` is a Text or Decimal field outside the primary key.
    fn chain_a_field(&self, table: usize, pos: usize) -> bool {
        let Some(def) = self.engine.program.objects[table].id.and_then(|id| self.table_def(id)) else {
            return false;
        };
        let typed = matches!(
            def.fields.get(pos).map(|f| &f.ty),
            Some(RtType::Text(_) | RtType::Decimal)
        );
        typed && def.keys.first().is_some_and(|pk| !pk.contains(&pos))
    }

    /// The frame of the field OnValidate when a call of procedure `object` on `rc` from the subscriber in frame `f` (the
    /// innermost one) is chain B, every fact by equality:
    /// - `object` is a table extension of Customer, not the table;
    /// - `f` runs the one subscriber of the event, of a codeunit not bound manually, with the event's two parameters by `var`,
    ///   calling the procedure on its first, `rc`;
    /// - below it the event frame: Customer's `OnBeforeVATRegistrationValidation`, `[IntegrationEvent(false, false)]`, with
    ///   `var` a Customer and `var` a Boolean; below that `VATRegistrationValidation` of Customer, no trigger, no parameter,
    ///   on the instance of the OnValidate below it; below that the OnValidate of field 86, the trigger of the one
    ///   `Record.Validate` from AL code that runs on the record.
    pub(super) fn vat_registration_chain(&self, object: usize, table: usize, rc: &Rec, f: &Frame) -> Option<usize> {
        let n = self.frames.len();
        let objects = &self.engine.program.objects;
        if n < 5 || self.call_stack.len() != n || objects[table].id != Some(CHAIN_B_TABLE) {
            return None;
        }
        let ext = object != table && self.table_or_its_extension(object, table);
        let (cu, sub) = (self.frames[n - 1], self.call_stack[n - 1]);
        let (pub_o, pub_frame) = (self.frames[n - 2], self.call_stack[n - 2]);
        let (proc_o, proc_frame) = (self.frames[n - 3], self.call_stack[n - 3]);
        let (subscriber, publisher, proc) = (
            self.routine_at(n - 1).1,
            self.routine_at(n - 2).1,
            self.routine_at(n - 3).1,
        );
        let param_is = |i: usize, ty: &dyn Fn(&RtType) -> bool| publisher.locals.get(i).is_some_and(|l| ty(&l.ty));
        let one_subscriber = self
            .subscribers_of(pub_o, publisher)
            .is_some_and(|s| matches!(s.as_slice(), [s] if s.object == cu && s.routine == sub.routine && !s.manual));
        let publisher_measured = pub_o == table
            && pub_frame.event
            && publisher.name.eq_ignore_ascii_case(CHAIN_B_EVENT)
            && Self::integration_event_measured(publisher)
            && publisher.params == 2
            && all_params_by_var(publisher)
            && param_is(0, &|t| matches!(t, RtType::Record(tb, _) if *tb as usize == table))
            && param_is(1, &|t| matches!(t, RtType::Boolean));
        let subscriber_measured = f.object == cu
            && f.routine == sub.routine
            && !sub.event
            && objects[cu].kind == ObjKind::Codeunit
            && !self.engine.object_facts[cu].manual_subscriber
            && subscriber.params == 2
            && all_params_by_var(subscriber)
            && matches!(f.locals.first(), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
            && one_subscriber;
        let procedure_measured = proc_o == table
            && !proc_frame.event
            && !proc.is_trigger
            && proc.params == 0
            && proc.name.eq_ignore_ascii_case(CHAIN_B_PROCEDURE)
            && proc_frame.instance == self.call_stack[n - 4].instance;
        let field = self.routine_at(n - 4).1.field;
        let field_measured = self.field_on_validate_at(table, n - 4)
            && field.is_some_and(|pos| {
                self.table_def(CHAIN_B_TABLE)
                    .and_then(|d| d.fields.get(pos).map(|f| f.id))
                    == Some(CHAIN_B_FIELD)
            })
            && self.sole_validate_from_al_at(Rc::as_ptr(rc) as usize, n - 4);
        (ext && publisher_measured && subscriber_measured && procedure_measured && field_measured).then_some(n - 4)
    }
}

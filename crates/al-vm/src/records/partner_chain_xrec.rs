//! The two call chains of corpus PR 1837 (open; table-objects/extensions/xrec-insert-delete/XRecChainsTests.al, the subscriber in
//! XRecChainsObjects.al, the extensions and codeunits in XApp A WxcXaObjects.al) in the seven app layouts of corpus PR 1843
//! (open; XRecLayoutTests.al, XRecLayoutObjects.al, XApps A, P, Q and R; assumption `xrec-partner-chains`, al-runner issue
//! 6924), each fact of a measured cell by equality. Every other shape keeps main's answer.
//!
//! Both chains run on Base Application's tables only (its app id and the table id, never the id or a name alone). The app that
//! holds the extension, the codeunit or the subscriber, and what its manifest declares, are not read: 1843 gave the same
//! values in every layout (XRecLayoutTests.al:31-32). Only the one layout it did not run keeps main's answer
//! (`measured_layout`).
//!
//! Chain A, a field write to the xRec of an `Insert(true)` or `Delete(true)` of a Sales Line (table 37) that
//! `insert_delete_xrec.rs` serves marked `XREC_OF_INSERT_DELETE_CALL` ([`Session::partner_chain_xrec_write`]): the table
//! extension's `OnInsert` or `OnDelete` calls a local procedure of the extension, which calls a procedure of the extension with
//! xRec as a `var` parameter. An assignment to "Description 2" or Quantity of that parameter changes xRec itself: the codeunit it
//! hands the record to by value, a second procedure and the trigger read the new values, Rec keeps its own
//! (XRecChainsTests.al:344 `A_Insert_VarChangesXRec`, :386 `A_Delete_VarChangesXRec`). An assignment in a codeunit procedure that
//! procedure calls, to its by-value copy, stays in the copy (:276 `A_Insert_CodeunitChangesCopy`, :322
//! `A_Delete_CodeunitChangesCopy`). The triggers after a changed xRec keep main's answer (`LiveCall::changed`).
//!
//! Chain B, the xRec of a table extension procedure that a subscriber of Customer's `OnBeforeVATRegistrationValidation`
//! calls on its `var Customer` ([`Session::vat_registration_chain`], read by `through_subscriber` in `running_call_xrec.rs`):
//! the Validate of "VAT Registration No." (field 86) runs its OnValidate, which calls `VATRegistrationValidation`, which raises
//! the event; the procedure shares the OnValidate's xRec for reading, the record before the Validate (:406-560): every cell
//! only reads it, so a change refuses (`XREC_CHANGED_IN_PARTNER_CHAIN`). The record untouched since the Validate started
//! (`cell_facts`), the Validate called by the test codeunit's own procedures, the buffer one the cells made
//! (`measured_customer_buffer`).

use super::insert_delete_xrec::CallKind;
use super::running_call_xrec::{OriginFacts, all_params_by_var};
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

/// The two fields of Sales Line the chain A cells write: "Description 2" and Quantity (WxcXaObjects.al:62-63, :120-121).
const CHAIN_A_FIELDS: [u32; 2] = [12, 15];

/// The field whose Validate starts chain B: "VAT Registration No." (XRecChainsTests.al:406-560).
const CHAIN_B_FIELD: u32 = 86;

/// The table procedure between the field's OnValidate and the event, and the event (XRecChainsObjects.al:14).
const CHAIN_B_PROCEDURE: &str = "VATRegistrationValidation";
const CHAIN_B_EVENT: &str = "OnBeforeVATRegistrationValidation";

/// The refusal when the extension procedure of chain B, or code it hands xRec to, changed the xRec it shares with the OnValidate
/// (an assignment, a filter or another view of it): every chain B cell only reads it (XRecChainsTests.al:406-611).
pub(crate) const XREC_CHANGED_IN_PARTNER_CHAIN: &str = "a change to xRec (an assignment, a filter or another view of it) in a table extension procedure the subscriber of Customer's OnBeforeVATRegistrationValidation calls: the measured chain only reads it";

impl Session {
    /// Whether an assignment to field `pos` of `rc` (`base` is the place that holds `rc` in frame `f`, the innermost one) is
    /// a write of chain A: `rc` carries `XREC_OF_INSERT_DELETE_CALL` (the caller checks it), the newest measured call is an
    /// `Insert(true)` or `Delete(true)` of a Sales Line in its measured shape, and below `f` run, on one instance of one
    /// table extension: its `OnInsert` or `OnDelete` trigger, a `local` procedure that is
    /// no trigger (`ChainWxc`, WxcXaObjects.al:90), a procedure that is no trigger.
    /// - `f` is the last of these, `base` its `var` parameter, `rc` the trigger's xRec (`HandleSalesLineWxc` mode `varchg`,
    ///   WxcXaObjects.al:118-121);
    /// - or `f` is a procedure of a codeunit of the extension's app called directly by it (no trigger, no attribute, no
    ///   interface, the codeunit neither a test codeunit nor SingleInstance), `base` its by-value parameter, `rc` not the
    ///   trigger's xRec, and the procedure below has a `var` parameter of the table (`ReadAndChangeSalesLine`,
    ///   WxcXaObjects.al:58-65). Which record that procedure passed is not read: `rc` carries the call's mark, so it is a copy
    ///   of the call's xRec, and a write to a by-value copy stays in it.
    ///
    /// The field is one the cells write, a Normal field (`chain_a_field`). Marks the assumption.
    pub(crate) fn partner_chain_xrec_write(&self, rc: &Rec, pos: usize, base: &al_ir::Place, f: &Frame) -> bool {
        let Some(t) = self.running_ext_trigger() else {
            return false;
        };
        let objects = &self.engine.program.objects;
        let (d, n) = (t.depth, self.call_stack.len());
        let shape =
            self.base_application_table(t.table, CHAIN_A_TABLE) && self.frames.len() == n && (n == d + 3 || n == d + 4);
        if !shape {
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
            && self.routine_at(d + 1).1.local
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
                && self.measured_layout(t.ext, f.object)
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

    /// Whether field `pos` of table object `table` is one of the two fields the cells write (`CHAIN_A_FIELDS`), a Normal field.
    fn chain_a_field(&self, table: usize, pos: usize) -> bool {
        let field = self.engine.program.objects[table]
            .id
            .and_then(|id| self.table_def(id)?.fields.get(pos).cloned());
        field.is_some_and(|f| f.stored && CHAIN_A_FIELDS.contains(&f.id))
    }

    /// Whether table object `table` is Base Application's table `id`: its app is a dependency with Base Application's app id
    /// (the tables of corpus PR 1837, XRecChainsTests.al:5; review of PR 9999 round 1: a table of another app under the same
    /// id is not the one measured).
    fn base_application_table(&self, table: usize, id: u32) -> bool {
        let program = &self.engine.program;
        let o = &program.objects[table];
        o.id == Some(id)
            && program
                .apps
                .get(o.app as usize)
                .is_some_and(|a| a.dependency && a.id.eq_ignore_ascii_case(al_ir::BASE_APPLICATION_APP_ID))
    }

    /// The app of the test codeunit whose test procedure runs (`test_frame_base`).
    fn test_app(&self) -> Option<u32> {
        let objects = &self.engine.program.objects;
        self.frames.get(self.test_frame_base()).map(|&o| objects[o].app)
    }

    /// Whether the extension `ext` and the codeunit `cu` it calls are in a layout corpus PR 1843 measured
    /// (XRecLayoutTests.al:15-26): one app holds both (layouts Main, A, AMainSub, AOtherSub, P and Q), or the extension is in
    /// the test codeunit's app (Split: the codeunit in XApp A). Which app that is and what its manifest declares (`platform`,
    /// `application`, dependencies) is not read: every layout gave the same values (:31-32). The layout 1843 did not run, the
    /// extension and the codeunit in two apps neither of which is the test codeunit's, keeps main's answer.
    fn measured_layout(&self, ext: usize, cu: usize) -> bool {
        let objects = &self.engine.program.objects;
        let app = objects[ext].app;
        objects[cu].app == app || self.test_app() == Some(app)
    }

    /// Whether every procedure routine `r` of the extension `o` calls by name is of an object in a measured layout with it
    /// (`measured_layout`), and it calls none through an interface: the extension procedure of chain B calls its codeunit
    /// directly (WxlXaObjects.al:163-200, XRecLayoutObjects.al).
    fn calls_in_measured_layout(&self, o: usize, r: usize) -> bool {
        let objects = &self.engine.program.objects;
        let mut measured = true;
        al_ir::types::for_each_expr_post(objects[o].routines[r].body.stmts(), &mut |e| match e {
            al_ir::Expr::Call { object, .. } => measured &= self.measured_layout(o, *object),
            al_ir::Expr::InterfaceCall { .. } => measured = false,
            _ => {}
        });
        measured
    }

    /// Whether the Customer buffer `rc` is one the chain B cells made, read when the subscriber calls the extension procedure:
    /// not temporary, no filter, mark, key or sort set (`XrecView::untouched`), and its origin one of these, each told apart by
    /// the read or write that gave the buffer its row version (`VersionSource::how`), held by the variable itself with no other
    /// record's fields copied in, in the open transaction, and the origin facts (`origin_facts`):
    /// - no read: `Init` and assignments (XRecChainsTests.al:503 `B_Validate_NotInDatabase`; `never_read_record`);
    /// - its own `Insert(true)` or `Insert(false)`, nothing written to the row after it (:461, :482; `inserted_unwritten_in_tx`);
    /// - its own `Insert(false)`, then its own `Rename` (XRecLayoutTests.al:766 `B_Main_InsertThenRename` and its layouts);
    /// - a `Get` of a version the open transaction wrote, by an Insert or a Modify of any variable (XRecChainsTests.al:406,
    ///   :523, :541, :560; XRecLayoutTests.al:792 `B_Main_GetOfRowOtherVarModified`), or a `Get` then its own `Modify(true)`
    ///   or `Modify(false)` in the same transaction (XRecChainsTests.al:423, :442; XRecLayoutTests.al:648
    ///   `B_Main_GetCommittedThenModify`): the open transaction wrote the row only by an Insert or a Modify, then Modifies
    ///   (`write_notes::inserted_or_modified`).
    ///
    /// Measured by corpus PR 1843 but not told apart here, so main's answer: a `Get` before a Commit and a `Modify` after it
    /// (:736), a `Get` then a `Rename` (:678) and a `GetBySystemId` (:707): the buffer does not keep which read came before the
    /// Commit, the Rename or the load. Not run on the chain: a Find, FindFirst, Next, a Get of a row the open transaction did
    /// not write, a temporary record.
    fn measured_customer_buffer(&self, rc: &Rec) -> bool {
        use al_builtins::value::ReadBy::{Get, NoRead};
        use al_builtins::value::{VersionHow, VersionVia};
        const OWN_INSERT: OriginFacts = (true, false, false, false, false, NoRead);
        const GET_WRITTEN_IN_TX: OriginFacts = (true, true, false, false, false, Get);
        const GET_OWN_MODIFY: OriginFacts = (true, false, false, true, false, Get);
        let r = rc.borrow();
        if r.temporary || !super::XrecView::of(&r).untouched() {
            return false;
        }
        if self.never_read_record(&r) {
            return true;
        }
        let Some(held) = r.version_entry.0.as_ref() else {
            return false;
        };
        let own = (
            held.via,
            held.fields_replaced,
            held.deleted,
            held.failed_inserts,
            held.failed_insert_before_copy,
            r.fields_from_other,
        ) == (VersionVia::Own, false, false, 0, false, false);
        let this_tx = r.row_origin.is_some_and(|o| o.commits == self.commits);
        own && this_tx
            && match (held.source.how, Self::origin_facts(&r)) {
                (VersionHow::OwnInsert, Some(OWN_INSERT)) => self.inserted_unwritten_in_tx(&r),
                (VersionHow::OwnRename, Some(OWN_INSERT)) => true,
                (VersionHow::Get, Some(GET_WRITTEN_IN_TX)) | (VersionHow::OwnModify, Some(GET_OWN_MODIFY)) => {
                    self.row_writes(&r, super::write_notes::inserted_or_modified)
                }
                _ => false,
            }
    }

    /// The frame of the field OnValidate when a call of procedure `object` on `rc` from the subscriber in frame `f` (the
    /// innermost one) is chain B, every fact by equality:
    /// - `object` is a table extension of Base Application's Customer whose procedure `routine` calls procedures in a measured
    ///   layout with it (`calls_in_measured_layout`), on a buffer the cells made (`measured_customer_buffer`);
    /// - `f` runs a subscriber of the event bound statically, of a codeunit in any app, with the event's two parameters by
    ///   `var`, calling the procedure on its first, `rc`. Other subscribers of the event may run: 1843 has one per layout
    ///   (XRecLayoutObjects.al, WxlXaObjects.al:203-230), each acting only in its own tests; the record must be untouched
    ///   since the Validate started (`cell_facts`, read by `through_subscriber`);
    /// - below it the event frame: Customer's `OnBeforeVATRegistrationValidation`, `[IntegrationEvent(false, false)]`, with
    ///   `var` a Customer and `var` a Boolean; below that `VATRegistrationValidation` of Customer, no trigger, no parameter,
    ///   on the instance of the OnValidate below it; below that the OnValidate of field 86, the trigger of the one
    ///   `Record.Validate` from AL code that runs on the record.
    pub(super) fn vat_registration_chain(
        &self,
        object: usize,
        routine: usize,
        table: usize,
        rc: &Rec,
        f: &Frame,
    ) -> Option<usize> {
        let n = self.frames.len();
        let objects = &self.engine.program.objects;
        if n < 5 || self.call_stack.len() != n || !self.base_application_table(table, CHAIN_B_TABLE) {
            return None;
        }
        let ext = object != table
            && self.measured_customer_buffer(rc)
            && self.table_or_its_extension(object, table)
            && self.calls_in_measured_layout(object, routine);
        let (cu, sub) = (self.frames[n - 1], self.call_stack[n - 1]);
        let (pub_o, pub_frame) = (self.frames[n - 2], self.call_stack[n - 2]);
        let (proc_o, proc_frame) = (self.frames[n - 3], self.call_stack[n - 3]);
        let (subscriber, publisher, proc) = (
            self.routine_at(n - 1).1,
            self.routine_at(n - 2).1,
            self.routine_at(n - 3).1,
        );
        let param_is = |i: usize, ty: &dyn Fn(&RtType) -> bool| publisher.locals.get(i).is_some_and(|l| ty(&l.ty));
        let bound_statically = self
            .subscribers_of(pub_o, publisher)
            .is_some_and(|s| s.iter().any(|s| s.object == cu && s.routine == sub.routine && !s.manual));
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
            && bound_statically;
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

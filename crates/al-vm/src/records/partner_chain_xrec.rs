//! The xRec of a table extension procedure that a subscriber of `OnBeforeVATRegistrationValidation` of Base Application's
//! Customer, Vendor or Contact calls on the event's `var` record, while the Validate of "VAT Registration No." or
//! "Country/Region Code" runs (al-runner issue 6924; assumption `xrec-partner-chains`), each fact of a measured cell by
//! equality ([`Session::vat_registration_chain`], read by `through_subscriber` in `running_call_xrec.rs`). Every other shape
//! keeps main's answer.
//!
//! The chain: `Record.Validate` of the field runs its OnValidate, which calls the table's `VATRegistrationValidation`, which
//! raises the event; the subscriber calls the extension procedure on its `var` record; the procedure shares the OnValidate's
//! xRec for reading, the record before the Validate (corpus PR 1849, open: table-objects/extensions/xrec-insert-delete/
//! XRecChains453Tests.al, codeunit "LT WXD Chain Tests", all three tables and both fields; corpus PR 1837, open:
//! XRecChainsTests.al:406-560, Customer and "VAT Registration No."). Every cell only reads it, so a change refuses
//! (`XREC_CHANGED_IN_PARTNER_CHAIN`). Which app holds the extension, the subscriber or the codeunit, and what its manifest
//! declares, is not read: corpus PR 1843 (merged at 0e017350b, not pinned yet) gave the same values in seven app layouts
//! (XRecLayoutTests.al:31-32).
//!
//! Main's answer, not covered here: a Validate nested in another Validate (XRecChains453Tests.al:329 `Cust_Cty_ThroughExtField`,
//! `sole_validate_from_al_at`); the procedure called on a copy of the subscriber's record (:312 `Cust_Cty_SubscriberCopy`: the
//! copy runs no call, so its xRec is the blank one of a plain call); a buffer origin no cell made (`measured_chain_buffer`).

use super::running_call_xrec::OriginFacts;
use super::xrec_route_cells::Callers;
use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, hit};
use al_builtins::value::{RtType, Value};
use al_ir::ObjKind;
use std::rc::Rc;

/// The tables of the chain, Customer, Vendor and Contact, and the parameters of their `OnBeforeVATRegistrationValidation`:
/// `(var Rec, var IsHandled)`; Vendor's adds `CurrFieldNo: Integer` by value (XRecChains453Objects.al subscribers).
const TABLES: [(u32, &[bool]); 3] = [(18, &[true, true]), (23, &[true, true, false]), (5050, &[true, true])];

/// The fields whose OnValidate calls `VATRegistrationValidation` in the cells: "Country/Region Code" (35) and "VAT Registration
/// No." (86), the same ids in all three tables (XRecChains453Tests.al:171 `Cust_Cty_AfterGet`, :363 `Vend_Vat_AfterGet`).
const FIELDS: [u32; 2] = [35, 86];

/// The table procedure between the field's OnValidate and the event, and the event.
const PROCEDURE: &str = "VATRegistrationValidation";
const EVENT: &str = "OnBeforeVATRegistrationValidation";

/// The refusal when the extension procedure, or code it hands xRec to, changed the xRec it shares with the OnValidate (an
/// assignment, a filter or another view of it): every cell only reads it.
pub(crate) const XREC_CHANGED_IN_PARTNER_CHAIN: &str = "a change to xRec (an assignment, a filter or another view of it) in a table extension procedure the subscriber of OnBeforeVATRegistrationValidation calls: the measured chain only reads it";

impl Session {
    /// Whether table object `table` is Base Application's table `id`: its app is a dependency with Base Application's app id
    /// (a table of another app under the same id is not the one measured).
    fn base_application_table(&self, table: usize, id: u32) -> bool {
        let program = &self.engine.program;
        let o = &program.objects[table];
        o.id == Some(id)
            && program
                .apps
                .get(o.app as usize)
                .is_some_and(|a| a.dependency && a.id.eq_ignore_ascii_case(al_ir::BASE_APPLICATION_APP_ID))
    }

    /// Whether the buffer `rc` is one the cells made, read when the subscriber calls the extension procedure: not temporary,
    /// no filter, mark, key or sort set (`XrecView::untouched`), and its origin one of these, each told apart by the read or
    /// write that gave the buffer its row version (`VersionSource::how`), held by the variable itself with no other record's
    /// fields copied in, in the open transaction, and the origin facts (`origin_facts`). On all three tables and both fields
    /// (XRecChains453Tests.al):
    /// - no read: `Init` and assignments (:188 `Cust_Cty_NotInDatabase`; `never_read_record`);
    /// - its own `Insert(true)`, nothing written to the row after it (:205 `Cust_Cty_AfterInsertTrue`;
    ///   `inserted_unwritten_in_tx`);
    /// - a `Get` of a row the variable's own `Insert` wrote in the open transaction, nothing written to the row after it, also
    ///   with fields assigned since and after a first Validate (:171, :242 `Cust_Cty_AfterAssignment`, :260 `Cust_Cty_Twice`);
    /// - that `Get`, then one `Modify(true)` of the variable (:223 `Cust_Cty_AfterModifyTrue`).
    ///
    /// The row's writes are read by `write_notes::own_modifies_since_own_insert`: every cell deletes the rows with a DeleteAll
    /// first (`Start`), then inserts the row by the variable (`Seed`), so what the transaction wrote before that Insert is not
    /// read.
    ///
    /// On Customer and "VAT Registration No." (`customer_vat`) also: its own `Insert(false)` then its own `Rename`
    /// (XRecLayoutTests.al:766 `B_Main_InsertThenRename`); a `Get` of a version an Insert or a Modify of any variable wrote in
    /// the open transaction (:792 `B_Main_GetOfRowOtherVarModified`, XRecChainsTests.al:406); a `Get` then its own `Modify` in
    /// the same transaction, the row first written by an Insert or a Modify (XRecChainsTests.al:423, :442; XRecLayoutTests.al:648
    /// `B_Main_GetCommittedThenModify`; `write_notes::inserted_or_modified`).
    ///
    /// Measured by corpus PR 1843 but not told apart here, so main's answer: a `Get` before a Commit and a `Modify` after it
    /// (XRecLayoutTests.al:736), a `Get` then a `Rename` (:678) and a `GetBySystemId` (:707): the buffer does not keep which
    /// read came before the Commit, the Rename or the load. Not run on the chain: a Find, FindFirst, Next, a Get of a row the
    /// open transaction did not write, an Insert then a Modify, a temporary record.
    fn measured_chain_buffer(&self, rc: &Rec, customer_vat: bool) -> bool {
        use super::write_notes::{inserted_or_modified, own_modifies_since_own_insert};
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
        let own_modifies =
            self.row_writes(&r, |w, t, c, pk| own_modifies_since_own_insert(w, (t, c, pk), Rc::as_ptr(rc) as usize));
        own && this_tx
            && match (held.source.how, Self::origin_facts(&r)) {
                (VersionHow::OwnInsert, Some(OWN_INSERT)) => self.inserted_unwritten_in_tx(&r),
                (VersionHow::OwnRename, Some(OWN_INSERT)) => customer_vat,
                (VersionHow::Get, Some(GET_WRITTEN_IN_TX)) if customer_vat => self.row_writes(&r, inserted_or_modified),
                (VersionHow::Get, Some(GET_WRITTEN_IN_TX)) => own_modifies == Some(0),
                (VersionHow::OwnModify, Some(GET_OWN_MODIFY)) if customer_vat => {
                    self.row_writes(&r, inserted_or_modified)
                }
                (VersionHow::OwnModify, Some(GET_OWN_MODIFY)) => own_modifies == Some(1),
                _ => false,
            }
    }

    /// Whether the call of procedure `object` on `rc` from the subscriber in frame `f` (the innermost one) is the chain, every
    /// fact by equality:
    /// - `rc` is a record of Customer, Vendor or Contact of Base Application (`TABLES`, `base_application_table`), its buffer
    ///   one the cells made (`measured_chain_buffer`); `object` a table extension of that table, in any app;
    /// - `f` runs a subscriber of the event bound statically, of a codeunit that is not SingleInstance, in any app, declaring
    ///   the event's parameters with the event's `var` flags, calling the procedure on its first, `rc`. Other subscribers of the
    ///   event may run: the corpus app set binds the subscribers of 1837, 1843 and 1849 to it, each acting only in its own
    ///   tests;
    /// - below it the event frame: the table's `OnBeforeVATRegistrationValidation`, `[IntegrationEvent(false, false)]`, with
    ///   the table's parameters; below that `VATRegistrationValidation` of the table, no trigger, no parameter, on the instance
    ///   of the OnValidate below it; below that the OnValidate of field 35 or 86, the trigger of the one `Record.Validate` from
    ///   AL code that runs on the record;
    /// - the record untouched since that Validate started (`untouched_since`), and the Validate called by the test codeunit's
    ///   own procedures (every cell), by the test procedure through one procedure of another codeunit with the record as a
    ///   `var` parameter (XRecChains453Tests.al:346 `Cust_Cty_ThroughHelper`), or by the callers `callers_assumed` lists
    ///   without a TryFunction, a Codeunit.Run or a report (assumption `xrec-table-proc-callers-subscribers`, marked here).
    ///
    /// Marks the assumption.
    pub(super) fn vat_registration_chain(&self, object: usize, table: usize, rc: &Rec, f: &Frame) -> bool {
        let n = self.frames.len();
        let objects = &self.engine.program.objects;
        if n < 5 || self.call_stack.len() != n {
            return false;
        }
        let Some(&(table_id, params)) = TABLES.iter().find(|(id, _)| self.base_application_table(table, *id)) else {
            return false;
        };
        let (cu, sub) = (self.frames[n - 1], self.call_stack[n - 1]);
        let (pub_o, pub_frame) = (self.frames[n - 2], self.call_stack[n - 2]);
        let (proc_o, proc_frame) = (self.frames[n - 3], self.call_stack[n - 3]);
        let (subscriber, publisher, proc) = (
            self.routine_at(n - 1).1,
            self.routine_at(n - 2).1,
            self.routine_at(n - 3).1,
        );
        let flags = |r: &al_ir::Routine| {
            (0..r.params)
                .map(|i| r.by_var.get(i) == Some(&true))
                .collect::<Vec<_>>()
        };
        let param_is = |i: usize, ty: &dyn Fn(&RtType) -> bool| publisher.locals.get(i).is_some_and(|l| ty(&l.ty));
        let bound_statically = self.subscribers_of(pub_o, publisher).is_some_and(|s| {
            s.iter()
                .any(|s| s.object == cu && s.routine == sub.routine && !s.manual)
        });
        let publisher_measured = pub_o == table
            && pub_frame.event
            && publisher.name.eq_ignore_ascii_case(EVENT)
            && Self::integration_event_measured(publisher)
            && flags(publisher) == params
            && param_is(0, &|t| matches!(t, RtType::Record(tb, _) if *tb as usize == table))
            && param_is(1, &|t| matches!(t, RtType::Boolean))
            && (params.len() == 2 || param_is(2, &|t| matches!(t, RtType::Integer)));
        let subscriber_measured = f.object == cu
            && f.routine == sub.routine
            && !sub.event
            && objects[cu].kind == ObjKind::Codeunit
            && !self.engine.object_facts[cu].manual_subscriber
            && !self.engine.object_facts[cu].single_instance
            && flags(subscriber) == params
            && matches!(f.locals.first(), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
            && bound_statically;
        let procedure_measured = proc_o == table
            && !proc_frame.event
            && !proc.is_trigger
            && proc.params == 0
            && proc.name.eq_ignore_ascii_case(PROCEDURE)
            && proc_frame.instance == self.call_stack[n - 4].instance;
        let at = n - 4;
        let field = self
            .routine_at(at)
            .1
            .field
            .and_then(|pos| self.table_def(table_id).and_then(|d| d.fields.get(pos).map(|f| f.id)));
        let handle = Rc::as_ptr(rc) as usize;
        let field_measured = self.field_on_validate_at(table, at)
            && field.is_some_and(|id| FIELDS.contains(&id))
            && self.sole_validate_from_al_at(handle, at);
        let shape = object != table
            && self.table_or_its_extension(object, table)
            && publisher_measured
            && subscriber_measured
            && procedure_measured
            && field_measured
            && self.measured_chain_buffer(rc, (table_id, field) == (18, Some(86)));
        let untouched = shape
            && self
                .validate_sites
                .iter()
                .find(|v| v.handle == handle && v.depth == at)
                .is_some_and(|run| self.untouched_since(run, rc));
        let callers = if untouched {
            self.validate_callers(at, false, table)
        } else {
            None
        };
        match callers {
            Some(Callers::Test | Callers::CodeunitProcedure) => hit(Assumption::XrecPartnerChains),
            Some(Callers::Assumed) => {
                hit(Assumption::XrecTableProcCallersSubscribers) && hit(Assumption::XrecPartnerChains)
            }
            _ => false,
        }
    }
}

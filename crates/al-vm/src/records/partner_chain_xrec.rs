//! The two call chains of corpus PR 1837 (open; table-objects/extensions/xrec-insert-delete/XRecChainsTests.al, the subscriber in
//! XRecChainsObjects.al, the extensions and codeunits in XApp A WxcXaObjects.al; assumption `xrec-partner-chains`, al-runner
//! issue 6924), each fact of a measured cell by equality. Every other shape keeps main's answer.
//!
//! Both chains run on Base Application's tables only (its app id and the table id, never the id or a name alone), with the
//! extension and its codeunit in one app laid out against the test codeunit's app as XApp A (`partner_app_pair`).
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
//! Chain B, the xRec of a table extension procedure that the one subscriber of Customer's `OnBeforeVATRegistrationValidation`
//! calls on its `var Customer` ([`Session::vat_registration_chain`], read by `through_subscriber` in `running_call_xrec.rs`):
//! the Validate of "VAT Registration No." (field 86) runs its OnValidate, which calls `VATRegistrationValidation`, which raises
//! the event; the procedure shares the OnValidate's xRec for reading, the record before the Validate (:406-560): every cell
//! only reads it, so a change refuses (`XREC_CHANGED_IN_PARTNER_CHAIN`). The record untouched since the Validate started
//! (`cell_facts`), the Validate called by the test codeunit's own procedures, the buffer one the cells made
//! (`measured_customer_buffer`). The subscriber is in the test codeunit's app (XRecChainsObjects.al).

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
    /// table extension of a partner app (`partner_app_pair`): its `OnInsert` or `OnDelete` trigger, a `local` procedure that is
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
            param_by_var == Some(true) && Rc::ptr_eq(rc, &t.xrec) && self.partner_app_pair(t.ext, t.ext)
        } else {
            let cu = &objects[f.object];
            let caller = self.routine_at(d + 2).1;
            let caller_var_record = (0..caller.params).any(|i| {
                caller.by_var.get(i) == Some(&true)
                    && matches!(caller.locals.get(i).map(|l| &l.ty), Some(RtType::Record(tb, _)) if *tb as usize == t.table)
            });
            cu.kind == ObjKind::Codeunit
                && self.partner_app_pair(t.ext, f.object)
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

    /// Whether objects `ext` and `cu` are in one app, placed as XApp A of corpus PR 1837 against the test codeunit's app (the
    /// tests in the main app, XRecChainsTests.al:39; the extensions and codeunits in XApp A, WxcXaObjects.al:1-6), every fact
    /// of the manifests by equality:
    /// - the test codeunit's app declares that app as a dependency (tests/al-language/app.json:22-27);
    /// - that app declares exactly System Application and Base Application (tests/al-language-xapp-a/app.json:14-27);
    /// - it is not the test codeunit's app, and not one of Microsoft's (`of_microsoft_app`; AL Language, app.json:4).
    ///
    /// The manifests, not how the runner loaded the app: the corpus harness compiles XApp A beside the test app, so
    /// `AppInfo::dependency` is false for it in the cells. The header of XRecChainsTests.al lists the extension and the
    /// codeunit in different apps as not measured.
    fn partner_app_pair(&self, ext: usize, cu: usize) -> bool {
        let program = &self.engine.program;
        let app = program.objects[ext].app;
        let (Some(x), Some(t)) = (program.apps.get(app as usize), self.test_app()) else {
            return false;
        };
        let declares = |a: &al_ir::AppInfo, id: &str| a.dependencies.iter().any(|d| d.eq_ignore_ascii_case(id));
        let mut deps: Vec<String> = x.dependencies.iter().map(|d| d.to_ascii_lowercase()).collect();
        deps.sort();
        program.objects[cu].app == app
            && t != app
            && program.apps.get(t as usize).is_some_and(|ta| declares(ta, &x.id))
            && deps == [al_ir::BASE_APPLICATION_APP_ID, al_ir::SYSTEM_APPLICATION_APP_ID]
            && !self.of_microsoft_app(app)
    }

    /// Whether every procedure routine `r` of object `o` calls by name is of an object in `o`'s app, and it calls none through
    /// an interface: the extension procedure of chain B calls its codeunit in XApp A (WxcXaObjects.al:160-165).
    fn callees_in_own_app(&self, o: usize, r: usize) -> bool {
        let objects = &self.engine.program.objects;
        let app = objects[o].app;
        let mut own = true;
        al_ir::types::for_each_expr_post(objects[o].routines[r].body.stmts(), &mut |e| match e {
            al_ir::Expr::Call { object, .. } => own &= objects[*object].app == app,
            al_ir::Expr::InterfaceCall { .. } => own = false,
            _ => {}
        });
        own
    }

    /// Whether the Customer buffer `rc` is one the chain B cells made, read when the subscriber calls the extension procedure:
    /// not temporary, no filter, mark, key or sort set (`XrecView::untouched`), and its origin one of four:
    /// - none: `Init` and assignments, never in the database (XRecChainsTests.al:503 `B_Validate_NotInDatabase`);
    /// - its own `Insert(true)` or `Insert(false)`, nothing after it (:461, :482; `buffer_of_own_insert`);
    /// - a `Get` of the row the open transaction inserted, then its own `Modify(true)` or `Modify(false)` (:423, :442);
    /// - a `Get` of the row the open transaction inserted, nothing after it but assignments and earlier Validates of the field
    ///   (:406, :523, :541, :560; `SeedCust`, :97-106).
    ///
    /// A Find, FindFirst, Next, Rename, a Get of a committed row and a temporary record were not run on this chain.
    fn measured_customer_buffer(rc: &Rec) -> bool {
        use al_builtins::value::ReadBy::Get;
        let r = rc.borrow();
        let origin = Self::origin_facts(&r);
        let measured_origin = origin.is_none()
            || Self::buffer_of_own_insert(&r)
            || origin == Some((true, false, false, true, false, Get))
            || origin == Some((true, true, false, false, false, Get));
        !r.temporary && super::XrecView::of(&r).untouched() && measured_origin
    }

    /// The frame of the field OnValidate when a call of procedure `object` on `rc` from the subscriber in frame `f` (the
    /// innermost one) is chain B, every fact by equality:
    /// - `object` is a table extension of Base Application's Customer, in a partner app (`partner_app_pair`), whose procedure
    ///   `routine` calls procedures of its own app only (`callees_in_own_app`);
    /// - `f` runs the one subscriber of the event, of a codeunit of the test codeunit's app not bound manually, with the event's two parameters by `var`,
    ///   calling the procedure on its first, `rc`;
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
            && Self::measured_customer_buffer(rc)
            && self.table_or_its_extension(object, table)
            && self.partner_app_pair(object, object)
            && self.callees_in_own_app(object, routine);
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
            && self.test_app() == Some(objects[cu].app)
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

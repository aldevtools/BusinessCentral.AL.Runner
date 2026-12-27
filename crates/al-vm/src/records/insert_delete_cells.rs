//! The facts of corpus PR 1829 (merged, not pinned; al-runner issue 6924; assumption `xrec-insert-delete-call`,
//! table-objects/extensions/xrec-insert-delete/XRecMsTablesTests.al, codeunit "LT XSM Tests") that the gate of
//! `insert_delete_xrec.rs` reads, one predicate per fact:
//! - [`MEASURED_1829_TABLES`] (`Session::of_1829`): the Microsoft tables of the cells. How many extensions a table has, in
//!   which apps and how many declare a trigger is no fact (corpus PR 2941, XRecTwoExtOneAppTests.al, next to
//!   XRecMsTablesTests.al and XRecExtOrderTests.al);
//! - [`CellReads::measured`]: the record methods on Rec that leave the call measured, by where they run: the reads of Rec's
//!   identity that Base Application's own subscribers run, and the methods the table's own
//!   `OnInsert` or `OnDelete` may run for a single `Insert(true)` or `Delete(true)`;
//! - `Session::call_site_miss`: the routines a measured call may stand in.
//!
//! Every other shape keeps main's answer (the gate returns no call).
//!
//! Entry points: [`CellReads::measured`], `Session::call_site_miss`.

use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::CallKind;
use crate::Session;
use al_builtins::record_op::RecordOp;
use al_ir::ObjKind;

/// The Microsoft tables of the cells, by id: Sales Header (36), Sales Line (37), Item (27), Location (14), Purchase Header (38),
/// Vendor (23) and Sales Invoice Header (112) (XRecMsTablesTests.al:109-612). Each cell ran the table with the table extensions
/// its own app ships (Base Application's "Mfg. Location"; "Asm. Item", "Mfg. Item" and "Serv. Item"), so
/// `Session::placement_pinned` does not ask where those are.
pub(super) const MEASURED_1829_TABLES: [u32; 7] = [36, 37, 27, 14, 38, 23, 112];

/// Where the watch of a measured call stands (`ext_trigger_xrec.rs` `WatchedBy::InsertDeleteCall`): which record methods on
/// Rec leave the call measured.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) struct CellReads {
    pub(crate) kind: CallKind,
    /// The table's own `OnInsert` or `OnDelete` of a single `Insert(true)` or `Delete(true)` statement runs now
    /// (`insert_delete_xrec.rs` `Session::run_insert_delete_table_trigger`); no cell measures a row of a `DeleteAll` there
    /// (review of PR 9995 r1, H2).
    pub(crate) own_trigger: bool,
}

impl CellReads {
    /// Whether record method `method`, run on Rec, leaves the xRec of the extensions' later triggers the caller's record:
    /// - anywhere in the call, `IsTemporary` and `RecordId`: the reads of Rec's identity that Base Application's own subscribers
    ///   run (XRecMsTablesTests.al:109 `SalesHeader_Insert_True` and the other Microsoft-table cells, :109-612, where every
    ///   extension trigger after them still got the caller's record; corpus PR 1885 XRecSitesPurchLineTests.al:94 on Purchase
    ///   Line). Neither changes Rec; which table runs them is no fact of the xRec.
    /// - in the table's own trigger ("XA XSM Own", XRecMsTablesTests.al): `Validate` (:823, :851), `TestField` (:877, :905),
    ///   `GetFilter` (:931, :961), `LockTable` (:989, :1017) and `CalcFields` (:1043, :1071) in `OnInsert` and `OnDelete`;
    ///   `Get` of another row in `OnDelete` only (:1207; in `OnInsert` not measured); `FilterGroup` and `SetView` in
    ///   `OnInsert` (Sales Header's, SalesHeader_Insert_True, :109; the gate reads Rec's view at the extensions' triggers apart)
    ///   and `FieldNo` and `FieldCaption` in `OnDelete` (Item_Delete_True, :296).
    ///
    /// - anywhere in an `Insert`, a method that only asks about Rec (`asks_about_record_only`).
    ///
    /// Every other method (`Modify`, :1233, :1259, raises in `OnInsert`; `SetRange` changes Rec's view, which the gate reads
    /// apart) keeps the call unmeasured.
    pub(crate) fn measured(self, method: Option<RecordOp>) -> bool {
        let identity = matches!(method, Some(RecordOp::IsTemporary | RecordOp::RecordId));
        let asked = self.kind == CallKind::Insert && method.is_some_and(super::asks_about_record_only);
        identity
            || asked
            || super::write_call_xrec::measured_act(method)
            || (self.own_trigger && self.own_trigger_method(method))
    }

    fn own_trigger_method(self, method: Option<RecordOp>) -> bool {
        let (insert, delete) = (self.kind == CallKind::Insert, self.kind == CallKind::Delete);
        match method {
            Some(
                RecordOp::Validate
                | RecordOp::TestField
                | RecordOp::GetFilter
                | RecordOp::LockTable
                | RecordOp::CalcFields,
            ) => true,
            Some(RecordOp::Get) => delete,
            Some(RecordOp::FilterGroup | RecordOp::SetView) => insert,
            Some(RecordOp::FieldNo | RecordOp::FieldCaption) => delete,
            _ => false,
        }
    }
}

impl Session {
    /// The id of table object `table` when it is a table of Microsoft's Base Application, by app id (the cells of corpus PRs
    /// 1829 and 2010 run Base Application's own tables; a table of the same id in another app is not one, recurring-findings
    /// item 25).
    pub(super) fn base_application_table_id(&self, table: usize) -> Option<u32> {
        let o = &self.engine.program.objects[table];
        (self.of_microsoft_app(o.app) && self.of_base_application(o.app))
            .then_some(o.id)
            .flatten()
    }

    /// Table object `table` is one of [`MEASURED_1829_TABLES`] in Microsoft's Base Application
    /// ([`Self::base_application_table_id`]).
    pub(super) fn of_1829(&self, table: usize) -> bool {
        self.base_application_table_id(table)
            .is_some_and(|id| MEASURED_1829_TABLES.contains(&id))
    }

    /// The call of `kind` on table object `table`, other than a single `Insert(true)` or `Delete(true)` statement (which
    /// `Session::write_call_miss` admits in every frame), stands where a measured cell's statement stands: in a `[Test]` method or a
    /// procedure it called (`Session::no_trigger_frame`, corpus PRs 1794, 1802, 1812), or as a statement of
    /// - the `OnInsert` (for an insert) or `OnDelete` (for a delete) of another table that is no table extension, run by a
    ///   single `Insert(true)` or `Delete(true)` statement there ("XA XSM Parent", XRecMsTablesTests.al:1373, :1395;
    ///   `Session::statement_table_triggers`; not by a row of a `DeleteAll`, review of PR 9995 r1, H2);
    /// - a subscriber of an integration event of a codeunit, right above that publisher's frame, which a `[Test]` method or a
    ///   procedure it called raised ("LT XSM Subs" on "XA XSM Events" `OnXsmRaised`, :1418, :1439, :1461).
    ///
    /// Not measured, so main's answer: a codeunit's `OnRun` (the cells start it by `Codeunit.Run(Codeunit::X)`; the runner does
    /// not tell that from `Cu.Run()`), a procedure that such a trigger or subscriber called, another trigger, a table event
    /// subscriber.
    ///
    /// Not measured: the first fact that does not hold, of the alternative whose frame stands right above the call (the test
    /// method's frames when it is neither).
    pub(super) fn call_site_miss(&self, kind: CallKind, table: usize) -> Result<(), ExtXrecMiss> {
        let direct = self.plain_frames_miss(self.frames.len());
        if direct.is_ok() {
            return direct;
        }
        let Some(top) = self.frames.len().checked_sub(1) else {
            return direct;
        };
        let objects = &self.engine.program.objects;
        let (o, f) = (self.frames[top], &self.call_stack[top]);
        let routine = &objects[o].routines[f.routine];
        if f.event {
            return direct;
        }
        let trigger = match kind {
            CallKind::Insert => "OnInsert",
            CallKind::Delete => "OnDelete",
            // No cell starts a Modify or a Rename from another table's trigger or a subscriber (corpus PR 1912).
            CallKind::Modify | CallKind::Rename => return direct,
        };
        let other_table_trigger = objects[o].kind == ObjKind::Table
            && o != table
            && routine.is_trigger
            && routine.field.is_none()
            && routine.name.eq_ignore_ascii_case(trigger)
            && self.statement_table_triggers.contains(&top);
        if other_table_trigger {
            return self.plain_frames_miss(top);
        }
        let subscribed = self.engine.events.subscriptions_of(o, f.routine);
        let integration_subscriber = !routine.is_trigger
            && top >= 1
            && matches!(subscribed.as_slice(), [(p, _)] if self.frames[top - 1] == *p
                && objects[*p].kind == ObjKind::Codeunit
                && self.call_stack[top - 1].event
                && Self::has_attribute(&objects[*p].routines[self.call_stack[top - 1].routine], "IntegrationEvent"));
        if integration_subscriber {
            return self.plain_frames_miss(top - 1);
        }
        direct
    }
}

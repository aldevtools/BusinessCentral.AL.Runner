//! xRec of an `Insert(true)`, `Delete(true)`, `Modify(true)` or `Rename` call: a copy of Rec taken at the call, for the
//! triggers of the table and of every table extension, for a procedure of the table called on Rec while they run, and for
//! the OnValidate of a Validate on Rec in them (assumption `xrec-copy-at-call`, corpus PR 1912
//! table-objects/extensions/xrec-rec-methods/, not yet pinned; facts: XRecRecMethodsSTests.al header, :1-30).
//!
//! What the probe measures, in the call shape [`Session::write_call_miss`] admits:
//! - No act on Rec changes xRec's fields: field assignment, `Validate`, `Get`, `Find`, `SetRange`, `Modify`, `Modify(true)`,
//!   `CalcFields`, `TestField`, `Init`, `TransferFields(Src, false)`, a procedure of the table, a codeunit taking Rec by var
//!   or by value, an event and a manually bound subscriber ([`MEASURED_ACTS`]). Any other record method on Rec ends the
//!   measured shape: from then on the call answers as main does ([`WriteCall::touched`]). The exception: in an `Insert`
//!   statement a method that only asks about Rec (`records.rs` `asks_about_record_only`) ends nothing (corpus PR 2483,
//!   not yet pinned, XRecDefReadsInsertTests.Codeunit.al, codeunit "LT XNM Tests").
//! - A procedure of the table called on Rec from a trigger of the call, from a procedure that trigger called unqualified, or
//!   from a procedure called on Rec from such a place (corpus PR 1938 XRecCallShapesTests.al `Chain_*` from :2619), gets a
//!   copy of the call's xRec ([`Session::write_call_proc_xrec`]; acts `Proc`, `TableProc`, `ProcCuNoSub`,
//!   `ProcCuSub`). A procedure called on Rec from a subscriber of an insert or delete event gets the fields at the call, as
//!   main's chain gave them ([`Session::subscriber_of_call_at`]). In a row of a `DeleteAll` the copy given in the table's
//!   own trigger holds the caller's filters where a cell measures the table's layout ([`RowCopy::own_trigger`]); one
//!   given to a procedure in a table extension's trigger follows Rec, as on main (no cell reads its view there). Where
//!   the call handed the own trigger's xRec out to the Validate only (a Microsoft table's own OnInsert or OnDelete in a
//!   cell of the pinned table-objects/extensions/xrec-insert-delete/XRecOwnValidateTests.al,
//!   [`XrecReaders::ValidateOnly`]), a procedure called on Rec there keeps main's answer: the probe does not read it
//!   there.
//! - The OnValidate of a Validate on Rec while the call runs gets a copy of the call's xRec, not Rec before the Validate
//!   ([`Session::write_call_validate_xrec`]; acts `ValW`, `AssignValW`); in a row of a `DeleteAll` on a normal record, in
//!   the table's own trigger, directly or in a procedure it calls (XRecOwnValidateTests.al `TP_DeleteAll_Range_Direct`
//!   :1158, `TP_DeleteAll_Range_Proc` :1144), and, on a table outside Microsoft's apps, in the triggers of its
//!   extensions, the row as read with the caller's filters where a cell measures the table's layout ([`RowCopy`],
//!   `insert_delete_xrec.rs` `Session::call_scope`). In a Microsoft table's own trigger of such a
//!   cell, the record methods the cell lists that run on Rec before the Validate (`LockTable` and `FieldNo` by Microsoft's
//!   code in `GLBudgetEntry_Insert` :433, `LockTable` in a subscriber of `OnInsertOnAfterUpdateDimSets` in
//!   `GLBudgetEntry_Insert_SubscriberLocksRec` :988) do not end the measured shape for it ([`CellActs`]). Those cells
//!   are pinned: the copy a Validate gets in a row of a `DeleteAll` in their layouts, outside Microsoft's apps, carries no
//!   assumption while the call runs no record method on Rec they do not run ([`WriteCall::validate_copy_pinned`],
//!   [`WriteCall::record_in_cells`]); every other copy carries `xrec-copy-at-call`.
//! - On a normal record xRec's view (its filters and current filter group) is Rec's at the moment of the read: after
//!   `Rec.SetRange`, `xRec.GetFilters` shows the filter, in the same trigger and in later ones (act `SetRange`), and so after
//!   every write of Rec's filters (`SetFilter`, `Reset`, `CopyFilters` into Rec), also after an act outside [`MEASURED_ACTS`]
//!   such as `SetCurrentKey` (corpus PR 1938 XRecCallShapesTests.al header, `Flt_*`: `Flt_TabM_*` from :1179 for every act
//!   in OnModify, `Flt_TabI_GetFilters_SetCurrentKey` :2139, `Flt_TabD_*` :2149, `Flt_TabR_*` :2159, `Flt_ExtBM_*` :2169).
//!   After `Rec.FilterGroup(2)` and a SetRange there, `xRec.FilterGroup()` is 2 and xRec reads the filters of group 2
//!   (`Flt_TabI_GetFilters_FilterGroup2`, `Flt_TabD_*`, `Flt_ExtBI_*`, `Flt_ExtBD_*`). Every reader of xRec's view takes it
//!   from Rec at the read ([`Session::pull_xrec_view`]). On a temporary record xRec keeps its own filters (set M), and so
//!   does a trigger's xRec handed out to the Validate only, as on main.
//! - A `Modify(true)` in a trigger opens a call of its own, with its own copy; the outer call keeps its xRec (act
//!   `ModifyTrue`, the newest call of a record handle answers).
//! - In a row of a `DeleteAll` the `OnBeforeDeleteEvent` subscribers act on Rec before every trigger: what the SB cells
//!   of XRecOwnValidateTests.al measure there keeps the row as read in xRec, every other act keeps main's answer for
//!   the row ([`RowSubscribers`]).
//!
//! Entry points: `Session::open_write_call`, `Session::write_call_miss`, `Session::write_call_proc_xrec`,
//! `Session::write_call_validate_xrec`, `Session::pull_xrec_view`, `Session::note_write_call_touch`. The chain from an
//! extension's `OnAfterInsert` or `OnAfterDelete` through a codeunit: `ext_trigger_chain.rs`.

mod ext_trigger_chain;

use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::{CallKind, LiveCall, XREC_OF_INSERT_DELETE_CALL, fields_identical, record_miss};
use crate::records::initial::declared_view;
use crate::records::{Rec, same_filters, same_key};
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{BufferAssumption, HeldVersion, LoadState, RecordState, Value, VersionHow, VersionVia};
use al_data::Store;
use al_ir::ObjKind;
use std::cell::{Cell, RefCell};
use std::rc::{Rc, Weak};

/// The record methods on Rec that corpus PR 1912 runs in the triggers and after which xRec still holds the copy of the call
/// (XRecRecMethodsSObjects.al:42-70 `case Act`), with the reads its log runs on Rec (`GetFilters`, :41) and the reads the
/// earlier probes of the insert and delete triggers ran (`MarkedOnly`, `CurrentKey`, `Count`, XRecInsDelObjects.al:112-137;
/// `IsTemporary`, `RecordId`, XRecMsTablesTests.al:109).
const MEASURED_ACTS: [RecordOp; 16] = [
    RecordOp::Validate,
    RecordOp::Get,
    RecordOp::Find,
    RecordOp::SetRange,
    RecordOp::Modify,
    RecordOp::CalcFields,
    RecordOp::TestField,
    RecordOp::Init,
    RecordOp::TransferFields,
    RecordOp::GetFilters,
    RecordOp::GetFilter,
    RecordOp::MarkedOnly,
    RecordOp::CurrentKey,
    RecordOp::Count,
    RecordOp::IsTemporary,
    RecordOp::RecordId,
];

/// Whether record method `method` on Rec is one of [`MEASURED_ACTS`] (`None`: a whole record or another record's filters
/// written into it, which none is).
pub(crate) fn measured_act(method: Option<RecordOp>) -> bool {
    method.is_some_and(|m| MEASURED_ACTS.contains(&m))
}

/// Whether an xRec of a call on `rec` takes Rec's filters: on a normal record (sets S, N, O1-O3,
/// XRecRecMethodsSTests.al:2543 `S_Mod_TM_SetRange` `T.M! x=OLD,buf,sto,No,{V: flt}`); on a temporary record xRec keeps its
/// own (set M, XRecRecMethodsMTests.al:162 `M_Ins_TI_SetRange` `T.I! x=NEW,buf,buf,No r=NEW,buf,buf,No,{V: flt}`).
fn follows_filters(rec: &Rec) -> bool {
    !rec.borrow().temporary
}

/// The calls of [`WriteCall`] still running (`Session::write_calls`), newest last. A [`WriteCallGuard`] removes its own entry
/// when it is dropped.
pub(crate) type WriteCalls = Rc<RefCell<Vec<Rc<WriteCall>>>>;

/// The one buffer of a call's xRec, fields and load state: every xRec the call hands out takes it ([`XrecBuffer::give`]),
/// and an insert or delete trigger that returns leaves what its xRec holds in it ([`XrecBuffer::take`]), whether a read
/// loaded a field into it or the trigger wrote it. It starts as the fields and the [`LoadState`] Rec had at the call.
/// - A read loads into the trigger's xRec as `partial.rs` does for any record, and later triggers get the same buffer
///   (corpus PR 2401 XRecLoadFieldsTests.Codeunit.al `Del_LoadA_Get` :387, all eight lines after the row is gone).
/// - A field written to xRec, and Rec assigned to it, is read by every later trigger of the call, whichever trigger
///   wrote it (an extension's before trigger, the table's own, an extension's after trigger), for a partial, whole,
///   copied and fresh record; Rec keeps its own value (the 76 cells of al-runner PR 11106 review round 1, corpus PR 2478 and, for 16 of them, merged XRec tests).
/// - A read in a copy of xRec loads the copy only (corpus PR 1864 XRecWholeTests.al `Row_LoadFields_DeleteTrue` :5000,
///   `JustInTimeFieldLoad` at `OnAfterDelete`; that cell still fails here, because an unloaded field of Rec read in
///   `OnAfterDelete` gives the value held before the delete, as on main).
///
/// Assumption `xrec-insert-delete-call`.
struct XrecBuffer {
    fields: Vec<Value>,
    load: LoadState,
    /// Rec's buffer was partial at the call, or a trigger left its xRec here: until then an xRec keeps the load state it
    /// took from Rec when it was made, as on main.
    shared: bool,
}

impl XrecBuffer {
    /// Gives `x` this buffer. A read of `x` marks `xrec-insert-delete-call` where the fields differ from the ones it
    /// held, or the load state of a partial buffer differs from the one it took from Rec just now.
    fn give(&self, x: &mut RecordState) {
        if !self.shared {
            // Without assumption `by-value-record-copy` the buffer of the call is partial, and `x` takes it.
            if self.load.loaded_without.is_some() && !fields_identical(&x.fields, &self.fields) {
                x.buffer_assumption.get_or_insert(Assumption::ByValueRecordCopy.into());
            }
            return;
        }
        let same_load = !self.load.partial.noted() || x.load.buffer == self.load.buffer;
        if !(same_load && fields_identical(&x.fields, &self.fields)) {
            x.buffer_assumption
                .get_or_insert(Assumption::XRecInsertDeleteCall.into());
        }
        x.fields = self.fields.clone().into();
        x.load = self.load.clone();
    }

    /// Takes what `x` holds, with no comparison.
    fn take(&mut self, x: &RecordState) {
        self.fields = x.fields.to_vec();
        self.load = x.load.clone();
        self.shared = true;
    }
}

/// One running call of the measured shape.
pub(crate) struct WriteCall {
    /// The record handle the call runs on.
    handle: usize,
    /// Rec, whose view its xRecs take at every read of theirs ([`Session::pull_xrec_view`]).
    rec: Weak<RefCell<RecordState>>,
    kind: CallKind,
    /// `Session::call_stack` length at the call.
    depth: usize,
    /// Rec's fields at the call, for a row the row as read: what Rec is compared with. The xRecs hold [`Self::xrec`].
    fields: Vec<Value>,
    /// The buffer of the call's xRecs ([`XrecBuffer`]), its one owner.
    xrec: RefCell<XrecBuffer>,
    /// The xRecs handed out in the call ([`HandedXrec`]); entries of dropped xRecs leave at the next hand-out.
    xrecs: RefCell<Vec<HandedXrec>>,
    /// By-value copies of xRecs of the call ([`Session::note_xrec_copy`]).
    xrec_copies: RefCell<Vec<std::rc::Weak<RefCell<RecordState>>>>,
    /// A record method outside [`MEASURED_ACTS`], or a write of a whole record, ran on Rec since the call
    /// ([`Session::note_write_call_touch`]): the call answers as main does from then on, except for the view of its
    /// xRecs, which keeps following Rec ([`Session::pull_xrec_view`]).
    touched: Cell<bool>,
    /// What code did to Rec's view since the call, and the view a row of a `DeleteAll` entered with ([`RowView`],
    /// [`Session::note_write_call_touch`]): once it wrote it, the copy of a row follows Rec's view, not the caller's
    /// filters ([`Self::give_copy`]), and so does a copy given before ([`Self::follow_rec_view`]).
    row_view: Cell<RowView>,
    /// At the call Rec held the version of its own `Insert`, or of its own `Get` whose row Rec's primary key still names,
    /// and no whole write went into it (`RecordState::fields_from_other`): the sources after which BC runs a `Delete`
    /// without `DB:RecordChanged` (XRecNestedMatrix*, `DelT_*`, corpus PR 2483).
    delete_source: bool,
    /// For an `Insert` or `Delete` statement, the call of `insert_delete_xrec.rs` it runs as: the subscriber chain reads
    /// its facts ([`Session::subscriber_of_call_at`]).
    insert_delete: Option<Rc<LiveCall>>,
    /// A whole write went into Rec before the call (`RecordState::fields_from_other`).
    after_whole_write: bool,
    scope: CallScope,
    /// Which readers the xRec of the table's own `OnInsert` or `OnDelete` serves ([`Self::hand_out_own_trigger`]).
    own_trigger: XrecReaders,
    /// The table's own trigger runs with its xRec handed out to the Validate only ([`XrecReaders::ValidateOnly`]): one of
    /// the cell's record methods ([`CellActs`]) run on Rec there sets `cell_touched`, not `touched`
    /// ([`Session::note_write_call_touch`]).
    own_trigger_running: Cell<bool>,
    /// One of the cell's record methods outside [`MEASURED_ACTS`] ran on Rec in the table's own trigger, by the code the
    /// cell lists, while `own_trigger_running`: the cell ran that code, so the Validate there still gets the copy; once the
    /// trigger returns it ends the measured shape as `touched` does ([`Self::own_trigger_returned`]).
    /// No OnValidate wrote a field of the copy its Validate got ([`Session::note_validate_copy`]). BC shows such a write
    /// in the trigger's xRec afterwards (neighbor cell `Direct_w`), which no copy does: the chain of
    /// `ext_trigger_chain.rs` then keeps main's answer.
    copies_as_given: Cell<bool>,
    cell_touched: Cell<bool>,
    /// What the `OnBeforeDeleteEvent` subscribers of a row did to Rec before the row's triggers ([`RowSubscribers`]).
    row_subscribers: Cell<RowSubscribers>,
    /// A record method of [`MEASURED_ACTS`] outside [`CELL_ACTS`] (the TV cells' own `SetRange` and `SetFilter` apart) ran
    /// on Rec by code outside Microsoft's apps, or the call left its measured shape: no cell of XRecOwnValidateTests.al
    /// runs it, so from then on a copy of the call rests on corpus PR 1912's acts ([`WriteCall::leave_cells`]).
    beyond_cells: Cell<bool>,
    /// The xRecs handed out in a row of a `DeleteAll`, kept so that a write into one is seen at the next Validate also
    /// after its procedure or trigger returned ([`WriteCall::xrec`]); none once the call left the cells.
    given: RefCell<Vec<Rec>>,
}

/// The record methods of [`MEASURED_ACTS`] that code outside Microsoft's apps runs on Rec in the cells of the pinned
/// table-objects/extensions/xrec-insert-delete/XRecOwnValidateTests.al (XRecOwnValidateObjects.al): `Validate` (the
/// tables' own triggers, :49, the extensions' and the subscribers') and `GetFilters` (`rf=` in the TV cells' OnValidate,
/// :1297-1298). The `OnBeforeDeleteEvent` subscribers of the SB cells ("LT XOV Del Subs", :1732-1876) run only these on
/// Rec of a row of a `DeleteAll(true)`: `GetFilters` in their log (:1751), and `Validate` of a field while Rec still holds
/// the row as read (the first and only write of `VALIDATE`, :1756), whose OnValidate reads Rec and xRec only. A field read
/// and a field assignment are no record methods. Any other of [`MEASURED_ACTS`] on Rec takes a call out of the cells
/// ([`WriteCall::leave_cells`]).
const CELL_ACTS: [RecordOp; 2] = [RecordOp::Validate, RecordOp::GetFilters];

/// What the `OnBeforeDeleteEvent` subscribers of a row of a `DeleteAll` did to Rec, from the call until they returned
/// (`insert_delete_xrec.rs` `Session::before_delete_event`, [`WriteCall::subscribers_returned`]).
/// XRecOwnValidateTests.al:64-70, the SB cells: the one field the subscriber assigns, or validates with an OnValidate
/// that only logs, a field outside the key, stays in Rec for the own `OnDelete`, and xRec there, in a procedure called unqualified (`P.D`) and in the OnValidate of the trigger's
/// Validate, stays the row as read with the caller's filters, also when it only reads Rec
/// (`T0_DeleteAll_Range_Subscriber{Assigns,Validates,Reads}` :2357, :2374, :2393, `T1_*` :2410-:2446 with one
/// field-only extension, `TV_*` :2463-:2495, `TV1_*` :2510-:2542, `S0_*` :2611-:2647, `S1_*` :2664-:2700,
/// `SalesHeader_DeleteAll_Subscriber{Assigns,Validates,Reads}` :2557, :2574, :2594). Record methods Microsoft's code
/// runs there (every frame above the call in a Microsoft app: their own subscribers of Sales Header and Purchase Header
/// ran in those cells and in `SalesHeader_DeleteAll` :336, `PurchaseHeader_DeleteAll` :395) are no act of theirs.
#[derive(Clone, Copy, PartialEq, Eq)]
enum RowSubscribers {
    /// The subscribers may run, and ran no record method on Rec but those of [`CELL_ACTS`].
    Running,
    /// They returned in the cells' shape; `wrote`: Rec's fields are no longer the row as read. A single statement starts
    /// here, unwritten: its subscribers' acts are those of `insert_delete_xrec.rs`.
    Returned { wrote: bool },
    /// A subscriber outside Microsoft's apps runs on a row of a table or record no cell runs one on
    /// ([`RowSubscriberFacts::layout`]); or such subscribers ran a record method on Rec, or wrote it, where the SB cells
    /// do not measure their acts ([`RowSubscriberFacts::acts`]), ran another record method on Rec or a `Validate` after a
    /// write, or left more than one field of Rec written, or a key field: no cell measures it, so the row keeps main's
    /// answer ([`WriteCall::subscribers_unmeasured`]).
    Unmeasured,
}

/// The fields and buffer mark of the xRec of the table's own trigger that main gave it, before
/// [`WriteCall::row_as_read`] wrote the row as read into it: it gets them back when the call leaves its measured shape
/// ([`WriteCall::end_measured_shape`]).
struct MainXrec {
    fields: Vec<Value>,
    assumption: Option<BufferAssumption>,
}

/// What code did to Rec's view since the call ([`WriteCall::row_view`]); in a row of a `DeleteAll` it decides who still
/// reads the copy of the call ([`Session::row_view_served`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum RowView {
    /// Nothing, and a row entered with the caller's view.
    Unwritten,
    /// Nothing in this row, which entered with the caller's view but for its filters ([`RowCopy::inherited_view`]),
    /// which no cell reads before the row writes its own (`TV_DeleteAll_SetFilterInTrigger` :1718 reads row 2 after its
    /// own `SetFilter` only).
    Inherited,
    /// One `SetRange` on Rec in the table's own trigger of a row whose [`RowCopy::view_write_measured`] holds (the row
    /// entered with the caller's view), and no other write of the view: the act of `TV_DeleteAll_SetRangeInTrigger` :1703
    /// and `TV1_*` :1750 (XRecOwnValidateTests.al).
    OwnSetRange,
    /// The same with one `SetFilter`, also in a row that inherited the view ([`Self::Inherited`]):
    /// `TV_DeleteAll_SetFilterInTrigger` :1718, `TV1_*` :1765.
    OwnSetFilter,
    /// Any other write of Rec's view, a second one included (each TV cell writes it once), and in a row a write of the
    /// view of an xRec of Rec or of the `DeleteAll`'s caller ([`Session::note_view_write`]).
    Other,
}

/// How a reader gets the copy of a call in a row ([`Session::row_view_served`]); a single statement is
/// [`Served::Unwritten`].
#[derive(Clone, Copy, PartialEq, Eq)]
enum Served {
    /// No code wrote Rec's view in the row, which entered with the caller's view.
    Unwritten,
    /// After the row's own act of the TV cells, in their views ([`Session::tv_view_holds`]).
    TvCells,
    /// After another write of the view, as main's measured call served it, which no cell reads.
    Main,
}

/// Whether record method `method` on Rec (`None`: a whole record or another record's filters written into it) writes its
/// view, the filters, the filter group, the key, the marks or the company a `DeleteAll` reads its next row through.
pub(super) fn writes_view(method: Option<RecordOp>) -> bool {
    matches!(
        method,
        None | Some(
            RecordOp::SetRange
                | RecordOp::SetFilter
                | RecordOp::SetRecFilter
                | RecordOp::Copy
                | RecordOp::ChangeCompany
                | RecordOp::SecurityFiltering
                | RecordOp::Reset
                | RecordOp::Clear
                | RecordOp::CopyFilter
                | RecordOp::CopyFilters
                | RecordOp::SetView
                | RecordOp::FilterGroup
                | RecordOp::SetCurrentKey
                | RecordOp::SetAscending
                | RecordOp::Ascending
                | RecordOp::MarkedOnly
                | RecordOp::Mark
                | RecordOp::ClearMarks
        )
    )
}

/// The table of `rec`, when it can be read now: a record method may run with it borrowed.
fn table_of(rec: &Rec) -> Option<u32> {
    rec.try_borrow().ok().map(|r| r.table)
}

/// Whether two tables of [`table_of`] are one; one that cannot be read counts as the same.
fn same_table(a: Option<u32>, b: Option<u32>) -> bool {
    a.zip(b).is_none_or(|(a, b)| a == b)
}

/// Whether a call is one statement or a row of a `DeleteAll`, decided once at the call (`insert_delete_xrec.rs`
/// `Session::call_scope`). In a row the trigger's xRec keeps its own view (XRecPartialDepTests.al `DepBI_DeleteAll_True`).
pub(crate) enum CallScope {
    /// One `Insert`, `Delete`, `Modify` or `Rename` statement: its xRecs follow Rec's view on a normal record.
    Statement,
    /// A row of a `DeleteAll`, with the places where the copy holds the caller's filters ([`RowCopy`]).
    Row(RowCopy),
}

/// The caller's filters of a row of a `DeleteAll` and where the copy a procedure called on Rec or an OnValidate gets holds
/// them on a normal record ([`WriteCall::give_copy`]), each as `insert_delete_xrec.rs` `Session::call_scope` decides it
/// from the cells; everywhere else the copy follows Rec's view, as on main.
pub(crate) struct RowCopy {
    /// The table is outside Microsoft's apps. A Microsoft table's row keeps `xrec-copy-at-call`: its cells do not measure
    /// what an extension of another app writes into a base field before the table's trigger.
    pub(crate) cells_table: bool,
    /// A table of the app under test with no extension of another app.
    pub(crate) under_test: bool,
    /// One of the table's extensions declares a trigger.
    pub(crate) declares_triggers: bool,
    pub(crate) filters: Vec<FieldFilter>,
    /// The caller's record handle: a write of its view in the row is another write ([`RowView::Other`]).
    pub(crate) caller: usize,
    /// The filters the row entered with where they are not the caller's, its view otherwise the caller's
    /// (`insert_delete_xrec.rs` `EnteredView::OtherFilters`): the row starts as [`RowView::Inherited`].
    pub(crate) inherited_view: Option<Vec<FieldFilter>>,
    /// In the table's own trigger, directly or in a procedure it called.
    pub(crate) own_trigger: bool,
    /// A `SetRange` or `SetFilter` on Rec in the table's own trigger keeps the copy for a reader there in the views of the
    /// TV cells ([`RowView::OwnSetRange`], [`RowView::OwnSetFilter`], [`Session::row_view_served`]).
    pub(crate) view_write_measured: bool,
    /// For an OnValidate in a trigger of a table extension, or in a procedure such a trigger called.
    pub(crate) ext_triggers: ExtRowCopy,
    /// What the cells measure of the row's `OnBeforeDeleteEvent` subscribers outside Microsoft's apps.
    pub(crate) subscribers: RowSubscriberFacts,
}

/// The facts of a row's `OnBeforeDeleteEvent` subscribers outside Microsoft's apps ([`RowSubscribers`]), as
/// `insert_delete_xrec.rs` `Session::call_scope` decides them.
pub(crate) struct RowSubscriberFacts {
    /// Such a subscriber gets the row's event.
    pub(crate) outside: bool,
    /// The cells run such a subscriber, at least one that does nothing to Rec, on a row of this table, record and caller;
    /// where it does not hold, the row keeps main's answer.
    pub(crate) layout: bool,
    /// The SB cells measure the acts of such a subscriber on this row (its record methods and its write): their table
    /// and record, their caller's filter and no earlier row's view; where it does not hold, an act keeps main's answer.
    pub(crate) acts: bool,
    /// The positions of the table's primary key fields: a subscriber's write to one of them is not the cells'.
    pub(crate) key: Vec<usize>,
}

impl RowCopy {
    /// The filters, if the copy `reader` gets at `place` holds them.
    fn filters_at(&self, place: CopyPlace, reader: Reader) -> Option<&Vec<FieldFilter>> {
        let holds = match place {
            CopyPlace::OwnTrigger => self.own_trigger,
            CopyPlace::ExtTrigger => self.ext_triggers != ExtRowCopy::No && reader == Reader::Validate,
            CopyPlace::ExtProcedure => {
                self.ext_triggers == ExtRowCopy::TriggersAndProcedures && reader == Reader::Validate
            }
            CopyPlace::Subscriber => false,
        };
        holds.then_some(&self.filters)
    }

    /// Whether the caller's filters have a form the cells of XRecOwnValidateTests.al run: none, or one filter, which is
    /// - on a single-field primary key (on a longer one only the last case below; no cell reads a copy there before an
    ///   act), a two-ended `SetRange` (`T0_DeleteAll_Range` :783), and before any act of the
    ///   trigger also one value (`T2_DeleteAll_SetRangeOneValue` :942) or `1|2` (`T4_DeleteAll_FilterAlternatives` :914);
    /// - read after the trigger's own act only (`served` [`Served::TvCells`]), one value on a field outside a
    ///   single-field key (`TV_DeleteAll_CallerOffKey_*` :2238, :2253) or on the first field of a two-field key
    ///   (`TK_DeleteAll_OtherKeyField_*` :2207, :2222).
    fn filters_in_cells(&self, served: Served) -> bool {
        let key = &self.subscribers.key;
        let after_act = served == Served::TvCells;
        if key.len() > 1 && !after_act {
            return false;
        }
        let [f] = self.filters.as_slice() else {
            return self.filters.is_empty();
        };
        match &f.expr {
            _ if f.group != 0 => false,
            _ if one_value(&f.expr) && key.as_slice() == [f.field] => !after_act,
            _ if one_value(&f.expr) && key.len() == 1 => after_act,
            _ if one_value(&f.expr) => after_act && key.len() == 2 && key[0] == f.field,
            FilterExpr::Range(Some(_), Some(_)) => key.as_slice() == [f.field],
            FilterExpr::Or(v) => {
                !after_act
                    && key.as_slice() == [f.field]
                    && v.len() == 2
                    && v.iter().all(|e| matches!(e, FilterExpr::Eq(_)))
            }
            _ => false,
        }
    }

    /// Whether the caller's one filter is a `SetRange` of two different ends.
    fn two_ended_caller(&self) -> bool {
        matches!(self.filters.as_slice(), [f] if !one_value(&f.expr) && matches!(f.expr, FilterExpr::Range(Some(_), Some(_))))
    }

    /// Whether a cell runs the caller's filters, of a form of [`Self::filters_in_cells`], for a reader at `place` on a
    /// record that is `temporary` or not. A temporary record, the table's own trigger beside an extension that declares
    /// triggers (`T1D_DeleteAll_Range` :857), and a table that is not the app under test's own, only
    /// under a two-ended `SetRange`, before any act (`T0_DeleteAll_Range_Temporary` :1012,
    /// `T1D_DeleteAll_Range_Temporary` :1040; `D0_DeleteAll_Range` :1884, `DX_*` :1914, `DS_*` :1944, `DR_*` :1974); an
    /// extension's trigger under that or `1|2` (`ER_DeleteAll_Range` :1116, `ER_DeleteAll_FilterAlternatives` :1404).
    fn place_in_cells(&self, place: CopyPlace, temporary: bool, served: Served) -> bool {
        let ranged = self.two_ended_caller();
        let alternatives = matches!(self.filters.as_slice(), [f] if matches!(f.expr, FilterExpr::Or(_)));
        (!temporary || (ranged && served == Served::Unwritten && place == CopyPlace::OwnTrigger))
            && (self.under_test || ranged)
            && match place {
                CopyPlace::OwnTrigger => !self.declares_triggers || ranged,
                _ => ranged || alternatives,
            }
    }

    /// Whether the fields `written` in the row are ones the cells' code writes: `Note`, `Aux` and the like, never a field
    /// of the primary key or one the caller filtered.
    fn writes_in_cells(&self, written: &[usize]) -> bool {
        (written.iter()).all(|i| !self.subscribers.key.contains(i) && !self.filters.iter().any(|f| f.field == *i))
    }

    /// Whether the filters the trigger's own act left (`filters` besides the caller's) have the form of the TV cells:
    /// after `SetRange` one value (`TV_DeleteAll_SetRangeInTrigger` :1703), after `SetFilter` a range of two values
    /// (`TV_DeleteAll_SetFilterInTrigger` :1718, `'1..9'`). On a longer key the cells' act filters the second of two
    /// fields under a caller's filter on the first (`TK_DeleteAll_OtherKeyField_*` :2207, :2222), and no other.
    fn own_view_in_cells(&self, filters: &[FieldFilter], view: RowView) -> bool {
        let callers = |f: &FieldFilter| {
            (self.filters.iter()).any(|c| same_filters(std::slice::from_ref(c), std::slice::from_ref(f)))
        };
        let key = &self.subscribers.key;
        let mut own = filters.iter().filter(|f| !callers(f));
        if key.len() > 1 {
            let other_field = key.len() == 2
                && (self.filters.iter()).any(|c| c.field == key[0])
                && own.clone().all(|f| f.field == key[1]);
            if !other_field {
                return false;
            }
        }
        own.all(|f| match view {
            RowView::OwnSetRange => one_value(&f.expr),
            RowView::OwnSetFilter => matches!(f.expr, FilterExpr::Range(Some(_), Some(_))) && !one_value(&f.expr),
            RowView::Unwritten | RowView::Inherited | RowView::Other => false,
        })
    }
}

/// Whether `e` is one value, as `SetRange(F, A)` leaves it.
fn one_value(e: &FilterExpr) -> bool {
    matches!(e, FilterExpr::Range(Some(a), Some(b)) if a.identical(b))
}

/// Where the copy an OnValidate gets in a table extension's code of a row holds the caller's filters
/// ([`RowCopy::ext_triggers`], decided by `insert_delete_xrec.rs` `Session::call_scope`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum ExtRowCopy {
    /// Nowhere: the copy follows Rec's view, as on main.
    No,
    /// In the extensions' triggers only (XRecOwnValidateTests.al `DR_DeleteAll_Range` :1974:
    /// the Validate stands in OnBeforeDelete).
    Triggers,
    /// In their triggers and in the procedures those called (`EO_DeleteAll_Range_ExtProc` :1268, `E3_*` to `E5_*`).
    TriggersAndProcedures,
}

/// Which readers read the copy of the call through an xRec the call handed out ([`XrecReaders::serves`]): every xRec of a
/// trigger serves [`Self::Every`]; the xRec of the table's own `OnInsert` or `OnDelete` serves the readers
/// `insert_delete_xrec.rs` `Session::own_trigger_readers` decides once at the call ([`WriteCall::hand_out_own_trigger`]).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum XrecReaders {
    /// Every reader: a procedure called on Rec, a `Modify` of Rec and the OnValidate of a Validate.
    Every,
    /// The OnValidate of a Validate on Rec only: a Microsoft table's own trigger in a cell of `insert_delete_xrec.rs`
    /// `OWN_VALIDATE_CELLS`, with the cell's record methods outside [`MEASURED_ACTS`]. A procedure called on Rec there and
    /// a `Modify` of Rec there keep main's answer, which the probe does not read (principle: serve only what a cell
    /// measures).
    ValidateOnly(CellActs),
    /// No reader: main's answer (a Microsoft table's own trigger outside the cells, and any table's own trigger after a
    /// whole-record write, `CallPath::AfterWholeWrite`).
    Kept,
}

impl XrecReaders {
    /// Whether `reader` reads the copy through an xRec that serves these readers.
    fn serves(self, reader: Reader) -> bool {
        match self {
            XrecReaders::Every => true,
            XrecReaders::ValidateOnly(_) => reader == Reader::Validate,
            XrecReaders::Kept => false,
        }
    }
}

/// The record methods outside [`MEASURED_ACTS`] that a Microsoft table's own trigger in a cell of `insert_delete_xrec.rs`
/// `OWN_VALIDATE_CELLS` ran on Rec before its Validate: run there while the trigger runs, they do not end the measured
/// shape for that Validate ([`WriteCall::cell_touched`]).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) struct CellActs {
    /// Run by Microsoft's code only (every frame from the call up runs an object of a Microsoft app): then the code that
    /// runs is the body the cell ran.
    pub(crate) microsoft: &'static [RecordOp],
    /// Run by the cell's subscriber outside Microsoft's apps.
    pub(crate) subscriber: Option<CellSubscriber>,
}

/// A subscriber outside Microsoft's apps that the cell ran, of an event of the table that Microsoft's code raises in the
/// trigger (every frame from the call up to the subscriber runs an object of a Microsoft app).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) struct CellSubscriber {
    /// The event's name, lower case.
    pub(crate) event: &'static str,
    /// Its body as the cell wrote it (`pages/pinned_body.rs` `routine_text`, with name slots), calling no procedure: a
    /// subscriber whose body reads otherwise is not the cell's (recurring finding 25). The record methods it runs on Rec
    /// are the body's.
    pub(crate) body: &'static str,
}

impl CellActs {
    /// A cell whose trigger runs no record method outside [`MEASURED_ACTS`] on Rec before its Validate.
    pub(crate) const NONE: CellActs = CellActs {
        microsoft: &[],
        subscriber: None,
    };
}

/// The part of a record's view an xRec of a call takes from Rec: its filters and its current filter group (corpus PR 1938
/// XRecCallShapesTests.al header: "xRec.FilterGroup() is 2 like Rec's and both read 'V: b' (the filters of group 2)").
#[derive(Clone)]
struct FollowedView {
    filters: Vec<FieldFilter>,
    group: i32,
}

impl FollowedView {
    fn of(r: &RecordState) -> Self {
        FollowedView {
            filters: r.filters.to_vec(),
            group: r.filter_group,
        }
    }

    fn same(&self, other: &FollowedView) -> bool {
        self.group == other.group && same_filters(&self.filters, &other.filters)
    }
}

/// An xRec a [`WriteCall`] handed out.
struct HandedXrec {
    x: Weak<RefCell<RecordState>>,
    /// The view last taken into it from Rec: an xRec whose own code set its filters or filter group (they differ from this
    /// copy at a read) stops following Rec and keeps its own view for the rest of the call, also when its code later
    /// writes it back to this copy. That is main's answer; BC shares one view both ways (corpus PR 1938
    /// XRecCallShapesLayoutTests.al `Plain_Xw_*`, `Quiet_Xw_*`; runner issue 10324).
    synced: FollowedView,
    /// Its view when it was handed out (main's answer): a read of its view is flagged once it differs from this.
    own: FollowedView,
    /// It follows Rec's view; the trigger xRec of a row of a `DeleteAll` keeps its own ([`CallScope`]), and
    /// one whose code set its own view stops following ([`HandedXrec::pull`]).
    follows: bool,
    /// A copy of a row given with the caller's filters ([`WriteCall::give_copy`]): it starts following Rec's view once code
    /// writes Rec's view or ends the measured shape ([`WriteCall::follow_rec_view`]).
    row_copy: bool,
    /// The readers that read the copy through it.
    readers: XrecReaders,
    /// For the xRec of the table's own trigger that holds the row as read in place of main's fields
    /// ([`WriteCall::row_as_read`]): main's.
    main: Option<MainXrec>,
    /// It holds a copy the cells of XRecOwnValidateTests.al measure, unmarked ([`WriteCall::validate_copy_pinned`]);
    /// it takes `xrec-copy-at-call` once the call leaves them ([`WriteCall::leave_cells`]).
    pinned: bool,
    /// It got the call's buffer ([`WriteCall::give_buffer`]).
    buffer: bool,
}

/// Who reads the copy of a call through an xRec the call handed out ([`XrecReaders::serves`]).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Reader {
    /// The OnValidate of a Validate on Rec ([`Session::write_call_validate_xrec`]).
    Validate,
    /// A procedure of the table called on Rec ([`Session::write_call_proc_xrec`]).
    Procedure,
}

impl HandedXrec {
    /// Takes Rec's view into `x`; once code set `x`'s own view since the last take, `x` stops following Rec for the rest
    /// of the call (`follows`). Once the view taken differs from its own at the hand-out, every read of its view marks
    /// `xrec-copy-at-call` (`RecordState::view_assumptions`).
    fn pull(&mut self, x: &Rec, rec: &Rec) {
        if Rc::ptr_eq(x, rec) {
            return;
        }
        let mut xs = x.borrow_mut();
        if !FollowedView::of(&xs).same(&self.synced) {
            self.follows = false;
            return;
        }
        let now = FollowedView::of(&rec.borrow());
        xs.filters = now.filters.clone().into();
        xs.filter_group = now.group;
        if !now.same(&self.own) && xs.view_assumptions.is_empty() {
            xs.view_assumptions.insert(Assumption::XrecCopyAtCall);
        }
        self.synced = now;
    }
}

/// Where code that calls a procedure on Rec, or validates on Rec, stands in a call (`ProcXrec::OfWriteCall`,
/// [`Session::write_call_validate_xrec`]).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum CopyPlace {
    /// The table's own trigger of the call, or a procedure it called unqualified ([`Session::trigger_of_call_at`]).
    OwnTrigger,
    /// A table extension's trigger of the call, or a procedure it called unqualified outside the chain of
    /// [`Self::ExtProcedure`].
    ExtTrigger,
    /// A procedure of a table extension that the extension's trigger of an insert or delete called unqualified: for a
    /// procedure called on Rec there, the chain main measured (corpus XRecInsDelObjects.al:103-110, 312-319, 371-378
    /// `LocalXRec` / `Rec.ReadXRec()`; merged, not pinned), the same copy as from the trigger, read under
    /// `xrec-insert-delete-call`; for a Validate, the same copy as in [`Self::ExtTrigger`].
    ExtProcedure,
    /// A subscriber of the call's own insert or delete event, or a procedure of its codeunit it called
    /// ([`Session::subscriber_of_call_at`]).
    Subscriber,
}

impl WriteCall {
    /// An `Insert` statement, not a row of a set operation.
    fn single_insert(&self) -> bool {
        self.kind == CallKind::Insert && self.statement()
    }

    /// An `Insert` or `Delete` statement, not a row of a set operation.
    fn single_insert_or_delete(&self) -> bool {
        matches!(self.kind, CallKind::Insert | CallKind::Delete) && self.statement()
    }

    fn statement(&self) -> bool {
        matches!(self.scope, CallScope::Statement)
    }

    /// Registers `x`, the xRec of a trigger of the call on `rec`: it takes Rec's view now and at every read of its view
    /// ([`Session::pull_xrec_view`]; a later trigger's xRec shows a filter an earlier trigger set,
    /// XRecRecMethodsSTests.al:2543 `S_Mod_TM_SetRange`). The xRec of a row of a `DeleteAll` keeps its own view.
    pub(crate) fn hand_out(&self, x: &Rec, rec: &Rec) {
        self.hand_out_holding(x, rec, None);
    }

    /// [`Self::hand_out`], `main` as [`HandedXrec::main`].
    fn hand_out_holding(&self, x: &Rec, rec: &Rec, main: Option<MainXrec>) {
        let rec = matches!(self.scope, CallScope::Statement).then_some(rec);
        self.register_as(x, rec, XrecReaders::Every, (false, false), main);
    }

    /// Hands out `x`, the xRec of the table's own `OnInsert` or `OnDelete` on `rec`, to the readers of
    /// [`Self::own_trigger`]. With [`XrecReaders::ValidateOnly`] the OnValidate of a Validate on Rec there gets the
    /// copy of the call ([`Self::xrec`]; XRecOwnValidateTests.al, runner issue 10402) while
    /// `x` keeps main's view, unless `x`'s reads refuse (`unpinned_buffer`: `ext_trigger_xrec.rs`
    /// `Session::xrec_after_ext_before` outside its measured shape), and the trigger runs as
    /// [`Self::own_trigger_running`] until [`Self::own_trigger_returned`].
    pub(crate) fn hand_out_own_trigger(&self, x: &Rec, rec: &Rec) {
        let subscribers = self.row_subscribers.get();
        match self.own_trigger {
            XrecReaders::Every => {
                let main = self.row_as_read(x, subscribers);
                self.hand_out_holding(x, rec, main);
            }
            XrecReaders::ValidateOnly(_)
                if x.borrow().unpinned_buffer.is_none() && subscribers != RowSubscribers::Unmeasured =>
            {
                self.register(x, None, self.own_trigger);
                self.own_trigger_running.set(true);
            }
            XrecReaders::ValidateOnly(_) | XrecReaders::Kept => {}
        }
    }

    /// Whether `r`'s fields are the fields at the call, for a row the row as read.
    fn holds_call_fields(&self, r: &RecordState) -> bool {
        self.written_fields(r).is_some_and(|w| w.is_empty())
    }

    /// The positions of `r`'s fields that differ from the fields at the call; `None` when they no longer line up.
    fn written_fields(&self, r: &RecordState) -> Option<Vec<usize>> {
        let differs = |(i, (a, b)): (usize, (&Value, &Value))| (!a.identical(b)).then_some(i);
        (r.fields.len() == self.fields.len()).then(|| {
            (r.fields.iter().zip(&self.fields))
                .enumerate()
                .filter_map(differs)
                .collect()
        })
    }

    /// The `OnBeforeDeleteEvent` subscribers of the delete returned, before its triggers (`insert_delete_xrec.rs`
    /// `Session::before_delete_event`): for a row of a `DeleteAll`, whether they wrote Rec's fields and whether the cells
    /// measure that ([`RowSubscribers`]); a single statement keeps [`RowSubscribers::Returned`] unwritten.
    pub(crate) fn subscribers_returned(&self, rec: &Rec) {
        if self.row_subscribers.get() != RowSubscribers::Running {
            return;
        }
        let written = self.written_fields(&rec.borrow());
        // Rec's fields no longer line up with the row's: no cell measures it.
        let Some(written) = written else {
            self.subscribers_unmeasured();
            return;
        };
        // The cells' subscriber writes one field that is not a key field: Aux, Sub or Your Reference.
        let measured = match &self.scope {
            CallScope::Row(row) if row.subscribers.outside => match written.as_slice() {
                [] => true,
                [f] => row.subscribers.acts && !row.subscribers.key.contains(f),
                _ => false,
            },
            _ => true,
        };
        if measured {
            self.row_subscribers.set(RowSubscribers::Returned {
                wrote: !written.is_empty(),
            });
        } else {
            self.subscribers_unmeasured();
        }
    }

    /// Record method `method` (`None`: a whole record written into Rec) ran on Rec while the subscribers of a row run,
    /// by code outside Microsoft's apps: outside [`CELL_ACTS`], and a `Validate` once Rec no longer holds the
    /// row as read, no cell measures.
    fn note_subscriber_act(&self, method: Option<RecordOp>, rec: &Rec) {
        if self.row_subscribers.get() != RowSubscribers::Running {
            return;
        }
        let acts = matches!(&self.scope, CallScope::Row(row) if row.subscribers.acts);
        let measured = acts
            && match method {
                Some(RecordOp::Validate) => rec.try_borrow().is_ok_and(|r| self.holds_call_fields(&r)),
                m => m.is_some_and(|m| CELL_ACTS.contains(&m)),
            };
        if !measured {
            self.subscribers_unmeasured();
        }
    }

    /// Record method `method` (`None`: a whole record or another record's filters written into it) ran on Rec by code
    /// outside Microsoft's apps; `own_act`: as the TV cells' own `SetRange` or `SetFilter`
    /// ([`Session::own_row_view_write`]). One of [`MEASURED_ACTS`] outside [`CELL_ACTS`] takes the call out of the cells
    /// ([`Self::leave_cells`]); every other method ends its measured shape or is the cell's ([`CellActs`]).
    fn note_cell_act(&self, method: Option<RecordOp>, own_act: bool) {
        let cell_act = own_act || method.is_some_and(|m| CELL_ACTS.contains(&m));
        if measured_act(method) && !cell_act {
            self.leave_cells();
        }
    }

    /// The subscribers of a row did what no cell measures ([`RowSubscribers::Unmeasured`]): every reader keeps main's
    /// answer. Main ran no call for a row of the `plain` call (no `insert_delete`), so that row leaves its measured shape;
    /// main's measured call gave its copies Rec's view ([`Self::give_copy`]) and no Validate-only hand-out
    /// ([`Self::hand_out_own_trigger`]).
    fn subscribers_unmeasured(&self) {
        self.row_subscribers.set(RowSubscribers::Unmeasured);
        if self.insert_delete.is_none() {
            self.end_measured_shape();
        }
    }

    /// Returns main's fields and mark of `x`, the xRec of the table's own `OnDelete` of a row of the `plain` call (main's
    /// Rec as the subscribers left it), after writing the row as read into it where they wrote a field of Rec in the
    /// cells' shape ([`RowSubscribers`]; `P.D x=ROW1/2` of `T0_DeleteAll_Range_SubscriberAssigns` :2357 and
    /// `T0_DeleteAll_Range_SubscriberValidates` :2374, `P.D r=SUBS x=ROW1/2/` of `S0_DeleteAll_Range_SubscriberAssigns`
    /// :2611 and `S0_DeleteAll_Range_SubscriberValidates` :2628), the call still in its measured shape and Rec's view
    /// unwritten; a read of it marks `xrec-copy-at-call`. A procedure called on Rec unqualified there shares it. Its view
    /// stays main's. Once the call leaves its measured shape, `x` gets main's back ([`Self::end_measured_shape`]).
    fn row_as_read(&self, x: &Rec, subscribers: RowSubscribers) -> Option<MainXrec> {
        let fresh = self.row_view.get() == RowView::Unwritten && !self.touched.get();
        if subscribers != (RowSubscribers::Returned { wrote: true }) || self.insert_delete.is_some() || !fresh {
            return None;
        }
        let mut xs = x.borrow_mut();
        let main = MainXrec {
            fields: xs.fields.to_vec(),
            assumption: xs.buffer_assumption.clone(),
        };
        xs.fields = self.fields.clone().into();
        xs.buffer_assumption = Some(Assumption::XrecCopyAtCall.into());
        Some(main)
    }

    /// The call leaves the cells of XRecOwnValidateTests.al ([`Self::beyond_cells`]): every copy given unmarked because
    /// they measure it ([`HandedXrec::pinned`]) now rests on corpus PR 1912's acts and carries `xrec-copy-at-call`, its
    /// view too where it holds the caller's filters ([`HandedXrec::row_copy`]).
    fn leave_cells(&self) {
        if self.beyond_cells.replace(true) {
            return;
        }
        for h in self.xrecs.borrow().iter().filter(|h| h.pinned) {
            let Some(x) = h.x.upgrade() else {
                continue;
            };
            let Ok(mut xs) = x.try_borrow_mut() else {
                continue;
            };
            xs.buffer_assumption = Some(Assumption::XrecCopyAtCall.into());
            if h.row_copy && !xs.filters.is_empty() && xs.view_assumptions.is_empty() {
                xs.view_assumptions.insert(Assumption::XrecCopyAtCall);
            }
        }
    }

    /// Code wrote a field of `x`, or ran a record method on it that no cell runs there: what that changes beside the
    /// copy is not measured (a field write shows in the trigger's xRec on BC, neighbor cell `Direct_w`, and no copy does
    /// that), so where `x` was unmarked the test takes `xrec-copy-at-call`, as its read did on main, and the call leaves
    /// the cells.
    pub(super) fn copy_acted_on(&self, x: &Rec) {
        let pinned = (self.xrecs.borrow().iter()).any(|h| h.pinned && std::ptr::eq(h.x.as_ptr(), Rc::as_ptr(x)));
        if pinned {
            assume(Assumption::XrecCopyAtCall);
            self.leave_cells();
        }
    }

    /// The call leaves its measured shape ([`Self::touched`]) and so the cells ([`Self::leave_cells`]): from now on it
    /// answers as main does. A copy given with the caller's filters follows Rec's view ([`Self::follow_rec_view`]), and
    /// an xRec of [`Self::row_as_read`] that still holds the row as read gets main's fields and mark back.
    fn end_measured_shape(&self) {
        self.leave_cells();
        self.touched.set(true);
        self.follow_rec_view();
        for h in self.xrecs.borrow_mut().iter_mut() {
            let (Some(main), Some(x)) = (h.main.take(), h.x.upgrade()) else {
                continue;
            };
            let Ok(mut xs) = x.try_borrow_mut() else {
                continue;
            };
            if self.holds_call_fields(&xs) {
                xs.fields = main.fields.into();
                xs.buffer_assumption = main.assumption;
            }
        }
    }

    /// A `Rename` renamed the row of Rec of an insert or delete call: the xRec the call handed out takes `fields`, the fields
    /// Rec had at the Rename, the xRec the Rename's own triggers got (corpus PR 2401 `EAI_R1V_RenOther`
    /// XRecVarTransferTests:10816, `EAD_R1V_RenOther` :11224: `X=OLD2/put` after the call's trigger, not the copy at the call).
    fn rename_handed_xrecs(&self, fields: &[Value]) {
        if self.insert_delete.is_none() {
            return;
        }
        for x in self.xrecs.borrow().iter().filter_map(|h| h.x.upgrade()) {
            if let Ok(mut xs) = x.try_borrow_mut()
                && matches!(xs.unpinned_buffer, None | Some(XREC_OF_INSERT_DELETE_CALL))
            {
                xs.fields = fields.to_vec().into();
            }
        }
        let mut b = self.xrec.borrow_mut();
        b.fields = fields.to_vec();
        b.shared = true;
    }

    /// The table's own `OnInsert` or `OnDelete` returned: a record method of the cell that ran on Rec there now ends the
    /// measured shape ([`Self::cell_touched`]).
    pub(crate) fn own_trigger_returned(&self) {
        if self.own_trigger_running.replace(false) && self.cell_touched.get() {
            self.end_measured_shape();
        }
    }

    /// Gives `x`, an xRec that holds the fields at the call or the buffer's, the call's buffer ([`XrecBuffer::give`]), and
    /// says whether it did.
    fn give_buffer(&self, x: &Rec) -> bool {
        let b = self.xrec.borrow();
        let mut xs = x.borrow_mut();
        let given = self.holds_call_fields(&xs) || fields_identical(&xs.fields, &b.fields);
        if given {
            b.give(&mut xs);
        }
        given
    }

    /// An insert or delete trigger that got `x` returned: when `x` is an xRec the call gave its buffer, what it holds now
    /// is the buffer every later xRec gets ([`XrecBuffer::take`]). Says whether it was.
    pub(crate) fn trigger_returned(&self, x: &Rec) -> bool {
        let handed = (self.xrecs.borrow().iter()).any(|h| h.buffer && std::ptr::eq(h.x.as_ptr(), Rc::as_ptr(x)));
        if handed {
            self.xrec.borrow_mut().take(&x.borrow());
        }
        handed
    }

    /// Whether `x` is an xRec the call gave its buffer, or a by-value copy of one.
    fn is_xrec(&self, x: &Rec) -> bool {
        (self.xrecs.borrow().iter()).any(|h| h.buffer && std::ptr::eq(h.x.as_ptr(), Rc::as_ptr(x)))
            || (self.xrec_copies.borrow().iter()).any(|c| std::ptr::eq(c.as_ptr(), Rc::as_ptr(x)))
    }

    /// Whether `fields` are the fields of the call's xRec buffer.
    pub(crate) fn xrec_holds(&self, fields: &[Value]) -> bool {
        fields_identical(&self.xrec.borrow().fields, fields)
    }

    /// Registers `x` for `readers`; with `rec` it follows Rec's view (on a normal record, [`follows_filters`]).
    fn register(&self, x: &Rec, rec: Option<&Rec>, readers: XrecReaders) {
        self.register_as(x, rec, readers, (false, false), None);
    }

    /// [`Self::register`], `(row_copy, pinned)` as [`HandedXrec::row_copy`] and [`HandedXrec::pinned`], `main` as
    /// [`HandedXrec::main`].
    fn register_as(
        &self,
        x: &Rec,
        rec: Option<&Rec>,
        readers: XrecReaders,
        (row_copy, pinned): (bool, bool),
        main: Option<MainXrec>,
    ) {
        let buffer = self.give_buffer(x);
        let own = FollowedView::of(&x.borrow());
        let mut h = HandedXrec {
            x: Rc::downgrade(x),
            synced: own.clone(),
            own,
            follows: rec.is_some_and(follows_filters),
            row_copy,
            readers,
            main,
            pinned,
            buffer,
        };
        if h.follows
            && let Some(rec) = rec
        {
            h.pull(x, rec);
        }
        let mut xrecs = self.xrecs.borrow_mut();
        xrecs.retain(|h| h.x.strong_count() > 0);
        xrecs.push(h);
        drop(xrecs);
        self.keep(x.clone());
    }

    /// Keeps the xRec `x` handed out in a row in [`Self::given`] while the call is in the cells. One with a Blob is not
    /// kept, as keeping it would share the Blob: the call leaves the cells.
    fn keep(&self, x: Rec) {
        if !matches!(self.scope, CallScope::Row(_)) || self.beyond_cells.get() {
            return;
        }
        if x.borrow().fields.iter().any(|v| matches!(v, Value::Blob(..))) {
            self.leave_cells();
        } else {
            self.given.borrow_mut().push(x);
        }
    }

    /// Gives `x`, the xRec of `reader` at `place` on `rec`, which holds the fields of the call, the view of the call
    /// and registers it: a read of its buffer marks `xrec-copy-at-call` (`RecordState::buffer_assumption`; every record
    /// method on it reads the buffer too, `records.rs` `Session::record_op`) unless the cells of the pinned
    /// XRecOwnValidateTests.al measure it (`pinned`, [`Self::validate_copy_pinned`]); a test whose code never reads it
    /// passes as on main. It follows Rec's view, as on main (XRecOwnValidateTests.al `ER_Insert_SetRange` :1070,
    /// `ER_Delete_SetRange` :1092: `xf=Entry No.: 1`, Rec's filter), except where it holds the caller's filters
    /// ([`Self::callers_filters`]); on a temporary record a row's copy keeps its own view, without filters
    /// (`T0_DeleteAll_Range_Temporary` :1012, `T1D_DeleteAll_Range_Temporary` :1040: `xf=`). Once the caller set
    /// filters, a read of the copy's view marks:
    /// - for the OnValidate, nothing where `pinned` (`xf=` the caller's filters in `T0_DeleteAll_Range` :783,
    ///   `T1D_DeleteAll_Range` :857, `T2_DeleteAll_SetRangeOneValue` :942, `T4_DeleteAll_FilterAlternatives` :914,
    ///   `T1_DeleteAll_Range` :1674, `SalesHeader_DeleteAll` :336, `PurchaseHeader_DeleteAll` :395, `ER_*`, `TP_*`,
    ///   `EO_*`, `ES_*`, `EW_*`, `E3_*` to `E5_*`), else `xrec-copy-at-call`;
    /// - for a procedure called on Rec, `xrec-insert-delete-call`: no cell reads its view there (`T0_DeleteAll_Range` :783
    ///   `P.D x=ROW1/2` pins its fields), so it is a chain, whose two steps' ids its reads carry: the trigger's xRec in a
    ///   row holds the caller's filters (XRecPartialDepTests.al:280 `DepBI_DeleteAll_True`, on the corpus master, not in
    ///   the pinned corpus: `xrec-insert-delete-call`), and a procedure called on Rec from the trigger gets the trigger's
    ///   xRec (corpus PR 1938 XRecCallShapesTests.al `Chain_*` from :2619: `xrec-copy-at-call`, which its buffer marks).
    fn give_copy(&self, x: &Rec, rec: &Rec, place: CopyPlace, reader: Reader, pinned: bool) {
        let mark = (!pinned).then_some(Assumption::XrecCopyAtCall);
        x.borrow_mut().buffer_assumption = mark.map(Into::into);
        let Some(filters) = self.callers_filters(place, reader) else {
            self.register_as(x, Some(rec), XrecReaders::Every, (false, pinned), None);
            return;
        };
        // On a temporary record the row's copy holds no filters, while Rec carries the caller's
        // (`T0_DeleteAll_Range_Temporary` :1012, `T1D_DeleteAll_Range_Temporary` :1040: `xf=`; corpus PR 2032
        // DeleteAllRowViewTests.al `DeleteAllTrue_Temporary_NoAct_DeletesBoth`: Rec's `f=Entry No.: 1..2`).
        let none = Vec::new();
        let filters = if rec.borrow().temporary { &none } else { filters };
        {
            let mut xs = x.borrow_mut();
            xs.filters = filters.clone().into();
            if !filters.is_empty() {
                xs.view_assumptions = match reader {
                    Reader::Validate => mark.into_iter().collect(),
                    Reader::Procedure => [Assumption::XRecInsertDeleteCall].into(),
                };
            }
        }
        self.register_as(x, None, XrecReaders::Every, (true, pinned), None);
    }

    /// The caller's filters, where the copy `reader` gets at `place` holds them: in a row of a `DeleteAll` on a normal
    /// record, where the [`RowCopy`] holds them (in the table's own trigger, `TP_DeleteAll_Range_Direct` :1158,
    /// `TP_DeleteAll_Range_Proc` :1144, and, for an OnValidate, in a trigger of an extension, or a procedure it called,
    /// `ER_DeleteAll_Range` :1116: `xf=Entry No.: 1..2`, under `SetFilter` `1|2` `xf=Entry No.: 1|2`,
    /// `ER_DeleteAll_FilterAlternatives` :1404; a procedure called on Rec there keeps main's view, its fields pinned
    /// only: `P.D x=ROW1/2`, `ER_DeleteAll_Range`; each in the layouts `insert_delete_xrec.rs` `Session::call_scope`
    /// lists), while the row's subscribers did what the cells measure ([`RowSubscribers`]) and until code writes Rec's
    /// filters in the row ([`Self::row_view`]): from then on the copy follows Rec's view
    /// (`TV_DeleteAll_SetRangeInTrigger` :1703, `TV_DeleteAll_SetFilterInTrigger` :1718, `TV1_*` :1750-:1781: `x=ROW1/2
    /// xf=Entry No.: 1`, `xf=Entry No.: 1..9`; in `TV_DeleteAll_ValidateSetRangeValidate` :1734 the Validate before the
    /// `SetRange` `xf=Entry No.: 1..2`, the one after it `xf=Entry No.: 1`).
    fn callers_filters(&self, place: CopyPlace, reader: Reader) -> Option<&Vec<FieldFilter>> {
        let CallScope::Row(row) = &self.scope else {
            return None;
        };
        let measured =
            self.row_view.get() == RowView::Unwritten && self.row_subscribers.get() != RowSubscribers::Unmeasured;
        row.filters_at(place, reader).filter(|_| measured)
    }

    /// Whether the cells of the pinned table-objects/extensions/xrec-insert-delete/XRecOwnValidateTests.al measure the
    /// copy the OnValidate of a Validate on Rec gets at `place`, `served` as [`Session::row_view_served`] served it, with
    /// [`Self::record_in_cells`] (runner issues 10402 and 10441): in a row of a `DeleteAll`, where the copy holds the
    /// caller's filters ([`Self::callers_filters`]: the layouts, subscribers and records `insert_delete_xrec.rs`
    /// `Session::call_scope` and `Session::own_trigger_readers` take from those cells, the SB cells' subscribers
    /// included), or after the own act of the TV cells in their views ([`Served::TvCells`]), while the call ran no
    /// record method on Rec those cells do not run ([`Self::beyond_cells`]). Every other copy keeps
    /// `xrec-copy-at-call`: a single statement (corpus PR 1912's sets; its `OnBefore...Event` subscribers' writes before
    /// the table's own trigger, which no statement cell measures, are not tracked), a row after another write of its
    /// view (main's answer), a row outside the cells' layouts, and a procedure called on Rec (corpus PR 1938 `Chain_*`).
    fn validate_copy_pinned(&self, place: CopyPlace, served: Served) -> bool {
        let in_cells = match served {
            Served::Unwritten => self.callers_filters(place, Reader::Validate).is_some(),
            Served::TvCells => true,
            Served::Main => false,
        };
        in_cells && !self.beyond_cells.get() && self.row_subscribers.get() != RowSubscribers::Unmeasured
    }

    /// Whether the row's record `r` is in a state the cells run, for a reader at `place`: a table of theirs
    /// ([`RowCopy::cells_table`]), the view and settings a declared variable starts with beside its filters
    /// ([`declared_view`]), the caller's filters in a form of theirs ([`RowCopy::filters_in_cells`]) at a place and on a
    /// record they run it on ([`RowCopy::place_in_cells`])
    /// and, `served` as [`Served::TvCells`], the trigger's own in one ([`RowCopy::own_view_in_cells`]). A single
    /// statement never is.
    fn record_in_cells(&self, r: &RecordState, place: CopyPlace, served: Served) -> bool {
        matches!(&self.scope, CallScope::Row(row) if row.cells_table
                && row.filters_in_cells(served)
                && self.written_fields(r).is_some_and(|w| row.writes_in_cells(&w))
                && (served != Served::TvCells || row.own_view_in_cells(&r.filters, self.row_view.get())))
            && matches!(&self.scope, CallScope::Row(row) if row.place_in_cells(place, r.temporary, served))
            && declared_view(r)
    }

    /// Whether `x` is an xRec the call handed out.
    fn handed_out(&self, x: &Rec) -> bool {
        self.xrecs
            .borrow()
            .iter()
            .any(|h| std::ptr::eq(h.x.as_ptr(), Rc::as_ptr(x)))
    }

    /// Code wrote Rec's view or ended the measured shape: a copy given with the caller's filters follows Rec's view
    /// from now on, main's answer, which no cell measures for a copy given before
    /// (`TV_DeleteAll_ValidateSetRangeValidate` :1734 measures the copy given after: `xf=Entry No.: 1`).
    fn follow_rec_view(&self) {
        for h in self.xrecs.borrow_mut().iter_mut().filter(|h| h.row_copy) {
            h.follows = true;
        }
    }

    /// Whether code wrote Rec's view in this call, a row of a `DeleteAll`, or the row entered with filters other than the
    /// caller's ([`Session::row_view_served`]).
    fn row_view_written(&self) -> bool {
        matches!(self.scope, CallScope::Row(_)) && self.row_view.get() != RowView::Unwritten
    }

    /// Fills the blank xRec `x` of a procedure called on `rec` from `place` with the copy of the call.
    /// - From a trigger: with the call's view, registered ([`Self::give_copy`]); from an extension's procedure of the chain
    ///   main measured, the same, read under `xrec-insert-delete-call`.
    /// - From a subscriber: the fields only, with main's own filters and unregistered, as main's chain gave it; a read of
    ///   its buffer marks `xrec-insert-delete-call` (corpus XRecInsDelObjects.al:504-562, XRecMsMultiAppsObjects.al `S4BI` ..
    ///   `S4AD`, merged, not pinned).
    pub(crate) fn fill(&self, x: &Rec, rec: &Rec, place: CopyPlace) {
        let mut xs = x.borrow_mut();
        xs.fields = self.fields.clone().into();
        if place == CopyPlace::Subscriber {
            xs.buffer_assumption = Some(Assumption::XRecInsertDeleteCall.into());
            drop(xs);
            self.give_buffer(x);
            return;
        }
        drop(xs);
        self.give_copy(x, rec, place, Reader::Procedure, false);
        if place == CopyPlace::ExtProcedure {
            x.borrow_mut().buffer_assumption = Some(Assumption::XRecInsertDeleteCall.into());
        }
    }

    /// A new xRec of the call for the OnValidate of a Validate on `rec` at `place` (the table's own trigger or an
    /// extension's), `served` as [`Session::row_view_served`] served it: the copy of the call with the call's view and
    /// Rec's other state ([`Self::give_copy`]).
    fn xrec(&self, rec: &Rec, place: CopyPlace, served: Served) -> Rec {
        // Code wrote an xRec of the call (a field, or a `Get` of another row): BC has one xRec for the operation, and
        // no cell writes it.
        let written = |x: &Rec| x.try_borrow().is_ok_and(|x| !self.holds_call_fields(&x));
        if matches!(self.scope, CallScope::Row(_))
            && !self.beyond_cells.get()
            && (!self.xrec_holds(&self.fields)
                || (self.xrecs.borrow().iter()).any(|h| h.x.upgrade().is_some_and(|x| written(&x))))
        {
            self.leave_cells();
        }
        let x = Session::xrec_handle(rec, self.fields.clone());
        self.give_copy(
            &x,
            rec,
            place,
            Reader::Validate,
            self.validate_copy_pinned(place, served) && self.record_in_cells(&rec.borrow(), place, served),
        );
        x
    }
}

/// A call while it runs; its [`WriteCall`] leaves `Session::write_calls` when this is dropped.
pub(crate) struct WriteCallGuard {
    call: Rc<WriteCall>,
    calls: WriteCalls,
}

impl WriteCallGuard {
    pub(crate) fn call(&self) -> &WriteCall {
        &self.call
    }
}

impl Drop for WriteCallGuard {
    fn drop(&mut self) {
        self.calls.borrow_mut().retain(|c| !Rc::ptr_eq(c, &self.call));
    }
}

/// The facts of the record a call of `kind` runs on that no frame decides (`record_miss`; a `Modify` also admits the filter forms
/// of [`caller_group_2_measured`]). `statement`: a single `Insert(true)` or `Delete(true)`. Read by [`Session::write_call_miss`]
/// and, at the entry of every operation, for `OpFacts::record_ok`.
pub(crate) fn outer_record_miss(
    kind: CallKind,
    r: &RecordState,
    delete_all: bool,
    statement: bool,
) -> Result<(), ExtXrecMiss> {
    match record_miss(r, delete_all, statement) {
        Err(ExtXrecMiss::Filters) if kind == CallKind::Modify && caller_group_2_measured(r) => Ok(()),
        other => other,
    }
}

/// Filters the caller set before a `Modify(true)` in filter group 2, which corpus PR 1938 measures (XRecCallShapesTests.al
/// `RunFg` shapes 4 and 5, `Flt_TabM_CallerFilterGroup2_*` :2349-2359, `Flt_ExtBM_*`, `Flt_ExtAM_*`, `Flt_SubBM_*`,
/// `Flt_SubAM_*` to :2609): a normal record, a `SetRange` of one value in group 0 and one in group 2, the current group 2
/// or 0 again. Every other filter form keeps `record_miss`'s answer. The last fact of `record_miss` is the filters, so its
/// other facts hold when this runs.
fn caller_group_2_measured(r: &RecordState) -> bool {
    let in_group = |g: i32| r.filters.iter().any(|f| f.group == g);
    !r.temporary
        && (r.filter_group == 2 || r.filter_group == 0)
        && in_group(0)
        && in_group(2)
        && r.filters
            .iter()
            .all(|f| (f.group == 0 || f.group == 2) && one_value(&f.expr))
}

/// A read of `rec`'s buffer (a read of field `pos`, or of the whole buffer when it is `None`: `Format`, a record method that reads more than the table's metadata, a copy from it):
/// marks the assumption it was handed on (`RecordState::buffer_assumption`, set by `WriteCall::hand_out_copy` and `insert_delete_xrec.rs` `Session::run_insert_delete_ext_trigger`).
pub(crate) fn note_buffer_read(rec: &Rec, pos: Option<usize>) {
    if let Some(a) = rec.borrow().buffer_assumption.as_ref().and_then(|m| m.read(pos)) {
        al_builtins::assumptions::assume(a);
        super::page_insert_xrec::note_lent_read(a);
    }
}

impl Session {
    /// `copy` was made by value from `source`.
    pub(crate) fn note_xrec_copy(&self, source: &Rec, copy: &Rec) {
        for c in self.write_calls.borrow().iter().filter(|c| c.is_xrec(source)) {
            c.xrec_copies.borrow_mut().push(Rc::downgrade(copy));
        }
    }

    /// Whether `x` is the xRec, or a by-value copy of it, of the innermost running call on a record of its table: the
    /// call whose triggers the cells of a `Modify` through xRec run in (al-runner PR 11106 review round 2, cells
    /// `C_S1_*_13`, `_14`, corpus PR 2478). The xRec of a call further out, used inside a nested call of the same table,
    /// has no cell.
    pub(crate) fn xrec_of_innermost_call(&self, x: &Rec) -> bool {
        let table = table_of(x);
        (self.write_calls.borrow().iter().rev())
            .find(|c| c.rec.upgrade().is_some_and(|r| table_of(&r) == table))
            .is_some_and(|c| c.is_xrec(x))
    }

    /// The measured insert or delete call that handed `x` out with its buffer (no copy of it), when that call is the
    /// innermost running call on a record of its table.
    pub(crate) fn call_of_buffer_xrec(&self, x: &Rec) -> Option<Rc<LiveCall>> {
        let table = table_of(x);
        let calls = self.write_calls.borrow();
        let call = (calls.iter().rev()).find(|c| c.rec.upgrade().is_some_and(|r| table_of(&r) == table))?;
        let handed = (call.xrecs.borrow().iter()).any(|h| h.buffer && std::ptr::eq(h.x.as_ptr(), Rc::as_ptr(x)));
        call.insert_delete.clone().filter(|_| handed)
    }

    /// The call shape corpus PR 1912 measures, or the first fact of it that does not hold: a statement of AL code on a Record
    /// variable (`of_al`), outside a TryFunction, standing where `insert_delete_cells.rs` `Session::call_site_miss` admits, on a
    /// record (`caller`: for a row of a `DeleteAll`, the caller's) with the facts of `insert_delete_xrec.rs` `record_miss`.
    /// Which table, which apps and how many extensions are no fact of the xRec: the same in the app layouts of XRecRecMethodsSTests.al
    /// (sets S, O1-O3, M temporary, N nested), on a table without extensions and on one whose extensions declare no trigger
    /// (corpus PR 1938 XRecCallShapesLayoutTests.al `Plain_*`, `Quiet_*`).
    ///
    /// `run_trigger`: the statement's RunTrigger argument. A single `Insert(true)` or `Delete(true)` statement (`delete_all`
    /// false), the statements of the cells below, takes two facts apart from the others:
    /// - Where the buffer's fields came from and the frames that hold the statement are no facts: in every extension trigger
    ///   xRec is Rec at the call, after `:=`, `TransferFields`, `RecordRef.SetTable` or a page's record, whatever `Init` or
    ///   `Clear` did between (corpus PR 1949, XRecInitFromOtherTests.al `XIF_*_Init_*`, `_NoReset_*`, `_Clear_*`; PR 2047
    ///   XRecWholeWriteReadersTests.al, 364 cells), and in the test method, a field's `OnValidate` of another table, a codeunit
    ///   procedure it called, the `OnInsert` and `OnModify` of another table, a subscriber of any kind, a handler, a page's
    ///   `OnOpenPage` and an action (corpus PR 1910, merged, not pinned: tableextension/general/LTXRFFramesTests.Codeunit.al,
    ///   168 cells, header "the frame makes no difference"; `Codeunit.Run`: XRecMsTablesTests.al:1291-1359). A [Test] method
    ///   runs below the statement, as in every cell.
    /// - A call already runs on a record of the table: a statement of the table inside its own call is served as the cells of
    ///   corpus PR 2401 XRecNestedInsertTests.Codeunit.al and the var-transfer cells measure it
    ///   ([`Session::nested_statement_miss`]: an `Insert(true)`, `Insert(false)` or `Delete(true)` on a local variable, on a copy
    ///   of Rec handed on by value or by `var`, in a procedure the trigger called or one deeper). The same statement on Rec
    ///   itself, on an element of an array of records, in another frame or inside another kind of call keeps main's answer, the
    ///   refusal (assumption `xrec-insert-delete-call`).
    ///
    /// Every other statement (`Modify(true)`, `Rename`, `Insert(false)`, `Delete(false)`, a row of a `DeleteAll`) keeps main's
    /// answer: no whole write into the record (`RecordState::fields_from_other`), the frames of `call_site_miss`.
    pub(crate) fn write_call_miss(
        &self,
        kind: CallKind,
        (of_al, run_trigger): (bool, bool),
        table: usize,
        caller: &Rec,
        delete_all: bool,
    ) -> Result<(), ExtXrecMiss> {
        if !of_al {
            return Err(ExtXrecMiss::NotAlStatement);
        }
        if self.tx.try_depth != 0 {
            return Err(ExtXrecMiss::InTryFunction);
        }
        let statement = matches!(kind, CallKind::Insert | CallKind::Delete) && run_trigger && !delete_all;
        if statement {
            let test = self.test_method_below(self.frames.len())?;
            self.nested_statement_miss(test, table, caller, false, matches!(kind, CallKind::Insert))?;
        } else {
            self.call_site_miss(kind, table)?;
        }
        outer_record_miss(kind, &caller.borrow(), delete_all, statement)
    }

    /// Opens the call of `kind` on `rec`, whose xRec is a copy of `fields`, when [`Self::write_call_miss`] admits it; `None`
    /// keeps main's xRec everywhere in the call.
    pub(crate) fn open_write_call(
        &mut self,
        kind: CallKind,
        of_al: bool,
        rec: &Rec,
        fields: Vec<Value>,
    ) -> Option<WriteCallGuard> {
        let table = rec.borrow().table as usize;
        self.write_call_miss(kind, (of_al, true), table, rec, false).ok()?;
        Some(self.push_write_call(kind, rec, fields, None, CallScope::Statement, XrecReaders::Every))
    }

    /// The xRec handle of a `Modify` or `Rename` of `rec` with fields `image` (the copy of Rec before a `Modify(true)`
    /// statement of AL code, the old row of a `Rename`), and the call of `kind` it opens ([`Self::open_write_call`]).
    pub(crate) fn write_call_xrec(
        &mut self,
        kind: CallKind,
        of_al: bool,
        rec: &Rec,
        image: Vec<Value>,
    ) -> (Rec, Option<WriteCallGuard>) {
        let call = self.open_write_call(kind, of_al, rec, image.clone());
        let xrec = Self::xrec_handle(rec, image);
        if let Some(c) = &call {
            c.call().hand_out(&xrec, rec);
        }
        (xrec, call)
    }

    /// The xRec of a `Rename` of `rec` from `old`, the row before it ([`Self::write_call_xrec`]); it keeps Rec's
    /// value mark, as a copy of Rec for a `Modify` does ([`Self::modify_xrec`], assumed_value.rs `xrec_copy`).
    pub(crate) fn rename_xrec(&mut self, of_al: bool, rec: &Rec, old: Vec<Value>) -> (Rec, Option<WriteCallGuard>) {
        let (xrec, call) = self.write_call_xrec(CallKind::Rename, of_al, rec, old);
        crate::platform::assumed_value::xrec_copy(rec, &xrec);
        (xrec, call)
    }

    /// The xRec of a `Modify` of `rec`: the image a page left for it, else a copy of Rec; a `Modify(true)` statement of AL
    /// code (`statement`) without a page image opens a call with it ([`Self::write_call_xrec`]).
    pub(crate) fn modify_xrec(&mut self, rec: &Rec, statement: bool) -> (Rec, Option<WriteCallGuard>) {
        let page_image = self.pages.page_xrec.take();
        let of_al = page_image.is_none() && statement;
        let from_page = page_image.is_some();
        let read_on_rec = page_image.as_ref().is_some_and(|i| i.read_on_rec);
        let image = page_image.map_or_else(|| rec.borrow().fields.to_vec(), |i| i.fields);
        let (xrec, call) = self.write_call_xrec(CallKind::Modify, of_al, rec, image);
        if read_on_rec {
            self.pages.saved_row_xrec = Rc::downgrade(&xrec);
        }
        // The value mark goes with the value (assumed_value.rs): a copy of Rec keeps Rec's, as the xRec of a Rename does
        // (`rename_xrec`); the image a page left takes the mark of its row.
        if from_page {
            self.assumed_value_put_back(std::slice::from_ref(&xrec));
        } else {
            crate::platform::assumed_value::xrec_copy(rec, &xrec);
        }
        (xrec, call)
    }

    /// Pushes a call on `rec` with xRec `fields` whose shape the caller checked; `insert_delete`: the call of an `Insert` or
    /// `Delete` statement; `scope`: one statement or a row of a `DeleteAll`; `own_trigger`: the readers of the xRec of the
    /// table's own `OnInsert` or `OnDelete` ([`WriteCall::hand_out_own_trigger`]).
    pub(crate) fn push_write_call(
        &mut self,
        kind: CallKind,
        rec: &Rec,
        fields: Vec<Value>,
        insert_delete: Option<Rc<LiveCall>>,
        scope: CallScope,
        own_trigger: XrecReaders,
    ) -> WriteCallGuard {
        let row_view = match &scope {
            CallScope::Row(row) if row.inherited_view.is_some() => RowView::Inherited,
            _ => RowView::Unwritten,
        };
        let row_subscribers = match &scope {
            CallScope::Row(_) => RowSubscribers::Running,
            CallScope::Statement => RowSubscribers::Returned { wrote: false },
        };
        let xrec = {
            let r = rec.borrow();
            XrecBuffer {
                fields: fields.clone(),
                load: r.load.clone(),
                shared: *r.load.partial.noted(),
            }
        };
        let delete_source = {
            let r = rec.borrow();
            let own = r.version_entry.0.as_ref().filter(|e| {
                matches!(
                    (e.source.how, e.via, r.fields_from_other),
                    (VersionHow::OwnInsert | VersionHow::Get, VersionVia::Own, false)
                )
            });
            let table = self.engine.tables[r.table as usize].as_ref();
            let deletes = |e: &HeldVersion| {
                e.source.how == VersionHow::OwnInsert
                    || table.is_some_and(|t| same_key(&e.source.key, &t.primary_key(&r.fields)))
            };
            own.is_some_and(deletes)
        };
        let call = Rc::new(WriteCall {
            handle: Rc::as_ptr(rec) as usize,
            rec: Rc::downgrade(rec),
            kind,
            depth: self.call_stack.len(),
            fields,
            xrec: RefCell::new(xrec),
            xrecs: RefCell::new(Vec::new()),
            xrec_copies: RefCell::default(),
            touched: Cell::new(false),
            row_view: Cell::new(row_view),
            delete_source,
            insert_delete,
            after_whole_write: rec.borrow().fields_from_other,
            scope,
            own_trigger,
            own_trigger_running: Cell::new(false),
            cell_touched: Cell::new(false),
            copies_as_given: Cell::new(true),
            row_subscribers: Cell::new(row_subscribers),
            beyond_cells: Cell::new(false),
            given: RefCell::default(),
        });
        // A subscriber outside Microsoft's apps on a row the SB cells do not measure: the row keeps main's answer from
        // its start, also in that subscriber's own Validate.
        if let CallScope::Row(row) = &call.scope
            && row.subscribers.outside
            && !row.subscribers.layout
        {
            call.subscribers_unmeasured();
        }
        self.write_calls.borrow_mut().push(call.clone());
        WriteCallGuard {
            call,
            calls: self.write_calls.clone(),
        }
    }

    /// The frames from the test method `test` up that run a field's `OnValidate` (or an extension's before or after it) of
    /// table object `table` or of one of its table extensions. A field's `OnValidate` is no operation of
    /// [`Self::running_ops`].
    fn field_validate_frames(&self, test: usize, table: usize) -> impl Iterator<Item = usize> + '_ {
        let objects = &self.engine.program.objects;
        let table_id = objects[table].id;
        (test..self.frames.len()).filter(move |&i| {
            let o = &objects[self.frames[i]];
            let of_table = self.frames[i] == table
                || (o.kind == ObjKind::TableExtension && table_id.is_some() && o.extends_id == table_id);
            let routine = &o.routines[self.call_stack[i].routine];
            of_table && routine.is_trigger && routine.field.is_some()
        })
    }

    /// Whether a single `Insert(true)` on `caller` under the field triggers `under` runs as the cells measure it: each of them
    /// runs for a Validate, and `caller` is a normal record, no element of an array, and neither the Rec nor the xRec of a
    /// running Validate. Its triggers' Rec and xRec are then the buffer at the call (standalone probe on a local BC, the
    /// corpus probe cited by assumption `xrec-insert-delete-call`). The frames between are no fact, as for a statement under
    /// no `OnValidate` of the table ([`Self::write_call_miss`]).
    fn insert_beside_validates(&self, mut under: impl Iterator<Item = usize>, caller: &Rec) -> bool {
        let r = caller.borrow();
        let handle = Rc::as_ptr(caller) as usize;
        !r.temporary
            && !r.array_element
            && under.all(|i| self.validate_sites.iter().any(|v| v.depth == i))
            && self
                .validate_sites
                .iter()
                .all(|v| v.handle != handle && !Rc::ptr_eq(&v.xrec, caller))
    }

    /// The facts of a statement that runs while an operation of its table runs (corpus PR 2401 XRecNestedInsertTests.Codeunit.al and
    /// the var-transfer cells, commit 9b5829dff of corpus PR 2401 (open); assumption `xrec-insert-delete-call`). No operation of the
    /// table runs ([`Self::running_ops`]): nothing to check, unless a field's `OnValidate` of the table stands in the frames from
    /// the test method `test` up; then only a `single_insert` (`Insert(true)`) of [`Self::insert_beside_validates`] is
    /// admitted ([`ExtXrecMiss::NestedCall`]). Otherwise, by equality:
    /// - the statement's record is not temporary and no element of an array of records (`RecordState::array_element`);
    /// - each running operation of the table was admitted as a call, a single statement that no record method outside
    ///   [`MEASURED_ACTS`] touched ([`ExtXrecMiss::NestedCall`]); an operation no call admitted has no cell for a statement in its
    ///   triggers or subscribers;
    /// - the newest of them has its trigger right above its statement (not an event subscriber) and only procedures without
    ///   attribute, trigger or subscription above that trigger, at least one, each a codeunit's (the cells call `LT XRN Nest`; a procedure
    ///   of the table extension itself has no cell): no `Codeunit.Run`, no trigger of another table, no
    ///   subscriber ([`ExtXrecMiss::NestedFrame`]).
    ///
    /// No fact of the statement's record or of the row: Rec and xRec of the nested statement's triggers are the buffer at its call
    /// for a local record or Rec, handed on by `var` or by value, through one or two procedures, on the row of the running
    /// operation and on another (rule 1 of the cells: `EI_L1V_InsOther`, `EM_R1V_ModOther`, `ED_R2V_DelOther`; the row only
    /// decides the error of the statement, which the database raises).
    ///
    /// `touched_ok`: a call that a record method outside [`MEASURED_ACTS`] touched does not refuse (the nested statement's own
    /// `Insert` or `Rename` on Rec touches it). It admits the host and the record, not an xRec: the answer of the key's error
    /// before the SystemId's does not read the xRec (`Serving::row`).
    pub(crate) fn nested_statement_miss(
        &self,
        test: usize,
        table: usize,
        caller: &Rec,
        touched_ok: bool,
        single_insert: bool,
    ) -> Result<(), ExtXrecMiss> {
        let (table_index, table) = (table, u32::try_from(table).ok());
        let ops = self.running_ops.borrow();
        // The operations of this table that run above the statement: its own registration, at its own depth, is no operation to it.
        let depth = self.frames.len();
        let mut operations = ops
            .iter()
            .filter(|o| o.depth != depth && same_table(Some(o.table), table))
            .peekable();
        if operations.peek().is_none() {
            // No operation of the table runs: a field's `OnValidate` of it is the only code of the table that can stand in
            // the frames.
            let mut under = self.field_validate_frames(test, table_index).peekable();
            return if under.peek().is_some() && !(single_insert && self.insert_beside_validates(under, caller)) {
                Err(ExtXrecMiss::NestedCall)
            } else {
                Ok(())
            };
        }
        // A record of the cells is a normal record that is no array element (a source no cell runs).
        if caller.borrow().temporary || caller.borrow().array_element {
            return Err(ExtXrecMiss::NestedCall);
        }
        let calls = self.write_calls.borrow();
        // Each running operation of the table is a single statement with its triggers (an operation no statement started
        // has no cell for a statement in its triggers or subscribers, XRecNestedInsertObjects.al:202-207), and it opened a
        // call of its own (the call of its handle at its frame depth): an operation no call admitted is a filtered, temporary
        // or whole-written record, no cell. A call is on a normal record that no record method outside [`MEASURED_ACTS`]
        // touched. Which row it runs on and which record the statement works on are no facts: Rec = xRec = the buffer at the
        // call for the same row and another, for a local record, a by-value copy, one and two procedures, `var` and by value
        // (cells `*_Same`, `*_Other`, `*_L1V`, `*_L1B`, `*_R1B`, `*_L2V`, `*_L2B`).
        let mut newest = None;
        for op in operations {
            // An Insert or Delete opened its call at this depth. A Modify or Rename opens none under `Codeunit.Run`'s OnRun
            // (`call_site_miss`), the cells' outer statement: its record facts (`OpFacts::record_ok`) admit it where the
            // trigger above it is a table extension's, as in those cells (`EM_*`, `ER_*`); any other Modify or Rename needs a call.
            let admitted = calls.iter().any(|c| c.handle == op.handle() && c.depth == op.depth)
                || (matches!(op.facts.method, RecordOp::Modify | RecordOp::Rename)
                    && self.extended_table_trigger_at(op.depth));
            if !op.facts.statement() || !admitted {
                return Err(ExtXrecMiss::NestedCall);
            }
            newest = Some(op.depth);
        }
        let running = calls
            .iter()
            .filter(|c| same_table(c.rec.upgrade().and_then(|rc| table_of(&rc)), table));
        for c in running {
            let normal = c.rec.upgrade().is_some_and(|rc| !rc.borrow().temporary);
            if !matches!(c.scope, CallScope::Statement) || !normal || (c.touched.get() && !touched_ok) {
                return Err(ExtXrecMiss::NestedCall);
            }
        }
        let Some(trigger_at) = newest else { return Ok(()) };
        let objects = &self.engine.program.objects;
        let routine_of = |i: usize| &objects[self.frames[i]].routines[self.call_stack[i].routine];
        let above = self.frames.len();
        let trigger_runs =
            trigger_at < above && !self.call_stack[trigger_at].event && routine_of(trigger_at).is_trigger;
        let plain_above = (trigger_at + 1..above).all(|i| {
            let (o, f) = (self.frames[i], &self.call_stack[i]);
            let routine = routine_of(i);
            objects[o].kind == ObjKind::Codeunit
                && !f.event
                && !routine.is_trigger
                && routine.attributes.is_empty()
                && self.engine.events.subscriptions_of(o, f.routine).is_empty()
        });
        if trigger_runs && plain_above && trigger_at + 1 < above {
            Ok(())
        } else {
            Err(ExtXrecMiss::NestedFrame)
        }
    }

    /// Whether the frame at `depth` runs a trigger of a table that a table extension extends, the table's own or the
    /// extension's, and an extension of the table declares the trigger of the same name (the outer triggers of the var-transfer
    /// cells of corpus PR 2401, `XRecVarTransferObjects.al`: the table `LT XRV Row` and its extension, which declare the same
    /// triggers of the four operations; cells `TI_*`, `TM_*`, `TD_*`, `TR_*` and `EI_*`, `EM_*`, `ED_*`, `ER_*`). A table
    /// whose extension does not declare the host's trigger has no cell: main's answer (neighbor row
    /// `Keep_EarlyRolledBackModify_NestedInsert`). An event subscriber is not a trigger.
    pub(crate) fn extended_table_trigger_at(&self, depth: usize) -> bool {
        let objects = &self.engine.program.objects;
        let Some(&o) = self.frames.get(depth) else { return false };
        let frame = &self.call_stack[depth];
        let (object, host) = (&objects[o], &objects[o].routines[frame.routine]);
        let table_id = match object.kind {
            ObjKind::Table => object.id,
            ObjKind::TableExtension => object.extends_id,
            _ => None,
        };
        !frame.event
            && host.is_trigger
            && table_id.is_some()
            && objects.iter().any(|x| {
                x.kind == ObjKind::TableExtension
                    && x.extends_id == table_id
                    && x.routines
                        .iter()
                        .any(|r| r.is_trigger && r.field.is_none() && r.name == host.name)
            })
    }

    /// The newest call running on `rc` while it is still in its measured shape.
    fn live_write_call(&self, rc: &Rec) -> Option<Rc<WriteCall>> {
        let handle = Rc::as_ptr(rc) as usize;
        let calls = self.write_calls.borrow();
        let call = calls.iter().rev().find(|c| c.handle == handle)?;
        (!call.touched.get()).then(|| call.clone())
    }

    /// The live call on `rc` and the frame of its trigger when the code running in the newest frame is one of the call's
    /// triggers on `rc`, or a procedure that trigger called unqualified, whose xRec serves a Validate
    /// ([`Self::trigger_of_call_at`]): the places the cells call a Validate from.
    fn call_of_running_trigger(&self, rc: &Rec) -> Option<(Rc<WriteCall>, usize)> {
        let call = self.live_write_call(rc)?;
        let d = self.frames.len().checked_sub(1)?;
        self.trigger_of_call_at(&call, rc, d, Reader::Validate)
            .map(|t| (call, t))
    }

    /// The frame that frame `d` runs under on its record instance: `d` itself when it is a trigger, else the first trigger
    /// below it that the frames between reach by unqualified calls (each a procedure on the same instance), no deeper
    /// than `floor`.
    pub(super) fn caller_on_instance(&self, d: usize, floor: usize) -> usize {
        let instance = self.call_stack[d].instance;
        let mut t = d;
        while t > floor && !self.routine_at(t).1.is_trigger && std::ptr::eq(self.call_stack[t - 1].instance, instance) {
            t -= 1;
        }
        t
    }

    /// The frame of the trigger when frame `d` runs, on an instance whose Rec is `rc` and whose xRec is an xRec the call
    /// handed that trigger for `reader` ([`XrecReaders::serves`]):
    /// - a table-level trigger of `call`'s kind (OnBefore, On and OnAfter of the operation) of the table of `rc` or of one of
    ///   its table extensions: the positions `T`, `E1B`, `E1` and `E1A` of corpus PR 1912 (XRecRecMethodsSObjects.al:35-70
    ///   `case Act` in the table's triggers, XRecRecMethodsSExt1.al:17-45 in the extension's);
    /// - or a procedure that such a trigger called unqualified, each frame between them a procedure on the same instance:
    ///   the table's OnInsert, OnModify and OnDelete calling `RunWriteTrigger`, which calls `Rec.ProcRead` and
    ///   `Rec.ProcValidateOther` (record/validate/XRecTableProcThroughCodeunit.al:104-119, `OnInsert_RecProc` :577
    ///   `T x=10;R x=10;`, `OnInsert_RecProcValidates` :587);
    /// - or a procedure called on Rec from such a frame, which holds the copy the call handed it ([`WriteCall::fill`]): a
    ///   trigger calls ProcA on Rec, ProcA calls ProcB on Rec, both see the trigger's xRec, qualified or not (assumption
    ///   `xrec-copy-at-call`, corpus PR 1938 XRecCallShapesTests.al `Chain_*` from :2619, not yet pinned).
    fn trigger_of_call_at(&self, call: &WriteCall, rc: &Rec, d: usize, reader: Reader) -> Option<usize> {
        if d < call.depth {
            return None;
        }
        let instance = self.call_stack[d].instance;
        let t = self.caller_on_instance(d, call.depth);
        let (_, r) = self.routine_at(t);
        let names = match call.kind {
            CallKind::Insert => ["OnBeforeInsert", "OnInsert", "OnAfterInsert"],
            CallKind::Delete => ["OnBeforeDelete", "OnDelete", "OnAfterDelete"],
            CallKind::Modify => ["OnBeforeModify", "OnModify", "OnAfterModify"],
            CallKind::Rename => ["OnBeforeRename", "OnRename", "OnAfterRename"],
        };
        let of_kind = names.iter().any(|n| r.name.eq_ignore_ascii_case(n));
        if !(r.is_trigger && r.field.is_none() && of_kind) {
            return None;
        }
        let table = rc.borrow().table as usize;
        let handed = |x: &Rec| {
            (call.xrecs.borrow().iter()).any(|h| std::ptr::eq(h.x.as_ptr(), Rc::as_ptr(x)) && h.readers.serves(reader))
        };
        let running = self.running_xrecs(table, rc);
        let instances = rc.borrow().globals.instances();
        let holds = instances.iter().any(|(o, inst)| {
            std::ptr::eq(Rc::as_ptr(inst), instance) && running.iter().any(|(ro, x)| *ro == *o as usize && handed(x))
        });
        holds.then_some(t)
    }

    /// Whether frame `d` (`f`, the newest) is a subscriber of the call's own insert or delete event, or a procedure of that
    /// subscriber's codeunit instance it called, each frame between them on that instance, calling a procedure of the table
    /// (`object`) on `rc`, which it holds as a `var` parameter, as main's chain measured (corpus XRecInsDelObjects.al:504-562,
    /// XRecMsMultiAppsObjects.al `S4BI` .. `S4AD`, XRecMsMultiThreeObjects.al:419-446; merged, not pinned):
    /// - the call is an `Insert` or `Delete` statement on a table outside Microsoft's apps, in its measured shape
    ///   (`insert_delete_xrec.rs` `Session::subscriber_chain_measured`; a write of the subscriber to Rec's fields before
    ///   the call is no fact, corpus PR 2483 `InsertTrue_BeforeSub_Proc`);
    /// - the subscriber's frame is the one the call raised (the first frame above it), and it subscribes to exactly one
    ///   event, the call's own;
    /// - a procedure between it and the call does not subscribe itself.
    ///
    /// Modify and Rename event subscribers keep main's answer.
    fn subscriber_of_call_at(&self, call: &WriteCall, object: usize, rc: &Rec, f: &Frame) -> bool {
        let Some(d) = self.frames.len().checked_sub(1) else {
            return false;
        };
        let table = rc.borrow().table as usize;
        if object != table || d < call.depth {
            return false;
        }
        let instance = self.call_stack[d].instance;
        let mut t = d;
        while t > call.depth && std::ptr::eq(self.call_stack[t - 1].instance, instance) {
            t -= 1;
        }
        let events = match call.kind {
            CallKind::Insert => ["onbeforeinsertevent", "onafterinsertevent"],
            CallKind::Delete => ["onbeforedeleteevent", "onafterdeleteevent"],
            CallKind::Modify | CallKind::Rename => return false,
        };
        let plain = |i: usize| !self.call_stack[i].event && !self.routine_at(i).1.is_trigger;
        if t != call.depth || !(t..=d).all(plain) {
            return false;
        }
        let subscriptions = |i: usize| {
            self.engine
                .events
                .subscriptions_of(self.frames[i], self.call_stack[i].routine)
        };
        let subscriber = matches!(subscriptions(t).as_slice(), [(p, e)] if *p == table && events.contains(e));
        let callers_plain = (t + 1..=d).all(|i| subscriptions(i).is_empty());
        let routine = self.routine_at(d).1;
        let rec_by_var = (0..routine.params).any(|i| {
            routine.by_var.get(i) == Some(&true)
                && matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
        });
        subscriber && callers_plain && rec_by_var && self.subscriber_call_measured(call, rc)
    }

    /// Whether the newest frame (`f`) is the subscriber of an integration event of the table that a trigger of `call`
    /// raised with Rec, calling a procedure of the table (`object`) on `rc`: BC gives that procedure the fields at the call,
    /// as from the call's own event subscribers (assumption `xrec-insert-delete-call`, corpus PR 2483, not yet pinned,
    /// XRecDefReadsInsertTests.Codeunit.al `InsertTrue_IntegrSub_Proc`; the objects: XRecDefReadsInsertObjects.al, the
    /// table's `OnInsert` raises `OnInsertCheck(Rec, xRec)`, whose subscriber runs `Row.ReadX`). The facts of the cell,
    /// each read by equality:
    /// - the call is a single `Insert` or `Delete` statement on a normal record, on a table outside Microsoft's apps, in
    ///   its measured shape ([`Self::subscriber_call_measured`]);
    /// - the frame below the subscriber is the publisher's, a procedure of the table marked exactly
    ///   `[IntegrationEvent(false, false)]`, and the frame below that runs a trigger of the call on `rc`, or a procedure it
    ///   called ([`Self::trigger_of_call_at`]);
    /// - the subscriber subscribes to that one event, declares all its parameters and holds `rc` as its first parameter,
    ///   by `var`. How it is bound is no fact.
    ///
    /// A `Modify` or `Rename` call, a row of a `DeleteAll`, a temporary record and a procedure the subscriber called keep
    /// main's answer: no cell measures them (al-runner issue in the area table).
    fn integration_subscriber_of_call_at(&self, call: &WriteCall, object: usize, rc: &Rec, f: &Frame) -> bool {
        let holds_rec = self.routine_at(self.frames.len().saturating_sub(1)).1.by_var.first() == Some(&true)
            && matches!(f.locals.first(), Some(Value::Record(p)) if Rc::ptr_eq(p, rc));
        object == rc.borrow().table as usize
            && holds_rec
            && self.integration_subscriber_runs(call, rc)
            && self.subscriber_call_measured(call, rc)
    }

    /// Whether a procedure that a subscriber of the insert or delete `call` calls on `rc` gets the call's fields. A table
    /// with no extension trigger outside the measured placements runs the call with no [`LiveCall`]; BC answers the same
    /// there (assumption `xrec-insert-delete-call`, corpus PR 2483, not yet pinned, XRecNestedMatrix*: the cells with
    /// manually bound subscribers, on a table without extensions). Then: one `Insert` or `Delete` statement on a normal
    /// record of a table outside Microsoft's apps, no whole write into Rec, no method that ends the measured shape. A
    /// `Delete` only with [`WriteCall::delete_source`], as in [`Self::integration_subscriber_runs`].
    fn subscriber_call_measured(&self, call: &WriteCall, rc: &Rec) -> bool {
        match &call.insert_delete {
            Some(live) => self.subscriber_chain_measured(live, rc),
            None => {
                let (table, temporary) = {
                    let r = rc.borrow();
                    (r.table as usize, r.temporary)
                };
                call.single_insert_or_delete()
                    && (call.kind != CallKind::Delete || call.delete_source)
                    && !temporary
                    && !call.after_whole_write
                    && !call.touched.get()
                    && !self.microsoft_table(table)
            }
        }
    }

    /// The frames of [`Self::integration_subscriber_of_call_at`]: the newest frame is the subscriber, the one below it
    /// the publisher's, the one below that a trigger of `call` on `rc` or a procedure it called; `call` a single `Insert`
    /// or `Delete` statement on a normal record. A `Delete` only with [`WriteCall::delete_source`]: after `Get` of another
    /// row BC raises `DB:RecordChanged` once the trigger ran, which the runner does not, so main's answer stays there
    /// (XRecNestedMatrix*, `DelT_GetOther_I_*_Proc`, corpus PR 2483).
    fn integration_subscriber_runs(&self, call: &WriteCall, rc: &Rec) -> bool {
        call.single_insert_or_delete()
            && !rc.borrow().temporary
            && (call.kind != CallKind::Delete || call.delete_source)
            && self
                .integration_event_raiser(rc.borrow().table as usize)
                .is_some_and(|raiser| {
                    raiser >= call.depth && self.trigger_of_call_at(call, rc, raiser, Reader::Procedure).is_some()
                })
    }

    /// The frame that raised the integration event of table object `table` whose subscriber the newest frame is: the
    /// publisher is a procedure of the table marked exactly `[IntegrationEvent(false, false)]`, the subscriber subscribes
    /// to that one event and declares all its parameters.
    pub(super) fn integration_event_raiser(&self, table: usize) -> Option<usize> {
        let raiser = self.frames.len().checked_sub(3)?;
        let objects = &self.engine.program.objects;
        let (cu, sub_frame) = (self.frames[raiser + 2], self.call_stack[raiser + 2]);
        let (pub_o, pub_frame) = (self.frames[raiser + 1], self.call_stack[raiser + 1]);
        let subscriber = &objects[cu].routines[sub_frame.routine];
        let publisher = &objects[pub_o].routines[pub_frame.routine];
        let raised = pub_o == table && pub_frame.event && Self::integration_event_measured(publisher);
        let subscriptions = self.engine.events.subscriptions_of(cu, sub_frame.routine);
        let sole =
            matches!(subscriptions.as_slice(), [(p, e)] if *p == table && e.eq_ignore_ascii_case(&publisher.name));
        (raised && sole && self.declares_all_params(subscriber, publisher)).then_some(raiser)
    }

    /// The xRec of a procedure of the table (`object`) called on `rc` from frame `f` while a call runs on it: a copy of the
    /// call's xRec, from a trigger of the call or a procedure it called unqualified, whose xRec the call handed out to every
    /// reader ([`Self::trigger_of_call_at`]; acts
    /// `Proc`, `TableProc`, `ProcCuNoSub`, `ProcCuSub`, XRecRecMethodsSTests.al header "No act on Rec changes the fields of
    /// xRec, in the same trigger, in later triggers or in procedures called on Rec"), or from the subscriber chain of an
    /// insert or delete ([`Self::subscriber_of_call_at`]), or from the subscriber of an integration event a trigger of an
    /// insert or delete raised ([`Self::integration_subscriber_of_call_at`]). From a procedure of an extension that the extension's trigger of an
    /// insert or delete called, the copy is read under main's `xrec-insert-delete-call` ([`CopyPlace::ExtProcedure`]). A
    /// call from other code keeps main's answer, and so does one after code wrote Rec's view in a row of a `DeleteAll`
    /// outside the act and the views of the TV cells ([`Self::row_view_served`]: the chain of those cells and the
    /// procedure on Rec of `T0_DeleteAll_Range` :783 `P.D`).
    pub(super) fn write_call_proc_xrec(
        &mut self,
        object: usize,
        rc: &Rec,
        f: &Frame,
    ) -> Option<(Rc<WriteCall>, CopyPlace)> {
        let call = self.live_write_call(rc)?;
        let d = self.frames.len().checked_sub(1)?;
        if let Some(t) = self.trigger_of_call_at(&call, rc, d, Reader::Procedure) {
            let place = self.copy_place(&call, rc, t, d);
            return self.row_view_served(&call, rc, place).map(|_| (call, place));
        }
        self.row_view_served(&call, rc, CopyPlace::Subscriber)?;
        (self.subscriber_of_call_at(&call, object, rc, f)
            || self.integration_subscriber_of_call_at(&call, object, rc, f))
        .then_some((call, CopyPlace::Subscriber))
    }

    /// Where frame `d` stands in a call on `rc` whose trigger runs in frame `t` ([`Self::trigger_of_call_at`]): the table's
    /// own trigger, or a table extension's trigger; below that, in an insert or delete, [`CopyPlace::ExtProcedure`].
    fn copy_place(&self, call: &WriteCall, rc: &Rec, t: usize, d: usize) -> CopyPlace {
        let table = rc.borrow().table as usize;
        let in_extension = crate::table_facts::extensions_of(&self.engine.program, table).contains(&self.frames[t]);
        if !in_extension {
            CopyPlace::OwnTrigger
        } else if call.insert_delete.is_some() && d > t {
            CopyPlace::ExtProcedure
        } else {
            CopyPlace::ExtTrigger
        }
    }

    /// The xRec of the OnValidate of a Validate on `rec` in a trigger of a call running on it, or in a procedure it called
    /// unqualified ([`Self::call_of_running_trigger`]), newer than every Validate running on it (`Session::validate_sites`): a copy of the
    /// call's xRec (XRecRecMethodsSTests.al header "The OnValidate of a Validate inside these triggers sees the same outer
    /// xRec"). A Validate in other code keeps main's answer, and so does one after code wrote Rec's view in a row of a
    /// `DeleteAll`, outside the act and the views of the TV cells ([`Self::row_view_served`]).
    pub(crate) fn write_call_validate_xrec(&mut self, rec: &Rec) -> Option<Rec> {
        let (call, t) = self.call_of_running_trigger(rec)?;
        let handle = Rc::as_ptr(rec) as usize;
        if (self.validate_sites.iter()).any(|v| v.handle == handle && v.depth >= call.depth) {
            return None;
        }
        let d = self.frames.len().checked_sub(1)?;
        let place = self.copy_place(&call, rec, t, d);
        let served = self.row_view_served(&call, rec, place)?;
        Some(call.xrec(rec, place, served))
    }

    /// How a reader at `place` still gets the copy of `call` on `rec`, if it does: always while no code wrote Rec's view
    /// in the call's row and the row entered with the caller's view ([`WriteCall::row_view_written`],
    /// [`Served::Unwritten`]). After that in the table's own trigger after the row's own act of the TV cells, in their
    /// views ([`Self::tv_view_holds`], [`Served::TvCells`]); else where main ran the call (its measured insert or
    /// delete, `call.insert_delete`) for a reader main served (an extension's trigger or a procedure it called, a
    /// subscriber, or a table's own trigger that hands its xRec to every reader, [`XrecReaders::Every`]), main's answer:
    /// the copy, its view Rec's ([`Served::Main`]). Every other reader keeps main's answer, no copy, which no cell reads.
    fn row_view_served(&mut self, call: &WriteCall, rec: &Rec, place: CopyPlace) -> Option<Served> {
        if !call.row_view_written() {
            return Some(Served::Unwritten);
        }
        if self.tv_view_holds(call, rec, place) {
            return Some(Served::TvCells);
        }
        let main_served = place != CopyPlace::OwnTrigger || call.own_trigger == XrecReaders::Every;
        (call.insert_delete.is_some() && main_served).then_some(Served::Main)
    }

    /// Whether a reader in the table's own trigger of a row (directly or in a procedure it called, a hop being no shape)
    /// reads after the row's own act of the TV cells, while Rec's view is theirs: Rec has a filter besides the caller's
    /// (all in the standard filter group, `insert_delete_xrec.rs` `filters_as_measured`), each such one in that group and
    /// on a primary key field (the cells at `on_key`), the row in the view, and of the rows of the caller's view still in
    /// the table, after a `SetRange` this row only (of two or more), after a `SetFilter` every one, and in a row that
    /// inherited its view ([`RowView::Inherited`]) the view it inherited (XRecOwnValidateTests.al, under the caller's
    /// `1..2`: `TV_DeleteAll_SetRangeInTrigger` :1703, `TV_DeleteAll_ValidateSetRangeValidate` :1734 and `TV1_*` :1750,
    /// :1781, `SetRange("Entry No.", 1)`; `TV_DeleteAll_SetFilterInTrigger` :1718 and `TV1_*` :1765,
    /// `SetFilter("Entry No.", '1..9')`, row 2 after row 1's write as row 1). A filter the match cannot read and a store
    /// that cannot count are other views.
    fn tv_view_holds(&mut self, call: &WriteCall, rec: &Rec, place: CopyPlace) -> bool {
        let own_act = matches!(call.row_view.get(), RowView::OwnSetRange | RowView::OwnSetFilter);
        let (CallScope::Row(row), true) = (&call.scope, place == CopyPlace::OwnTrigger && own_act) else {
            return false;
        };
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let filters = {
            let r = rec.borrow();
            // The cells' acts each leave a filter on the key, beside the caller's filters Rec carries (records/delete_all.rs
            // `Session::delete_rows_through_cursor`): on the field the act writes (TV), on another key field
            // (`TK_DeleteAll_OtherKeyField_*` :2207, :2222 `xf=Doc No.: 1, Line No.: 1`), outside the key
            // (`TV_DeleteAll_CallerOffKey_*` :2238, :2253 `xf=Entry No.: 1, Mode: RANGE`) or none
            // (`TV_DeleteAll_NoCallerFilter_*` :2269, :2284 `xf=Entry No.: 1`).
            let callers = |f: &FieldFilter| {
                (row.filters.iter()).any(|c| same_filters(std::slice::from_ref(c), std::slice::from_ref(f)))
            };
            let on_key = (r.filters.iter()).any(|f| !callers(f))
                && (r.filters.iter()).all(|f| callers(f) || (f.group == 0 && t.keys[0].contains(&f.field)));
            let in_view = al_builtins::filter::all_match_on(&r.filters, &r.fields, !r.temporary).unwrap_or(false);
            if !(on_key && in_view) {
                return false;
            }
            r.filters.clone()
        };
        let both: Vec<FieldFilter> = row.filters.iter().chain(&filters).cloned().collect();
        let Ok(cx) = self.cx_for(rec, &t) else {
            return false;
        };
        let Ok(store) = self.store_for(rec) else {
            return false;
        };
        let (Ok(caller), Ok(kept)) = (store.count(&cx, &t, &row.filters), store.count(&cx, &t, &both)) else {
            return false;
        };
        match call.row_view.get() {
            RowView::OwnSetRange => kept == 1 && caller > 1,
            RowView::OwnSetFilter => {
                kept == caller && row.inherited_view.as_ref().is_none_or(|v| same_filters(v, &filters))
            }
            RowView::Unwritten | RowView::Inherited | RowView::Other => false,
        }
    }

    /// A record method `method` on `rec` that writes its view ([`writes_view`]), to the calls running on it, on the Rec
    /// of an xRec it is (BC shares one view both ways in a statement, corpus PR 1938 XRecCallShapesLayoutTests.al
    /// `Plain_Xw_*`; in a row no cell measures it: there an xRec a trigger or table event of Rec's table was given
    /// counts too, such as that of a `Modify` of Rec the row ran, `Session::live_xrecs`), or on the caller of a running
    /// `DeleteAll`. A `SetRange` or `SetFilter` on Rec in the table's own trigger of a row whose
    /// [`RowCopy::view_write_measured`] holds (`own`, [`Self::own_row_view_write`]) is the act of the TV cells
    /// ([`RowView::OwnSetRange`], [`RowView::OwnSetFilter`]); every other `SetRange` or `SetFilter` on Rec, and in a
    /// row every other of these writes, is another write ([`RowView::Other`]). The rows after it enter with the view
    /// Rec has then (`insert_delete_xrec.rs` `entered_view`).
    fn note_view_write(&self, method: Option<RecordOp>, rec: &Rec, own: Option<&Rc<WriteCall>>) {
        if !writes_view(method) {
            return;
        }
        let handle = Rc::as_ptr(rec) as usize;
        let calls = self.write_calls.borrow();
        let xrec_of: Vec<usize> = calls.iter().filter(|c| c.handed_out(rec)).map(|c| c.handle).collect();
        let trigger_xrec = self.is_live_xrec(rec);
        let xrec_table = table_of(rec);
        let filter_act = matches!(method, Some(RecordOp::SetRange | RecordOp::SetFilter));
        for call in calls.iter() {
            let on_rec = call.handle == handle;
            let row = match &call.scope {
                CallScope::Row(row) => Some(row),
                CallScope::Statement => None,
            };
            let writes_rows_view = row.is_some_and(|r| {
                on_rec
                    || r.caller == handle
                    || xrec_of.contains(&call.handle)
                    || (trigger_xrec && same_table(xrec_table, call.rec.upgrade().and_then(|rc| table_of(&rc))))
            });
            if !writes_rows_view && !(on_rec && filter_act) {
                continue;
            }
            let mine = on_rec && own.is_some_and(|o| Rc::ptr_eq(o, call));
            call.row_view.set(match (call.row_view.get(), method) {
                (RowView::Unwritten, Some(RecordOp::SetRange)) if mine => RowView::OwnSetRange,
                (RowView::Unwritten | RowView::Inherited, Some(RecordOp::SetFilter)) if mine => RowView::OwnSetFilter,
                _ => RowView::Other,
            });
            call.follow_rec_view();
        }
    }

    /// Before a read of `x`'s view (`Session::record_op` on it or with it as an argument, `by_value_view.rs`
    /// `by_value_view_into_ref` for `RecordRef.GetTable` of it and the objects handed it, `Session::record_by_value` for a
    /// by-value copy of it): an xRec a running call on Rec handed out takes Rec's view now, also after the call left its
    /// measured shape (XRecRecMethodsSTests.al header "Only the filters follow Rec"; corpus PR 1938 XRecCallShapesTests.al
    /// header "xRec's filters are Rec's filters at the moment of the read", `Flt_*`, and for the filter group
    /// `Flt_TabI_GetFilters_FilterGroup2`, `Flt_TabD_*`, `Flt_ExtBI_*`, `Flt_ExtBD_*`: `G2 x=2 r=2`), unless code set the
    /// xRec's own view in the call ([`HandedXrec::pull`], main's answer for that shape).
    pub(crate) fn pull_xrec_view(&self, x: &Rec) {
        for call in self.write_calls.borrow().iter() {
            let Some(rec) = call.rec.upgrade() else {
                continue;
            };
            let mut xrecs = call.xrecs.borrow_mut();
            for h in xrecs
                .iter_mut()
                .filter(|h| h.follows && std::ptr::eq(h.x.as_ptr(), Rc::as_ptr(x)))
            {
                h.pull(x, &rec);
            }
        }
    }

    /// Notes record method `method` on `rec` (`None`: a whole record or another record's filters written into it) to
    /// the calls running on it and to the marks of a running `DeleteAll` on it: a write of a view goes to
    /// [`Self::note_view_write`]; one outside [`MEASURED_ACTS`] ends their measured shape ([`WriteCall::touched`]),
    /// except the act of the TV cells and, in an `Insert` statement, a method that only asks about Rec
    /// (`asks_about_record_only`); their xRecs' view keeps following Rec. In the table's own trigger of a call that
    /// handed its xRec out to the Validate only, one of the cell's record methods ([`CellActs`]: by Microsoft's code,
    /// or by the cell's subscriber) waits for the trigger's return ([`WriteCall::cell_touched`]). While the subscribers
    /// of a row run, code outside Microsoft's apps runs it as their act ([`WriteCall::note_subscriber_act`]).
    pub(crate) fn note_write_call_touch(&self, method: Option<RecordOp>, rec: &Rec) {
        if self.write_calls.borrow().is_empty() {
            return;
        }
        let own = match method {
            Some(RecordOp::SetRange | RecordOp::SetFilter) => self.own_row_view_write(rec),
            _ => None,
        };
        self.note_view_write(method, rec, own.as_ref());
        // The cells run `GetFilters` on xRec and no other record method (XRecOwnValidateObjects.al:1297-1298).
        if !method.is_some_and(|m| m == RecordOp::GetFilters || super::reads_table_metadata(m)) {
            for call in self.write_calls.borrow().iter() {
                call.copy_acted_on(rec);
            }
        }
        if !measured_act(method) && own.is_none() {
            self.touch_write_calls(method, rec);
        }
        let handle = Rc::as_ptr(rec) as usize;
        for call in self.write_calls.borrow().iter().filter(|c| c.handle == handle) {
            if !self.microsoft_frames(call.depth..self.frames.len()) {
                call.note_subscriber_act(method, rec);
                call.note_cell_act(method, own.as_ref().is_some_and(|o| Rc::ptr_eq(o, call)));
            }
        }
    }

    /// The newest call on `rec` when a `SetRange` or `SetFilter` on it runs in the table's own trigger of that call, a
    /// row whose [`RowCopy::view_write_measured`] holds, directly or in a procedure the trigger called, as the Validate
    /// after it (XRecOwnValidateTests.al `TV_DeleteAll_SetRangeInTrigger` :1703,
    /// `TV_DeleteAll_SetFilterInTrigger` :1718, `TV1_*` :1750-:1781, directly; with a procedure between the trigger and
    /// the act, the chain of those cells and `TP_DeleteAll_Range_Proc` :1144: a hop is no shape).
    fn own_row_view_write(&self, rec: &Rec) -> Option<Rc<WriteCall>> {
        let call = self.live_write_call(rec)?;
        let CallScope::Row(row) = &call.scope else {
            return None;
        };
        let d = self.frames.len().checked_sub(1)?;
        let own = row.view_write_measured
            && (self.trigger_of_call_at(&call, rec, d, Reader::Validate))
                .is_some_and(|t| self.copy_place(&call, rec, t, d) == CopyPlace::OwnTrigger);
        own.then_some(call)
    }

    /// The store renamed the row of `rec`, whose fields before the Rename were `old`: the insert and delete calls that run on
    /// `rec` hand the Rename's xRec on ([`WriteCall::rename_handed_xrecs`]). Only for a Rename admitted as a nested statement
    /// of the measured route and hosts (`Serving::rename`: a codeunit's procedure that a trigger of the Insert or the Delete
    /// runs, the table's own or the extension's before, on or after trigger, outside a TryFunction; the cells `TI_`, `EBI_`,
    /// `EI_`, `EAI_`, `TD_`, `EBD_`, `ED_`, `EAD_R1V_RenOther` of corpus PR 2401: `X=OLD2/put` in the triggers after the
    /// Rename). From the triggers of a Modify or a Rename the xRec stays as it was handed out, main's answer, as for a Rename
    /// in the trigger itself, in a subscriber or one that fails (no cell).
    pub(crate) fn rename_handed_xrecs(&self, rec: &Rec, old: &[Value]) {
        if !self.rename_hands_xrec_on(rec) {
            return;
        }
        let handle = Rc::as_ptr(rec) as usize;
        for call in self.write_calls.borrow().iter().filter(|c| c.handle == handle) {
            call.rename_handed_xrecs(old);
        }
    }

    /// [`Self::note_write_call_touch`] for a method outside [`MEASURED_ACTS`].
    fn touch_write_calls(&self, method: Option<RecordOp>, rec: &Rec) {
        let handle = Rc::as_ptr(rec) as usize;
        for call in self.write_calls.borrow().iter().filter(|c| c.handle == handle) {
            let cell_act = match (call.own_trigger, method) {
                (XrecReaders::ValidateOnly(acts), Some(m)) if call.own_trigger_running.get() => {
                    self.cell_act(call.depth, acts, m, rec)
                }
                _ => false,
            };
            let asked = call.single_insert() && method.is_some_and(super::asks_about_record_only);
            if cell_act {
                call.cell_touched.set(true);
            } else if !asked {
                call.end_measured_shape();
            }
        }
    }

    /// Whether `m` on `rec` runs as the cell ran it ([`CellActs`]), in a call at `depth`: by Microsoft's code, every
    /// frame from the call up running an object of a Microsoft app; or in the newest frame, a subscriber outside
    /// Microsoft's apps that subscribes to the cell's event of `rec`'s table only, its body the cell's
    /// ([`CellSubscriber`]; XRecOwnValidateObjects.al:624-627), every frame between the call
    /// and it Microsoft's.
    fn cell_act(&self, depth: usize, acts: CellActs, m: RecordOp, rec: &Rec) -> bool {
        let top = self.frames.len();
        if acts.microsoft.contains(&m) && self.microsoft_frames(depth..top) {
            return true;
        }
        let Some(s) = acts.subscriber else {
            return false;
        };
        // The publisher's event frame stands right below its subscriber's (dispatch.rs `publish`).
        let Some(d) = top.checked_sub(1).filter(|&d| d > depth + 1) else {
            return false;
        };
        let (object, routine) = (self.frames[d], self.call_stack[d].routine);
        let table = rec.borrow().table as usize;
        let subscribes = matches!(
            self.engine.events.subscriptions_of(object, routine).as_slice(),
            [(p, e)] if *p == table && *e == s.event
        );
        let pinned = || {
            let mut callees = Vec::new();
            let body = crate::pages::pinned_body::routine_text(&self.engine.program, object, routine, &mut callees);
            callees.is_empty() && body.is_some_and(|b| crate::pages::pinned_body::Names::default().line_is(&b, s.body))
        };
        self.microsoft_frames(depth..d)
            && !self.of_microsoft_app(self.engine.program.objects[object].app)
            && self.call_stack[d - 1].event
            && subscribes
            && pinned()
    }

    /// Whether the call stack holds frames `range`, at least one, and each runs an object of a Microsoft app.
    fn microsoft_frames(&self, range: std::ops::Range<usize>) -> bool {
        let objects = &self.engine.program.objects;
        let frames = self.frames.get(range).unwrap_or_default();
        !frames.is_empty() && frames.iter().all(|&o| self.of_microsoft_app(objects[o].app))
    }
}

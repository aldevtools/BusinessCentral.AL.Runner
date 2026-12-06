//! xRec of an `Insert(true)`, `Delete(true)`, `Modify(true)` or `Rename` call: a copy of Rec taken at the call, for the
//! triggers of the table and of every table extension, for a procedure of the table called on Rec while they run, and for
//! the OnValidate of a Validate on Rec in them (assumption `xrec-copy-at-call`, corpus PR 1912
//! table-objects/extensions/xrec-rec-methods/, not yet pinned; facts: XRecRecMethodsSTests.al header, :1-30).
//!
//! What the probe measures, in the call shape [`Session::write_call_miss`] admits:
//! - No act on Rec changes xRec's fields: field assignment, `Validate`, `Get`, `Find`, `SetRange`, `Modify`, `Modify(true)`,
//!   `CalcFields`, `TestField`, `Init`, `TransferFields(Src, false)`, a procedure of the table, a codeunit taking Rec by var
//!   or by value, an event and a manually bound subscriber ([`MEASURED_ACTS`]). Any other record method on Rec ends the
//!   measured shape: from then on the call answers as main does ([`WriteCall::touched`]).
//! - A procedure of the table called on Rec from a trigger of the call, from a procedure that trigger called unqualified, or
//!   from a procedure called on Rec from such a place (corpus PR 1938 XRecCallShapesTests.al `Chain_*` from :2619), gets a
//!   copy of the call's xRec ([`Session::write_call_proc_xrec`]; acts `Proc`, `TableProc`, `ProcCuNoSub`,
//!   `ProcCuSub`). A procedure called on Rec from a subscriber of an insert or delete event gets the fields at the call, as
//!   main's chain gave them ([`Session::subscriber_of_call_at`]). In a row of a `DeleteAll` the copy given in the table's
//!   own trigger holds the caller's filters ([`CallScope::Row`]); one given in a table extension's trigger follows Rec, as
//!   on main (no cell reads its view there). Where the call handed the own trigger's xRec out to the Validate only (a
//!   Microsoft table's own OnInsert or OnDelete in a cell of corpus PR 2010, [`XrecReaders::ValidateOnly`]), a procedure
//!   called on Rec there keeps main's answer: the probe does not read it there.
//! - The OnValidate of a Validate on Rec while the call runs gets a copy of the call's xRec, not Rec before the Validate
//!   ([`Session::write_call_validate_xrec`]; acts `ValW`, `AssignValW`); in a row of a `DeleteAll` on a normal record, in
//!   the table's own trigger, directly or in a procedure it calls (XRecOwnValidateTests.al `TP_DeleteAll_Range_Direct`
//!   :1085, `TP_DeleteAll_Range_Proc` :1072), and, on a table outside Microsoft's apps with one to five extensions, all in
//!   its app, in their triggers ([`CopyPlace::TableAppExtTrigger`]), the row as read with the caller's filters
//!   ([`CallScope::Row`]). In a Microsoft table's own trigger of such a
//!   cell, the record methods the cell lists that run on Rec before the Validate (`LockTable` and `FieldNo` by Microsoft's
//!   code in `GLBudgetEntry_Insert` :358, `LockTable` in a subscriber of `OnInsertOnAfterUpdateDimSets` in
//!   `GLBudgetEntry_Insert_SubscriberLocksRec` :913) do not end the measured shape for it ([`CellActs`]).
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
//!
//! Entry points: `Session::open_write_call`, `Session::write_call_miss`, `Session::write_call_proc_xrec`,
//! `Session::write_call_validate_xrec`, `Session::pull_xrec_view`, `Session::note_write_call_touch`.

use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::{CallKind, LiveCall, record_miss};
use crate::records::{Rec, same_filters};
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::{AlError, Signal};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value, VersionHow, VersionVia};
use al_data::TableDef;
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

/// One running call of the measured shape.
pub(crate) struct WriteCall {
    /// The record handle the call runs on.
    handle: usize,
    /// Rec, whose view its xRecs take at every read of theirs ([`Session::pull_xrec_view`]).
    rec: Weak<RefCell<RecordState>>,
    kind: CallKind,
    /// The call's row went to the store: for an `Insert`, set before the write, after the triggers that run before it.
    written: Cell<bool>,
    /// `Session::call_stack` length at the call.
    depth: usize,
    /// Rec's fields at the call: the copy every xRec of the call holds.
    fields: Vec<Value>,
    /// The xRecs handed out in the call ([`HandedXrec`]); entries of dropped xRecs leave at the next hand-out.
    xrecs: RefCell<Vec<HandedXrec>>,
    /// A record method outside [`MEASURED_ACTS`], or a write of a whole record, ran on Rec since the call
    /// ([`Session::note_write_call_touch`]): the call answers as main does from then on, except for the view of its
    /// xRecs, which keeps following Rec ([`Session::pull_xrec_view`]).
    touched: Cell<bool>,
    /// At the call Rec held the version of its own Insert (`RecordState::version_entry`: `VersionHow::OwnInsert`, held by
    /// the variable itself), as in the cells of [`Session::modify_before_insert_write`] that raise the SystemId error.
    after_own_insert: bool,
    /// For an `Insert` or `Delete` statement, the call of `insert_delete_xrec.rs` it runs as: the subscriber chain reads
    /// its facts ([`Session::subscriber_of_call_at`]).
    insert_delete: Option<Rc<LiveCall>>,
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
    cell_touched: Cell<bool>,
}

/// Whether a call is one statement or a row of a `DeleteAll`, decided once at the call (`Session::insert_delete_call`).
pub(crate) enum CallScope {
    /// One `Insert`, `Delete`, `Modify` or `Rename` statement: its xRecs follow Rec's view on a normal record.
    Statement,
    /// A row of a `DeleteAll`, with the caller's filters: the trigger's xRec keeps its own view (XRecPartialDepTests.al
    /// `DepBI_DeleteAll_True`), and the copy a procedure called on Rec or an OnValidate gets in the table's own trigger,
    /// and an OnValidate in a trigger of its app's extensions ([`CopyPlace::TableAppExtTrigger`]), holds these filters
    /// ([`WriteCall::give_copy`]).
    Row(Vec<FieldFilter>),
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
    /// No reader: main's answer (a Microsoft table's own trigger outside the cells).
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
    /// The record methods its body runs on Rec.
    pub(crate) methods: &'static [RecordOp],
    /// Its body as the cell wrote it (`pages/pinned_body.rs` `routine_text`, with name slots), calling no procedure: a
    /// subscriber whose body reads otherwise is not the cell's (recurring finding 25).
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
            filters: r.filters.clone(),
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
    /// It follows Rec's view; the trigger xRec of a row of a `DeleteAll` keeps its own ([`CallScope::Row`]), and
    /// one whose code set its own view stops following ([`HandedXrec::pull`]).
    follows: bool,
    /// The readers that read the copy through it.
    readers: XrecReaders,
}

/// Who reads the copy of a call through an xRec the call handed out ([`XrecReaders::serves`]).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Reader {
    /// The OnValidate of a Validate on Rec ([`Session::write_call_validate_xrec`]).
    Validate,
    /// A procedure of the table called on Rec ([`Session::write_call_proc_xrec`]), or a `Modify` of Rec
    /// ([`Session::modify_before_insert_write`]).
    ProcedureOrModify,
}

impl HandedXrec {
    /// Takes Rec's view into `x`; once code set `x`'s own view since the last take, `x` stops following Rec for the rest
    /// of the call (`follows`). Once the view taken differs from its own at the hand-out, every read of its view marks
    /// `xrec-copy-at-call` (`RecordState::view_assumption`).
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
        xs.filters = now.filters.clone();
        xs.filter_group = now.group;
        if !now.same(&self.own) && xs.view_assumption.is_none() {
            xs.view_assumption = Some(Assumption::XrecCopyAtCall);
        }
        self.synced = now;
    }
}

/// The numbers of table extensions, all in the table's app, of a table outside Microsoft's apps for which a Validate in
/// their triggers of a `DeleteAll` row is measured (XRecOwnValidateTests.al: one, `ER_DeleteAll_Range` :1043,
/// `EO_DeleteAll_Range_*` :1150-:1176 in OnDelete, OnAfterDelete and a procedure, `EW_DeleteAll_Range_*` :1189, :1202
/// beside an own OnDelete; two, `ES_DeleteAll_Range_*` :1098-:1137; three to five, `E3_DeleteAll_Range_FirstExt` :1215,
/// `E4_*` :1242, `E5_*` :1269 in the first extension's OnBeforeDelete, and `E3_*` :1325-:1377, `E4_*` :1390-:1442,
/// `E5_*` :1455-:1507 in its OnDelete, OnAfterDelete and a procedure and in a middle and the last extension's
/// OnBeforeDelete). Six or more are not measured.
const APP_EXTENSION_COUNTS: std::ops::RangeInclusive<usize> = 1..=5;

/// Where code that calls a procedure on Rec stands in a call (`ProcXrec::OfWriteCall`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum CopyPlace {
    /// The table's own trigger of the call, or a procedure it called unqualified ([`Session::trigger_of_call_at`]).
    OwnTrigger,
    /// A table extension's trigger of the call, or a procedure it called unqualified outside the chain of
    /// [`Self::ExtProcedure`].
    ExtTrigger,
    /// For the OnValidate of a Validate: a trigger of the call of a table extension, or a procedure it called unqualified, on
    /// a table outside Microsoft's apps whose extensions, as many as [`APP_EXTENSION_COUNTS`], are all in its app. Six or
    /// more extensions, or one of another app, are not measured.
    TableAppExtTrigger,
    /// A procedure of a table extension that the extension's trigger of an insert or delete called unqualified: the chain
    /// main measured (corpus XRecInsDelObjects.al:103-110, 312-319, 371-378 `LocalXRec` / `Rec.ReadXRec()`; merged, not
    /// pinned), the same copy as from the trigger, read under `xrec-insert-delete-call`.
    ExtProcedure,
    /// A subscriber of the call's own insert or delete event, or a procedure of its codeunit it called
    /// ([`Session::subscriber_of_call_at`]).
    Subscriber,
}

impl WriteCall {
    /// Notes that the call writes its row now (`written`).
    pub(crate) fn writes(&self) {
        self.written.set(true);
    }

    /// Registers `x`, the xRec of a trigger of the call on `rec`: it takes Rec's view now and at every read of its view
    /// ([`Session::pull_xrec_view`]; a later trigger's xRec shows a filter an earlier trigger set,
    /// XRecRecMethodsSTests.al:2543 `S_Mod_TM_SetRange`). The xRec of a row of a `DeleteAll` keeps its own view.
    pub(crate) fn hand_out(&self, x: &Rec, rec: &Rec) {
        let rec = matches!(self.scope, CallScope::Statement).then_some(rec);
        self.register(x, rec, XrecReaders::Every);
    }

    /// Hands out `x`, the xRec of the table's own `OnInsert` or `OnDelete` on `rec`, to the readers of
    /// [`Self::own_trigger`]. With [`XrecReaders::ValidateOnly`] the OnValidate of a Validate on Rec there gets the copy
    /// of the call ([`Self::xrec`]; corpus PR 2010 XRecOwnValidateTests.al, runner issue 10402) while `x` keeps main's
    /// view, unless `x`'s reads refuse (`unpinned_buffer`: `ext_trigger_xrec.rs` `Session::xrec_after_ext_before` outside
    /// its measured shape), and the trigger runs as [`Self::own_trigger_running`] until [`Self::own_trigger_returned`].
    pub(crate) fn hand_out_own_trigger(&self, x: &Rec, rec: &Rec) {
        match self.own_trigger {
            XrecReaders::Every => self.hand_out(x, rec),
            XrecReaders::ValidateOnly(_) if x.borrow().unpinned_buffer.is_none() => {
                self.register(x, None, self.own_trigger);
                self.own_trigger_running.set(true);
            }
            XrecReaders::ValidateOnly(_) | XrecReaders::Kept => {}
        }
    }

    /// The table's own `OnInsert` or `OnDelete` returned: a record method of the cell that ran on Rec there now ends the
    /// measured shape ([`Self::cell_touched`]).
    pub(crate) fn own_trigger_returned(&self) {
        if self.own_trigger_running.replace(false) && self.cell_touched.get() {
            self.touched.set(true);
        }
    }

    /// Registers `x` for `readers`; with `rec` it follows Rec's view (on a normal record, [`follows_filters`]).
    fn register(&self, x: &Rec, rec: Option<&Rec>, readers: XrecReaders) {
        let own = FollowedView::of(&x.borrow());
        let mut h = HandedXrec {
            x: Rc::downgrade(x),
            synced: own.clone(),
            own,
            follows: rec.is_some_and(follows_filters),
            readers,
        };
        if h.follows
            && let Some(rec) = rec
        {
            h.pull(x, rec);
        }
        let mut xrecs = self.xrecs.borrow_mut();
        xrecs.retain(|h| h.x.strong_count() > 0);
        xrecs.push(h);
    }

    /// The call is the measured insert or delete on a table outside Microsoft's apps (`insert_delete_xrec.rs`
    /// `LiveCall::app_table`).
    fn on_app_table(&self) -> bool {
        self.insert_delete.as_ref().is_some_and(|l| l.app_table())
    }

    /// Gives `x`, the xRec of `reader` at `place` on `rec`, which holds the fields of the call, the view of the call and
    /// registers it: a read of its buffer marks `xrec-copy-at-call` (`RecordState::buffer_assumption`; every record method
    /// on it reads the buffer too, `records.rs` `Session::record_op`); a test whose code never reads it passes as on main.
    /// It follows Rec's view, as on main (XRecOwnValidateTests.al `ER_Insert_SetRange` :995, `ER_Delete_SetRange` :1018:
    /// `xf=Entry No.: 1`, Rec's filter), except in a row of a `DeleteAll` on a normal record, where it holds the caller's
    /// filters in the table's own trigger (`TP_DeleteAll_Range_Direct` :1085, `TP_DeleteAll_Range_Proc` :1072) and in
    /// [`CopyPlace::TableAppExtTrigger`] (`ER_DeleteAll_Range` :1043, the cells of [`APP_EXTENSION_COUNTS`]: `xf=Entry No.:
    /// 1..2`, under `SetFilter` `1|2` `xf=Entry No.: 1|2`, `ER_DeleteAll_FilterAlternatives` :1296; a procedure called on
    /// Rec there keeps main's view, its fields pinned only: `P.D x=ROW1/2`, `ER_DeleteAll_Range`); on a temporary record a
    /// row's copy keeps its own view, without filters (`T0_DeleteAll_Range_Temporary` :937, `T1D_DeleteAll_Range_Temporary`
    /// :965: `xf=`). Once the caller set filters, a read of the copy's view marks:
    /// - for the OnValidate, `xrec-copy-at-call`: corpus PR 2010 XRecOwnValidateTests.al `T0_DeleteAll_Range` :708,
    ///   `T1D_DeleteAll_Range`, `T2_DeleteAll_SetRangeOneValue`, `T4_DeleteAll_FilterAlternatives`, `T1_DeleteAll_NoFilter`,
    ///   `SalesHeader_DeleteAll`, `PurchaseHeader_DeleteAll`, `ER_*`, `TP_*`, `EO_*`, `ES_*`, `EW_*`, `E3_*` to `E5_*`, `xf=`
    ///   the caller's filters;
    /// - for a procedure called on Rec, `xrec-insert-delete-call`: no cell reads its view there (`T0_DeleteAll_Range` :708
    ///   `P.D x=ROW1/2` pins its fields), so it is a chain, whose two steps' ids its reads carry: the trigger's xRec in a
    ///   row holds the caller's filters (XRecPartialDepTests.al:280 `DepBI_DeleteAll_True`, on the corpus master, not in
    ///   the pinned corpus: `xrec-insert-delete-call`), and a procedure called on Rec from the trigger gets the trigger's
    ///   xRec (corpus PR 1938 XRecCallShapesTests.al `Chain_*` from :2619: `xrec-copy-at-call`, which its buffer marks).
    fn give_copy(&self, x: &Rec, rec: &Rec, place: CopyPlace, reader: Reader) {
        x.borrow_mut().buffer_assumption = Some(Assumption::XrecCopyAtCall);
        let caller_filters = match (&self.scope, place) {
            (CallScope::Row(f), CopyPlace::OwnTrigger | CopyPlace::TableAppExtTrigger) => Some(f),
            _ => None,
        };
        let Some(filters) = caller_filters.filter(|_| !rec.borrow().temporary) else {
            self.register(x, Some(rec), XrecReaders::Every);
            return;
        };
        {
            let mut xs = x.borrow_mut();
            xs.filters = filters.clone();
            if !filters.is_empty() {
                xs.view_assumption = Some(match reader {
                    Reader::Validate => Assumption::XrecCopyAtCall,
                    Reader::ProcedureOrModify => Assumption::XRecInsertDeleteCall,
                });
            }
        }
        self.register(x, None, XrecReaders::Every);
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
            xs.buffer_assumption = Some(Assumption::XRecInsertDeleteCall);
            return;
        }
        drop(xs);
        self.give_copy(x, rec, place, Reader::ProcedureOrModify);
        if place == CopyPlace::ExtProcedure {
            x.borrow_mut().buffer_assumption = Some(Assumption::XRecInsertDeleteCall);
        }
    }

    /// A new xRec of the call for the OnValidate of a Validate on `rec` at `place` (the table's own trigger or an
    /// extension's): the copy of the call with the call's view and Rec's other state ([`Self::give_copy`]).
    pub(crate) fn xrec(&self, rec: &Rec, place: CopyPlace) -> Rec {
        let x = Session::xrec_handle(rec, self.fields.clone());
        self.give_copy(&x, rec, place, Reader::Validate);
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

/// Filters the caller set before a `Modify(true)` in filter group 2, which corpus PR 1938 measures (XRecCallShapesTests.al
/// `RunFg` shapes 4 and 5, `Flt_TabM_CallerFilterGroup2_*` :2349-2359, `Flt_ExtBM_*`, `Flt_ExtAM_*`, `Flt_SubBM_*`,
/// `Flt_SubAM_*` to :2609): a normal record, a `SetRange` of one value in group 0 and one in group 2, the current group 2
/// or 0 again. Every other filter form keeps `record_miss`'s answer. The last fact of `record_miss` is the filters, so its
/// other facts hold when this runs.
fn caller_group_2_measured(r: &RecordState) -> bool {
    let in_group = |g: i32| r.filters.iter().any(|f| f.group == g);
    let form = |e: &FilterExpr| matches!(e, FilterExpr::Range(Some(lo), Some(hi)) if lo.identical(hi));
    !r.temporary
        && (r.filter_group == 2 || r.filter_group == 0)
        && in_group(0)
        && in_group(2)
        && r.filters
            .iter()
            .all(|f| (f.group == 0 || f.group == 2) && form(&f.expr))
}

/// A read of `rec`'s buffer (a field read, `Format`, a record method that reads more than the table's metadata, a copy from it):
/// marks the assumption it was handed on (`RecordState::buffer_assumption`, set by `WriteCall::hand_out_copy` and `insert_delete_xrec.rs` `Session::run_insert_delete_ext_trigger`).
pub(crate) fn note_buffer_read(rec: &Rec) {
    if let Some(a) = rec.borrow().buffer_assumption {
        al_builtins::assumptions::assume(a);
    }
}

impl Session {
    /// The call shape corpus PR 1912 measures, or the first fact of it that does not hold: a statement of AL code on a Record
    /// variable (`of_al`), outside a TryFunction, standing where `insert_delete_cells.rs` `Session::call_site_miss` admits, on a
    /// record (`caller`: for a row of a `DeleteAll`, the caller's) with the facts of `insert_delete_xrec.rs` `record_miss`.
    /// Which table, which apps and how many extensions are no fact of the xRec: the same in the app layouts of XRecRecMethodsSTests.al
    /// (sets S, O1-O3, M temporary, N nested), on a table without extensions and on one whose extensions declare no trigger
    /// (corpus PR 1938 XRecCallShapesLayoutTests.al `Plain_*`, `Quiet_*`).
    pub(crate) fn write_call_miss(
        &self,
        kind: CallKind,
        of_al: bool,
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
        self.call_site_miss(kind, table)?;
        let r = caller.borrow();
        match record_miss(&r, delete_all) {
            Err(ExtXrecMiss::Filters) if kind == CallKind::Modify && caller_group_2_measured(&r) => Ok(()),
            other => other,
        }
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
        self.write_call_miss(kind, of_al, table, rec, false).ok()?;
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

    /// The xRec of a `Modify` of `rec`: the image a page left for it, else a copy of Rec; a `Modify(true)` statement of AL
    /// code (`statement`) without a page image opens a call with it ([`Self::write_call_xrec`]).
    pub(crate) fn modify_xrec(&mut self, rec: &Rec, statement: bool) -> (Rec, Option<WriteCallGuard>) {
        let page_image = self.pages.page_xrec.take();
        let of_al = page_image.is_none() && statement;
        let image = page_image.unwrap_or_else(|| rec.borrow().fields.to_vec());
        self.write_call_xrec(CallKind::Modify, of_al, rec, image)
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
        let call = Rc::new(WriteCall {
            handle: Rc::as_ptr(rec) as usize,
            rec: Rc::downgrade(rec),
            kind,
            written: Cell::new(false),
            depth: self.call_stack.len(),
            fields,
            xrecs: RefCell::new(Vec::new()),
            touched: Cell::new(false),
            after_own_insert: rec
                .borrow()
                .version_entry
                .0
                .as_ref()
                .is_some_and(|e| (e.source.how, e.via) == (VersionHow::OwnInsert, VersionVia::Own)),
            insert_delete,
            scope,
            own_trigger,
            own_trigger_running: Cell::new(false),
            cell_touched: Cell::new(false),
        });
        self.write_calls.borrow_mut().push(call.clone());
        WriteCallGuard {
            call,
            calls: self.write_calls.clone(),
        }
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
        let mut t = d;
        while t > call.depth
            && !self.routine_at(t).1.is_trigger
            && std::ptr::eq(self.call_stack[t - 1].instance, instance)
        {
            t -= 1;
        }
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
    ///   (`insert_delete_xrec.rs` `Session::subscriber_chain_measured`, which also asks that a subscriber calling it itself
    ///   reads before any write to Rec);
    /// - the subscriber's frame is the one the call raised (the first frame above it), and it subscribes to exactly one
    ///   event, the call's own;
    /// - a procedure between it and the call does not subscribe itself.
    ///
    /// Modify and Rename event subscribers keep main's answer.
    fn subscriber_of_call_at(&self, call: &WriteCall, object: usize, rc: &Rec, f: &Frame) -> bool {
        let Some(live) = &call.insert_delete else {
            return false;
        };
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
        subscriber && callers_plain && rec_by_var && self.subscriber_chain_measured(live, rc, t == d)
    }

    /// The xRec of a procedure of the table (`object`) called on `rc` from frame `f` while a call runs on it: a copy of the
    /// call's xRec, from a trigger of the call or a procedure it called unqualified, whose xRec the call handed out to every
    /// reader ([`Self::trigger_of_call_at`]; acts
    /// `Proc`, `TableProc`, `ProcCuNoSub`, `ProcCuSub`, XRecRecMethodsSTests.al header "No act on Rec changes the fields of
    /// xRec, in the same trigger, in later triggers or in procedures called on Rec"), or from the subscriber chain of an
    /// insert or delete ([`Self::subscriber_of_call_at`]). From a procedure of an extension that the extension's trigger of an
    /// insert or delete called, the copy is read under main's `xrec-insert-delete-call` ([`CopyPlace::ExtProcedure`]). A
    /// call from other code keeps main's answer.
    pub(super) fn write_call_proc_xrec(
        &self,
        object: usize,
        rc: &Rec,
        f: &Frame,
    ) -> Option<(Rc<WriteCall>, CopyPlace)> {
        let call = self.live_write_call(rc)?;
        let d = self.frames.len().checked_sub(1)?;
        if let Some(t) = self.trigger_of_call_at(&call, rc, d, Reader::ProcedureOrModify) {
            let place = self.copy_place(&call, rc, t, d, Reader::ProcedureOrModify);
            return Some((call, place));
        }
        self.subscriber_of_call_at(&call, object, rc, f)
            .then_some((call, CopyPlace::Subscriber))
    }

    /// Where frame `d` stands in a call on `rc` whose trigger runs in frame `t` ([`Self::trigger_of_call_at`]), for
    /// `reader`: the table's own trigger, or a table extension's trigger; there, for a procedure of an insert or delete
    /// called from it, [`CopyPlace::ExtProcedure`], and for a Validate on a table outside Microsoft's apps whose extensions,
    /// as many as [`APP_EXTENSION_COUNTS`], are all in its app, [`CopyPlace::TableAppExtTrigger`].
    fn copy_place(&self, call: &WriteCall, rc: &Rec, t: usize, d: usize, reader: Reader) -> CopyPlace {
        let objects = &self.engine.program.objects;
        let table = rc.borrow().table as usize;
        let Some(extensions) = (objects[table].table.as_ref())
            .map(|s| &s.extensions)
            .filter(|e| e.contains(&self.frames[t]))
        else {
            return CopyPlace::OwnTrigger;
        };
        let in_table_app = |e: &usize| objects[*e].app == objects[table].app;
        match reader {
            Reader::ProcedureOrModify if call.insert_delete.is_some() && d > t => CopyPlace::ExtProcedure,
            Reader::Validate
                if call.on_app_table()
                    && APP_EXTENSION_COUNTS.contains(&extensions.len())
                    && extensions.iter().all(in_table_app) =>
            {
                CopyPlace::TableAppExtTrigger
            }
            _ => CopyPlace::ExtTrigger,
        }
    }

    /// The xRec of the OnValidate of a Validate on `rec` in a trigger of a call running on it, or in a procedure it called
    /// unqualified ([`Self::call_of_running_trigger`]), newer than every Validate running on it (`Session::validate_sites`): a copy of the
    /// call's xRec (XRecRecMethodsSTests.al header "The OnValidate of a Validate inside these triggers sees the same outer
    /// xRec"). A Validate in other code keeps main's answer.
    pub(crate) fn write_call_validate_xrec(&self, rec: &Rec) -> Option<Rec> {
        let (call, t) = self.call_of_running_trigger(rec)?;
        let handle = Rc::as_ptr(rec) as usize;
        if (self.validate_sites.iter()).any(|v| v.handle == handle && v.depth >= call.depth) {
            return None;
        }
        let d = self.frames.len().checked_sub(1)?;
        let place = self.copy_place(&call, rec, t, d, Reader::Validate);
        Some(call.xrec(rec, place))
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

    /// Notes record method `method` on `rec` (`None`: a whole record or another record's filters written into it) to the calls
    /// running on it: one outside [`MEASURED_ACTS`] ends their measured shape ([`WriteCall::touched`]); their xRecs' view
    /// keeps following Rec. In the table's own trigger of a call that handed its xRec out to the Validate only, one of the
    /// cell's record methods ([`CellActs`]: by Microsoft's code, or by the cell's subscriber) waits for the trigger's
    /// return ([`WriteCall::cell_touched`]).
    pub(crate) fn note_write_call_touch(&self, method: Option<RecordOp>, rec: &Rec) {
        if self.write_calls.borrow().is_empty() || measured_act(method) {
            return;
        }
        let handle = Rc::as_ptr(rec) as usize;
        for call in self.write_calls.borrow().iter().filter(|c| c.handle == handle) {
            let cell_act = match (call.own_trigger, method) {
                (XrecReaders::ValidateOnly(acts), Some(m)) if call.own_trigger_running.get() => {
                    self.cell_act(call.depth, acts, m, rec)
                }
                _ => false,
            };
            if cell_act {
                call.cell_touched.set(true);
            } else {
                call.touched.set(true);
            }
        }
    }

    /// Whether `m` on `rec` runs as the cell ran it ([`CellActs`]), in a call at `depth`: by Microsoft's code, every frame
    /// from the call up running an object of a Microsoft app; or in the newest frame, a subscriber outside Microsoft's apps
    /// that subscribes to the cell's event of `rec`'s table only, its body the cell's ([`CellSubscriber`]), every frame
    /// between the call and it Microsoft's.
    fn cell_act(&self, depth: usize, acts: CellActs, m: RecordOp, rec: &Rec) -> bool {
        let objects = &self.engine.program.objects;
        let microsoft = |range: std::ops::Range<usize>| {
            !range.is_empty() && (self.frames[range].iter()).all(|&o| self.of_microsoft_app(objects[o].app))
        };
        let top = self.frames.len();
        if acts.microsoft.contains(&m) && microsoft(depth..top) {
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
        s.methods.contains(&m)
            && microsoft(depth..d)
            && !self.of_microsoft_app(objects[object].app)
            && self.call_stack[d - 1].event
            && subscribes
            && pinned()
    }

    /// A `Modify` of `rec` (table `t`) in a trigger of a running `Insert` of it that runs before the insert's write, on a
    /// normal table: "You cannot change the value of the SystemId field." with code `19@1438`, also under `if ... then`
    /// (XRecRecMethodsSTests.al:768-793 `S_Ins_E1I_Modify`, `S_Ins_E1I_ModifyTrue`; the header: OnBeforeInsert, OnInsert and the
    /// table's OnInsert; `Modify(true)` raises it after its OnBeforeModify, the table's OnModify and the extension's
    /// OnModify). On a temporary table it raises nothing (the header). Only in the shape the cells measure: Rec held the
    /// version of its own Insert at the call (the cells insert from the variable that inserted row 'OLD' and then ran
    /// `Init`, XRecRecMethodsSTests.al:43-66), and the `Modify` statement stands in one of the call's triggers itself
    /// ([`Self::trigger_of_call_at`] at the newest frame). Every other source of the buffer (a `Get`, an own `Modify` or
    /// `Rename`, a fresh record: corpus PR 1829 XRecMsTablesTests.al:1239-1262 `Own_Modify_Insert`, `DB:RecordNotFound`) and
    /// every other frame (a subscriber, a procedure) keeps main's answer.
    pub(crate) fn modify_before_insert_write(&mut self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        let handle = Rc::as_ptr(rec) as usize;
        let d = self.frames.len().checked_sub(1);
        let raises = (self.write_calls.borrow().iter()).any(|c| {
            c.handle == handle
                && c.kind == CallKind::Insert
                && !c.written.get()
                && !c.touched.get()
                && c.after_own_insert
                && d.is_some_and(|d| self.trigger_of_call_at(c, rec, d, Reader::ProcedureOrModify) == Some(d))
        });
        if !raises || rec.borrow().temporary {
            return Ok(());
        }
        assume(Assumption::XrecCopyAtCall);
        let br = crate::records::BR;
        let fields = rec.borrow().fields.clone();
        Err(Signal::Error(Box::new(AlError {
            message: format!(
                "You cannot change the value of the SystemId field.{br}{br}Table: {}{br}{br}Identification fields and values:{br}{}",
                self.caption(t),
                self.identification(t, &fields)?
            ),
            code: "19@1438".into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }
}

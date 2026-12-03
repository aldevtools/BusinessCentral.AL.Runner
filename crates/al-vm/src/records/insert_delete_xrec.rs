//! xRec of an `Insert(true)`, `Delete(true)` or `DeleteAll(true)` statement on a table with table extensions, in the
//! shapes corpus PRs 1794, 1812 (with its base 1802) and 1829 (its facts: `insert_delete_cells.rs`) measure (assumption
//! `xrec-insert-delete-call`,
//! table-objects/extensions/xrec-insert-delete/, not yet pinned): in the table's `OnInsert` or `OnDelete`, in every extension's
//! `OnBefore...`, `On...` and `OnAfter...` trigger, and in a procedure of the table those call, xRec holds the record as it was
//! at the call (the caller's buffer, not the stored row; `SystemId` as `insert_xrec` gives it; per row of a `DeleteAll`, the row
//! with the caller's filters) with Rec's filters, marks and key. A write of an `OnBefore...` trigger or event subscriber to Rec
//! does not reach it (XRecInsDelTests.al:694, :1217; XRecInsDelTwoTests.al:199; XRecPartialDepTests.al `*_SubscriberWrites`).
//!
//! The call shape is one allowlist predicate (`Session::insert_delete_call`), every fact by equality: among them, the table and
//! each extension sit in apps as in a measured cell (`Session::placement_miss`: extensions in the app under test or in
//! dependency apps outside Microsoft's other than the table's, declaring any of the six insert and delete triggers or none,
//! or the placement of `same_dep_cell.rs`, an extension in the table's own dependency app, XRecSameDepTests.al),
//! the record had no `Record.Copy` into it, and the call stands in a test method or procedures without attributes it called
//! (no handler), or in another table's insert or delete trigger or an integration event subscriber called from there
//! (`Session::call_site_miss`). Every other shape keeps main's xRec: the blank marked xRec of `ext_trigger_xrec.rs` in
//! the extension's triggers (its mark names the first fact that does not hold, `ExtXrecMiss`), and the table's own xRec of
//! the insert or delete arm (with the rule of corpus PR 1611 there,
//! `Session::xrec_after_ext_before`); on a Microsoft table the table's own trigger always keeps it.
//!
//! In an extension's trigger the xRec carries [`XREC_OF_INSERT_DELETE_CALL`]: its fields and `Format` read, and only the record
//! methods the probe runs on it (`GetFilters`, `MarkedOnly`, `CurrentKey`, `Count`, `Get`, `xRec := Rec`, :240-306) run; a field
//! write, a copy from it and every other method refuse (`records.rs` `served_xrec_op`). The table's own trigger gets an unmarked
//! xRec, as on main. A trigger's xRec is measured only while no record method but `SetRange`, `SetCurrentKey`, `GetFilters`,
//! `MarkedOnly`, `CurrentKey` and `Count` ran on Rec since the call (`ext_trigger_xrec.rs` `note_ext_before_touch`), Rec's view
//! is the view at the call, and no earlier trigger changed the xRec it got ([`LiveCall::changed`]).
//!
//! A procedure of the table called on Rec (`running_call_xrec.rs`): from a local procedure of the extension that the extension's
//! trigger called (`LogTrigger` -> `ReadXRec`, XRecInsDelObjects.al:103-110) it shares the trigger's xRec; from a procedure of an
//! `OnBefore/OnAfter Insert/DeleteEvent` subscriber's codeunit that the subscriber called with Rec (`RowLog` -> `Rec.ReadXRec()`,
//! XRecInsDelObjects.al:552-562), or from the subscriber itself on its `var Rec` (`Rec.ReadXRec()`, XRecMsMultiAppsObjects.al
//! `S4BI`), it gets the fields at the call ([`Session::insert_delete_proc_xrec`]).
//!
//! An unmarked served xRec flags the test only where its code can read what differs from main's xRec ([`OwnXrecUses`]): the
//! table trigger's xRec when its fields differ, or its view differs and the trigger can read the view; the subscriber
//! procedure's xRec when a procedure of the table names xRec.
//!
//! Entry points: `Session::insert_delete_call`, `Session::run_insert_delete_ext_trigger`,
//! `Session::run_insert_delete_table_trigger`, `Session::insert_delete_proc_xrec`.

use super::ext_trigger_xrec::{AtCall, ExtBeforeWatch, ExtXrecMiss, WatchedBy};
use super::insert_delete_cells::{CellReads, ExtLayout, layout_measured};
use super::nested_validate::ProcXrec;
use super::xrec_operation::{OwnTriggerWrite, XREC_AFTER_OWN_TRIGGER_WRITE};
use crate::ext_validate_order::MEASURED_CROSS_APP_TRIGGERS;
use crate::records::{Rec, XrecView};
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::{Cell, RefCell};
use std::rc::Rc;

/// The `RecordState::unpinned_buffer` reason of xRec in a table extension's insert or delete trigger of a measured call.
pub(crate) const XREC_OF_INSERT_DELETE_CALL: &str = "xRec in a table extension's insert or delete trigger: only its fields, Format, GetFilters, MarkedOnly, CurrentKey, Count, Get and an assignment of Rec into it are measured";

/// The Microsoft tables whose extensions' insert and delete triggers the probes measure, by id and publisher "Microsoft" (main's
/// match; that a table of these ids in another Microsoft-published app also matches is runner issue 10027): Customer
/// (18), Payment Terms (3) and Payment Method (289) (corpus PR 1812, XRecPartialMsTests.al), Standard Text (7), Warehouse
/// Class (7304) and Special Equipment (7305) (corpus PR 1802, XRecMsMultiCustTests.al and XRecMsMultiAppsTests.al). The
/// list names the measured tables only: every table gave the caller's record, whatever its own `OnInsert` and `OnDelete`
/// do to Rec, but no cell measures another table's body. The tables of corpus PR 1829 are in `insert_delete_cells.rs`
/// (`MEASURED_1829_TABLES`), matched by Base Application's app id.
const MEASURED_MICROSOFT_TABLES: [u32; 6] = [18, 3, 289, 7, 7304, 7305];

/// The measured calls still running (`Session::insert_delete_calls`), newest last. A [`CallXRec`] removes its own entry when
/// it is dropped.
pub(crate) type InsertDeleteCalls = Rc<RefCell<Vec<Rc<LiveCall>>>>;

/// The statement a measured call runs.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum CallKind {
    Insert,
    Delete,
}

impl CallKind {
    /// The table events the call raises (lower case), whose subscribers XRecInsDelObjects.al:504-526 measures.
    fn events(self) -> [&'static str; 2] {
        match self {
            CallKind::Insert => ["onbeforeinsertevent", "onafterinsertevent"],
            CallKind::Delete => ["onbeforedeleteevent", "onafterdeleteevent"],
        }
    }
}

/// One measured call: Rec at the call, and what may end the measured shape.
pub(crate) struct LiveCall {
    kind: CallKind,
    /// One `Insert` or `Delete` statement (no row of a `DeleteAll`): `xrec_operation.rs` reads it.
    statement: bool,
    /// The record handle the call runs on.
    handle: usize,
    table: usize,
    /// Rec's fields at the call (for an insert, with the SystemId `insert_xrec` gives xRec).
    fields: Vec<Value>,
    /// Rec's view at the call.
    view: XrecView,
    /// xRec's view at the call: Rec's, or for a row of a `DeleteAll` the caller's filters (XRecPartialDepTests.al `DepBI_DeleteAll_True`).
    xview: XrecView,
    /// The filters xRec gets: Rec's, or for a row of a `DeleteAll` the caller's.
    xfilters: Vec<FieldFilter>,
    /// The table is not Microsoft's: its own `OnInsert`/`OnDelete` and its procedures are measured (Microsoft's are not,
    /// XRecPartialMsTests.al header "Not measured").
    own_table: bool,
    /// `Session::call_stack` length at the call: the frames of the subscribers and triggers the call runs start there.
    depth: usize,
    /// A record method other than the measured ones ran on Rec since the call (`ext_trigger_xrec.rs` `note_ext_before_touch`).
    touched: Rc<Cell<bool>>,
    /// A trigger changed the xRec it got (fields or view): which xRec a later trigger sees is not measured.
    changed: Cell<bool>,
    /// The fields the table's own trigger left in its xRec, in the shape of `xrec_operation.rs` clause (3): the extension
    /// triggers after it get them while no extension trigger changed them.
    own_write: RefCell<Option<Vec<Value>>>,
    /// Some code of the table or of its extensions names xRec (`table_code_names_xrec`): only then can a served xRec be read.
    xrec_named: bool,
}

impl LiveCall {
    /// Records that the call serves an unmarked xRec that may differ from main's: a test that can read it passes flagged
    /// (`xrec-insert-delete-call`). A marked xRec flags on its reads instead ([`served_xrec_read`]).
    fn serve(&self) {
        if self.xrec_named {
            assume(Assumption::XRecInsertDeleteCall);
        }
    }

    /// A new xRec of the call for `rec`: the fields and xRec's filters at the call, Rec's other state.
    fn xrec(&self, rec: &Rec) -> Rec {
        let x = Session::xrec_handle(rec, self.fields.clone());
        x.borrow_mut().filters = self.xfilters.clone();
        x
    }
}

/// What runs a table's own `OnInsert` or `OnDelete` (`Session::run_insert_delete_table_trigger`): the measured call, if any,
/// and whether a single `Insert(true)` or `Delete(true)` statement of AL code on a Record variable runs it (no row of a
/// `DeleteAll`).
pub(crate) struct ByStatement<'a> {
    call: Option<&'a CallXRec>,
    statement: bool,
}

impl<'a> ByStatement<'a> {
    pub(crate) fn of(call: Option<&'a CallXRec>, statement: bool) -> Self {
        Self { call, statement }
    }
}

/// A measured call while it runs; its [`LiveCall`] leaves the session's lists when this is dropped.
pub(crate) struct CallXRec {
    live: Rc<LiveCall>,
    calls: InsertDeleteCalls,
    watch: ExtBeforeWatch,
}

impl CallXRec {
    /// Switches the call's watch (`ext_trigger_xrec.rs` `note_ext_before_touch`) to the table's own trigger (`on`) and back: the
    /// record methods of `insert_delete_cells.rs` `CellReads::measured` that trigger runs on Rec leave the call measured.
    fn watch_own_trigger(&self, on: bool) {
        for (_, touched, by) in self.watch.borrow_mut().iter_mut() {
            if let WatchedBy::InsertDeleteCall(cell) = by
                && Rc::ptr_eq(touched, &self.live.touched)
            {
                cell.own_trigger = on;
            }
        }
    }
}

impl Drop for CallXRec {
    fn drop(&mut self) {
        self.calls.borrow_mut().retain(|c| !Rc::ptr_eq(c, &self.live));
        self.watch
            .borrow_mut()
            .retain(|(_, t, _)| !Rc::ptr_eq(t, &self.live.touched));
    }
}

/// A field read, `Format` or a measured method of an xRec marked [`XREC_OF_INSERT_DELETE_CALL`] (`records.rs`
/// `buffer_read_refused`, `Session::insert_delete_xrec_op`): the test reads the served xRec, so it passes flagged.
pub(crate) fn served_xrec_read() {
    assume(Assumption::XRecInsertDeleteCall);
}

/// How the routines of a table (not of its extensions) name its xRec: the reads a served xRec whose fields are main's can see.
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct OwnXrecUses {
    /// A procedure of the table that is no trigger names xRec: a table procedure called on Rec can read the xRec it runs with
    /// (an unqualified call shares it). When none does, the xRec of [`Session::insert_delete_proc_xrec`] is never read.
    procedures: bool,
    /// The table's `OnInsert` or `OnDelete` names xRec other than in a field read (`xRec."Field"`), or a procedure names it:
    /// that trigger can read xRec's view (its filters, key, marks), not only its fields.
    view: bool,
}

/// [`OwnXrecUses`] of table object `table`, by the one scan of a routine for xRec (`pages/validate_xrec.rs`
/// `expr_names_xrec`).
fn own_xrec_uses(program: &al_ir::Program, table: usize) -> OwnXrecUses {
    use al_ir::{Expr, Place};
    let o = &program.objects[table];
    let slot = o.xrec_slot;
    let mut uses = OwnXrecUses::default();
    for r in &o.routines {
        let insert_delete = r.is_trigger
            && r.field.is_none()
            && (r.name.eq_ignore_ascii_case("OnInsert") || r.name.eq_ignore_ascii_case("OnDelete"));
        if r.is_trigger && !insert_delete {
            continue;
        }
        al_ir::types::for_each_expr_post(r.body.stmts(), &mut |x| {
            if crate::pages::validate_xrec::expr_names_xrec(x, slot, None) {
                let field_read =
                    matches!(x, Expr::Load(Place::Field(p, _)) if matches!(**p, Place::Global(g) if Some(g) == slot));
                uses.procedures |= !r.is_trigger;
                uses.view |= !field_read;
            }
        });
    }
    uses.view |= uses.procedures;
    uses
}

/// Whether record `x` holds exactly `fields` (`Value::identical`, so a Blob compares too) and `view`.
fn holds(x: &RecordState, fields: &[Value], view: &XrecView) -> bool {
    fields_identical(&x.fields, fields) && XrecView::of(x).same(view)
}

/// Whether `a` and `b` hold the same values (`Value::identical`, so a Blob compares too).
fn fields_identical(a: &[Value], b: &[Value]) -> bool {
    a.len() == b.len() && a.iter().zip(b).all(|(a, b)| a.identical(b))
}

/// The filters the probe sets before the call, in filter group 0: `SetRange` with both ends (XRecInsDelTests.al:240, :788,
/// :810, :1012); before a `DeleteAll` (`delete_all`) also the `SetFilter` forms of its cells: a range `1..2`
/// (XRecPartialDepTests.al `DepBI_DeleteAll_True`), `A|B` of two values (XRecPartialMsTests.al `Cust_DeleteAll_True`) and a
/// wildcard `XRM*` or `B*` (XRecMsMultiAppsTests.al `StdText_DeleteAll_True_SetFilter`, XRecMsMultiThreeTests.al
/// `DeleteAll_True_ThreeExt_SetFilter_Filters`).
pub(super) fn filters_as_measured(r: &RecordState, delete_all: bool) -> bool {
    let form = |e: &FilterExpr| match e {
        FilterExpr::Range(Some(_), Some(_)) => true,
        FilterExpr::Like(_, false) => delete_all,
        FilterExpr::Or(v) => delete_all && v.len() == 2 && v.iter().all(|e| matches!(e, FilterExpr::Eq(_))),
        _ => false,
    };
    r.filter_group == 0 && r.filters.iter().all(|f| f.group == 0 && form(&f.expr))
}

/// The record facts of the measured calls: no mark, fields of its own (no `:=`, `TransferFields`, `RecordRef.SetTable`,
/// `Page.GetRecord`, `Page.SetSelectionFilter` and no `Copy` into it since the last `Clear`), no
/// `SetLoadFields`, the session company (also after `ChangeCompany(CompanyName())`, :765, :1079), normal or temporary (:329,
/// :740, :1100), marks only with `MarkedOnly` (:856, :1055), a declared key (:881) in ascending order.
pub(super) fn record_as_measured(r: &RecordState, delete_all: bool) -> bool {
    record_miss(r, delete_all).is_ok()
}

/// [`record_as_measured`], with the first fact that does not hold.
fn record_miss(r: &RecordState, delete_all: bool) -> Result<(), ExtXrecMiss> {
    let facts = [
        (r.unpinned_buffer.is_none(), ExtXrecMiss::RecordMarked),
        (!r.fields_from_other, ExtXrecMiss::FieldsFromOther),
        (!r.copied_in, ExtXrecMiss::CopiedIn),
        (r.load.request.is_none() && !r.load.partial, ExtXrecMiss::LoadFields),
        (r.company.is_none(), ExtXrecMiss::OtherCompany),
        (r.marks.is_empty() == !r.marked_only, ExtXrecMiss::Marks),
        (
            r.adhoc.is_none() && r.ascending && r.field_descending == 0,
            ExtXrecMiss::KeyOrder,
        ),
        (filters_as_measured(r, delete_all), ExtXrecMiss::Filters),
    ];
    first_miss(facts)
}

/// The miss of the first fact of `facts` that does not hold.
fn first_miss<const N: usize>(facts: [(bool, ExtXrecMiss); N]) -> Result<(), ExtXrecMiss> {
    facts
        .into_iter()
        .find(|(holds, _)| !holds)
        .map_or(Ok(()), |(_, miss)| Err(miss))
}

impl Session {
    /// The measured call of statement `kind` on `rec` (table `t`), taken before the `OnBefore...Event` subscribers run, or the
    /// first fact of its shape that does not hold (main's xRec everywhere; the extensions' triggers get it as their mark).
    /// `Insert(true)` and `Delete(true)` (:69, :513) as `Insert(false)` and `Delete(false)`, which run
    /// no trigger but the events, where a subscriber's `Rec.ReadXRec()` reads Rec at the call too (XRecInsDelTwoTests.al:179,
    /// :482). `of_al`: the statement of AL code on a Record variable (not RecordRef, a page, a report or an XmlPort);
    /// `delete_all`: the record of such a `DeleteAll` whose row `rec` is (per row xRec is the row as read with the caller's
    /// filters and key, XRecPartialDepTests.al `DepBI_DeleteAll_True`). xRec gets Rec's fields as they are now (for an insert,
    /// before `assign_system_id`).
    pub(crate) fn insert_delete_call(
        &mut self,
        t: &TableDef,
        kind: CallKind,
        of_al: bool,
        rec: &Rec,
        delete_all: Option<&Rec>,
    ) -> Result<CallXRec, ExtXrecMiss> {
        let table = t.object as usize;
        let caller = delete_all.unwrap_or(rec);
        if !of_al {
            return Err(ExtXrecMiss::NotAlStatement);
        }
        self.placement_miss(t)?;
        if self.tx.try_depth != 0 {
            return Err(ExtXrecMiss::InTryFunction);
        }
        self.call_site_miss(kind, table)?;
        record_miss(&caller.borrow(), delete_all.is_some())?;
        let xrec_named = self.table_code_names_xrec(table);
        let touched = Rc::new(Cell::new(false));
        let handle = Rc::as_ptr(rec) as usize;
        let cell = CellReads {
            kind,
            of_1829: self.of_1829(table),
            own_trigger: false,
        };
        self.ext_before_watch
            .borrow_mut()
            .push((handle, touched.clone(), WatchedBy::InsertDeleteCall(cell)));
        let xfilters = caller.borrow().filters.clone();
        let xview = {
            let mut x = rec.borrow().clone();
            x.filters = xfilters.clone();
            XrecView::of(&x)
        };
        let live = Rc::new(LiveCall {
            kind,
            statement: delete_all.is_none(),
            handle,
            table,
            fields: rec.borrow().fields.to_vec(),
            view: XrecView::of(&rec.borrow()),
            xview,
            xfilters,
            own_table: !self.of_microsoft_app(self.engine.program.objects[table].app),
            depth: self.call_stack.len(),
            touched,
            changed: Cell::new(false),
            own_write: RefCell::new(None),
            xrec_named,
        });
        self.insert_delete_calls.borrow_mut().push(live.clone());
        Ok(CallXRec {
            live,
            calls: self.insert_delete_calls.clone(),
            watch: self.ext_before_watch.clone(),
        })
    }

    /// The table and its extensions are placed as in a measured cell: the table in a known app, outside Microsoft's apps
    /// (XApp A or the app under test: XRecInsDelObjects.al, XRecPartialObjects.al, XrwXaObjects.al) or one of
    /// [`MEASURED_MICROSOFT_TABLES`] and `insert_delete_cells.rs` `MEASURED_1829_TABLES`; its extensions (on the latter tables
    /// apart from the ones the table's own app ships) in a layout of `insert_delete_cells.rs` `layout_measured`, each in the app
    /// under test (XRecInsDelObjects.al 76381 and 76384, `LT XRW M *`, `LT XRM Three`) or in a known dependency app outside
    /// Microsoft's that is not the table's app (XApp B, C and D, XRecPartialDepTests.al; XApp A, which holds the tables,
    /// declares no extension), or the placement of a table and an extension in one dependency app (`Session::same_dep_cell`,
    /// XRecSameDepTests.al). Each extension may declare any of the six insert and delete triggers or none
    /// (XRecPartialDepTests.al header: one, none, some or all six give the same xRec). Else the first of the table, the
    /// extensions' apps and the layout that is not measured.
    fn placement_miss(&self, t: &TableDef) -> Result<(), ExtXrecMiss> {
        let table = t.object as usize;
        let objects = &self.engine.program.objects;
        let app_info = |app: u32| self.engine.program.apps.get(app as usize);
        let under_test = |app: u32| app_info(app).is_some_and(|a| !a.dependency);
        let o = &objects[table];
        let microsoft = self.of_microsoft_app(o.app);
        let of_1829 = self.of_1829(table);
        let table_measured = (app_info(o.app).is_some() && !microsoft)
            || of_1829
            || (microsoft && o.id.is_some_and(|id| MEASURED_MICROSOFT_TABLES.contains(&id)));
        let ext_measured = |e: usize| {
            let app = objects[e].app;
            let other_dependency =
                app_info(app).is_some_and(|a| a.dependency) && !self.of_microsoft_app(app) && app != o.app;
            under_test(app) || other_dependency
        };
        let exts = o.table.as_ref().map_or(&[][..], |s| &s.extensions[..]);
        let mut layout = ExtLayout::default();
        let mut placed = true;
        for &e in exts {
            let app = objects[e].app;
            if of_1829 && app == o.app {
                // The table's own app's extensions (Base Application's "Mfg. Location", "Asm. Item", ...): every 1829 cell
                // on that table ran with them.
                continue;
            }
            placed &= ext_measured(e);
            layout.add(app);
        }
        if of_1829 {
            for name in MEASURED_CROSS_APP_TRIGGERS {
                for (e, _) in self.ext_triggers(t, name) {
                    let app = objects[e].app;
                    if app != o.app {
                        layout.declares(app, name);
                    }
                }
            }
        }
        // Whether the layout is measured rests on an implied dependency where it differs without them (`app_graph.rs`).
        let layout_measured = || {
            (self.engine.events.apps).answer(|graph| {
                layout_measured(&layout, of_1829, |a, b| graph.depends_directly(a as usize, b as usize))
            })
        };
        let miss = if !table_measured {
            Some(ExtXrecMiss::TableNotMeasured)
        } else if !placed {
            Some(ExtXrecMiss::ExtensionApp)
        } else if !layout_measured() {
            Some(ExtXrecMiss::ExtensionLayout)
        } else {
            None
        };
        match miss {
            Some(miss) if !self.same_dep_cell(table) => Err(miss),
            _ => Ok(()),
        }
    }

    /// The call runs in a `[Test]` method or in procedures it called: from the newest `[Test]` method frame up, every frame runs a
    /// procedure that is neither a trigger nor an event subscriber and declares no attribute (no handler the platform calls),
    /// and none is an event publisher's frame (the probe's statements stand in test methods and their callees, which declare
    /// none; the test runner's frames below the test method are not the call's). An insert or delete started from a trigger,
    /// a subscriber or a handler is not measured.
    pub(super) fn no_trigger_frame(&self) -> bool {
        self.plain_frames_below(self.frames.len())
    }

    /// [`Self::no_trigger_frame`] for the frames below `end`: the call stands in the routine of frame `end`, which a `[Test]`
    /// method or a procedure it called called.
    pub(super) fn plain_frames_below(&self, end: usize) -> bool {
        self.plain_frames_miss(end).is_ok()
    }

    /// [`Self::plain_frames_below`], with the first fact that does not hold: of the first frame from the test method up.
    pub(super) fn plain_frames_miss(&self, end: usize) -> Result<(), ExtXrecMiss> {
        let objects = &self.engine.program.objects;
        let Some(test) = (0..end)
            .rev()
            .find(|&i| !self.call_stack[i].event && self.is_test_method(self.frames[i], self.call_stack[i].routine))
        else {
            return Err(ExtXrecMiss::NoTestMethod);
        };
        (test..end).try_for_each(|i| {
            let (o, f) = (self.frames[i], &self.call_stack[i]);
            let routine = &objects[o].routines[f.routine];
            first_miss([
                (!f.event, ExtXrecMiss::EventFrame),
                (!routine.is_trigger, ExtXrecMiss::TriggerFrame),
                (i == test || routine.attributes.is_empty(), ExtXrecMiss::AttributeFrame),
                (
                    self.engine.events.subscriptions_of(o, f.routine).is_empty(),
                    ExtXrecMiss::EventFrame,
                ),
            ])
        })
    }

    /// Whether the call is still in its measured shape: no unmeasured method ran on Rec, its view is the view at the call, and no
    /// trigger changed its xRec.
    fn call_measured_now(live: &LiveCall, rec: &Rec) -> bool {
        Self::call_miss_now(live, rec).is_ok()
    }

    /// [`Self::call_measured_now`], with the first fact that does not hold.
    fn call_miss_now(live: &LiveCall, rec: &Rec) -> Result<(), ExtXrecMiss> {
        first_miss([
            (!live.touched.get(), ExtXrecMiss::RecTouched),
            (!live.changed.get(), ExtXrecMiss::XrecChanged),
            (XrecView::of(&rec.borrow()).same(&live.view), ExtXrecMiss::ViewChanged),
        ])
    }

    /// The xRec of the table's own `OnInsert` or `OnDelete`. In a measured call on a table outside Microsoft's apps: the fields
    /// at the call, xRec's view at the call, unmarked (XRecInsDelTests.al:69 `T.OnInsert`, :694, :1217, :573; XRecPartialDepTests.al
    /// `T.I`, `T.D`); the call flags unless the served xRec has the fields of `main`, the xRec main gives the trigger unflagged,
    /// and its view too where the trigger can read the view ([`OwnXrecUses`]`::view`; a row of a `DeleteAll` differs from main's
    /// in its filters only). It always flags where part (2) of the assumption, `at_call`, would answer. Else part (2)
    /// (`xrec_after_ext_before`) where it answers, else `main` (also on a Microsoft table, whose own trigger is not measured).
    fn insert_delete_table_xrec(
        &self,
        call: Option<&CallXRec>,
        at_call: Option<AtCall>,
        rec: &Rec,
        main: Option<Rec>,
    ) -> Option<Rec> {
        let measured = |live: &&Rc<LiveCall>| live.own_table && Self::call_measured_now(live, rec);
        if let Some(live) = call.map(|c| &c.live).filter(measured) {
            let view_read = self.own_xrec_uses(live.table).view;
            let as_main = main.as_ref().is_some_and(|m| {
                let m = m.borrow();
                fields_identical(&m.fields, &live.fields) && (XrecView::of(&m).same(&live.xview) || !view_read)
            });
            if at_call.is_some() || !as_main {
                live.serve();
            }
            return Some(live.xrec(rec));
        }
        at_call.map(|at| Self::xrec_after_ext_before(at, rec)).or(main)
    }

    /// Runs the table extension trigger `name` of every extension of `t`: in a measured call each gets its own xRec of the call
    /// (marked [`XREC_OF_INSERT_DELETE_CALL`]), in the order of XRecInsDelTwoTests.al:55-154; else main's
    /// (`Session::run_ext_trigger_unmeasured_xrec`).
    pub(crate) fn run_insert_delete_ext_trigger(
        &mut self,
        t: &TableDef,
        name: &str,
        rec: &Rec,
        call: Result<&CallXRec, &ExtXrecMiss>,
    ) -> Result<(), Signal> {
        let call = match call {
            Ok(call) => call,
            Err(miss) => return self.run_ext_trigger_unmeasured_xrec(t, name, rec, *miss),
        };
        let live = &call.live;
        for (o, r) in self.ext_triggers_in_order(t, name) {
            let miss = Self::call_miss_now(live, rec);
            let measured = miss.is_ok();
            let written = (!measured).then(|| Self::own_write_now(live, rec)).flatten();
            let x = match (measured, &written) {
                (true, _) => live.xrec(rec),
                (false, Some(fields)) => {
                    let x = Self::xrec_handle(rec, fields.clone());
                    x.borrow_mut().filters = live.xfilters.clone();
                    x
                }
                (false, None) => Self::xrec_handle(rec, self.initial_fields(t.object as usize).to_vec()),
            };
            x.borrow_mut().unpinned_buffer = Some(match (miss, &written) {
                (Ok(()), _) => XREC_OF_INSERT_DELETE_CALL,
                (Err(_), Some(_)) => XREC_AFTER_OWN_TRIGGER_WRITE,
                (Err(m), None) => m.mark(),
            });
            if measured && !live.statement {
                self.xrec_operation.note_delete_all_row_xrec();
            }
            self.ext_xrec_triggers += 1;
            let ran = self.run_trigger(o, r, rec, Some(&x));
            self.ext_xrec_triggers -= 1;
            ran?;
            if measured && !Self::xrec_as_given(live, &x) {
                live.changed.set(true);
            }
            if let Some(fields) = &written
                && !holds(&x.borrow(), fields, &live.xview)
            {
                live.own_write.replace(None);
            }
        }
        Ok(())
    }

    /// Whether a table extension trigger runs now whose xRec is the write of `xrec_operation.rs` clause (3) with exactly
    /// `fields`: a Variant copy of that xRec read now reads the values that trigger's xRec has.
    pub(super) fn own_write_running(&self, fields: &[Value]) -> bool {
        self.ext_xrec_triggers > 0
            && self.insert_delete_calls.borrow().iter().any(|c| {
                c.own_write
                    .borrow()
                    .as_deref()
                    .is_some_and(|w| fields_identical(w, fields))
            })
    }

    /// The fields of `xrec_operation.rs` clause (3) an extension trigger of `live` gets now: what the table's own trigger left
    /// in its xRec, while no unmeasured method ran on Rec and Rec's view is the view at the call.
    fn own_write_now(live: &LiveCall, rec: &Rec) -> Option<Vec<Value>> {
        let view_kept = !live.touched.get() && XrecView::of(&rec.borrow()).same(&live.view);
        view_kept.then(|| live.own_write.borrow().clone()).flatten()
    }

    /// A record method on an xRec marked [`XREC_OF_INSERT_DELETE_CALL`] (`records.rs` `unpinned_buffer_op`): the reads the probe
    /// runs on it in code of a table extension (`GetFilters`, `MarkedOnly` and `CurrentKey` :240, :856, :881; `Count` :262; `Get`
    /// :284, all in `LogTrigger`, XRecInsDelObjects.al:112-137) and the table's metadata (`metadata`: they read neither its
    /// buffer nor its view, as on main) run with the mark kept; every other refuses, and so do those reads in other code (a
    /// table procedure that shares the xRec reads only its fields there, :110).
    pub(super) fn insert_delete_xrec_op(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &mut [Value],
        metadata: bool,
    ) -> Result<Value, Signal> {
        let table = rec.borrow().table as usize;
        let in_extension = self.frames.last().is_some_and(|o| {
            let objects = &self.engine.program.objects;
            objects[table].table.as_ref().is_some_and(|s| s.extensions.contains(o))
        });
        let measured = match method {
            RecordOp::GetFilters | RecordOp::MarkedOnly | RecordOp::CurrentKey | RecordOp::Count => {
                in_extension && args.is_empty()
            }
            RecordOp::Get => in_extension,
            _ => metadata,
        };
        if !measured {
            return Err(Signal::unsupported(format!(
                "Record.{}(): {XREC_OF_INSERT_DELETE_CALL}",
                method.name()
            )));
        }
        if !metadata {
            served_xrec_read();
        }
        self.record_op_unflagged(method, rec, args)
    }

    /// Whether `rc`'s fields below the system fields (ids from 2,000,000,000: SystemId and the audit fields, which the insert
    /// sets) hold the values at the call.
    fn user_fields_as_at_call(&self, live: &LiveCall, rc: &Rec) -> bool {
        let Some(def) = self.engine.program.objects[live.table]
            .id
            .and_then(|id| self.table_def(id))
        else {
            return false;
        };
        let r = rc.borrow();
        def.fields.iter().enumerate().all(|(i, f)| {
            f.id >= 2_000_000_000
                || matches!((r.fields.get(i), live.fields.get(i)), (Some(a), Some(b)) if a.identical(b))
        })
    }

    /// [`own_xrec_uses`] of table object `table`, worked out once per table.
    fn own_xrec_uses(&self, table: usize) -> OwnXrecUses {
        let program = &self.engine.program;
        *self.engine.table_facts[table]
            .own_xrec_uses
            .get_or_init(|| own_xrec_uses(program, table))
    }

    /// Whether xRec `x` holds exactly the fields and xRec's view of the call.
    fn xrec_as_given(live: &LiveCall, x: &Rec) -> bool {
        holds(&x.borrow(), &live.fields, &live.xview)
    }

    /// Runs the table's own trigger `name` (`OnInsert`, `OnDelete`), if the table declares it, with the xRec of
    /// [`Self::insert_delete_table_xrec`] (from the call, `at_call` and `main`): a table without the trigger gives no xRec to
    /// read, so it flags nothing. In a measured call, a write of the trigger to that xRec ends the measured shape for the
    /// triggers after it: in BC the triggers that run after a write to xRec see it (XRecMsMultiAppsTests.al header, for a
    /// write in an extension), and no cell measures such a write in the table's trigger.
    ///
    /// `by`: the measured call, if any, and whether a single `Insert(true)` or `Delete(true)` statement of AL code on a Record
    /// variable runs the trigger (no row of a `DeleteAll`, [`ByStatement`]); only then may the trigger run the methods of
    /// `insert_delete_cells.rs` `CellReads::measured` while the call stays measured, and stand as the call site of another
    /// table's measured call ([`Session::statement_table_triggers`]; the cells, XRecMsTablesTests.al:769-1259, :1373, :1395,
    /// measure single statements only).
    pub(crate) fn run_insert_delete_table_trigger(
        &mut self,
        t: &TableDef,
        name: &str,
        rec: &Rec,
        by: ByStatement<'_>,
        at_call: Option<AtCall>,
        main: Option<Rec>,
    ) -> Result<(), Signal> {
        let ByStatement { call, statement } = by;
        let Some(tr) = self.table_trigger(t, name) else {
            return Ok(());
        };
        let served = call.is_some_and(|c| c.live.own_table && Self::call_measured_now(&c.live, rec));
        let x = self.insert_delete_table_xrec(call, at_call, rec, main);
        let x = x.as_ref();
        let before = call
            .and(x)
            .map(|x| (x.borrow().fields.to_vec(), XrecView::of(&x.borrow())));
        let statement_call = call.filter(|_| statement);
        if let Some(c) = statement_call {
            c.watch_own_trigger(true);
        }
        if statement {
            self.statement_table_triggers.push(self.call_stack.len());
        }
        let ran = self.run_trigger(t.object as usize, tr, rec, x);
        if statement {
            self.statement_table_triggers.pop();
        }
        if let Some(c) = statement_call {
            c.watch_own_trigger(false);
        }
        ran?;
        if let (Some(c), Some(x), Some((fields, view))) = (call, x, before)
            && !holds(&x.borrow(), &fields, &view)
        {
            c.live.changed.set(true);
            let write = OwnTriggerWrite {
                table: t.object as usize,
                trigger: tr,
                events: c.live.kind.events(),
                depth: c.live.depth,
                served: served && statement,
                got: (&fields, &view),
                left: &x.borrow(),
                rec: &rec.borrow(),
            };
            if self.own_trigger_write_served(&write) {
                c.live.own_write.replace(Some(x.borrow().fields.to_vec()));
            }
        }
        Ok(())
    }

    /// The xRec of a procedure of table `object` called on `rc` from frame `f` in a measured call, in the two chains the probe
    /// measures; `None` for every other call (main's rule, `running_call_xrec`):
    /// - `f` is a procedure of a table extension, no trigger, on the instance whose trigger runs right below it, directly under
    ///   the call, with the measured xRec it got unchanged: that xRec, shared (XRecInsDelObjects.al:103-110, 312-319, 371-378).
    /// - `f` is a procedure of the codeunit of a subscriber of the call's table events, called by that subscriber, which runs
    ///   right under the call, with `rc` as a `var` parameter, on a table outside Microsoft's apps: the fields at the call
    ///   (XRecInsDelObjects.al:504-562). The same where `f` is that subscriber itself, calling the procedure on its `var Rec`
    ///   (corpus PR 1802, XRecMsMultiAppsObjects.al `S4BI` .. `S4AD` `Rec.ReadXRec()`, cells `Multi4_*_Subscribers`;
    ///   XRecMsMultiThreeObjects.al:419-446, cells `*_ThreeExt_Subscribers`), while Rec's fields but the system fields are
    ///   those at the call (the cells read before any write); else main's rule.
    pub(super) fn insert_delete_proc_xrec(&self, object: usize, rc: &Rec, f: &Frame) -> Option<ProcXrec> {
        let handle = Rc::as_ptr(rc) as usize;
        let live = self
            .insert_delete_calls
            .borrow()
            .iter()
            .rev()
            .find(|c| c.handle == handle)
            .cloned()?;
        let n = self.call_stack.len();
        // The subscriber calls the procedure itself (`direct`), or a procedure of its codeunit does.
        let direct = n == live.depth + 1;
        if object != live.table || !(direct || n == live.depth + 2) || !Self::call_measured_now(&live, rc) {
            return None;
        }
        let objects = &self.engine.program.objects;
        let (below, here) = (self.call_stack[live.depth], self.call_stack[n - 1]);
        let (below_o, here_o) = (self.frames[live.depth], self.frames[n - 1]);
        let same_instance = below.instance == here.instance && below_o == here_o && f.object == here_o;
        if !same_instance || below.event || here.event || objects[here_o].routines[here.routine].is_trigger {
            return None;
        }
        let ext_of_table = objects[live.table]
            .table
            .as_ref()
            .is_some_and(|s| s.extensions.contains(&here_o));
        if ext_of_table && objects[below_o].routines[below.routine].is_trigger {
            let (_, r, x) = self.instance_rec_xrec(f)?;
            let served = x.borrow().unpinned_buffer == Some(XREC_OF_INSERT_DELETE_CALL);
            let shared = Rc::ptr_eq(&r, rc) && served && Self::xrec_as_given(&live, &x);
            return shared.then_some(ProcXrec::Shared(x));
        }
        let events = live.kind.events();
        let subscribed = self.engine.events.subscriptions_of(below_o, below.routine);
        let subscriber = matches!(subscribed.as_slice(), [(p, e)] if *p == live.table && events.contains(e));
        let routine = &objects[here_o].routines[here.routine];
        let rec_by_var = (0..routine.params).any(|i| {
            routine.by_var.get(i) == Some(&true)
                && matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
        });
        let caller_subscribes = !self.engine.events.subscriptions_of(here_o, here.routine).is_empty();
        // The direct cells read before any write to Rec: its fields other than the system fields are those at the call.
        let as_measured = !direct || self.user_fields_as_at_call(&live, rc);
        let plain = live.own_table && subscriber && rec_by_var && direct == caller_subscribes && as_measured;
        plain.then(|| {
            if self.own_xrec_uses(live.table).procedures {
                live.serve();
            }
            ProcXrec::PlainWith(live.fields.clone().into())
        })
    }
}

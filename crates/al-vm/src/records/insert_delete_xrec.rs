//! xRec of an `Insert(true)`, `Delete(true)` or `DeleteAll(true)` statement on a table with table extensions, in the
//! shapes corpus PRs 1794, 1812 (with its base 1802) and 1829 (its facts: `insert_delete_cells.rs`) measure (assumption
//! `xrec-insert-delete-call`,
//! table-objects/extensions/xrec-insert-delete/, not yet pinned): in the table's `OnInsert` or `OnDelete`, in every extension's
//! `OnBefore...`, `On...` and `OnAfter...` trigger, and in a procedure of the table those call, xRec holds the record as it was
//! at the call (the caller's buffer, not the stored row; `SystemId` as `insert_xrec` gives it; per row of a `DeleteAll`, the row
//! with the caller's filters) with Rec's filters, marks and key. A write of an `OnBefore...` trigger or event subscriber to Rec
//! does not reach it (XRecInsDelTests.al:694, :1217; XRecInsDelTwoTests.al:199; XRecPartialDepTests.al `*_SubscriberWrites`).
//!
//! The call shape is one allowlist predicate (`write_call_xrec.rs` `Session::write_call_miss`, which
//! `Session::insert_delete_call` asks), every fact by equality: which table and which apps hold the extensions are no fact
//! of the xRec (every layout of corpus PR 1912 sets S and O1-O3 gives the record at the call; the extensions run in the
//! order of `ext_validate_order.rs` `ext_triggers_in_order`), the record had no `Record.Copy` into it, and the call stands in a test method or procedures without attributes it called
//! (no handler), or in another table's insert or delete trigger or an integration event subscriber called from there
//! (`Session::call_site_miss`). Every other shape keeps main's xRec: the blank marked xRec of `ext_trigger_xrec.rs` in
//! the extension's triggers (its mark names the first fact that does not hold, `ExtXrecMiss`), and the table's own xRec of
//! the insert or delete arm (with the rule of corpus PR 1611 there,
//! `Session::xrec_after_ext_before`); on a Microsoft table the table's own trigger always keeps it, but in a call of an
//! [`OwnValidateCell`] the call hands it out for a Validate the trigger runs on Rec only, unless its reads refuse, so that
//! Validate's OnValidate gets the copy of the call (`Session::insert_delete_table_xrec`, runner issue 10402).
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
//! `S4BI`), it gets the fields at the call (`write_call_xrec.rs` `Session::write_call_proc_xrec`).
//!
//! An unmarked served xRec flags the test only where its code can read what differs from main's xRec ([`OwnXrecUses`]): the
//! table trigger's xRec when its fields differ, or its view differs and the trigger can read the view; the subscriber
//! procedure's xRec when a procedure of the table names xRec.
//!
//! Entry points: `Session::insert_delete_call`, `Session::run_insert_delete_ext_trigger`,
//! `Session::run_insert_delete_table_trigger`.

use super::ext_trigger_xrec::{AtCall, ExtBeforeWatch, ExtXrecMiss, WatchedBy};
use super::insert_delete_cells::{CellReads, ExtLayout, layout_measured};
use super::write_call_xrec::{
    CallScope, CellActs, CellSubscriber, ExtRowCopy, RowCopy, RowSubscriberFacts, WriteCall, WriteCallGuard,
    XrecReaders,
};
use crate::Session;
use crate::ext_validate_order::MEASURED_CROSS_APP_TRIGGERS;
use crate::records::{Rec, XrecView};
use crate::table_facts::extensions_of;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value};
use al_data::TableDef;
use std::cell::{Cell, RefCell};
use std::rc::{Rc, Weak};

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

/// The triggers of the one table extension of the T1D cells (`T1D_DeleteAll_Range` :857,
/// `T1D_DeleteAll_Range_Temporary` :1040), as corpus PR 2010 at a4033236 XRecOwnValidateObjects.al:401-413 ("LT XOV T1D
/// E1") writes them (`pages/pinned_body.rs` `routine_text`, with name slots); `Session::declares_as_t1d` compares them
/// line for line.
const T1D_TRIGGERS: [(&str, &str); 2] = [
    (
        "OnBeforeInsert",
        "var «V»: Codeunit \"«L»\"; begin «V».Add(((('«a»' + xRec.\"Note\") + '/') + Format(xRec.\"Aux\"))); end",
    ),
    (
        "OnBeforeDelete",
        "var «V»: Codeunit \"«L»\"; begin «V».Add(((('«b»' + xRec.\"Note\") + '/') + Format(xRec.\"Aux\"))); end",
    ),
];

/// The log procedure the pinned triggers and procedures call: XRecOwnValidateObjects.al:464-467 ("LT XOV Log".Add),
/// XovXaObjects.al:24-27 ("XA XOV Log".Add).
const LOG_ADD: &str = "\"«L»\".Add: begin Lines.Add(Line); end";

/// The one trigger of the one table extension of the DR cell (`DR_DeleteAll_Range` :1974), as corpus PR 2010 at
/// a4033236 XRecOwnValidateObjects.al:1564-1569 ("LT XOV DR E1") writes it; `Session::declares_as_dr` compares it line
/// for line.
const DR_TRIGGERS: [(&str, &str); 1] = [(
    "OnBeforeDelete",
    "begin Rec.\"Note\" := '«a»'; Rec.ReadX('«b»'); Rec.Validate(field#2, 9); end",
)];

/// The table procedure the trigger of [`DR_TRIGGERS`] calls: XovXaObjects.al:189-194 ("XA XOV DR".ReadX), which calls
/// [`LOG_ADD`].
const DR_CALLEE: &str = "\"«T»\".ReadX: var «V»: Codeunit \"«L»\"; begin «V».Add(((((('P.' + Tag) + ' x=') + \
                         xRec.\"Note\") + '/') + Format(xRec.\"Aux\"))); end";

/// How the table extensions of a table outside Microsoft's apps stand to it, as the row cells of corpus PR 2010 at
/// a4033236 place them (`Session::call_scope`). Their number decides nothing: the cells give one answer for every
/// number they ran (XRecOwnValidateTests.al, the own trigger with none to six that add fields only:
/// `T0_DeleteAll_Range` :783, `T1_DeleteAll_Range` :1674, `T1_DeleteAll_NoFilter` :887, `T2_DeleteAll_SetRangeOneValue`
/// :942, `T3_DeleteAll_Range` :1797, `T4_DeleteAll_FilterAlternatives` :914, `T5_DeleteAll_Range` :1826,
/// `T6_DeleteAll_Range` :1855; an extension's trigger with one to five, in the first, a middle and the last extension:
/// `ER_DeleteAll_Range` :1116, `ES_DeleteAll_Range_*` :1172-:1220, `EO_DeleteAll_Range_*` :1236-:1268,
/// `EW_DeleteAll_Range_*` :1284, :1302, `E3_*`-`E5_*` :1320-:1656; maintainer review of runner PR 10410: no gate on a
/// count taken from the probe's size).
#[derive(Clone, Copy)]
enum RowLayout {
    /// On a table of the app under test, all in its app (the `T*`, `TP`, `TV*`, `ER`, `EO`, `EW`, `ES` and `E3`-`E5`
    /// cells).
    UnderTest,
    /// On a table of a dependency app, all in its app (XApp A's own: `D0_DeleteAll_Range` :1884 none,
    /// `DS_DeleteAll_Range` :1944 one that adds a field only).
    Dependency,
    /// One or more, every one of the app under test, on a table of a dependency app (`DX_DeleteAll_Range` :1914 one
    /// that adds a field only, `DR_DeleteAll_Range` :1974 one with an OnBeforeDelete that validates,
    /// [`Session::declares_as_dr`]).
    FromAppUnderTest,
}

/// What an app of the program is to the run: the app under test, or one of its dependencies.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum AppRole {
    UnderTest,
    Dependency,
}

/// The role of app `app` of `program`; `None` for an app the program does not know.
pub(super) fn app_role(program: &al_ir::Program, app: u32) -> Option<AppRole> {
    (program.apps.get(app as usize)).map(|a| {
        if a.dependency {
            AppRole::Dependency
        } else {
            AppRole::UnderTest
        }
    })
}

/// One Microsoft table's own `OnInsert` or `OnDelete` whose Validate on Rec corpus PR 2010 at a4033236 measures (draft,
/// not yet pinned; runner issue 10402): Base Application's table `table`, statement `kind`, a row of a `DeleteAll`
/// (`row`) or a single statement, on a temporary (`temporary`) or a normal record. The OnValidate gets the copy at the
/// call; for a row, the row as read with the caller's filters.
struct OwnValidateCell {
    table: u32,
    kind: CallKind,
    row: bool,
    temporary: bool,
    /// The record methods outside `write_call_xrec.rs` `MEASURED_ACTS` that the table's own trigger runs on Rec in the cell
    /// before its Validate there, and which code runs them in the cell ([`CellActs`]).
    acts: CellActs,
}

/// The cells of [`OwnValidateCell`], XRecOwnValidateTests.al. They ran with the Base Application's own extensions of
/// the table and with extensions of other apps: those of corpus PR 1829 (Sales Header, Purchase Header, which declare
/// insert and delete triggers), one that adds a field only (the repro of runner issue 10402, a local BC), one whose
/// OnBeforeInsert writes its own field (Job, G/L Budget Entry); the tables of the app under test give the same xRec in
/// a single statement with none to five extensions (`T0_*` .. `T5_*`, `T1D_*`) and in a row of a `DeleteAll` with any
/// number that add fields only ([`RowLayout`]) and the extension of [`T1D_TRIGGERS`], on a normal and a temporary
/// record (`T0_DeleteAll_Range_Temporary` :1012, `T1D_DeleteAll_Range_Temporary` :1040). The cells gate a row of a
/// `DeleteAll` on a Microsoft table whose extensions declare no insert or delete trigger (every single statement there
/// serves every reader, as on main) and a Microsoft table's own trigger in a call whose extensions declare one or stand
/// in a placement of `insert_delete_cells.rs` (the layout of runner issue 10402); every other Microsoft table,
/// statement and record there keeps main's answer. `BankAccReconLine_Insert` :457 ran with no extension of another app
/// that declares a trigger: a single statement there serves every reader, so it is no cell here.
const OWN_VALIDATE_CELLS: [OwnValidateCell; 11] = [
    // Sales Header: SalesHeader_Insert :215, SalesHeader_Insert_SetRange :234; the repro of runner issue 10402.
    OwnValidateCell {
        table: 36,
        kind: CallKind::Insert,
        row: false,
        temporary: false,
        acts: CellActs::NONE,
    },
    // SalesHeader_Insert_Temporary :254.
    OwnValidateCell {
        table: 36,
        kind: CallKind::Insert,
        row: false,
        temporary: true,
        acts: CellActs::NONE,
    },
    // SalesHeader_Delete :273, SalesHeader_Delete_SetRange :292.
    OwnValidateCell {
        table: 36,
        kind: CallKind::Delete,
        row: false,
        temporary: false,
        acts: CellActs::NONE,
    },
    // SalesHeader_Delete_Temporary :312.
    OwnValidateCell {
        table: 36,
        kind: CallKind::Delete,
        row: false,
        temporary: true,
        acts: CellActs::NONE,
    },
    // SalesHeader_DeleteAll :336; with a subscriber outside Microsoft's apps, `SUBSCRIBER_ROW_TABLES`.
    OwnValidateCell {
        table: 36,
        kind: CallKind::Delete,
        row: true,
        temporary: false,
        acts: CellActs::NONE,
    },
    // Purchase Header: PurchaseHeader_Insert :357, PurchaseHeader_Delete :376, PurchaseHeader_DeleteAll :395.
    OwnValidateCell {
        table: 38,
        kind: CallKind::Insert,
        row: false,
        temporary: false,
        acts: CellActs::NONE,
    },
    OwnValidateCell {
        table: 38,
        kind: CallKind::Delete,
        row: false,
        temporary: false,
        acts: CellActs::NONE,
    },
    OwnValidateCell {
        table: 38,
        kind: CallKind::Delete,
        row: true,
        temporary: false,
        acts: CellActs::NONE,
    },
    // Job_Insert :416.
    OwnValidateCell {
        table: 167,
        kind: CallKind::Insert,
        row: false,
        temporary: false,
        acts: CellActs::NONE,
    },
    // Job_Insert_Temporary :971.
    OwnValidateCell {
        table: 167,
        kind: CallKind::Insert,
        row: false,
        temporary: true,
        acts: CellActs::NONE,
    },
    // G/L Budget Entry: GLBudgetEntry_Insert :433, its OnInsert runs LockTable and FieldNo on Rec before the Validate
    // (`x=Yes|CALLER|Yes|Yes|` :452); GLBudgetEntry_Insert_SubscriberLocksRec :988, a subscriber of another app of the
    // OnInsertOnAfterUpdateDimSets the OnInsert raises runs LockTable on Rec (`x=Yes|LOCKER|Yes|Yes|` :1007), its body
    // XRecOwnValidateObjects.al:624-627 (codeunit 88821 "LT XOV Lock Subs"; the slots: the parameter's name and the
    // text values that pick the probe's row).
    OwnValidateCell {
        table: 96,
        kind: CallKind::Insert,
        row: false,
        temporary: false,
        acts: CellActs {
            microsoft: &[RecordOp::FieldNo, RecordOp::LockTable],
            subscriber: Some(CellSubscriber {
                event: "oninsertonafterupdatedimsets",
                body: "begin if ((«V».\"Budget Name\" = '«a»') and («V».\"Description\" = '«b»')) then begin \
                       «V».LockTable(); end; end",
            }),
        },
    },
];

/// The Base Application tables (by id) whose row of a `DeleteAll` in an [`OwnValidateCell`] the cells also measure with
/// an `OnBeforeDeleteEvent` subscriber outside Microsoft's apps: Sales Header, Your Reference assigned, validated or
/// only read (corpus PR 2010 at a4033236 XRecOwnValidateTests.al `SalesHeader_DeleteAll_SubscriberAssigns` :2557,
/// `SalesHeader_DeleteAll_SubscriberValidates` :2574, `SalesHeader_DeleteAll_SubscriberReads` :2594: `SH.INC r=XOV51|
/// x=XOV51|XOVA1|`, the row as read; `write_call_xrec.rs` `RowSubscriberFacts::layout`).
const SUBSCRIBER_ROW_TABLES: [u32; 1] = [36];

/// The field id of Sales Header's `No.` (Base Application table 36).
const SALES_HEADER_NO: u32 = 3;

/// The filters of the caller of a `DeleteAll` in the cells of corpus PR 2010 at a4033236 that run on a table the corpus
/// app's `OnBeforeDeleteEvent` subscriber ("LT XOV Del Subs", XRecOwnValidateObjects.al:1732-1876) subscribes to: "LT XOV
/// T0", T1, TV, TV1, S0, S1 and Sales Header ([`subscriber_caller`]). Every other caller keeps main's answer where such a
/// subscriber runs.
#[derive(Clone, Copy, PartialEq, Eq)]
enum SubscriberCaller {
    /// No filter: `T1_DeleteAll_NoFilter` :887, `TV_DeleteAll_NoCallerFilter_SetRangeInTrigger` :2269,
    /// `TV_DeleteAll_NoCallerFilter_SetFilterInTrigger` :2284.
    NoFilter,
    /// `SetRange` of the table's one primary key field with two different ends (one value, `v..v`, is not theirs):
    /// `SetRange("Entry No.", 1, 2)` in
    /// `T0_DeleteAll_Range` :783, `T0_DeleteAll_Range_Temporary` :1012, `T1_DeleteAll_Range` :1674, the TV and TV1 cells
    /// (`TV_DeleteAll_SetRangeInTrigger` :1703 to `TV1_DeleteAll_ValidateSetRangeValidate` :1781) and the SB cells
    /// (`T0_DeleteAll_Range_SubscriberAssigns` :2357 to `S1_DeleteAll_Range_SubscriberReads` :2700).
    KeyRange,
    /// `SetRange` of one value on a field outside that key: `SetRange(Mode, RowMode)` in
    /// `TV_DeleteAll_CallerOffKey_SetRangeInTrigger` :2238, `TV_DeleteAll_CallerOffKey_SetFilterInTrigger` :2253.
    OtherFieldValue,
    /// On Sales Header, `SetFilter` of a wildcard on `No.`: `SetFilter("No.", 'XOV5*')` in `SalesHeader_DeleteAll` :336
    /// and `SalesHeader_DeleteAll_Subscriber{Assigns,Validates,Reads}` :2557, :2574, :2594.
    NoWildcard,
}

/// Which [`SubscriberCaller`] `c`, the caller of a `DeleteAll` on table `t` (Sales Header: `sales_header`), stands as,
/// every filter in the standard filter group; `None` for every other (more filters, another field or form, `A|B`).
fn subscriber_caller(c: &RecordState, t: &TableDef, sales_header: bool) -> Option<SubscriberCaller> {
    if c.filter_group != 0 {
        return None;
    }
    let [f] = c.filters.as_slice() else {
        return (c.filters.is_empty() && !sales_header).then_some(SubscriberCaller::NoFilter);
    };
    if f.group != 0 {
        return None;
    }
    if sales_header {
        let no = t.fields.get(f.field).is_some_and(|d| d.id == SALES_HEADER_NO);
        return (no && matches!(f.expr, FilterExpr::Like(_, false))).then_some(SubscriberCaller::NoWildcard);
    }
    let [key] = t.keys[0].as_slice() else {
        return None;
    };
    match &f.expr {
        FilterExpr::Range(Some(a), Some(b)) if f.field == *key && !a.identical(b) => Some(SubscriberCaller::KeyRange),
        FilterExpr::Range(Some(a), Some(b)) if f.field != *key && a.identical(b) => {
            Some(SubscriberCaller::OtherFieldValue)
        }
        _ => None,
    }
}

/// The measured calls still running (`Session::insert_delete_calls`), newest last. A [`CallXRec`] removes its own entry when
/// it is dropped.
pub(crate) type InsertDeleteCalls = Rc<RefCell<Vec<Rc<LiveCall>>>>;

/// The statement a measured call runs.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum CallKind {
    Insert,
    Delete,
    /// `Modify(true)` and `Rename` (`write_call_xrec.rs`): only the copy at the call, none of this module's trigger arms.
    Modify,
    Rename,
}

/// The path an insert or delete takes in `Session::insert_delete_call`.
#[derive(Clone, Copy, PartialEq, Eq)]
enum CallPath {
    /// The extensions declare no insert or delete trigger, outside the placements main measured: only the call of
    /// `write_call_xrec.rs` runs (`ByStatement::plain`).
    Plain,
    /// The measured call of this module ([`LiveCall`]).
    Measured,
    /// The measured call of a record a whole write went into ([`LiveCall::after_whole_write`]).
    AfterWholeWrite,
}

/// One measured call: Rec at the call, and what may end the measured shape.
pub(crate) struct LiveCall {
    /// One `Insert` or `Delete` statement (no row of a `DeleteAll`): `xrec_operation.rs` reads it.
    statement: bool,
    table: usize,
    /// Rec's fields at the call (for an insert, with the SystemId `insert_xrec` gives xRec).
    fields: Vec<Value>,
    /// Rec's view at the call, then after the view writes of its xRec that reached Rec ([`Session::xrec_view_write`]).
    view: RefCell<XrecView>,
    /// xRec's view at the call: Rec's, or for a row of a `DeleteAll` the caller's filters (XRecPartialDepTests.al `DepBI_DeleteAll_True`).
    xview: XrecView,
    /// The filters xRec gets: Rec's, or for a row of a `DeleteAll` the caller's.
    xfilters: Vec<FieldFilter>,
    /// The table is not Microsoft's: its own `OnInsert`/`OnDelete` and its procedures are measured (Microsoft's are not,
    /// XRecPartialMsTests.al header "Not measured").
    app_table: bool,
    /// Another record's fields went into Rec before the call (`RecordState::fields_from_other`, in the writes of
    /// `whole_write_cells.rs`): the table of those cells declares no `OnInsert` or `OnDelete`, no procedure and no subscriber
    /// that calls one, so the table's own code keeps main's xRec as on a Microsoft table ([`LiveCall::table_code_measured`]).
    after_whole_write: bool,
    /// A record method other than the measured ones ran on Rec since the call (`ext_trigger_xrec.rs` `note_ext_before_touch`).
    touched: Rc<Cell<bool>>,
    /// A trigger changed the xRec it got (fields or view): which xRec a later trigger sees is not measured.
    changed: Cell<bool>,
    /// The fields a trigger of this single statement left in its xRec (`xrec_operation.rs` clause (3)): the triggers after it
    /// get them instead of [`LiveCall::fields`].
    carry: RefCell<Option<(Vec<Value>, XrecView)>>,
    /// An xRec of the call was loaded by `Get`: its fields are no write, so they are not carried.
    loaded: Cell<bool>,
    /// The xRecs the triggers of this single statement run with (address and its Rec), while they run: a procedure a trigger
    /// calls on Rec shares its xRec, and a view method on it reaches Rec ([`Session::rec_of_served_xrec`]).
    trigger_xrecs: RefCell<Vec<(usize, Weak<RefCell<RecordState>>)>>,
    /// Some code of the table or of its extensions names xRec (`table_code_names_xrec`): only then can a served xRec be read.
    xrec_named: bool,
    /// The table and its extensions are placed as in a cell main served (`Session::placement_pinned`); read only while
    /// `xrec_named`.
    placement_pinned: bool,
}

impl LiveCall {
    /// Records that the call serves an unmarked xRec that may differ from main's: a test that can read it passes flagged
    /// (`xrec-insert-delete-call`). A marked xRec flags on its reads instead ([`served_xrec_read`]).
    fn serve(&self) {
        if self.xrec_named {
            assume(Assumption::XRecInsertDeleteCall);
        }
    }

    /// Whether the table's own `OnInsert`/`OnDelete` and the procedure a subscriber of the call's events calls on Rec get
    /// the call's xRec: on a table outside Microsoft's apps, on a record no whole write went into.
    fn table_code_measured(&self) -> bool {
        (self.app_table, self.after_whole_write) == (true, false)
    }

    /// A new xRec of the call for `rec`: the fields and xRec's filters at the call, Rec's other state; what the triggers before
    /// it left in their xRec, if anything ([`LiveCall::carry`]).
    fn xrec(&self, rec: &Rec) -> Rec {
        let carry = self.carry.borrow();
        let x = Session::xrec_handle(rec, self.given());
        {
            let mut xs = x.borrow_mut();
            xs.filters = self.xfilters.clone();
            if let Some((_, view)) = carry.as_ref() {
                view.put_sort_into(&mut xs);
                xs.buffer_assumption = Some(Assumption::XrecOnePerOperation);
            }
        }
        x
    }

    /// The fields the next trigger's xRec gets: what the triggers before it left ([`LiveCall::carry`]), else Rec's at the call.
    fn given(&self) -> Vec<Value> {
        (self.carry.borrow().as_ref()).map_or_else(|| self.fields.clone(), |(fields, _)| fields.clone())
    }

    /// The view the next trigger's xRec starts from: what the triggers before it left, else xRec's at the call.
    fn given_view(&self) -> XrecView {
        (self.carry.borrow().as_ref()).map_or_else(|| self.xview.clone(), |(_, view)| view.clone())
    }

    /// A trigger of the call ended with `x` as its xRec: the fields, filters and key it set in a single statement are the later
    /// triggers' (`xrec_operation.rs` clause (3)) unless a `Get` loaded them; any other change (a mark, the filter group, a row
    /// of a `DeleteAll`) ends the measured shape ([`LiveCall::changed`]).
    fn trigger_left(&self, x: &RecordState) {
        let (given, view) = (self.given(), self.given_view());
        let now = XrecView::of(x);
        let as_given = fields_identical(&x.fields, &given) && now.same(&view);
        if !self.statement || self.loaded.get() {
            if !holds_of(self, x, &given, &view) {
                self.changed.set(true);
            }
        } else if !as_given {
            if now.same_beside_sort(&self.xview) {
                self.carry.replace(Some((x.fields.to_vec(), now)));
            } else {
                self.changed.set(true);
            }
        }
    }
}

/// What runs a table's own `OnInsert` or `OnDelete` (`Session::run_insert_delete_table_trigger`): the measured call, if any,
/// and whether a single `Insert(true)` or `Delete(true)` statement of AL code on a Record variable runs it (no row of a
/// `DeleteAll`).
pub(crate) struct ByStatement<'a> {
    call: Option<&'a CallXRec>,
    statement: bool,
    /// The call of a table where `ExtXrecMiss::NoExtensionTrigger` holds (`Session::insert_delete_call`): it hands out the
    /// trigger's xRec ([`WriteCall::hand_out_own_trigger`]), whose filters then follow Rec's in a single statement, so a
    /// procedure the trigger calls on Rec and the OnValidate of a Validate there get its copy; in a row of a `DeleteAll` the
    /// copy holds the caller's filters in the table's own trigger where the layout is measured ([`RowCopy::own_trigger`],
    /// `Session::call_scope`). Which calls run it is `Session::own_trigger_readers`'s answer.
    plain: Option<&'a WriteCallGuard>,
    /// The call of `write_call_xrec.rs` the statement runs as, if any ([`write_call_of`]).
    write: Option<&'a WriteCall>,
}

impl<'a> ByStatement<'a> {
    pub(crate) fn of(call: &'a InsertDeleteCall, statement: bool) -> Self {
        Self {
            call: call.0.as_ref().ok(),
            statement,
            plain: call.1.as_ref(),
            write: write_call_of(call),
        }
    }

    fn write(&self) -> Option<&'a WriteCall> {
        self.write
    }
}

/// What `Session::insert_delete_call` gives an insert or delete: its measured call, or the first fact of that shape
/// that does not hold, and the call of `write_call_xrec.rs` of a table where `ExtXrecMiss::NoExtensionTrigger` holds.
pub(crate) type InsertDeleteCall = (Result<CallXRec, ExtXrecMiss>, Option<WriteCallGuard>);

/// The call of `write_call_xrec.rs` an insert or delete runs as, if any: the `plain` one, or the measured call's.
fn write_call_of(call: &InsertDeleteCall) -> Option<&WriteCall> {
    (call.1.as_ref().map(WriteCallGuard::call)).or_else(|| call.0.as_ref().ok().map(|c| c.write.call()))
}

/// A measured call while it runs; its [`LiveCall`] leaves the session's lists when this is dropped.
pub(crate) struct CallXRec {
    /// The call of `write_call_xrec.rs` the insert or delete runs as.
    write: WriteCallGuard,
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

impl CallXRec {
    /// Notes that the insert or delete writes its row now (`write_call_xrec.rs` `WriteCall::writes`).
    pub(crate) fn writes(&self) {
        self.write.call().writes();
    }

    /// A new xRec of the call for `rec` ([`LiveCall::xrec`]), handed out by the call of `write_call_xrec.rs`.
    fn xrec(&self, rec: &Rec) -> Rec {
        let x = self.live.xrec(rec);
        self.write.call().hand_out(&x, rec);
        x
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
    /// (an unqualified call shares it). When none does, the copy of `write_call_xrec.rs` `write_call_proc_xrec` is never read.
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

/// [`holds`] for an xRec of `live`: for a single statement its filters follow Rec's (`write_call_xrec.rs`), so they are no
/// change of the xRec.
fn holds_of(live: &LiveCall, x: &RecordState, fields: &[Value], view: &XrecView) -> bool {
    if live.statement {
        fields_identical(&x.fields, fields) && XrecView::of(x).same_beside_filters(view)
    } else {
        holds(x, fields, view)
    }
}

/// A row of a `DeleteAll` statement of AL code as `delete_row` runs it, with the caller's record.
#[derive(Clone, Copy)]
pub(crate) enum RowOf<'a> {
    /// Through the live cursor (`delete_all_cursor.rs`), which carries the view an earlier row left ([`entered_view`]).
    Cursor(&'a Rec),
    /// On main's snapshot (`delete_all.rs` `delete_rows_one_by_one`): a fresh record of the caller's view without its
    /// filters, which no earlier row wrote, so it enters with the caller's view ([`EnteredView::Callers`]), as every row did
    /// on main.
    Snapshot(&'a Rec),
}

impl<'a> RowOf<'a> {
    /// The record of the `DeleteAll` statement.
    pub(crate) fn caller(self) -> &'a Rec {
        match self {
            RowOf::Cursor(c) | RowOf::Snapshot(c) => c,
        }
    }
}

/// The view a row of a `DeleteAll` enters with against its caller's (or the cursor's at its start), as
/// `Session::call_scope` and `delete_all_cursor.rs` read it. The rows run through one record that carries the view an
/// earlier row left (`delete_all_cursor.rs`; corpus PR 2032 DeleteAllRowViewTests.al).
pub(super) enum EnteredView {
    /// The caller's view.
    Callers,
    /// The caller's but for its filters, these: an earlier row wrote them, as row 2 of `TV_DeleteAll_SetFilterInTrigger`
    /// :1718 enters with row 1's `SetFilter`.
    OtherFilters(Vec<FieldFilter>),
    /// Another key, order, filter group, marks, MarkedOnly, company or load list, which no cell reads a row's xRec in.
    Other,
}

/// The [`EnteredView`] of record `r` against `caller`.
pub(super) fn entered_view(r: &RecordState, caller: &RecordState) -> EnteredView {
    let same_but_filters = r.filter_group == caller.filter_group
        && r.load.list == caller.load.list
        && r.key == caller.key
        && r.adhoc == caller.adhoc
        && r.ascending == caller.ascending
        && r.field_descending == caller.field_descending
        && r.marked_only == caller.marked_only
        && r.marks.len() == caller.marks.len()
        && r.marks.iter().zip(&caller.marks).all(|(a, b)| fields_identical(a, b))
        && r.company == caller.company;
    match (
        same_but_filters,
        crate::records::same_filters(&r.filters, &caller.filters),
    ) {
        (true, true) => EnteredView::Callers,
        (true, false) => EnteredView::OtherFilters(r.filters.clone()),
        (false, _) => EnteredView::Other,
    }
}

/// Whether table extension `e` declares a trigger of any kind (a field's too).
fn declares_trigger(e: &al_ir::Object) -> bool {
    e.routines.iter().any(|r| r.is_trigger)
}

/// Whether `a` and `b` hold the same values (`Value::identical`, so a Blob compares too).
pub(super) fn fields_identical(a: &[Value], b: &[Value]) -> bool {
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
/// `Page.GetRecord`, `Page.SetSelectionFilter` since the last `Clear`; `write_call_xrec.rs` `Session::write_call_miss`
/// also admits the whole writes of `whole_write_cells.rs` and hands that answer in as `fields_own`), no `Copy` into it
/// since the last `Clear`, no `SetLoadFields`, the session company (also after `ChangeCompany(CompanyName())`, :765, :1079), normal or temporary (:329,
/// :740, :1100), marks only with `MarkedOnly` (:856, :1055), a declared key (:881) in ascending order.
pub(super) fn record_as_measured(r: &RecordState, delete_all: bool) -> bool {
    record_miss(r, delete_all, !r.fields_from_other).is_ok()
}

/// [`record_as_measured`], with the first fact that does not hold. `fields_own`: the answer of the fact about whole writes
/// into the record.
pub(super) fn record_miss(r: &RecordState, delete_all: bool, fields_own: bool) -> Result<(), ExtXrecMiss> {
    let facts = [
        (r.unpinned_buffer.is_none(), ExtXrecMiss::RecordMarked),
        (fields_own, ExtXrecMiss::FieldsFromOther),
        (!r.copied_in, ExtXrecMiss::CopiedIn),
        (
            r.load.list.request().is_none() && !r.load.partial,
            ExtXrecMiss::LoadFields,
        ),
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
    /// before `assign_system_id`). `run_trigger`: the statement's RunTrigger argument. The second value is the call of a table where [`ExtXrecMiss::NoExtensionTrigger`] holds.
    pub(crate) fn insert_delete_call(
        &mut self,
        t: &TableDef,
        kind: CallKind,
        of_al: bool,
        rec: &Rec,
        delete_all: Option<RowOf>,
        run_trigger: bool,
    ) -> InsertDeleteCall {
        let table = t.object as usize;
        let caller = delete_all.map_or(rec, RowOf::caller);
        if let Err(miss) = self.write_call_miss(kind, (of_al, run_trigger), table, caller, delete_all.is_some()) {
            return (Err(miss), None);
        }
        // Where no extension declares one of the six triggers, no extension trigger gets the served xRec: outside main's
        // placements the table's own trigger gets main's fields in its xRec and the subscribers main's answer (a table without
        // extensions, corpus PR 1891 XRecManualBindInsTests.al `Ins_*`, e.g. `Ins_ST` :46-65; merged, not pinned). The call of
        // `write_call_xrec.rs` still runs and the table's trigger hands it that xRec (`ByStatement::plain`): its filters and filter group
        // follow Rec's (`Session::pull_xrec_view`, corpus PR 1938 XRecCallShapesLayoutTests.al `Plain_Flt_*` on a table without
        // extensions, `Quiet_Flt_*` on one whose five extensions declare no trigger), and a procedure of the table called
        // on Rec there and the OnValidate of a Validate there get the copy at the call, as after a `Modify(true)`
        // (`Session::write_call_miss`: the extensions are no fact; corpus PR 1912 XRecRecMethodsSTests.al:1448
        // `S_Del_TD_ProcUnq`, :1316 `S_Del_TD_ValW`). In a row of a `DeleteAll` the trigger's xRec keeps main's view and the
        // copy gets the caller's filters in the table's own trigger where `Self::call_scope` measures the layout
        // (`RowCopy::own_trigger`; corpus PR 2010 at a4033236
        // XRecOwnValidateTests.al `T0_DeleteAll_Range`). Which readers the trigger's xRec serves, and whether a row of a
        // `DeleteAll` runs the call at all, is `Self::own_trigger_readers`'s answer.
        let microsoft = self.microsoft_table(table);
        let temporary = rec.borrow().temporary;
        let declared = (MEASURED_CROSS_APP_TRIGGERS.iter()).any(|name| !self.ext_triggers(t, name).is_empty());
        let outside_subscribers = delete_all.is_some() && self.outside_delete_subscribers(table);
        let scope = self.call_scope(t, rec, delete_all, outside_subscribers);
        if !declared && !self.placement_pinned(t) {
            let own_trigger = self.own_trigger_readers(table, kind, temporary, CallPath::Plain, &scope);
            if own_trigger == XrecReaders::Kept {
                return (Err(ExtXrecMiss::NoExtensionTrigger), None);
            }
            let write = self.push_write_call(kind, rec, rec.borrow().fields.to_vec(), None, scope, own_trigger);
            return (Err(ExtXrecMiss::NoExtensionTrigger), Some(write));
        }
        let xrec_named = self.table_code_names_xrec(table);
        let placement_pinned = xrec_named && self.placement_pinned(t);
        let touched = Rc::new(Cell::new(false));
        let handle = Rc::as_ptr(rec) as usize;
        let cell = CellReads {
            kind,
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
            statement: delete_all.is_none(),
            table,
            fields: rec.borrow().fields.to_vec(),
            view: RefCell::new(XrecView::of(&rec.borrow())),
            xview,
            xfilters,
            app_table: !microsoft,
            after_whole_write: rec.borrow().fields_from_other,
            touched,
            changed: Cell::new(false),
            carry: RefCell::new(None),
            loaded: Cell::new(false),
            trigger_xrecs: RefCell::new(Vec::new()),
            xrec_named,
            placement_pinned,
        });
        self.insert_delete_calls.borrow_mut().push(live.clone());
        let path = if live.after_whole_write {
            CallPath::AfterWholeWrite
        } else {
            CallPath::Measured
        };
        let own_trigger = self.own_trigger_readers(table, kind, temporary, path, &scope);
        let write = self.push_write_call(kind, rec, live.fields.clone(), Some(live.clone()), scope, own_trigger);
        let call = CallXRec {
            write,
            live,
            calls: self.insert_delete_calls.clone(),
            watch: self.ext_before_watch.clone(),
        };
        (Ok(call), None)
    }

    /// Raises the `OnBeforeDeleteEvent` of the delete of `rec`, whose call is `call`, and closes the window of the row's
    /// subscribers when they return (`WriteCall::subscribers_returned`), before the delete's triggers run.
    pub(crate) fn before_delete_event(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        run: bool,
        call: &InsertDeleteCall,
    ) -> Result<(), Signal> {
        self.table_event(t, "onbeforedeleteevent", rec, None, run, None)?;
        write_call_of(call).inspect(|w| w.subscribers_returned(rec));
        Ok(())
    }

    /// The table and its extensions are placed as in a measured cell: the table in a known app, outside Microsoft's apps
    /// (XApp A or the app under test: XRecInsDelObjects.al, XRecPartialObjects.al, XrwXaObjects.al) or one of
    /// [`MEASURED_MICROSOFT_TABLES`] and `insert_delete_cells.rs` `MEASURED_1829_TABLES`; its extensions (on the latter tables
    /// apart from the ones the table's own app ships) in a layout of `insert_delete_cells.rs` `layout_measured`, each in the app
    /// under test (XRecInsDelObjects.al 76381 and 76384, `LT XRW M *`, `LT XRM Three`) or in a known dependency app outside
    /// Microsoft's that is not the table's app (XApp B, C and D, XRecPartialDepTests.al; XApp A, which holds the tables,
    /// declares no extension), or the placement of a table and an extension in one dependency app (`Session::same_dep_cell`,
    /// XRecSameDepTests.al). Each extension may declare any of the six insert and delete triggers or none
    /// (XRecPartialDepTests.al header: one, none, some or all six give the same xRec). Main served the xRec of these
    /// placements; outside them the extensions' order rests on `same-app-table-ext-order-by-id` where code names xRec
    /// ([`Self::run_insert_delete_ext_trigger`]).
    fn placement_pinned(&self, t: &TableDef) -> bool {
        let table = t.object as usize;
        let objects = &self.engine.program.objects;
        let role = |app: u32| app_role(&self.engine.program, app);
        let known = |app: u32| role(app).is_some();
        let under_test = |app: u32| role(app) == Some(AppRole::UnderTest);
        let o = &objects[table];
        let microsoft = self.microsoft_table(table);
        let of_1829 = self.of_1829(table);
        let table_measured = (known(o.app) && !microsoft)
            || of_1829
            || (microsoft && o.id.is_some_and(|id| MEASURED_MICROSOFT_TABLES.contains(&id)));
        let ext_measured = |e: usize| {
            let app = objects[e].app;
            let other_dependency =
                role(app) == Some(AppRole::Dependency) && !self.of_microsoft_app(app) && app != o.app;
            under_test(app) || other_dependency
        };
        let exts = extensions_of(&self.engine.program, table);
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
        table_measured && placed && layout_measured() || self.same_dep_cell(table)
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
            (
                XrecView::of(&rec.borrow()).same_beside_filters(&live.view.borrow()),
                ExtXrecMiss::ViewChanged,
            ),
        ])
    }

    /// The xRec of the table's own `OnInsert` or `OnDelete`, handed out by the call it runs in. In a measured call on a table
    /// outside Microsoft's apps: the fields at the call, xRec's view at the call, unmarked (XRecInsDelTests.al:69 `T.OnInsert`,
    /// :694, :1217, :573; XRecPartialDepTests.al `T.I`, `T.D`); the call flags unless the served xRec has the fields of `main`,
    /// the xRec main gives the trigger unflagged, and its view too where the trigger can read the view
    /// ([`OwnXrecUses`]`::view`; a row of a `DeleteAll` differs from main's in its filters only). It always flags where part
    /// (2) of the assumption, `at_call`, would answer. Else part (2) (`xrec_after_ext_before`) where it answers, else `main`
    /// (also on a Microsoft table, whose own trigger is not measured).
    ///
    /// That xRec is handed out by the `plain` call (`ByStatement::plain`) or by a call still in its measured shape, to the
    /// readers the call chose at its start (`WriteCall::hand_out_own_trigger`), so the OnValidate of a Validate the trigger
    /// runs on Rec gets the copy of the call (corpus PR 1912 XRecRecMethodsSTests.al:20-21: "The OnValidate of a Validate
    /// inside these triggers sees the same outer xRec"): the record at the call for a single statement, the row as read with
    /// the caller's filters for a row of a `DeleteAll` (`write_call_xrec.rs` `Session::write_call_validate_xrec`; corpus PR
    /// 2010 XRecOwnValidateTests.al, runner issue 10402, under `xrec-copy-at-call`). On a Microsoft table, in a measured
    /// call and in a row of a `DeleteAll` of the `plain` call, it goes to that Validate only, and only in an
    /// [`OwnValidateCell`]: the trigger's xRec keeps main's view, and a procedure it calls on Rec and a `Modify` there keep
    /// main's answer, which the probe does not read; outside the cells, and where the xRec's reads refuse
    /// (`unpinned_buffer`: part (2) outside its measured shape), that Validate keeps main's answer, Rec just before the
    /// Validate. A single statement of the `plain` call serves every reader on every table, as on main.
    fn insert_delete_table_xrec(
        &self,
        by: &ByStatement<'_>,
        at_call: Option<AtCall>,
        rec: &Rec,
        main: Option<Rec>,
    ) -> Option<Rec> {
        let measured = by.call.filter(|c| Self::call_measured_now(&c.live, rec));
        if let Some(c) = Self::served_to_table_trigger(by, rec) {
            let live = &c.live;
            let view_read = self.own_xrec_uses(live.table).view;
            let as_main = main.as_ref().is_some_and(|m| {
                let m = m.borrow();
                fields_identical(&m.fields, &live.fields) && (XrecView::of(&m).same(&live.xview) || !view_read)
            });
            if at_call.is_some() || !as_main {
                live.serve();
            }
            return Some(c.xrec(rec));
        }
        let x = at_call.map(|at| Self::xrec_after_ext_before(at, rec)).or(main);
        if let (Some(x), Some(write)) = (&x, by.write().filter(|_| by.plain.is_some() || measured.is_some())) {
            write.hand_out_own_trigger(x, rec);
        }
        x
    }

    /// The call, and the Rec, of xRec `x` when `x` is the xRec a served call of a single statement hands to a trigger that runs
    /// now: the table's own `OnInsert` or `OnDelete`, or a table extension's ([`LiveCall::trigger_xrecs`]).
    fn call_of_served_xrec(&self, x: &Rec) -> Option<(Rc<LiveCall>, Rec)> {
        let at = Rc::as_ptr(x) as usize;
        (self.insert_delete_calls.borrow().iter()).find_map(|c| {
            let rec = c.trigger_xrecs.borrow().iter().find(|(p, _)| *p == at)?.1.upgrade()?;
            Some((c.clone(), rec))
        })
    }

    /// The Rec of xRec `x` when it is the xRec of a served trigger ([`Self::call_of_served_xrec`]).
    pub(super) fn rec_of_served_xrec(&self, x: &Rec) -> Option<Rec> {
        self.call_of_served_xrec(x).map(|(_, rec)| rec)
    }

    /// A record method that writes the view (`writes_view`) on the xRec of a trigger of a served call (`rec_of_served_xrec`).
    /// On a stored record xRec shares the filters and the key of Rec: `SetRange`, `SetFilter`, `SetCurrentKey` and `Reset`
    /// on xRec change Rec's too, at the later sites and in the caller's variable after the call (corpus PR 2109 rule 6,
    /// `Insert_TI_Filter`, `Insert_TI_CurKey`, `Delete_TD_Filter`), so they run on Rec first, under `xrec-one-per-operation`.
    /// `Copy` and `Clear` write fields (rule 3) and run. Every other method that writes the view refuses, and so does each
    /// on a temporary record: its xRec keeps its own view, which a later procedure's xRec on that variable shows too
    /// (`InsertTmp_TI_Filter` :5027 `P.X ... f=FldA: FA`), not measured here.
    pub(super) fn xrec_view_write(&mut self, method: RecordOp, x: &Rec, args: &[Value]) -> Result<(), Signal> {
        if !super::write_call_xrec::writes_view(Some(method)) || matches!(method, RecordOp::Copy | RecordOp::Clear) {
            return Ok(());
        }
        if self.xrec_of_live_rename(x) || self.xrec_operation.of_unmeasured_rename(x) {
            // Rule 6 for a Rename: the view holds until the extension's `OnRename` and is the caller's again at the After sites.
            return Err(Signal::unsupported(format!(
                "Record.{}() on the xRec of a Rename: its view is Rec's until the extension's OnRename and the caller's again after (corpus PR 2109 rule 6), not measured",
                method.name()
            )));
        }
        let Some((call, rec)) = self.call_of_served_xrec(x) else {
            return Ok(());
        };
        let stored = !x.borrow().temporary;
        match method {
            RecordOp::SetRange | RecordOp::SetFilter | RecordOp::SetCurrentKey | RecordOp::Reset if stored => {
                assume(Assumption::XrecOnePerOperation);
                let was = call.touched.get();
                let done = self.mirroring_xrec_view(&rec, |s| s.record_op(method, &rec, &mut args.to_vec()));
                call.touched.set(was);
                *call.view.borrow_mut() = XrecView::of(&rec.borrow());
                done.map(|_| ())
            }
            _ => Err(Signal::unsupported(format!(
                "Record.{}() on the xRec of a trigger of an Insert or Delete: its view is Rec's on a stored record and its own on a temporary one (corpus PR 2109 rule 6), not measured for this method",
                method.name()
            ))),
        }
    }

    /// The call that hands its xRec to the table's own `OnInsert` or `OnDelete`: measured now, on a table whose own code is measured
    /// ([`LiveCall::table_code_measured`]).
    fn served_to_table_trigger<'a>(by: &ByStatement<'a>, rec: &Rec) -> Option<&'a CallXRec> {
        by.call
            .filter(|c| c.live.table_code_measured() && Self::call_measured_now(&c.live, rec))
    }

    /// Which readers the xRec of the own `OnInsert` or `OnDelete` of table object `table` serves in a call of `kind` with
    /// `scope`, on a temporary record (`temporary`), on `path`, the one place that decides it:
    /// - every reader in a single statement of a [`CallPath::Plain`] call, on every table, as on main;
    /// - every reader on a table outside Microsoft's apps, in a single statement and in a row of a `DeleteAll` whose
    ///   layout the cells measure ([`RowCopy::own_trigger`], [`Self::call_scope`]); in a row of a [`CallPath::Plain`]
    ///   call on another layout no reader, and the row runs no call, as on main (a [`CallPath::Measured`] call there
    ///   gives the copy following Rec's view, as on main);
    /// - the Validate only, with its [`OwnValidateCell::acts`], in an [`OwnValidateCell`] (Base Application's own table,
    ///   `insert_delete_cells.rs` `Session::base_application_table_id`; the cells ran on the W1 Base Application);
    /// - no reader on every other Microsoft table, statement and record ([`XrecReaders::Kept`]): there a row of a
    ///   `DeleteAll` of a [`CallPath::Plain`] call runs no call;
    /// - no reader in a [`CallPath::AfterWholeWrite`] call, on every table: the cells of `whole_write_cells.rs` run no code
    ///   of the table ([`LiveCall::after_whole_write`]) and the cells above no whole write, so the table's own code keeps
    ///   main's xRec ([`LiveCall::table_code_measured`]).
    fn own_trigger_readers(
        &self,
        table: usize,
        kind: CallKind,
        temporary: bool,
        path: CallPath,
        scope: &CallScope,
    ) -> XrecReaders {
        let row = match scope {
            _ if path == CallPath::AfterWholeWrite => return XrecReaders::Kept,
            CallScope::Statement if path == CallPath::Plain => return XrecReaders::Every,
            CallScope::Statement => None,
            CallScope::Row(r) => Some(r),
        };
        if !self.microsoft_table(table) {
            let measured = path == CallPath::Measured || row.is_some_and(|r| r.own_trigger);
            return if measured {
                XrecReaders::Every
            } else {
                XrecReaders::Kept
            };
        }
        self.own_validate_cell(table, kind, row.is_some(), temporary)
            .filter(|_| row.is_none_or(|r| r.own_trigger))
            .map_or(XrecReaders::Kept, |c| XrecReaders::ValidateOnly(c.acts))
    }

    /// The [`OwnValidateCell`] of table object `table` for statement `kind`, a row of a `DeleteAll` (`row`) or not, on a
    /// temporary record or not, if one is.
    fn own_validate_cell(
        &self,
        table: usize,
        kind: CallKind,
        row: bool,
        temporary: bool,
    ) -> Option<&'static OwnValidateCell> {
        let id = self.base_application_table_id(table);
        (OWN_VALIDATE_CELLS.iter())
            .find(|c| Some(c.table) == id && c.kind == kind && c.row == row && c.temporary == temporary)
    }

    /// The scope of an insert or delete on table `t`: one statement, or the row of `delete_all` with the places whose copy
    /// holds the caller's filters ([`RowCopy`]), the one place that decides them. The number of extensions decides
    /// nothing ([`RowLayout`]):
    /// - in the table's own trigger on a Microsoft table (whose own trigger serves the cells only,
    ///   [`Self::own_trigger_readers`]); on another table in a [`RowLayout`] where no extension declares a trigger of any
    ///   kind (the cells' extensions declare fields only, XRecOwnValidateObjects.al:298-392, :1427-1449, :1498-1544): on a
    ///   normal record on a table of the app under test, in its app on a dependency app's table (`D0_DeleteAll_Range`
    ///   :1884, `DS_DeleteAll_Range` :1944), or of the app under test there (`DX_DeleteAll_Range` :1914); on a temporary
    ///   record (where the copy holds no filters, and a [`CallPath::Plain`] row runs the call only here) on a table of the
    ///   app under test (`T0_DeleteAll_Range_Temporary` :1012). With a trigger, the one of the T1D cells in the table's app
    ///   on a table of the app under test, normal or temporary ([`Self::declares_as_t1d`], `T1D_DeleteAll_Range` :857,
    ///   `T1D_DeleteAll_Range_Temporary` :1040);
    /// - one `SetRange` or one `SetFilter` on Rec there keeps the copy for a Validate or a procedure on Rec there (each
    ///   directly or in a procedure the trigger called, a hop being no shape) ([`RowCopy::view_write_measured`]) with
    ///   field-only extensions on a table of the app under test, on a normal record, in the views of the TV cells only
    ///   (`write_call_xrec.rs` `Session::row_view_serves`); every other reader after a write of Rec's view in a row keeps
    ///   main's answer, and so does every row that entered with another view than the caller's but for its filters, and a
    ///   row that entered with other filters until its own `SetFilter` leaves that same view ([`entered_view`]);
    /// - a Validate in a procedure the table's own trigger called is the chain of the layout's cell and
    ///   `TP_DeleteAll_Range_Proc` :1144 (the procedure hop with no extension): a hop is no shape (CLAUDE.md rule 3);
    /// - for an OnValidate in a trigger of the extensions, or a procedure it called, extensions in its app on a table of
    ///   the app under test; in the trigger only, extensions of the app under test on a dependency app's table, laid out
    ///   as the DR cell ([`Self::declares_as_dr`]).
    /// - an `OnBeforeDeleteEvent` subscriber outside Microsoft's apps (`outside_subscribers`) leaves the row measured only
    ///   as the cells run it ([`RowSubscriberFacts`]).
    fn call_scope(&self, t: &TableDef, rec: &Rec, delete_all: Option<RowOf>, outside_subscribers: bool) -> CallScope {
        let Some(row) = delete_all else {
            return CallScope::Statement;
        };
        let caller = Rc::as_ptr(row.caller()) as usize;
        let c = row.caller().borrow();
        let entered = match row {
            RowOf::Cursor(_) => entered_view(&rec.borrow(), &c),
            RowOf::Snapshot(_) => EnteredView::Callers,
        };
        let entered_callers = matches!(entered, EnteredView::Callers);
        let (left, inherited_view) = match entered {
            EnteredView::Callers => (false, None),
            EnteredView::OtherFilters(filters) => (false, Some(filters)),
            EnteredView::Other => (true, None),
        };
        let table = t.object as usize;
        let objects = &self.engine.program.objects;
        let declares_any_trigger =
            (extensions_of(&self.engine.program, table).iter()).any(|e| declares_trigger(&objects[*e]));
        let layout = self.row_layout(table);
        let own_measured = match (layout, declares_any_trigger, c.temporary) {
            (Some(RowLayout::UnderTest), true, _) => self.declares_as_t1d(t),
            (Some(RowLayout::UnderTest), false, _) => true,
            (Some(RowLayout::Dependency | RowLayout::FromAppUnderTest), false, false) => true,
            _ => false,
        };
        // The layouts of the T0, T1, TV and TV1 cells (also S0 and S1's), normal or temporary (`t_layout`), and on a
        // normal record (`as_t_cells`): one view write of the own trigger (TV_*, TV1_*).
        let t_layout = matches!(layout, Some(RowLayout::UnderTest)) && own_measured && !declares_any_trigger;
        let as_t_cells = t_layout && !c.temporary;
        // An OnBeforeDeleteEvent subscriber outside Microsoft's apps: the corpus app's ("LT XOV Del Subs",
        // XRecOwnValidateObjects.al:1732-1876, corpus PR 2010 at a4033236) runs on every row of the T0, T1, TV, TV1, S0,
        // S1 and Sales Header cells, doing nothing to Rec outside the SB cells: under the callers of `SubscriberCaller`,
        // also on a temporary record (`T0_DeleteAll_Range_Temporary` :1012) and in a row that entered with an earlier
        // row's view (`TV_DeleteAll_SetFilterInTrigger` :1718, row 2). Its acts on Rec (`write_call_xrec.rs`
        // `RowSubscribers`) are measured as the SB cells run them (:2357-:2700): on a normal record, in a row that
        // entered with the caller's view ([`EnteredView::Callers`]), under their caller (`KeyRange`, `NoWildcard`).
        let sales_header = layout.is_none()
            && (self.own_validate_cell(table, CallKind::Delete, true, c.temporary))
                .is_some_and(|cell| SUBSCRIBER_ROW_TABLES.contains(&cell.table));
        let caller_state = subscriber_caller(&c, t, sales_header);
        let subscriber_layout = (t_layout || sales_header) && caller_state.is_some();
        let subscriber_acts = subscriber_layout
            && !c.temporary
            && entered_callers
            && matches!(
                caller_state,
                Some(SubscriberCaller::KeyRange | SubscriberCaller::NoWildcard)
            );
        let ext_triggers = match layout {
            _ if left => ExtRowCopy::No,
            Some(RowLayout::UnderTest) => ExtRowCopy::TriggersAndProcedures,
            Some(RowLayout::FromAppUnderTest) if self.declares_as_dr(t) => ExtRowCopy::Triggers,
            _ => ExtRowCopy::No,
        };
        CallScope::Row(RowCopy {
            filters: c.filters.clone(),
            caller,
            inherited_view,
            own_trigger: !left && (self.microsoft_table(table) || own_measured),
            view_write_measured: !left && as_t_cells,
            ext_triggers,
            subscribers: RowSubscriberFacts {
                outside: outside_subscribers,
                layout: subscriber_layout,
                acts: subscriber_acts,
                key: t.keys[0].clone(),
            },
        })
    }

    /// Whether a subscriber outside Microsoft's apps gets the `OnBeforeDeleteEvent` of table object `table` now (static, or
    /// manual and bound; `dispatch.rs` `Session::event_subscribers`). One the runner cannot list counts as one.
    fn outside_delete_subscribers(&mut self, table: usize) -> bool {
        let Ok(subscribers) = self.event_subscribers(table, "onbeforedeleteevent") else {
            return true;
        };
        let objects = &self.engine.program.objects;
        subscribers
            .iter()
            .any(|s| !self.of_microsoft_app(objects[s.object].app))
    }

    /// Whether the one extension of table `t` that declares a trigger declares the triggers of the T1D cells and no other,
    /// each body the cell's line for line and the procedure they call the cell's ([`T1D_TRIGGERS`], [`LOG_ADD`]; recurring
    /// finding 25: a trigger name says nothing about what runs). Its OnBeforeInsert never runs in a row. Extensions beside
    /// it that declare no trigger are no shape ([`RowLayout`]).
    fn declares_as_t1d(&self, t: &TableDef) -> bool {
        use crate::pages::pinned_body::{Names, extension_triggers_are};
        let Some(e) = self.only_trigger_extension(t) else {
            return false;
        };
        extension_triggers_are(&self.engine, e, &T1D_TRIGGERS, &[LOG_ADD], &mut Names::default())
    }

    /// The extension of table `t` that declares a trigger of any kind, if exactly one does.
    fn only_trigger_extension(&self, t: &TableDef) -> Option<usize> {
        let objects = &self.engine.program.objects;
        let mut declaring = (extensions_of(&self.engine.program, t.object as usize).iter().copied())
            .filter(|e| declares_trigger(&objects[*e]));
        let e = declaring.next()?;
        declaring.next().is_none().then_some(e)
    }

    /// Whether table object `table` is in a Microsoft app.
    fn microsoft_table(&self, table: usize) -> bool {
        self.of_microsoft_app(self.engine.program.objects[table].app)
    }

    /// How the extensions of table object `table`, outside Microsoft's apps and in a known app, stand to it, if as in a row
    /// cell ([`RowLayout`]).
    fn row_layout(&self, table: usize) -> Option<RowLayout> {
        if self.microsoft_table(table) {
            return None;
        }
        let program = &self.engine.program;
        let role = |o: usize| app_role(program, program.objects[o].app);
        let table_role = role(table)?;
        let extensions = extensions_of(program, table);
        if extensions
            .iter()
            .all(|e| program.objects[*e].app == program.objects[table].app)
        {
            return Some(match table_role {
                AppRole::Dependency => RowLayout::Dependency,
                AppRole::UnderTest => RowLayout::UnderTest,
            });
        }
        let under_test = extensions.iter().all(|e| role(*e) == Some(AppRole::UnderTest));
        (table_role == AppRole::Dependency && under_test).then_some(RowLayout::FromAppUnderTest)
    }

    /// Whether table `t` stands as in `DR_DeleteAll_Range` :1974: no table-level trigger of its own, and of its
    /// extensions one declares a trigger, the cell's OnBeforeDelete and no other, its body the cell's line for line and
    /// the procedures it calls the cell's ([`DR_TRIGGERS`], [`DR_CALLEE`], [`LOG_ADD`]; XRecOwnValidateObjects.al "LT
    /// XOV DR E1", XovXaObjects.al "XA XOV DR"; principle: a declaring extension is served only with the cell's
    /// triggers, bodies and callees). Extensions beside it that declare no trigger are no shape ([`RowLayout`]).
    fn declares_as_dr(&self, t: &TableDef) -> bool {
        use crate::pages::pinned_body::{Names, extension_triggers_are};
        let own = self.engine.program.objects[t.object as usize]
            .routines
            .iter()
            .any(|r| r.is_trigger && r.field.is_none());
        let Some(e) = self.only_trigger_extension(t) else {
            return false;
        };
        !own && extension_triggers_are(
            &self.engine,
            e,
            &DR_TRIGGERS,
            &[DR_CALLEE, LOG_ADD],
            &mut Names::default(),
        )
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
        // Outside the placements main served, main refused a read of these triggers' xRec; a test that reads one rests on
        // the order of the triggers that hold code (review of PR 10203 r3, H1), so the read marks it. A test that reads none
        // runs as on main.
        let order_on_read = live.xrec_named && !live.placement_pinned && self.same_app_code_order_assumed(t, name);
        for (o, r) in self.ext_triggers_in_order(t, name) {
            let miss = Self::call_miss_now(live, rec);
            let measured = miss.is_ok();
            let (x, mark) = match miss {
                Ok(()) => (call.xrec(rec), XREC_OF_INSERT_DELETE_CALL),
                Err(m) => (
                    Self::xrec_handle(rec, self.initial_fields(t.object as usize).to_vec()),
                    m.mark(),
                ),
            };
            x.borrow_mut().unpinned_buffer = Some(mark);
            if measured && order_on_read && live.carry.borrow().is_none() {
                x.borrow_mut().buffer_assumption = Some(Assumption::SameAppTableExtOrderById);
            }
            if measured && !live.statement {
                self.xrec_operation.note_delete_all_row_xrec();
            }
            self.ext_xrec_triggers += 1;
            if measured && live.statement {
                live.trigger_xrecs
                    .borrow_mut()
                    .push((Rc::as_ptr(&x) as usize, Rc::downgrade(rec)));
            }
            let ran = self.run_trigger(o, r, rec, Some(&x));
            live.trigger_xrecs.borrow_mut().clear();
            self.ext_xrec_triggers -= 1;
            ran?;
            if measured {
                live.trigger_left(&x.borrow());
            }
        }
        Ok(())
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
        let in_extension = (self.frames.last()).is_some_and(|o| extensions_of(&self.engine.program, table).contains(o));
        // A codeunit procedure that got the xRec by var from the trigger (the log of corpus PR 2109, XRecOwnWritesObjects.al
        // `LT XW Log`.Fmt :1345-1384 reads `GetFilters` and `CurrentKey` of it at every site): the same reads, under
        // `xrec-one-per-operation`.
        let in_codeunit =
            (self.frames.last()).is_some_and(|&o| self.engine.program.objects[o].kind == al_ir::ObjKind::Codeunit);
        let measured = match method {
            RecordOp::GetFilters | RecordOp::MarkedOnly | RecordOp::CurrentKey | RecordOp::Count if args.is_empty() => {
                if in_codeunit && !in_extension {
                    assume(Assumption::XrecOnePerOperation);
                }
                in_extension || in_codeunit
            }
            // `xRec.Init()`, `xRec.TransferFields(Rec)` and `xRec.Copy(Rec)` in a trigger: the later sites see their result (rule 3
            // of corpus PR 2109, `Insert_EBI_Init` :9554-9834, `Insert_EBI_Transfer`, `Insert_EBI_Copy`).
            RecordOp::Init | RecordOp::TransferFields | RecordOp::Copy if in_extension => {
                assume(Assumption::XrecOnePerOperation);
                true
            }
            // A view method on xRec: `xrec_view_write` ran it on Rec as well, where xRec shares Rec's view.
            RecordOp::SetRange | RecordOp::SetFilter | RecordOp::SetCurrentKey | RecordOp::Reset if in_extension => {
                assume(Assumption::XrecOnePerOperation);
                true
            }
            RecordOp::Get => {
                // The row `Get` loads is no write of the operation: the later sites keep the fields at the call
                // (`LiveCall::trigger_left`).
                self.insert_delete_calls
                    .borrow()
                    .iter()
                    .for_each(|c| c.loaded.set(true));
                in_extension
            }
            // Its filter group read in the extension's OnBeforeInsert and OnBeforeDelete is Rec's (corpus PR 1938
            // XRecCallShapesTests.al `Flt_ExtBI_GetFilters_FilterGroup2`, `Flt_ExtBD_GetFilters_FilterGroup2`: `G2 x=2 r=2`,
            // `G0 x=0 r=0`), under `xrec-copy-at-call`. In the extension's other triggers it is not measured.
            RecordOp::FilterGroup if in_extension && args.is_empty() && self.in_ext_before_insert_or_delete() => {
                assume(Assumption::XrecCopyAtCall);
                true
            }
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

    /// The routine running now is a trigger `OnBeforeInsert` or `OnBeforeDelete` (of a table extension, at the caller).
    fn in_ext_before_insert_or_delete(&self) -> bool {
        let (Some(&o), Some(c)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        let name = self.engine.program.objects[o].routines[c.routine].name.as_str();
        name.eq_ignore_ascii_case("OnBeforeInsert") || name.eq_ignore_ascii_case("OnBeforeDelete")
    }

    /// The facts of `live` that main's subscriber chain read (`write_call_xrec.rs` `Session::subscriber_of_call_at`): the
    /// table outside Microsoft's apps, the call still in its measured shape, and for a subscriber that calls the procedure
    /// itself (`direct`) Rec's fields but the system fields still those at the call (the cells read before any write to Rec,
    /// XRecMsMultiAppsObjects.al `S4BI` .. `S4AD`).
    pub(super) fn subscriber_chain_measured(&self, live: &LiveCall, rc: &Rec, direct: bool) -> bool {
        live.table_code_measured()
            && Self::call_measured_now(live, rc)
            && (!direct || self.user_fields_as_at_call(live, rc))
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

    /// Runs the table's own trigger `name` (`OnInsert`, `OnDelete`), if the table declares it, with the xRec of
    /// [`Self::insert_delete_table_xrec`] (from the call, `at_call` and `main`): a table without the trigger gives no xRec to
    /// read, so it flags nothing. In a measured call, a write of the trigger to that xRec ends the measured shape for the
    /// triggers after it: in BC the triggers that run after a write to xRec see it (XRecMsMultiAppsTests.al header, for a
    /// write in an extension). One shape of such a write in the table's trigger is served: `xrec_operation.rs` clause (3).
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
        let Some(tr) = self.table_trigger(t, name) else {
            return Ok(());
        };
        let served = Self::served_to_table_trigger(&by, rec).is_some();
        let x = self.insert_delete_table_xrec(&by, at_call, rec, main);
        let (call, statement) = (by.call, by.statement);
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
        let served_x = call.filter(|_| served && statement).zip(x);
        if let Some((c, x)) = served_x {
            c.live
                .trigger_xrecs
                .borrow_mut()
                .push((Rc::as_ptr(x) as usize, Rc::downgrade(rec)));
        }
        let ran = self.run_trigger(t.object as usize, tr, rec, x);
        if let Some((c, _)) = served_x {
            c.live.trigger_xrecs.borrow_mut().clear();
        }
        if statement {
            self.statement_table_triggers.pop();
        }
        if let Some(c) = statement_call {
            c.watch_own_trigger(false);
        }
        if let Some(w) = by.write() {
            w.own_trigger_returned();
        }
        ran?;
        if let (Some(c), Some(x), Some((fields, view))) = (call, x, before)
            && !holds_of(&c.live, &x.borrow(), &fields, &view)
        {
            if served && statement {
                c.live.trigger_left(&x.borrow());
            } else {
                c.live.changed.set(true);
            }
        }
        Ok(())
    }
}

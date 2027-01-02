//! The view a record gets when it is handed by value to a Record parameter of a procedure or of an event subscriber: the
//! parameter is not declared temporary and is of a table that is not TableType = Temporary. Entry:
//! `Session::record_param_copy` for a record of a stored table, `Session::temporary_into_stored_param` for a temporary one (by
//! the parameter binding of `call_inner` in `lib.rs`, which describes the call in a [`ByValueCall`]; for a subscriber,
//! `dispatch.rs` `raise_to_subscribers` asks [`Session::event_args`] what each parameter gets).
//!
//! A subscriber of a codeunit's or a table's event, custom or platform, gets a new record variable with the publisher
//! record's fields and loaded fields on a fresh view ([`subscriber_view`], the one rule). The subscriber parameter's
//! declaration decides whether the record is temporary, not the publisher's record.
//!
//! What a copy whose view is not pinned
//! answers afterwards (a procedure's parameter, or a subscriber of a page's or report's event): its own record methods (`Session::by_value_view_runs`, by `record_op_inner`), and every hand-off of it to
//! code that reads its view (`Session::by_value_view_handed`: a record method with it as the source, a page, report, XmlPort,
//! FilterPageBuilder or GetUrl it is handed to, as a Record or as a RecordRef); Copy and CopyFilters hand its marks to their
//! target, and `RecordRef.GetTable` hands the mark to the RecordRef (`Session::by_value_view_into_ref`), whose methods that read
//! the view refuse (`Session::by_value_ref_runs`, al-runner issue 9112; `by_value_fieldref_runs` for a FieldRef member).
//!
//! The view a record gets when it is handed by value to a Record parameter of a procedure or an event
//! subscriber (not temporary): for a codeunit's procedure called by name, or a table's procedure
//! called as `Row.Proc(Row)` from a codeunit, or a table's procedure whose parameter is a record of
//! another table called from a codeunit or a third table (`Buffer.Proc(Entry)`, al-runner issue 8385,
//! corpus:"BVT By Value Table Proc Tests": `other_table_cell`), or a report's procedure called by
//! name from the report itself, a codeunit or a page (al-runner issue 8386, assumption `by-value-
//! report-procedure`, corpus PR 1450, which also covers a FlowField key with a SetLoadFields before a
//! read handed from a codeunit), or a procedure of a table or table extension called without a receiver from a
//! procedure of the same object with a plain local record of the table (`Proc(Local)`, al-runner issue 8596,
//! corpus:"BVO By Value Local Copy Tests" and corpus:"BVF View Facts Tests": the default view for the view facts
//! `own_table_view_measured` names; `by_value_arg_origins`, set by `exec/run.rs` `run_call`), or a page's own `Rec` handed
//! from the page's code to a local procedure of the page or as `Rec.Proc(Rec)` in the shapes of corpus:"REC BVPage Tests"
//! (al-runner issue 8596: `page_rec_own_procedure`, `page_rec_row_proc`), or a Card's record handed to a procedure of its
//! ListPart or of its own in the shapes of corpus:"REC BVPP Tests" (al-runner issue 9839: `page_procedure_from_card`)
//! (`measured_callee`, which names the evidence, from the call's
//! `ByValueCall`: callee, instance, and `Dispatch` direct, subscriber or interface), the view of a
//! fresh record (`primary_view`) when every filter is in group -1, 0, 2 or 4 (or is the data item's
//! own `DataItemTableView`, handed from its `OnAfterGetRecord` to a codeunit's or its report's
//! procedure: `reports/item_view.rs` `own_item_view_handed`, al-runner issue 8838, corpus PR 1544,
//! flagged `by-value-report-procedure`), the caller stands in group 0 or 2 and holds no SetLoadFields
//! after a read or SetAutoCalcFields (`measured_view`, `measured_state`; the copy's ReadIsolation is
//! always Default, `default_read_isolation`); `Buffer.Proc(Entry)` and a card's local record on a declared secondary key
//! without a filter get it in the states `second_key_state_measured` and `card_second_key_measured` name (assumption
//! `by-value-beside-pinned-cells`); a caller's
//! SetLoadFields and a read, the row as the read left it (`fetched_row`), handed to a
//! codeunit's procedure with every filter in group 0 (`group0_declared_view`), give the fresh view
//! too, the copy keeping the fields the row loaded and dropping the request (al-runner issue 8839,
//! assumption `by-value-load-fields-after-read`, corpus PR 1543); a caller's SetAutoCalcFields in the
//! shape `measured_auto_calc` names is not handed on: the copy keeps the field values and drops it
//! (al-runner issue 8538, assumption `by-value-record-no-auto-calc`, corpus PR 1473); a temporary
//! record handed to a stored parameter of a codeunit procedure called by name loses its group-0
//! filters, and from a test codeunit its ad hoc key (`temporary_into_stored_param`, assumption
//! `by-value-temporary-adhoc-key`, al-runner issue 9662). The others are pinned by
//! corpus:"BVV By Value View Tests" (`Evidence::Pinned`, whose `Cells` name the test codeunit). A copy under an
//! assumption holds it in `RecordState::view_assumptions`, marked on a read of its view. An
//! event subscriber's parameter gets what `subscriber_view` says for its `EventArg`;
//! `dispatch.rs` `raise_to_subscribers` hands the answers to the subscriber's frame
//! (`EventState::next_event_args`). An interface call, or a procedure of a page, report, table or table extension, in a
//! shape none of the rules above names gives the view of a fresh record where `by_value_view/fresh_call.rs`
//! `fresh_call` says so (assumption `by-value-callee-view`, corpus PR 2611). A record of the session
//! company that a codeunit hands to a codeunit's procedure called by name gets the view of `fresh_copy` where
//! `session_caller_fresh` says so (assumption `by-value-session-company`, al-runner issue 11257, corpus PR 2591). Any other
//! call with filters, or a subscriber
//! copy of a page's or report's event whose publisher parameter is a by-value Record
//! (`EventArg::PublisherByValueOther`) without the view of a fresh record (`fresh_view`),
//! gives a copy marked `BY_VALUE_VIEW` whose view reads refuse. Two lists of the methods that read no view: `reads_no_view` for a
//! Record copy and `by_value_ref_runs` for a RecordRef that took the mark (narrower: Get, Insert, Modify, Reset, CalcFields,
//! GetFilters and Count run on the Record copy but refuse on the ref; KeyIndex and the CalcField of a Blob field run on the ref
//! under assumption `by-value-ref-keyindex-blob-calcfield`, only for a copy that holds the grant of `by_value_view/ref_source.rs`). Entry points: `record_param_copy` and `temporary_into_stored_param` (by the
//! parameter binding of `call_inner` in `lib.rs`; `exec/run.rs` `run_iface` sets
//! `Session::next_interface_call`), `by_value_view_marks` and `by_value_view_runs` (by
//! `record_op_inner`), `by_value_view_handed` (every hand-off that reads the view:
//! `pages/open/record_refusals.rs`, `reports.rs` `report_set_view` and `custom_layout_filter_views`,
//! `reports/execute_args.rs`, `xmlports/mod.rs` `xp_set_view`, `filterpage.rs`, `geturl.rs`), `by_value_view_into_ref` (by
//! `refs.rs` `gettable_record_copy`) and `by_value_ref_runs` and `by_value_fieldref_runs` (by `refs.rs` `recordref_op_inner`, `fieldref_op`, Copy, and `platform/links.rs` CopyLinks).

use crate::Session;
use crate::events::{EventKind, Subscriber};
use crate::records::{FLOWFIELD_KEY, Rec};
use crate::reports::ITEM_VIEW_GROUP;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{Instance, RecordState, RtType, Value};
use al_ir::{self as ir, ObjKind};
use std::cell::RefCell;
use std::collections::BTreeSet;
use std::rc::Rc;

mod fresh_call;
mod fresh_copy;
mod hand_on;
mod handed_state;
mod ref_source;
pub(crate) use fresh_copy::fresh_copy;
pub(crate) use ref_source::RefStep;

/// The `RecordState::unpinned_buffer` reason of a by-value copy whose view [`Session::by_value_view`] does not decide.
pub(crate) const BY_VALUE_VIEW: &str = "a record handed by value whose view the probe did not measure (a filter in filter group 1 or in a group other than -1, 0, 2 and 4, the caller standing in a group other than 0 and 2, a field sorted descending by SetAscending outside a codeunit's call to a codeunit and a report's to its own procedure, a SetLoadFields and a read before the hand-off other than to a codeunit's procedure with every filter in group 0, ascending and without marks or an ad hoc key, or with the row cleared, initialized or changed since the read, a SetAutoCalcFields outside the measured shape on the record, a call through an interface or a parameter of an object other than a codeunit, with a view other than filters on Normal fields in group 0, ascending and without marks (or a page's own Rec to the page's procedure outside the cells of corpus codeunit 97409), of a report procedure called from other than the report, a codeunit or a page, a key on a FlowField with a filter, another order, marks, or a SetLoadFields before a read other than handed from a codeunit to a codeunit's or a report's procedure, or of a table procedure other than Row.Proc(Row) or Buffer.Proc(Entry) of another table from a codeunit or a third table or Rec.Proc(Rec) in the cells of corpus codeunit 97409, or Proc(Local) of a local record from a procedure of the same table or table extension with view facts other than corpus codeunits 77373 and 73793 measure, or an event subscriber's parameter whose publisher parameter is a by-value Record of a page's or report's event): what the copy's view holds is not pinned";

/// The `RecordState::unpinned_buffer` reason of the copy of [`EventArg::OneParameterCell`]: GetFilters and Count of it are
/// the answers record/filters/ByValueRecordView.al:306 pins. Any other read of its view turns the mark into the assumption
/// `by-value-subscriber-view` ([`serve_event_reads`]); no read refuses.
pub(crate) const BY_VALUE_EVENT_READS: &str =
    "a by-value event subscriber record read other than by GetFilters and Count";

/// Takes [`BY_VALUE_EVENT_READS`] off `rec` before something other than GetFilters and Count reads its view: the copy is
/// then what every other served subscriber copy is, under assumption `by-value-subscriber-view`.
fn serve_event_reads(rec: &Rec) {
    let mut r = rec.borrow_mut();
    if r.unpinned_buffer == Some(BY_VALUE_EVENT_READS) {
        r.unpinned_buffer = None;
        r.view_assumptions = [Assumption::ByValueSubscriberView].into();
    }
}

/// Whether `why` is one of the marks of a by-value copy whose view is not pinned for every read: [`BY_VALUE_VIEW`] and
/// [`BY_VALUE_EVENT_READS`]. Field reads of such a copy run (`records.rs` `buffer_read_refused`).
pub(crate) fn by_value_mark(why: &str) -> bool {
    why == BY_VALUE_VIEW || why == BY_VALUE_EVENT_READS
}

/// What one parameter of an event subscriber gets when it takes a record by value ([`Session::event_args`]).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum EventArg {
    /// The parameter of the one-parameter cell (record/filters/ByValueRecordView.al:286-308) from a raise that does not
    /// have the facts of [`EventArg::CodeunitEvent`] (a trigger, or a procedure with an attribute): the publisher, its one
    /// by-value parameter, its `var` argument, and the only subscriber have every fact of that cell. The caller's record is
    /// checked at the copy (`Session::cell_record`).
    OneParameterCell,
    /// The publisher's parameter is a by-value Record of a codeunit's integration event, with the facts the cells of
    /// corpus:"BVE Event View Tests" and corpus:"BTC Four Param Event Tests" share ([`EventPublisher::routine_variables`],
    /// `Session::event_args`): a fresh view, pinned where the caller's view is one [`event_view_measured`] names.
    CodeunitEvent,
    /// The publisher's parameter is a by-value Record of a codeunit's event, and another fact is not those cells': a fresh
    /// view.
    PublisherByValue,
    /// Every other by-value Record parameter of a subscriber of a codeunit's or table's event (a `var` publisher parameter,
    /// a table's publisher, an event the platform raises): a fresh view.
    Served,
    /// The Record parameter of the subscriber of a report's event raised from a data item's `OnAfterGetRecord` with the
    /// item's own record, every fact by equality in [`Session::event_args`] (cells `B01` and `B02` of the local probe,
    /// assumption `by-value-hand-on-view`): a fresh view.
    ItemRow,
    /// The publisher's parameter is a by-value Record of a page's or report's event: not measured, the copy keeps the
    /// caller's view marked [`BY_VALUE_VIEW`].
    PublisherByValueOther,
    /// Every other parameter (not a by-value Record, the sender, or a page's or report's event with a `var` publisher
    /// parameter or raised by the platform): the copy keeps the caller's view. Not measured.
    Main,
}

/// The publisher routine of one raise (`publish` sets it) and whether its own facts are the measured cell's. Made once per
/// raise by [`Session::event_publisher`]; [`Session::event_args`] reads it for each subscriber.
pub(crate) struct EventPublisher {
    object: usize,
    routine: usize,
    /// The publisher's own facts are those of [`EventArg::OneParameterCell`].
    one_parameter_cell: bool,
    /// The publisher's facts that the cells of corpus:"BVE Publisher" and corpus:"BTC Publisher" share, and each Record
    /// argument of the raise is held by a parameter or a local variable of the raising procedure ([`RaiseArgs`]).
    routine_variables: bool,
    /// A by-value Record argument is the record of a data item, handed from its `OnAfterGetRecord` (`publish`).
    item_row: bool,
}

impl EventPublisher {
    /// The publisher's object and routine.
    pub(crate) fn routine_ids(&self) -> (usize, usize) {
        (self.object, self.routine)
    }
}

/// Where the Record arguments of one publisher call come from (`Session::raise_args`, asked by `finish_call`).
#[derive(Clone, Copy, Default, PartialEq, Eq, Debug)]
pub(crate) struct RaiseArgs {
    /// The publisher's only parameter takes the record a `var` parameter of the raising procedure holds
    /// (corpus:"BVV Publisher"/Raise).
    var_param: bool,
    /// The raising procedure is one of the publisher's object and each Record argument is the record one of its own
    /// variables holds: a `var` parameter (corpus:"BVE Publisher"/RaiseTwo), a by-value parameter
    /// (corpus:"BVE Publisher"/RaiseTwoFromValue) or a local variable (corpus:"BTC Publisher"/CopyLines).
    routine_variables: bool,
}

/// The evidence for a callee's by-value view ([`Session::measured_callee`]): a corpus pin, or an assumption of the registry.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Evidence {
    Pinned(Cells),
    /// The view of these cells for a call that differs from every one of them in another fact (assumption
    /// `by-value-beside-pinned-cells`).
    Beside(Cells),
    Assumed(Assumption),
}

/// The corpus cells a pinned by-value view rests on. [`Session::by_value_view`] asks for the rules that differ in more than
/// the view.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Cells {
    /// corpus:"BVV By Value View Tests": a codeunit's procedure, and `Row.Proc(Row)` from a codeunit.
    AnyRecord,
    /// corpus:"BVT By Value Table Proc Tests": `Buffer.Proc(Entry)`.
    OtherTable,
    /// corpus:"BVO By Value Local Copy Tests" and corpus:"BVF View Facts Tests": `Proc(Local)` within one table or table
    /// extension.
    OwnTable,
    /// corpus:"REC BVPage Tests" and corpus:"REC BVPP Tests": a record handed from a page's code.
    PageCode,
}

impl Evidence {
    fn assumption(self) -> Option<Assumption> {
        match self {
            Evidence::Pinned(_) => None,
            Evidence::Beside(_) => Some(Assumption::ByValueBesidePinnedCells),
            Evidence::Assumed(a) => Some(a),
        }
    }

    /// The evidence of a call that gets the view of `cells`, one of them by every fact or not.
    fn of(cells: Cells, pinned: bool) -> Evidence {
        match pinned {
            true => Evidence::Pinned(cells),
            false => Evidence::Beside(cells),
        }
    }

    /// The cells whose view the copy gets.
    fn cells(self) -> Option<Cells> {
        match self {
            Evidence::Pinned(c) | Evidence::Beside(c) => Some(c),
            Evidence::Assumed(_) => None,
        }
    }
}

/// The hand-on inside one object that `by-value-hand-on-view` names ([`Session::hand_on_view`]).
#[derive(Clone, Copy)]
enum HandOn {
    /// Group A: Rec to a procedure of its own table, the row it holds as [`RowOrigin`] says.
    OwnRec(RowOrigin),
    /// Group E: a plain local of another table, handed within an object of this kind.
    OtherRec(ObjKind),
}

/// Where the row of the Rec a group A hand-on hands on comes from (`own_rec_hand_on`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum RowOrigin {
    /// A `Get` or `FindFirst` statement of the test codeunit's own procedures (`RecordState::codeunit_read`).
    CodeunitRead,
    /// The line of a TestPage list a control's write validates (`ValidateSite::TestPageControl::trapped_static_list_line`).
    ListLine,
    /// A `Record.Validate(Field)` or `Record.Validate(Field, Value)` statement of AL code started the field's OnValidate, from a moment, a page and a row
    /// the cells have (assumption `by-value-validate-hand-on`; `Session::validate_rec_measured`,
    /// `Session::validate_statement_has_cells`).
    ValidateStatement,
}

impl RowOrigin {
    /// The assumption the copy of a hand-on of this origin holds.
    fn assumption(self) -> Assumption {
        match self {
            RowOrigin::CodeunitRead | RowOrigin::ListLine => Assumption::ByValueHandOnView,
            RowOrigin::ValidateStatement => Assumption::ByValueValidateHandOn,
        }
    }
}

/// How the procedure a record is handed to by value is reached.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Dispatch {
    /// A call of the procedure by name.
    Direct,
    /// An event raise to a subscriber (`dispatch.rs` sets `next_is_subscriber` and `next_event_args`).
    Subscriber,
    /// A call through an interface (`exec/run.rs` `run_iface` sets `Session::next_interface_call`).
    Interface,
}

/// The call a by-value Record parameter belongs to: the callee's object, the instance the procedure runs on (a table
/// procedure's holds its `Rec`, `enter_record`), how it is reached and, for a subscriber, what
/// [`Session::event_args`] says of each of its parameters. Made once per call by `call_inner` in `lib.rs`.
pub(crate) struct ByValueCall<'a> {
    callee: usize,
    /// The callee's routine.
    routine: usize,
    instance: &'a Rc<RefCell<Instance>>,
    dispatch: Dispatch,
    event_args: Vec<EventArg>,
    /// Per argument: where [`Session::by_value_arg_origins`] says it comes from.
    origins: Vec<ArgOrigin>,
    /// The call names a receiver (`Rec.Proc(Rec)`), not the bare `Proc(Rec)`.
    receiver: bool,
}

/// What `exec/run.rs` `run_call` knows of the call it makes and the callee's frame asks, set in `Session::next_call` and taken
/// once by `Session::call_inner` into the [`ByValueCall`].
#[derive(Default)]
pub(crate) struct NextCall {
    /// Per argument: where [`Session::by_value_arg_origins`] says it comes from.
    pub(crate) origins: Vec<ArgOrigin>,
    /// The call names a receiver (`Rec.Proc(Rec)`), not the bare `Proc(Rec)`.
    pub(crate) receiver: bool,
    /// The `var` arguments that are the caller's own `Rec` (`Session::own_record_args`), for the callee's frame.
    pub(crate) own_records: Vec<(usize, crate::variant_copy::OwnRecord)>,
}

/// Where an argument of a call comes from, as far as the by-value view asks ([`Session::by_value_arg_origins`]).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum ArgOrigin {
    /// Actual Rec and xRec of the same table, passed together in that order.
    ValidationPair,
    /// A plain local of a procedure of the callee's own table or table extension, the call without a receiver.
    OwnLocal,
    /// The `Rec` of the page whose code makes the call (the caller frame's own instance).
    CallerPageRec,
    /// A plain local Record variable (not a parameter) of the page routine that makes the call, which hands no `Rec`
    /// (`CallSite::local_values`).
    PageLocal,
    /// A global Record variable of the page whose code makes the call, held in a slot of its own (not `Rec` or `xRec`,
    /// not an element of an array), in a call that hands no `Rec`.
    PageGlobal,
    /// Any other argument.
    Other,
}

impl<'a> ByValueCall<'a> {
    /// `subscriber` and `interface`: the call is an event raise or an interface call; `event_args`: per parameter of a
    /// subscriber, what [`Session::event_args`] says of it; `next`: what `run_call` set for the call (each taken once, at the
    /// call).
    pub(crate) fn new(
        (callee, routine): (usize, usize),
        instance: &'a Rc<RefCell<Instance>>,
        subscriber: bool,
        interface: bool,
        event_args: Vec<EventArg>,
        next: NextCall,
    ) -> Self {
        let dispatch = match (subscriber, interface) {
            (true, _) => Dispatch::Subscriber,
            (false, true) => Dispatch::Interface,
            (false, false) => Dispatch::Direct,
        };
        ByValueCall {
            callee,
            routine,
            instance,
            dispatch,
            event_args,
            origins: next.origins,
            receiver: next.receiver,
        }
    }

    /// Where argument `index` comes from ([`Session::by_value_arg_origins`]); [`ArgOrigin::Other`] for one it left out.
    fn origin(&self, index: usize) -> ArgOrigin {
        self.origins.get(index).copied().unwrap_or(ArgOrigin::Other)
    }

    /// Whether the callee instance's `Rec` is `source` (a table procedure's receiver, `enter_record`; a page procedure
    /// called without a receiver from the page itself).
    fn rec_is(&self, rec_slot: Option<usize>, source: &Rec) -> bool {
        rec_slot.is_some_and(
            |s| matches!(self.instance.borrow().globals.get(s), Some(Value::Record(r)) if Rc::ptr_eq(r, source)),
        )
    }

    /// What [`Session::event_args`] says of parameter `index` of a subscriber; [`EventArg::Main`] for one it left out.
    fn event_arg(&self, index: usize) -> EventArg {
        self.event_args.get(index).copied().unwrap_or(EventArg::Main)
    }
}

/// Whether record method `method` reads neither the view (filters, key, order) nor the marks of the record it is called on: it
/// reads or writes the record's own fields or its row by primary key, reads the table's metadata, or names the fields to load.
/// The one list [`Session::by_value_view_read`] and [`Session::by_value_view_runs`] take.
pub(super) fn reads_no_view(method: RecordOp) -> bool {
    matches!(
        method,
        RecordOp::Get
            | RecordOp::GetBySystemId
            | RecordOp::Insert
            | RecordOp::Modify
            | RecordOp::Delete
            | RecordOp::Rename
            | RecordOp::Init
            | RecordOp::TestField
            | RecordOp::Validate
            | RecordOp::FieldNo
            | RecordOp::FieldName
            | RecordOp::FieldCaption
            | RecordOp::FieldError
            | RecordOp::IsTemporary
            | RecordOp::TableName
            | RecordOp::TableCaption
            | RecordOp::RecordId
            | RecordOp::TransferFields
            | RecordOp::SetLoadFields
            | RecordOp::AddLoadFields
            | RecordOp::LockTable
            | RecordOp::IsDirty
    )
}

/// Whether corpus:"BVV By Value View Tests" pins the view of `s`, handed by value to a callee [`Session::measured_callee`]
/// names: every filter in filter
/// group -1, 0, 2 or 4 (`ByValue_GroupMinus1Filter`, `ByValue_GroupMinus1_TwoFields`, `ByValue_Group0Filter_*`,
/// `ByValue_Group2Filter`, `ByValue_Group4Filter`, `ByValue_FlowFieldFilter_*`, `ByValue_CalcFields_*`), the caller standing
/// in group 0 or 2 (`ByValue_CallerInGroup2_*`), no field sorted descending by SetAscending. The key (primary, declared
/// secondary in `ByValue_SecondaryKey_*`, ad hoc in `ByValue_AdHocKey_Group0Filter`), Ascending (`ByValue_Descending_*`)
/// and the marks with MarkedOnly on or off (`ByValue_Marks_*`) are each measured. A filter in group 1 is seen by every
/// record of the table in the session (`ByValue_Group1Filter_OtherInstance`), which the runtime does not model.
/// `state_dropped`: what else the caller's record holds is a state the copy drops, a SetAutoCalcFields
/// [`Session::measured_auto_calc`] names or a SetLoadFields and a read `load_read` in [`Session::by_value_view`] names.
/// `item_view`: the filters in group [`ITEM_VIEW_GROUP`] are the data item's own `DataItemTableView`, handed from its
/// `OnAfterGetRecord` (`Session::own_item_view_handed`), which BC does not hand either (corpus PR 1450,
/// record/filters/ByValueRecordView.al:1675 and :1690; al-runner issue 8838).
fn measured_view(s: &RecordState, state_dropped: bool, item_view: bool) -> bool {
    s.filters
        .iter()
        .all(|f| matches!(f.group, -1 | 0 | 2 | 4) || (item_view && f.group == ITEM_VIEW_GROUP))
        && matches!(s.filter_group, 0 | 2)
        && s.field_descending == 0
        && (measured_state(s) || state_dropped)
}

/// Whether the probe measured what else `s` holds that a copy could keep: no SetLoadFields, or one before any read
/// (`ByValue_SetLoadFields`; [`load_after_read`]), and no SetAutoCalcFields. ReadIsolation is no such state
/// ([`default_read_isolation`]) where the record has a filter; one with a level and no filter is not this function's (the
/// cells with a level and no filter, `Iso_*_NoFilter`, stand on the primary key), so the later arms of
/// [`Session::by_value_view`] decide it, [`Session::session_caller_fresh`] among them. Every cell of
/// corpus:"BVV By Value View Tests" has these. SecurityFiltering of a by-value parameter is pinned on its own
/// (corpus:"LT SF Flow", `RecordState::security_filtering_unpinned`).
fn measured_state(s: &RecordState) -> bool {
    !load_after_read(s) && s.auto_calc.is_empty() && (s.read_isolation.assigned() == 0 || !s.filters.is_empty())
}

/// Whether `s` stands on a declared secondary key without a filter, in an order and a state the cells of corpus PR 3293 hand to a
/// procedure of another table from a codeunit and from a third table (`ByValueFacts_OtherTable_ReadIsolation_SecondKeyNoFilter`
/// and the cells next to it). Ascending: each ReadIsolation level (from a third table UpdLock); a SetLoadFields before, after or
/// without a read, at each level and the default one. No cell changes the row after its read by Init or by an assignment to a
/// field that was not loaded ([`fetched_row`]): main's answer stays there. Ascending(false): each level, no SetLoadFields. `auto_calc_measured`: a SetAutoCalcFields
/// [`Session::measured_auto_calc`] names; the cells hand it ascending, without a SetLoadFields, at each level and the default one.
fn second_key_state_measured(s: &RecordState, auto_calc_measured: bool) -> bool {
    let load = s.load.list.request().is_some();
    let level = s.read_isolation.assigned() != 0;
    let declared_key = s.key != 0 && s.adhoc.is_none();
    declared_key
        && (s.load.buffer.is_none() || fetched_row(s))
        && s.filters.is_empty()
        && s.filter_group == 0
        && s.field_descending == 0
        && s.marks.is_empty()
        && !s.marked_only
        && match (s.auto_calc.is_empty(), s.ascending) {
            (true, true) => load || level,
            (true, false) => level && !load,
            (false, true) => auto_calc_measured && !load,
            (false, false) => false,
        }
}

/// Whether `s` is a card's local record as the cells `ByValueFacts_Card_SecondKeyNoFilter_LocalToOwn` and
/// `ByValueFacts_Card_ReadIsolation_SecondKeyNoFilter_LocalToOwn` (and `_LocalToPart`) of corpus PR 3293 hand it: a declared
/// secondary key without a filter, ascending, at any ReadIsolation level, no SetLoadFields and no SetAutoCalcFields.
fn card_second_key_measured(s: &RecordState) -> bool {
    s.key != 0
        && s.filters.is_empty()
        && group0_declared_view(s)
        && s.load.list.request().is_none()
        && s.auto_calc.is_empty()
}

/// Whether `s` reads a table of the session company with a view of its own: no ChangeCompany, no CRM table, no link filter of
/// a page action (`Session::by_value_view`'s entry, and the temporary record of `Session::temporary_into_stored_param`'s
/// OnValidate hand-on).
fn session_table_view(s: &RecordState) -> bool {
    s.company.is_none() && !s.crm && s.run_page_link.is_none()
}

/// A by-value copy of a record is at ReadIsolation Default, whatever level the caller's record holds; the caller keeps its
/// level (corpus:"BTD Read Isolation Tests"; corpus PR 2382 at cd74fcd8b, open,
/// record/filters/ByValueReadIsolationView.al codeunit 82732: every level, with no, one and several filters).
pub(crate) fn default_read_isolation(copy: &mut RecordState) {
    copy.read_isolation = Default::default();
}

/// Whether `s` holds no SetAutoCalcFields and ReadIsolation at its default.
fn plain_state(s: &RecordState) -> bool {
    s.auto_calc.is_empty() && s.read_isolation.assigned() == 0
}

/// Whether `s` holds a SetLoadFields and a buffer (`load.buffer` is set by a read and kept by `Clear`), whichever came
/// first.
fn load_after_read(s: &RecordState) -> bool {
    s.load.list.request().is_some() && s.load.buffer.is_some()
}

/// Whether the buffer of `s` holds the row a read fetched, as the read left it: not kept by `Clear` (`Buffer::cleared`), no
/// `Init` since the fetch (`Buffer::init`), no field assigned while not loaded (`Buffer::assigned`), and every field that
/// is not loaded still holding its fetched value (`Buffer::fetched`; the test `partial.rs` reads before a SetLoadFields).
/// Every cell of record/filters/ByValueLoadFieldsAfterRead.al (corpus PR 1543) hands such a row.
fn fetched_row(s: &RecordState) -> bool {
    let Some(b) = &s.load.buffer else {
        return false;
    };
    let as_fetched = |p: usize| {
        b.have.contains(p)
            // A FlowField SetAutoCalcFields calculated after the read (cells `AutoCalc_Loaded`, `AutoCalc_Loaded_UpdLock`).
            || s.auto_calc.contains(&p)
            || b.fetched
                .0
                .as_deref()
                .and_then(|f| f.get(p))
                .is_some_and(|f| matches!(f, Value::Blob(_)) || s.fields.get(p).is_some_and(|v| f.identical(v)))
    };
    !b.cleared && !b.init && b.assigned.is_empty() && (0..s.fields.len()).all(as_fetched)
}

/// Whether every filter of `s` is in filter group 0, `s` stands in group 0 on the primary or a declared key (no ad hoc key),
/// ascending, with no field sorted descending, no marks and MarkedOnly off. The view of every cell of
/// record/filters/ByValueLoadFieldsAfterRead.al (corpus PR 1543): no filter, `SetRange(Status, Posted)`, and the
/// secondary key (Status, Doc) with `SetRange(Doc, ..)` after the read (`ByValueLoad_SecondaryKeyNarrowedThenFindSet`, :283).
fn group0_declared_view(s: &RecordState) -> bool {
    declared_view(s, false)
}

/// [`group0_declared_view`]; `item_view`: a filter in group [`ITEM_VIEW_GROUP`] is the data item's own `DataItemTableView`
/// (`Session::own_item_view_handed`; cells `DataItem_Loaded_Key` and `DataItem_Loaded_UpdLock_Key`).
fn declared_view(s: &RecordState, item_view: bool) -> bool {
    s.filters
        .iter()
        .all(|f| f.group == 0 || (item_view && f.group == ITEM_VIEW_GROUP))
        && s.filter_group == 0
        && s.adhoc.is_none()
        && s.ascending
        && s.field_descending == 0
        && s.marks.is_empty()
        && !s.marked_only
}

/// Whether `s` has the view [`group0_declared_view`] names on the primary key, no SetLoadFields, and the state
/// [`measured_state`] names. The caller's record of `ByValue_EventSubscriberParameter`
/// (corpus:"BVV By Value View Tests"/ByValue_EventSubscriberParameter, `SetRange(Status, Posted)` on a fresh record) and of
/// `ByValue_TemporaryToPlainParameter` (corpus:"BVV By Value View Tests"/ByValue_TemporaryToPlainParameter).
fn group0_view(s: &RecordState) -> bool {
    group0_declared_view(s) && s.key == 0 && s.load.list.request().is_none() && measured_state(s)
}

/// Whether `s` has the view of a fresh record ([`primary_view`]) and no SetLoadFields: a by-value copy of it has no filter,
/// key, order or mark that a rule could drop.
fn fresh_view(s: &RecordState) -> bool {
    s.filters.is_empty() && group0_view(s)
}

/// Whether `s`, the record a codeunit's event hands by value, has a view the event cells measure, every fact by equality:
/// each filter in group 0, 2 or 4 (corpus:"BVE Event View Tests"/EventView_TwoParams_Fresh_Group0,
/// corpus:"BVE Event View Tests"/EventView_ThreeParams_Fresh_Group2,
/// corpus:"BVE Event View Tests"/EventView_ThreeParams_Get_Group4_Marked) on a field of FieldClass Normal, the caller
/// standing in group 0, the primary or a declared key in either order with or without a field sorted descending by
/// SetAscending (corpus:"BVE Event View Tests"/EventView_TwoParams_FindSetNext_Group2_SetAscendingFalse,
/// corpus:"BVE Event View Tests"/EventView_ThreeParams_FindMinus_Group0_AscendingFalse), marks with MarkedOnly on or off, no
/// SetLoadFields, SetAutoCalcFields or ReadIsolation ([`plain_state`]), in the session company with no link filter of a page
/// ([`session_table_view`]) and no ChangeCompany call, also one that names the session company. The cells hand a fresh record and one after Find,
/// FindSet and Next, FindFirst, FindLast, FindMinus and Get; a FindSet loop under two filters in group 0 is
/// corpus:"BTC Four Param Event Tests"/FourParams_LoopLine_VariantGetTable.
fn event_view_measured(table: Option<&ir::Table>, s: &RecordState) -> bool {
    s.filters
        .iter()
        .all(|f| matches!(f.group, 0 | 2 | 4) && normal_field(table, f.field))
        && s.filter_group == 0
        && s.adhoc.is_none()
        && s.load.list.request().is_none()
        && plain_state(s)
        && session_table_view(s)
        // No cell calls ChangeCompany; naming the session company leaves `company` empty.
        && !s.change_company_called
}

/// What a by-value record parameter of an event subscriber holds, for the subscriber parameter `arg` of the raise: `s` is
/// the publisher's record, `c` the copy made of it. One rule for every served publisher (assumption
/// `by-value-subscriber-view`, corpus PR 2500, record/filters/ByValueSubscriberViewTests.al; the pinned
/// record/filters/ByValueSubscriberView.al:38-59 measures part of it): the fields, the loaded
/// fields and the row stay, the view is a fresh record's (filter group 0, the primary key ascending, no filters, no marks),
/// the company the session's, without SetAutoCalcFields, ReadIsolation, a pending SetLoadFields or a page link. A filter
/// in group 1 is the session's on the table, not the variable's, and stays. `pinned`: the caller's view is one the merged
/// cells measure ([`event_view_measured`]). Else the copy holds the assumption where it is not what the caller held.
/// `cell`: `s` is the caller's record of [`EventArg::OneParameterCell`] (`Session::cell_record`); that copy holds
/// [`BY_VALUE_EVENT_READS`] in place of the assumption, so the two reads that cell pins stay clean.
fn subscriber_view(s: &RecordState, c: &mut RecordState, arg: EventArg, pinned: bool, cell: bool) {
    match arg {
        EventArg::Main => return,
        EventArg::PublisherByValueOther => {
            if s.unpinned_buffer.is_none() && !fresh_view(s) {
                c.unpinned_buffer = Some(BY_VALUE_VIEW);
            }
            return;
        }
        EventArg::OneParameterCell if cell && s.unpinned_buffer.is_none() && !fresh_view(s) => {
            primary_view(c);
            c.unpinned_buffer = Some(BY_VALUE_EVENT_READS);
            return;
        }
        EventArg::OneParameterCell
        | EventArg::CodeunitEvent
        | EventArg::PublisherByValue
        | EventArg::Served
        | EventArg::ItemRow => {}
    }
    // A buffer mark that is not about the view stays, with the caller's view (main).
    let view_mark = |why| by_value_mark(why) || why == FLOWFIELD_KEY || why == crate::records::RUN_PAGE_LINK_COPY;
    if !c.unpinned_buffer.is_none_or(view_mark) {
        return;
    }
    // A mark taken off the copy is a change too: main refused the reads it now answers.
    let changed = !holds_fresh_view(s) || s.unpinned_buffer.is_some();
    let session_filters: Vec<_> = s.filters.iter().filter(|f| f.group == 1).cloned().collect();
    primary_view(c);
    for f in session_filters {
        c.filters.push(f);
    }
    c.unpinned_buffer = None;
    c.company = None;
    c.change_company_called = false;
    c.run_page_link = None;
    c.auto_calc.clear();
    c.load.list.replace(None);
    if !changed || (arg == EventArg::CodeunitEvent && pinned && s.unpinned_buffer.is_none()) {
        return;
    }
    let assumption = if arg == EventArg::ItemRow {
        Assumption::ByValueHandOnView
    } else {
        Assumption::ByValueSubscriberView
    };
    c.view_assumptions = [assumption].into();
    // A Get or a write of the copy reads no view, yet runs in the session company where the caller's record did not, and
    // without the caller's SetAutoCalcFields and ReadIsolation, which `Reset` is not what drops.
    if s.company.is_some() || !plain_state(s) {
        al_builtins::assumptions::assume(assumption);
    }
}

/// Whether `s` holds nothing [`subscriber_view`] drops.
fn holds_fresh_view(s: &RecordState) -> bool {
    s.filters.iter().all(|f| f.group == 1)
        && s.filter_group == 0
        && s.key == 0
        && s.adhoc.is_none()
        && s.ascending
        && s.field_descending == 0
        && s.marks.is_empty()
        && !s.marked_only
        && s.company.is_none()
        && s.run_page_link.is_none()
        && s.auto_calc.is_empty()
        && s.read_isolation.assigned() == 0
        && s.load.list.request().is_none()
}

/// Whether `a` is the subscriber attribute of the cell (corpus:"BVV Subscriber"/HandleThing): `[EventSubscriber]` with six
/// arguments, the element '' and SkipOnMissingLicense and SkipOnMissingPermission `false`.
fn cell_subscriber_attribute(a: &ir::Attribute) -> bool {
    let args = crate::events::split_args(&a.text);
    a.name.eq_ignore_ascii_case("EventSubscriber")
        && matches!(args.as_slice(), [_, _, _, element, license, permission]
            if crate::events::unquote(element).is_empty()
                && license.eq_ignore_ascii_case("false")
                && permission.eq_ignore_ascii_case("false"))
}

/// Whether `s`, the record of a data item handed by value from its `OnAfterGetRecord`, has the view of the data item of cells
/// `B01` and `B02` of the local probe (assumption `by-value-hand-on-view`; corpus PR 1790,
/// record/filters/ByValueTriggerHandlerScopePage.al `Report_RunModal_Handler` and `Report_Run_Plain`, item `key=Value asc=Yes
/// g0={Attribute ID: 1, ID: >0} g2={Blocked: No}`), and of Base Application's report 5708 "Create Warehouse Shipment", each
/// by equality: filters on Normal fields only, in filter group 0 (a SetTableView) and in the group of the
/// `DataItemTableView` (`ITEM_VIEW_GROUP`), the record in filter group 0; the key `item_key` the run put in force, a secondary
/// key, ascending; no ad hoc key or field sorted by SetAscending; no marks and MarkedOnly off; no SetLoadFields,
/// SetAutoCalcFields or ReadIsolation; not temporary.
fn item_row_view(table: Option<&ir::Table>, s: &RecordState, item_key: Option<usize>) -> bool {
    s.filters
        .iter()
        .all(|f| matches!(f.group, 0 | crate::reports::ITEM_VIEW_GROUP) && normal_field(table, f.field))
        && s.filter_group == 0
        && matches!((s.key, s.ascending), (1.., true))
        && item_key == Some(s.key)
        && s.adhoc.is_none()
        && s.field_descending == 0
        && s.marks.is_empty()
        && !s.marked_only
        && s.load.list.request().is_none()
        && plain_state(s)
        && !s.temporary
}

/// Whether `a` is the subscriber attribute of cells `B01` and `B02` of the local probe (assumption `by-value-hand-on-view`, and
/// Base Application's `Service Warehouse Mgt.` OnWarehouseRequestOnAfterGetRecord): `[EventSubscriber]` with six arguments, the
/// element '' and SkipOnMissingLicense `true`, SkipOnMissingPermission `false`.
fn item_row_subscriber_attribute(a: &ir::Attribute) -> bool {
    let args = crate::events::split_args(&a.text);
    a.name.eq_ignore_ascii_case("EventSubscriber")
        && matches!(args.as_slice(), [_, _, _, element, license, permission]
            if crate::events::unquote(element).is_empty()
                && license.eq_ignore_ascii_case("true")
                && permission.eq_ignore_ascii_case("false"))
}

/// Whether the raise of `publisher` to subscriber `s` of `subscribers` has every fact of cells `B01` and `B02` of the local
/// probe (assumption `by-value-hand-on-view`, observed on BC 27.5, 28.5 and 29.0 with the same readings; `map` is the
/// publisher parameter each subscriber parameter takes), each by equality: a report's `local` event procedure with one
/// by-value Record parameter of a table that is not TableType = Temporary, `IntegrationEvent(true, false)`, not isolated and
/// with no global variable access, raised with the record of a data item from the item's `OnAfterGetRecord`
/// ([`EventPublisher::item_row`]); the event's only subscriber, in a codeunit that states no property, a `local` procedure with
/// exactly two by-value parameters, a Record of the publisher's parameter's table taking the publisher's parameter and the
/// sender, under `[EventSubscriber(.., '', true, false)]`.
fn item_row_event(
    session: &Session,
    publisher: &EventPublisher,
    (s, subscribers): (&Subscriber, usize),
    map: &[Option<usize>],
) -> bool {
    let engine = &session.engine;
    let objects = &engine.program.objects;
    let publisher_object = &objects[publisher.object];
    let p = &publisher_object.routines[publisher.routine];
    let sub = &objects[s.object];
    let r = &sub.routines[s.routine];
    publisher_object.kind == ObjKind::Report
        && p.local
        && p.params == 1
        && p.by_var == [false]
        && matches!(p.locals[0].ty, RtType::Record(t, false) if !engine.object_facts[t as usize].temporary())
        && engine
            .routine_facts(publisher.object, publisher.routine)
            .commit_behavior
            .is_none()
        && engine
            .events
            .publishers
            .get(&(publisher.object, publisher.routine))
            .is_some_and(|e| {
                e.kind == EventKind::Integration && e.include_sender && !e.global_var_access && !e.isolated
            })
        && subscribers == 1
        && sub.kind == ObjKind::Codeunit
        && sub.properties.is_empty()
        && r.local
        && r.params == 2
        && s.element.is_empty()
        && r.attributes.iter().any(item_row_subscriber_attribute)
        && map == [Some(0), None]
        && r.by_var == [false, false]
        && r.locals[0].ty == p.locals[0].ty
        && r.locals[1].ty == RtType::Codeunit(publisher.object as u32)
}

/// The view of a fresh record: no filters in any filter group, filter group 0, the primary key ascending, no marks,
/// MarkedOnly off. What a by-value copy gets in [`Session::by_value_view`] (each callee:
/// `f={} n=3 key=Id asc=Yes grp=0 first=1`, `mo=No n=3 marked n=0`), and a copy for a temporary parameter (al-vm
/// `Session::temporary_param_copy`).
pub(crate) fn primary_view(st: &mut RecordState) {
    st.key = 0;
    st.adhoc = None;
    st.ascending = true;
    st.field_descending = 0;
    st.marks.clear();
    st.marked_only = false;
    st.filters.clear();
    st.filter_group = 0;
}

/// Whether every attribute of `r` is one of `measured`.
fn only_attributes(r: &ir::Routine, measured: &[&str]) -> bool {
    r.attributes
        .iter()
        .all(|a| measured.iter().any(|m| a.name.eq_ignore_ascii_case(m)))
}

/// How the page code of a cell of corpus:"REC BVPage Tests" reaches the hand-off ([`PageCell`]).
#[derive(Clone, Copy)]
enum PageCaller {
    /// A trigger of the page: of the page object (`None`), or of a control of that section (`Some("field")`,
    /// `Some("action")`).
    Trigger(&'static str, Option<&'static str>),
    /// A local procedure of the page without parameters, called from that trigger of the page object.
    ProcFrom(&'static str),
}

/// The key the page's `Rec` stands on in a cell ([`PageCell`]): the primary key, or a key the table declares.
#[derive(Clone, Copy, PartialEq, Eq)]
enum PageKey {
    Primary,
    Declared,
}

/// The parameters of the callee in a cell ([`PageCell`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum CalleeParams {
    /// Exactly one, the by-value Record (`OwnLocal(Copy)`, `Describe(Copy)`).
    Record,
    /// The by-value Record, then an Integer by value (`ByValue_PageTrigger_RowProcRowTwoParams_Group2`,
    /// `DescribeTwo(Copy; Tag: Integer)`).
    RecordAndInteger,
}

/// The facts of a cell of corpus:"REC BVPage Tests" that
/// differ between the cells: the page type (lower case), the page code that makes the call, the `Rec`'s one filter as
/// its filter group and the position of its field in the primary key (`None`: no filter; 0 is `"Head No."`, 1 `"Line
/// No."`), its key, and the callee's parameters. [`Session::page_cell`] requires one row by equality.
struct PageCell {
    page_type: &'static str,
    caller: PageCaller,
    filter: Option<(i32, usize)>,
    key: PageKey,
    params: CalleeParams,
}

/// Shape 1 of al-runner issue 8596: the page's `Rec` to a local procedure of the same page, one row per cell of
/// corpus:"REC BVPage Tests".
const OWN_PROCEDURE_CELLS: &[PageCell] = &[
    // corpus:"REC BVPage Tests"/ByValue_CardPartLink_OwnLocalProc_FromOnAfterGetRecord,
    // corpus:"REC BVPage Tests"/ByValue_CardPartLink_OwnLocalProc_ThenEvent and
    // corpus:"REC BVPage Tests"/ByValue_HostRunModal_SetTableView_CardPart: the part's SubPageLink filter in group 4.
    PageCell {
        page_type: "cardpart",
        caller: PageCaller::Trigger("OnAfterGetRecord", None),
        filter: Some((4, 0)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_CardPartLink_OwnLocalProc_FromOnOpenPage.
    PageCell {
        page_type: "cardpart",
        caller: PageCaller::Trigger("OnOpenPage", None),
        filter: None,
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_CardPartLink_OwnLocalProc_ViaPageProc (the Base Application factbox's CalcNoOfRecords).
    PageCell {
        page_type: "cardpart",
        caller: PageCaller::ProcFrom("OnAfterGetRecord"),
        filter: Some((4, 0)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_CardPartLink_OwnLocalProc_ViaPageProc_FromOnOpenPage.
    PageCell {
        page_type: "cardpart",
        caller: PageCaller::ProcFrom("OnOpenPage"),
        filter: None,
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_ListPartLink_PageFieldOnValidate_OwnLocalProc.
    PageCell {
        page_type: "listpart",
        caller: PageCaller::Trigger("OnValidate", Some("field")),
        filter: Some((4, 0)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_PageRec_Group0_OwnLocalProc: Page.Run of a record on the key ByKind with a group 0 filter.
    PageCell {
        page_type: "list",
        caller: PageCaller::Trigger("OnAfterGetRecord", None),
        filter: Some((0, 0)),
        key: PageKey::Declared,
        params: CalleeParams::Record,
    },
];

/// Shape 3 of al-runner issue 8596: `Rec.Proc(Rec)` from a Worksheet's code, one row per cell of
/// corpus:"REC BVPage Tests".
const ROW_PROC_CELLS: &[PageCell] = &[
    // corpus:"REC BVPage Tests"/ByValue_PageTrigger_RowProcRow_Group2_StoredRow and
    // corpus:"REC BVPage Tests"/ByValue_PageTrigger_RowProcRow_Group2_NewLineSetValue.
    PageCell {
        page_type: "worksheet",
        caller: PageCaller::Trigger("OnAfterGetCurrRecord", None),
        filter: Some((2, 0)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_PageTrigger_RowProcRow_Group0.
    PageCell {
        page_type: "worksheet",
        caller: PageCaller::Trigger("OnAfterGetCurrRecord", None),
        filter: Some((0, 0)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_PageAction_RowProcRow_Group2.
    PageCell {
        page_type: "worksheet",
        caller: PageCaller::Trigger("OnAction", Some("action")),
        filter: Some((2, 0)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_PageTrigger_RowProcRowTwoParams_Group2: Rec.DescribeTwo(Rec, 7).
    PageCell {
        page_type: "worksheet",
        caller: PageCaller::Trigger("OnAfterGetCurrRecord", None),
        filter: Some((2, 0)),
        key: PageKey::Primary,
        params: CalleeParams::RecordAndInteger,
    },
    // corpus:"REC BVPage Tests"/ByValue_PageTrigger_RowProcRow_Group2_SecondKeyField: the group 2 filter on "Line No.".
    PageCell {
        page_type: "worksheet",
        caller: PageCaller::Trigger("OnAfterGetCurrRecord", None),
        filter: Some((2, 1)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
    // corpus:"REC BVPage Tests"/ByValue_PageTrigger_ProcNoReceiver_Group2.
    PageCell {
        page_type: "worksheet",
        caller: PageCaller::ProcFrom("OnAfterGetCurrRecord"),
        filter: Some((2, 0)),
        key: PageKey::Primary,
        params: CalleeParams::Record,
    },
];

/// Whether field `field` of `table` is a Normal field (FieldClass Normal, stored).
fn normal_field(table: Option<&ir::Table>, field: usize) -> bool {
    table.and_then(|t| t.fields.get(field)).is_some_and(|f| f.stored)
}

/// The field of the one filter of a temporary record in a cell of the ad hoc key arm ([`ADHOC_FILTERS`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum AdhocFilter {
    /// The ad hoc key's own field.
    AdhocField,
    /// The primary key field at this position.
    PrimaryKey(usize),
}

/// The filters of the cells of the ad hoc key arm (corpus PR 1691, record/filters/ByValuePageProcedureView.al at corpus
/// commit 535d9a0d, open; [`Session::temporary_adhoc_key_cell`]), one row per cell, each in filter group 0: no filter
/// (`ByValue_TemporaryAdHocKey_ToStoredParameter` :784), `"Line No."`, the second primary key field
/// (`ByValue_TemporaryAdHocKeyFiltered_ToStoredParameter` :845, `SetRange("Line No.", 2, 3)`), and the ad hoc key's
/// field (`ByValue_TemporaryAdHocKeyNonKeyFilter_ToStoredParameter` :868, `SetRange(Note, 'a')`), and `"Head No."`, the first
/// primary key field (`ByValue_TemporaryAdHocKeyHeadNoFilter_ToStoredParameter` :923, `SetRange("Head No.", 'T')`).
const ADHOC_FILTERS: &[Option<AdhocFilter>] = &[
    None,
    Some(AdhocFilter::PrimaryKey(1)),
    Some(AdhocFilter::AdhocField),
    Some(AdhocFilter::PrimaryKey(0)),
];

/// The value of property `name` of object `object`, trimmed and in lower case; `None` when it states none.
fn page_property(o: &ir::Object, name: &str) -> Option<String> {
    o.properties
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case(name))
        .map(|(_, v)| v.trim().to_ascii_lowercase())
}

/// Whether `r` is trigger `name` of the page object (`section` `None`) or of a control of `section`.
fn page_trigger(r: &ir::Routine, name: &str, section: Option<&str>) -> bool {
    r.is_trigger && r.name.eq_ignore_ascii_case(name) && r.container.as_ref().map(|(sec, _)| sec.as_str()) == section
}

impl Session {
    /// The copy of `rc` a by-value parameter of type `param` of the procedure of `call` gets (`record_by_value_into`): it keeps
    /// what Record.IsDirty compares with (corpus:"LT Y8 Record Is Dirty Shapes"/Y8_IsDirty_Copies `by_value_dirty` Yes, `by_value_clean` No)
    /// and has the view [`Session::by_value_view`] gives it. `index`: the parameter's position.
    pub(crate) fn record_param_copy(&mut self, rc: &Rec, param: &RtType, call: &ByValueCall, index: usize) -> Value {
        // A read of a copy that holds the SourceTableView refuses. Where only an export's pass start put it back (the pass
        // before had taken it off), the copy is of the record that pass left: main's answer, BC's is another and not served
        // (al-runner issue 11575; `xmlport_linked_pass_view`).
        let left = al_builtins::xport_view::left_without_group(&rc.borrow(), ITEM_VIEW_GROUP);
        let left = left.map(|state| Rc::new(RefCell::new(state)));
        let rc = left.as_ref().unwrap_or(rc);
        let v = self.record_by_value_into(rc, param);
        if let Value::Record(copy) = &v {
            copy.borrow_mut().is_dirty_base = rc.borrow().is_dirty_base.copy();
            if matches!(param, RtType::Record(..)) {
                default_read_isolation(&mut copy.borrow_mut());
            }
            // The copy carries the version's entry (its clone of the state shares the source). A procedure called by
            // name takes it as a by-value copy (corpus PR 1523, record/crud/TestRecordFailedInsertMovedKey.al:1100 S4);
            // a subscriber's or an interface call's copy is not measured.
            let via = match call.dispatch {
                Dispatch::Direct => al_builtins::value::VersionVia::ByValue,
                _ => al_builtins::value::VersionVia::Cloned,
            };
            copy.borrow_mut().version_entry.now_via(via);
            self.by_value_view(rc, copy, param, call, index);
            self.ref_source_step(
                &rc.borrow(),
                &mut copy.borrow_mut(),
                RefStep::Param { param, call, index },
            );
        }
        v
    }

    /// Whether `rec`, handed by value now, is the record of a data item handed from its own `OnAfterGetRecord`
    /// (`own_item_view_handed`, reports/item_view.rs) with the view of cells `B01` and `B02` ([`item_row_view`]), in a report
    /// run that Run or RunModal started (`RunningReport::by_run`; the cells run with both): the [`EventArg::ItemRow`] shape.
    /// A run by Execute, Print or a SaveAs keeps main's answer.
    pub(crate) fn item_row_handed(&self, rec: &Rec) -> bool {
        let by_run = self.report.report_running.last().is_some_and(|run| run.by_run);
        let s = rec.borrow();
        let table = self
            .engine
            .program
            .objects
            .get(s.table as usize)
            .and_then(|o| o.table.as_ref());
        by_run
            && self.item_view_of_running_report(rec)
            && self.own_item_view_handed(rec)
            && item_row_view(table, &s, self.item_view_key(rec))
    }

    /// The publisher of one raise (`publisher`: the routine `publish` raises; `None` for an event the platform raises) and
    /// whether its own facts are those of the pinned cells, every fact by equality: a codeunit
    /// that states no property, the event a `local` procedure declared `[IntegrationEvent(false, false)]` with
    /// IncludeSender, GlobalVarAccess and Isolated off and no `[CommitBehavior]` attribute (corpus:"BVV Publisher"/OnThing).
    ///
    /// `routine_variables`: those facts, with parameters beside or without other
    /// types (their number is no fact: the cells measure two to four, the older cell one; corpus:"BVE Publisher"/OnTwo `(var Text; Record)`, corpus:"BVE Publisher"/OnThree `(Integer; var Text; Record)`,
    /// corpus:"BTC Publisher"/OnAfterInsertLine `(var Record; Record; Record; Record)` of two tables), raised with each
    /// Record argument held by a variable of the raising procedure ([`RaiseArgs`]).
    pub(crate) fn event_publisher(&self, publisher: Option<(usize, usize, RaiseArgs, bool)>) -> Option<EventPublisher> {
        let (object, routine, raise, item_row) = publisher?;
        let engine = &self.engine;
        let o = &engine.program.objects[object];
        let r = &o.routines[routine];
        let cell_event = o.kind == ObjKind::Codeunit
            && o.properties.is_empty()
            && r.local
            && engine.routine_facts(object, routine).commit_behavior.is_none()
            && engine.events.publishers.get(&(object, routine)).is_some_and(|p| {
                p.kind == EventKind::Integration && !p.include_sender && !p.global_var_access && !p.isolated
            });
        Some(EventPublisher {
            object,
            routine,
            one_parameter_cell: cell_event && r.params == 1 && raise.var_param,
            routine_variables: cell_event && raise.routine_variables,
            item_row,
        })
    }

    /// Per parameter of subscriber `s` (`map`: the publisher's parameter each one takes) of a raise of an event of
    /// `object`, one of `subscribers` the raise reaches ([`EventArg`]). Served ([`EventArg::Served`] and the arms beside it):
    /// a by-value Record parameter of an event of a codeunit or a table, whatever the publisher's parameter is (corpus PR
    /// 2500, record/filters/ByValueSubscriberViewTests.al: `var` publisher, business, internal, public, Manual and
    /// SingleInstance cells, and the element events of a table).
    pub(crate) fn event_args(
        &self,
        publisher: Option<&EventPublisher>,
        object: usize,
        s: &Subscriber,
        map: &[Option<usize>],
        subscribers: usize,
    ) -> Vec<EventArg> {
        let engine = &self.engine;
        let objects = &engine.program.objects;
        let served = objects
            .get(object)
            .is_some_and(|o| matches!(o.kind, ObjKind::Codeunit | ObjKind::Table));
        let sub = &objects[s.object];
        let r = &sub.routines[s.routine];
        // The subscriber of the pinned cells: a `local` procedure of a codeunit that states no property, under the attribute
        // of the cell (corpus:"BVE Subscriber"/HandleTwo, corpus:"BTC Subscriber"/HandleFour).
        let event_subscriber = sub.kind == ObjKind::Codeunit
            && sub.properties.is_empty()
            && r.local
            && s.element.is_empty()
            && r.attributes.iter().any(cell_subscriber_attribute);
        // The one-parameter cell's: the only subscriber, with exactly one parameter.
        let only_subscriber = event_subscriber && subscribers == 1 && r.params == 1;
        let item_row = publisher.is_some_and(|p| p.item_row && item_row_event(self, p, (s, subscribers), map));
        map.iter()
            .enumerate()
            .map(|(i, m)| {
                let takes_by_value =
                    r.by_var.get(i) == Some(&false) && matches!(r.locals[i].ty, RtType::Record(_, false));
                let Some(j) = m.filter(|_| takes_by_value) else {
                    return EventArg::Main;
                };
                let published = publisher.and_then(|p| {
                    let routine = &objects[p.object].routines[p.routine];
                    match (routine.by_var.get(j), &routine.locals[j].ty) {
                        (Some(false), ty @ RtType::Record(..)) => Some((p, ty.clone())),
                        _ => None,
                    }
                });
                match published {
                    Some(_) if item_row => EventArg::ItemRow,
                    Some((p, ty)) if objects[p.object].kind == ObjKind::Codeunit => {
                        // A CRM table is in no event cell.
                        let same_record = matches!(ty, RtType::Record(t, false)
                            if !engine.object_facts[t as usize].temporary() && !engine.object_facts[t as usize].crm())
                            && r.locals[i].ty == ty;
                        if p.routine_variables && event_subscriber && same_record {
                            EventArg::CodeunitEvent
                        } else if p.one_parameter_cell && only_subscriber && same_record {
                            EventArg::OneParameterCell
                        } else {
                            EventArg::PublisherByValue
                        }
                    }
                    Some(_) if !served => EventArg::PublisherByValueOther,
                    _ if served => EventArg::Served,
                    _ => EventArg::Main,
                }
            })
            .collect()
    }

    /// Per argument `values` of the call `site` from frame `f`, where it comes from; empty when every one is
    /// [`ArgOrigin::Other`]. Set by `exec/run.rs` `run_call` into `next_call` (for a call from a page, or one
    /// whose site has a plain local as an argument), read by [`Session::measured_callee`].
    /// - [`ArgOrigin::OwnLocal`]: a plain local variable (not a parameter) of the calling routine, in the shape of
    ///   corpus:"BVO By Value Local Copy Tests" (its `CallerT` and `CallerX`, al-runner issue 8596): the callee is a procedure (not an event publisher) of a table or table extension, the
    ///   caller is a procedure, not a trigger, of the same object, and the call has no receiver, so it runs on the
    ///   caller's own instance (`call_site`).
    /// - [`ArgOrigin::CallerPageRec`]: the caller is a page and the argument is its own `Rec` (the same record, not a
    ///   copy), the argument of every cell of corpus:"REC BVPage Tests".
    pub(crate) fn by_value_arg_origins(
        &self,
        site: &crate::exec::CallSite,
        f: &crate::Frame,
        values: &[Value],
    ) -> Vec<ArgOrigin> {
        let objects = &self.engine.program.objects;
        let caller = &objects[f.object];
        if caller.kind == ObjKind::Page {
            let instance = f.instance.borrow();
            let Some(Value::Record(rec)) = caller.rec_slot.and_then(|s| instance.globals.get(s)) else {
                return Vec::new();
            };
            let is_rec = |v: &Value| matches!(v, Value::Record(r) if Rc::ptr_eq(r, rec));
            if !values.iter().any(is_rec) {
                let own_global = |v: &Value| {
                    let Value::Record(r) = v else {
                        return false;
                    };
                    instance.globals.iter().enumerate().any(|(slot, g)| {
                        Some(slot) != caller.rec_slot
                            && Some(slot) != caller.xrec_slot
                            && matches!(g, Value::Record(gr) if Rc::ptr_eq(gr, r))
                    })
                };
                let mut origins: Vec<ArgOrigin> = values
                    .iter()
                    .map(|v| {
                        if own_global(v) {
                            ArgOrigin::PageGlobal
                        } else {
                            ArgOrigin::Other
                        }
                    })
                    .collect();
                for &i in &site.local_values {
                    if let Some(o) = origins.get_mut(usize::from(i)) {
                        *o = ArgOrigin::PageLocal;
                    }
                }
                return if origins.iter().all(|o| *o == ArgOrigin::Other) {
                    Vec::new()
                } else {
                    origins
                };
            }
            return values
                .iter()
                .map(|v| {
                    if is_rec(v) {
                        ArgOrigin::CallerPageRec
                    } else {
                        ArgOrigin::Other
                    }
                })
                .collect();
        }
        // Check both identities before either argument is consumed. Ordinary
        // scalar calls and calls outside a table never need this check.
        if caller.kind == ObjKind::Table
            && site.instance.is_none()
            && site.object == f.object
            && caller.routines[f.routine].field.is_some()
            && let [Value::Record(current), Value::Record(previous)] = values
        {
            let frame = f.instance.borrow();
            let matches_slot = |slot: Option<usize>, arg: &Rec| matches!(slot.and_then(|i| frame.globals.get(i)), Some(Value::Record(r)) if Rc::ptr_eq(r, arg));
            if matches_slot(caller.rec_slot, current) && matches_slot(caller.xrec_slot, previous) {
                return vec![ArgOrigin::ValidationPair; 2];
            }
        }
        let o = &objects[site.object];
        let shape = !site.local_values.is_empty()
            && site.instance.is_none()
            && f.object == site.object
            && matches!(o.kind, ObjKind::Table | ObjKind::TableExtension)
            // The caller's routine, of the callee's object (checked above).
            && !o.routines[f.routine].is_trigger
            && !self.engine.routine_facts(site.object, site.routine).publisher;
        if !shape {
            return Vec::new();
        }
        let mut origins = vec![ArgOrigin::Other; site.arg_regs.len()];
        for &i in &site.local_values {
            origins[i as usize] = ArgOrigin::OwnLocal;
        }
        origins
    }

    /// The evidence for `source` handed by value to a Record parameter of type `param` of the procedure of `call`, called by
    /// name; `None` when there is none. These rules name no interface call; `fresh_call` adds
    /// those shapes afterwards.
    /// - [`Evidence::Pinned`] (corpus:"BVV By Value View Tests"): a codeunit's procedure (`BVV
    ///   Callee`, and `DescribeLocal`, a local procedure of the test codeunit), or a table's procedure whose parameter is a
    ///   record of that table, called from a codeunit on `source` itself (`CountSameStatus`, called as
    ///   `Row.CountSameStatus(Row)` from the test codeunit in `ByValue_TableProcedure_OwnRecByValue`).
    /// - Pinned by corpus:"BVT By Value Table Proc Tests": a table's procedure whose parameter is a record of another table
    ///   ([`Session::other_table_cell`]). Every cell: `f={} n=4 key=Entry No. asc=Yes grp=0`. Base Application's
    ///   codeunit 5530 "Calc. Item Availability" calls table 5530 "Inventory Event Buffer".TransferInventoryQty this way.
    /// - `by-value-report-procedure` (corpus PR 1450, record/filters/ByValueRecordView.al codeunit 78731, merged, not pinned yet): a report's
    ///   procedure called from the report itself, from a codeunit or from a page. A data item trigger hands its data item to a
    ///   local procedure in `ByValue_ReportProcedure_DataItemAfterReset` (:1327) and `_ChildDataItemLink` (:1357),
    ///   OnPreReport hands a local record in `_FromOnPreReport` (:1556), the request page's OnOpenPage in `_FromRequestPage`
    ///   (:1654), the data item goes to another instance of the report in `_DataItemToOtherInstance` (:1571), a local
    ///   procedure hands its copy to itself in `_DataItemNested` (:1342), the test codeunit calls a global procedure in
    ///   `_FromCodeunit_*` (:1378, :1411-1539), a page action hands a local record in `_FromPageAction` (:1396) and the page's
    ///   own Rec in `_FromPageRec_SourceTableView` (:1620) and `_FromPageRec_UserFilter` (:1636). Base Application's report
    ///   99001026 "Replan Production Order" calls DeleteProdOrders this way (al-runner issue 8386).
    /// - Pinned by corpus:"BVO By Value Local Copy Tests" and corpus:"BVF View Facts Tests" (al-runner issue 8596): a procedure
    ///   of the parameter's own table, or of a table extension of it, called without a receiver from a procedure of the same
    ///   object with a plain local record as the argument ([`Session::by_value_arg_origins`]), with the view
    ///   facts [`Session::own_table_view_measured`] names ([`Session::own_table_cell`]); the copy gets the default view. Rec, xRec, a global or a parameter as the argument, a call on another record, from a
    ///   trigger or from another object are not measured.
    /// - Pinned by corpus:"REC BVPage Tests" (al-runner issue 8596): a page's own `Rec` to a local procedure of the page
    ///   ([`Session::page_rec_own_procedure`]), or to a procedure of its source table called on the `Rec` from a Worksheet
    ///   page ([`Session::page_rec_row_proc`]).
    /// - Pinned by corpus:"REC BVPP Tests" (al-runner issue 9839): a Card's record to a procedure of its ListPart or of its
    ///   own ([`Session::page_procedure_from_card`]).
    ///
    /// Of the last four, a call that differs from every cell in another fact gets the same view under the assumption
    /// `by-value-beside-pinned-cells` ([`Evidence::Beside`]): an attribute, or a system or virtual table, in each of them; a further
    /// parameter in the first two; a trigger of the caller in the first; a ReadIsolation level in the first and the last.
    fn measured_callee(&self, call: &ByValueCall, param: &RtType, source: &Rec, index: usize) -> Option<Evidence> {
        let objects = &self.engine.program.objects;
        let callee = &objects[call.callee];
        let RtType::Record(param_table, false) = param else {
            return None;
        };
        let caller = self.frames.last().map(|&o| (o, objects[o].kind));
        let from_codeunit = matches!(caller, Some((_, ObjKind::Codeunit)));
        let own_table = match callee.kind {
            ObjKind::Table => call.callee == *param_table as usize,
            // `extends_id` is the base table's object id.
            ObjKind::TableExtension => objects
                .get(*param_table as usize)
                .is_some_and(|t| t.kind == ObjKind::Table && t.id.is_some() && callee.extends_id == t.id),
            _ => false,
        };
        let own_rec = self.own_rec_origin(call, source);
        match (call.dispatch, callee.kind) {
            (Dispatch::Direct, ObjKind::Table | ObjKind::TableExtension)
                if own_table && call.origin(index) == ArgOrigin::OwnLocal && self.own_table_view_measured(source) =>
            {
                Some(Evidence::of(
                    Cells::OwnTable,
                    self.own_table_cell(call, index, *param_table as usize),
                ))
            }
            (Dispatch::Direct, ObjKind::Table) if own_rec.is_some() => {
                own_rec.map(|o| Evidence::Assumed(o.assumption()))
            }
            // Keep every result and assumption already supplied by own_rec_origin.
            (Dispatch::Direct, ObjKind::Table)
                if own_table
                    && call.origin(index) == ArgOrigin::ValidationPair
                    && self.validate_row_set_table(call, source) =>
            {
                Some(Evidence::Assumed(Assumption::ByValueValidateRowSetTable))
            }
            // Group E of corpus PRs 1604 and 1729: a plain local of another table handed within the same object.
            (Dispatch::Direct, kind @ (ObjKind::Table | ObjKind::TableExtension))
                if !own_table
                    && call.origin(index) == ArgOrigin::OwnLocal
                    && self.hand_on_routines_plain(call)
                    && self.hand_on_view(&source.borrow(), HandOn::OtherRec(kind), false) =>
            {
                Some(Evidence::Assumed(Assumption::ByValueHandOnView))
            }
            (Dispatch::Direct, ObjKind::Codeunit) => Some(Evidence::Pinned(Cells::AnyRecord)),
            (Dispatch::Direct, ObjKind::Report) => matches!(caller, Some((o, kind))
                if o == call.callee || matches!(kind, ObjKind::Codeunit | ObjKind::Page))
            .then_some(Evidence::Assumed(Assumption::ByValueReportProcedure)),
            (Dispatch::Direct, ObjKind::Table) if *param_table as usize != call.callee => {
                // A table caller is a third table: neither the callee's nor the parameter's.
                let from_other_table = matches!(caller, Some((o, ObjKind::Table))
                    if o != call.callee && o != *param_table as usize);
                (from_codeunit || from_other_table)
                    .then(|| Evidence::of(Cells::OtherTable, self.other_table_cell(call, &source.borrow())))
            }
            (Dispatch::Direct, ObjKind::Table) if call.rec_is(callee.rec_slot, source) => {
                if from_codeunit {
                    Some(Evidence::Pinned(Cells::AnyRecord))
                } else {
                    self.page_rec_row_proc(source, index, call)
                        .then(|| Evidence::of(Cells::PageCode, self.page_code_cell(call, &source.borrow())))
                }
            }
            (Dispatch::Direct, ObjKind::Page) => {
                let pinned = || self.page_code_cell(call, &source.borrow());
                if self.page_rec_own_procedure(call, source, index) {
                    Some(Evidence::of(Cells::PageCode, pinned()))
                } else {
                    (self.page_procedure_from_card(call, source, index))
                        .then(|| Evidence::of(Cells::PageCode, pinned() && source.borrow().key == 0))
                }
            }
            _ => None,
        }
    }

    /// Whether `call`, which hands the record `s` to a table's procedure whose parameter is a record of another table
    /// (`Buffer.Proc(Entry)`, al-runner issue 8385), is a cell of corpus:"BVT By Value Table Proc Tests", every fact by
    /// equality (the view itself: [`measured_view`]):
    /// - The callee's table is TableType = Temporary, a normal table
    ///   (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_NormalTable_Group0Filter), or a temporary
    ///   variable of one (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_NormalTableTemporaryVariable_Group0Filter).
    ///   Its procedure has no attribute and the record as its only parameter. The record is of an application table at the
    ///   default ReadIsolation, and MarkedOnly is on with marks only
    ///   (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_Marks_MarkedOnlyOn).
    /// - The caller is a test method or a procedure without attributes of a codeunit, whatever variable holds the record
    ///   (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_SecondaryKeyTwoFilters_FromCodeunit),
    ///   an OnRun (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_CodeunitTableNoRec) or a subscriber
    ///   (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_FromEventSubscriber).
    /// - Or it is a procedure without attributes of a third table
    ///   (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_FromTableProcedure) or its OnInsert
    ///   (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_FromTableTrigger). The cells of OnValidate,
    ///   OnModify and OnDelete make the call in a procedure the trigger calls.
    fn other_table_cell(&self, call: &ByValueCall, s: &RecordState) -> bool {
        let objects = &self.engine.program.objects;
        let callee = &objects[call.callee].routines[call.routine];
        let caller = self.frame_back(0).is_some_and(|(o, r, _)| {
            let trigger = |name: &str| r.field.is_none() && r.name.eq_ignore_ascii_case(name);
            match (objects[o].kind, r.is_trigger) {
                (ObjKind::Codeunit, true) => trigger("OnRun"),
                (ObjKind::Codeunit, false) => only_attributes(r, &["Test", "EventSubscriber"]),
                (_, true) => trigger("OnInsert"),
                (_, false) => r.attributes.is_empty(),
            }
        });
        caller
            && callee.attributes.is_empty()
            && callee.params == 1
            && self.application_table(s.table as usize)
            && s.read_isolation.assigned() == 0
            && !(s.marked_only && s.marks.is_empty())
    }

    /// Whether `call`, which hands a local record of `table` as argument `index` to a procedure of the same table or table extension, is
    /// a cell of corpus:"BVO By Value Local Copy Tests" or corpus:"BVF View Facts Tests" (the view facts:
    /// [`Session::own_table_view_measured`]): neither routine has an attribute, the table is an application table, and the
    /// callee has the record as its only parameter (`CalleeT(Item)`, `CalleeGlobalT(Item)`) or before an Integer
    /// (`CalleeT(Item, Op)`).
    fn own_table_cell(&self, call: &ByValueCall, index: usize, table: usize) -> bool {
        let callee = &self.engine.program.objects[call.callee].routines[call.routine];
        let integer_second = || callee.by_var.get(1) == Some(&false) && callee.locals[1].ty == RtType::Integer;
        index == 0
            && (callee.params == 1 || (callee.params == 2 && integer_second()))
            && self.hand_on_routines_plain(call)
            && self.application_table(table)
    }

    /// Whether `call` from a page's code has the facts every cell of corpus:"REC BVPage Tests" and corpus:"REC BVPP Tests"
    /// shares, beside those [`Session::page_cell`] and [`Session::page_procedure_from_card`] ask for: no routine with an
    /// attribute, and a record `s` of an application table without SetAutoCalcFields or ReadIsolation.
    /// The cells of a Card stand on the primary key; the secondary key of [`card_second_key_measured`] is no cell of theirs.
    fn page_code_cell(&self, call: &ByValueCall, s: &RecordState) -> bool {
        self.hand_on_routines_plain(call) && self.application_table(s.table as usize) && plain_state(s)
    }

    /// Where the row of `source` comes from when it is handed by value to a Record parameter of a procedure of its own
    /// table, called by name on the caller's instance from a routine of that table (group A of corpus PRs 1604 and 1729,
    /// and corpus PR 2060: `Proc(Rec)`, `Rec.Proc(Rec)`, `Proc(xRec)`; [`Session::own_rec_hand_on`]).
    fn own_rec_origin(&self, call: &ByValueCall, source: &Rec) -> Option<RowOrigin> {
        let callee = &self.engine.program.objects[call.callee];
        (call.dispatch == Dispatch::Direct
            && callee.kind == ObjKind::Table
            && source.borrow().table as usize == call.callee
            && self.hand_on_routines_plain(call))
        .then(|| self.own_rec_hand_on(call, source))
        .flatten()
    }

    /// The object, routine and event flag of the frame `back` frames below the running one (0: the running routine, the
    /// caller of a by-value call whose callee frame is not pushed yet).
    pub(super) fn frame_back(&self, back: usize) -> Option<(usize, &ir::Routine, bool)> {
        let i = self.frames.len().checked_sub(back + 1)?;
        let (o, f) = (self.frames[i], self.call_stack.get(i)?);
        Some((o, &self.engine.program.objects[o].routines[f.routine], f.event))
    }

    /// The page whose code makes the call, when the page's `Rec` `s`, that code and the callee of `call` are one row of
    /// `cells` ([`PageCell`]), every fact by equality: the page type; the caller routine, and for [`PageCaller::ProcFrom`]
    /// the routine that called it, a trigger of the same page (the frame below; the callee's frame is not pushed yet); the
    /// filter group of the one filter and the position of its field in the primary key, or no filter; the key; the
    /// callee's parameters. The rest of the view is that of every cell ([`page_rec_view`]).
    fn page_cell(&self, s: &RecordState, call: &ByValueCall, cells: &[PageCell]) -> Option<usize> {
        let objects = &self.engine.program.objects;
        let table = objects[s.table as usize].table.as_ref();
        let frame = |back: usize| self.frame_back(back);
        let (page, r, _) = frame(0)?;
        let page_type = self.engine.object_facts[page].page_type_lower();
        let filter = match s.filters.as_slice() {
            [] => None,
            [f] => Some((
                f.group,
                table.and_then(|t| t.keys.first())?.iter().position(|&k| k == f.field)?,
            )),
            _ => return None,
        };
        let callee = &objects[call.callee].routines[call.routine];
        let params = |p: CalleeParams| match p {
            CalleeParams::Record => callee.params == 1,
            CalleeParams::RecordAndInteger => {
                callee.params == 2 && callee.by_var.get(1) == Some(&false) && callee.locals[1].ty == RtType::Integer
            }
        };
        let key = if s.key == 0 {
            PageKey::Primary
        } else {
            PageKey::Declared
        };
        let caller = |c: PageCaller| match c {
            PageCaller::Trigger(name, section) => page_trigger(r, name, section),
            PageCaller::ProcFrom(name) => {
                !r.is_trigger
                    && r.local
                    && r.params == 0
                    && frame(1).is_some_and(|(o, t, event)| o == page && !event && page_trigger(t, name, None))
            }
        };
        (objects[page].kind == ObjKind::Page
            && self.page_rec_view(s)
            && cells.iter().any(|c| {
                c.page_type == page_type && c.filter == filter && c.key == key && params(c.params) && caller(c.caller)
            }))
        .then_some(page)
    }

    /// Shape 1 of al-runner issue 8596 (corpus:"REC BVPage Tests"): a page hands its own `Rec` (argument `index`, [`ArgOrigin::CallerPageRec`]) to a `local`
    /// procedure of the same page, not an event publisher, called without a receiver (the
    /// callee's instance holds `source` as its `Rec`), in a row of [`OWN_PROCEDURE_CELLS`].
    fn page_rec_own_procedure(&self, call: &ByValueCall, source: &Rec, index: usize) -> bool {
        let page = &self.engine.program.objects[call.callee];
        let callee = &page.routines[call.routine];
        self.page_cell(&source.borrow(), call, OWN_PROCEDURE_CELLS) == Some(call.callee)
            && call.origin(index) == ArgOrigin::CallerPageRec
            && call.rec_is(page.rec_slot, source)
            && callee.local
            && !self.engine.routine_facts(call.callee, call.routine).publisher
    }

    /// Al-runner issue 9839 (corpus:"REC BVPP Tests"): a Card page hands a record of its own source table by value to a
    /// one-parameter procedure without attributes of a page, every fact by equality with a cell. The copy gets the view of a
    /// fresh record in every cell (`grp=0 key=No. asc=Yes`, no filter in groups -1 to 6, Count over every row) and keeps the
    /// No. the caller's record held.
    /// - The callee is the page of a ListPart of the Card in its content area (not a FactBox), whose source table is
    ///   temporary and another table than the Card's: the Card's own `Rec` ([`ArgOrigin::CallerPageRec`]) from its
    ///   OnAfterGetRecord (corpus:"REC BVPP Tests"/ByValue_HostRecToPartProc_FromOnAfterGetRecord_HostOpenedWithRangeOnNo, and
    ///   corpus:"REC BVPP Tests"/ByValue_HostRecToPartProc_FromOnAfterGetRecord_FlowFilterSetInTrigger with a FlowFilter the
    ///   trigger set), from an action's OnAction (corpus:"REC BVPP Tests"/ByValue_HostRecToPartProc_FromOnAction) or from its
    ///   OnOpenPage (corpus:"REC BVPP Tests"/ByValue_HostRecToPartProc_FromOnOpenPage), or a local record
    ///   ([`ArgOrigin::PageLocal`]) from an action's OnAction (corpus:"REC BVPP Tests"/ByValue_PageLocalRecToPartProc).
    /// - The callee is a procedure of the Card itself, on the Card's own instance: a local record
    ///   (corpus:"REC BVPP Tests"/ByValue_PageLocalRecToOwnProc) or a global record ([`ArgOrigin::PageGlobal`],
    ///   corpus:"REC BVPP Tests"/ByValue_PageGlobalRecToOwnProc) from an action's OnAction, or a local record from its
    ///   OnOpenPage (corpus:"REC BVPP Tests"/ByValue_PageLocalRecToOwnProc_FromOnOpenPage, the issue's repro). The Card's
    ///   procedure is a local (`DescribeOwn`) or, for a local record, a global one (`DescribeOwnGlobal`, the cells
    ///   `ByValue_Global_*`).
    ///
    /// The Card states no SourceTableView and is open on a route a cell has (`PageState::opened_by_a_cell_route`):
    /// `Page.Run(Id, Rec)` behind TestPage.Trap, and OpenView, OpenEdit, `Page.RunModal(Id, Rec)` under a ModalPageHandler
    /// and `Page.Run(Id, Rec)` under a PageHandler (the cells `ByValue_Route_*`, `ByValue_Route2_*` and `ByValue_Global_*`:
    /// every place on every route, with the same readings), OnAfterGetRecord also after TestPage.Next
    /// (corpus:"REC BVPP Tests"/ByValue_Route2_OpenView_HostRecToPartProc_FromOnAfterGetRecord_AfterNext). The caller's record
    /// in every cell: a record of an application table, filters in filter group 0 only, on Normal fields or FlowFilters,
    /// standing in group 0 on the primary key, ascending, no marks ([`group0_view`]), no SetLoadFields, SetAutoCalcFields or
    /// ReadIsolation ([`plain_state`]). Served beside them: a local record of an action's OnAction on a secondary key without a
    /// filter ([`card_second_key_measured`]).
    fn page_procedure_from_card(&self, call: &ByValueCall, source: &Rec, index: usize) -> bool {
        let objects = &self.engine.program.objects;
        let (Some(&page), Some(frame)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        let r = &objects[page].routines[frame.routine];
        let from_action = page_trigger(r, "OnAction", Some("action"));
        let from_get_record = page_trigger(r, "OnAfterGetRecord", None);
        let from_open_page = page_trigger(r, "OnOpenPage", None);
        let callee = &objects[call.callee].routines[call.routine];
        let facts = &self.engine.object_facts;
        let s = source.borrow();
        let table = objects[s.table as usize].table.as_ref();
        let filter_fields = s.filters.iter().all(|f| {
            table
                .and_then(|t| t.fields.get(f.field))
                .is_some_and(|d| d.stored || d.calc.is_none())
        });
        let second_key = card_second_key_measured(&s);
        let measured_view = filter_fields && (group0_view(&s) || second_key) && s.unpinned_buffer.is_none();
        let source_table = |o: usize| match objects[o].rec_slot.and_then(|slot| objects[o].globals.get(slot)) {
            Some(slot) => match slot.ty {
                RtType::Record(t, _) => Some(t),
                _ => None,
            },
            None => None,
        };
        let card_table = source_table(page) == Some(s.table);
        let origin = call.origin(index);
        let (rec, local, global) = (
            origin == ArgOrigin::CallerPageRec,
            origin == ArgOrigin::PageLocal,
            origin == ArgOrigin::PageGlobal,
        );
        let own_instance = std::ptr::eq(Rc::as_ptr(call.instance), frame.instance);
        // OnAfterGetRecord: the cells read the host's rows by the open and TestPage.Next, never by `CurrPage.Update` or
        // another row move (`PageState::rows_read_by_open_or_next`).
        let callee_is_part = call.callee != page
            && callee.attributes.is_empty()
            && self.content_part_of(call.instance, frame.instance, from_get_record)
            && facts[call.callee].page_type_lower() == "listpart"
            && page_property(&objects[call.callee], "sourcetabletemporary").as_deref() == Some("true")
            && source_table(call.callee).is_some_and(|t| t != s.table)
            && ((rec && (from_get_record || from_action || from_open_page)) || (local && from_action));
        let callee_is_card = call.callee == page
            && own_instance
            && callee.attributes.is_empty()
            && self.opened_by_a_cell_route(call.instance)
            // A global record goes to the local `DescribeOwn` only (:554); the global `DescribeOwnGlobal` gets local records.
            && ((from_action && (local || (global && callee.local))) || (from_open_page && local));
        objects[page].kind == ObjKind::Page
            && facts[page].page_type_lower() == "card"
            && !facts[page].has_source_table_view
            && card_table
            && measured_view
            && callee.params == 1
            && index == 0
            && !self.engine.routine_facts(call.callee, call.routine).publisher
            && (!second_key || (local && from_action))
            && (callee_is_part || callee_is_card)
    }

    /// Whether the page that runs on `instance` is open on a route the cells have (`PageState::opened_by_a_cell_route`).
    fn opened_by_a_cell_route(&self, instance: &Rc<RefCell<Instance>>) -> bool {
        let object = instance.borrow().object as usize;
        let Some(page) = self.engine.program.objects[object].page.as_ref() else {
            return false;
        };
        match instance.borrow().globals.get(page.curr_page_slot) {
            Some(Value::TestPage(st)) => crate::pages::st_of(st).borrow().opened_by_a_cell_route(),
            _ => false,
        }
    }

    /// Whether page instance `part` runs as a part (`CurrPage.<part>.Page`) in the content area (not a FactBox) of the page
    /// that runs on `host`, and that page is open on a route the cells have (`PageState::opened_by_a_cell_route`), its rows
    /// read by the open and Next only when `get_record` (`PageState::rows_read_by_open_or_next`): the part's page state's
    /// host is that page. A `Page` variable of the part's page object is not.
    fn content_part_of(&self, part: &Rc<RefCell<Instance>>, host: *const RefCell<Instance>, get_record: bool) -> bool {
        let objects = &self.engine.program.objects;
        let object = part.borrow().object as usize;
        let Some(page) = objects[object].page.as_ref() else {
            return false;
        };
        let Some(Value::TestPage(st)) = part.borrow().globals.get(page.curr_page_slot).cloned() else {
            return false;
        };
        let st = crate::pages::st_of(&st).clone();
        let Some((hosted, control)) = st.borrow().host.as_ref().and_then(|(h, c)| Some((h.upgrade()?, *c))) else {
            return false;
        };
        let h = hosted.borrow();
        let content = objects[h.object as usize]
            .page
            .as_ref()
            .and_then(|p| p.controls.get(control))
            .is_some_and(|c| !c.factbox);
        content
            && h.opened_by_a_cell_route()
            && (!get_record || h.rows_read_by_open_or_next(false))
            && h.instance.as_ref().is_some_and(|i| std::ptr::eq(Rc::as_ptr(i), host))
    }

    /// Shape 3 of al-runner issue 8596 (corpus:"REC BVPage Tests"): `Rec.Proc(Rec)` (the receiver is `source`, checked by the caller) of the page's source
    /// table, `source` the page's own `Rec` (argument `index`, [`ArgOrigin::CallerPageRec`]), in a row of
    /// [`ROW_PROC_CELLS`].
    fn page_rec_row_proc(&self, source: &Rec, index: usize, call: &ByValueCall) -> bool {
        self.page_cell(&source.borrow(), call, ROW_PROC_CELLS).is_some()
            && call.origin(index) == ArgOrigin::CallerPageRec
    }

    /// The view of `s` in every cell of corpus:"REC BVPage Tests", every fact by equality: each filter on a Normal field; the caller standing in group 0; no ad hoc
    /// key; ascending, no field sorted descending, no marks, MarkedOnly off, no SetLoadFields, and the state
    /// [`plain_state`] names. The filter's group and field and the key are a cell's own ([`PageCell`]).
    fn page_rec_view(&self, s: &RecordState) -> bool {
        let table = self.engine.program.objects[s.table as usize].table.as_ref();
        s.filters.iter().all(|f| normal_field(table, f.field))
            && s.filter_group == 0
            && s.adhoc.is_none()
            && s.ascending
            && s.field_descending == 0
            && s.marks.is_empty()
            && !s.marked_only
            && s.load.list.request().is_none()
            && plain_state(s)
    }

    /// Whether corpus:"BVO By Value Local Copy Tests" and corpus:"BVF View Facts Tests" measure the view facts of
    /// `source`, a local record handed by value from a procedure of its own table or table extension to a procedure of the
    /// same object (al-runner issue 8596). In every cell the copy has the default view ([`primary_view`]: `Mark()=No
    /// FilterGroup()=0 CurrentKey=No. Ascending=Yes MarkedOnly=No`, no filter in any group from -1 to 6, Net 60 without the
    /// caller's FlowFilters, Count 3), keeps the caller's field values (`Amount=99` unsaved,
    /// corpus:"BVF View Facts Tests"/Table_UnsavedAmount; Net as the caller calculated it,
    /// corpus:"BVF View Facts Tests"/Table_TwoFlowFiltersCalcFields), and the caller keeps its own view. Each fact has a table
    /// cell and a table extension cell (`Ext_*`):
    /// - Filters on Normal fields and FlowFilters, one (corpus:"BVO By Value Local Copy Tests") or several
    ///   (corpus:"BVF View Facts Tests"/Table_TwoNormalFilters), in group 0, 2 (corpus:"BVF View Facts Tests"/Table_FilterGroup2),
    ///   -1 (corpus:"BVF View Facts Tests"/Table_FilterGroupMinus1) or 4 (corpus:"BVF View Facts Tests"/Table_Combined).
    /// - The caller standing in group 0 or 2 (corpus:"BVF View Facts Tests"/Table_CallerInGroup2).
    /// - A declared secondary key (corpus:"BVF View Facts Tests"/Table_SecondaryKeyOneFilter,
    ///   corpus:"BVF View Facts Tests"/Table_SecondaryKeyNoFilter) or one the table does not define
    ///   (corpus:"BVF View Facts Tests"/Table_UndefinedKey); either order (corpus:"BVF View Facts Tests"/Table_Descending).
    /// - No marks, or marks with MarkedOnly on (corpus:"BVF View Facts Tests"/Table_MarksMarkedOnly).
    /// - All of these together (corpus:"BVF View Facts Tests"/Table_Combined).
    /// - A SetLoadFields without a filter and a Get whose row a full read of the session served
    ///   (corpus:"BVF View Facts Tests"/Table_SetLoadFieldsBeforeRead: the caller holds the row cache, `Buffer::row_cache`; a plain
    ///   caller's AreFieldsLoaded depends on that, corpus:"BVF Load Fields Tests"/LoadFields_GetAfterEarlierFullGet).
    ///
    /// Not measured, so the call keeps main's answer: a filter in another group or on a FlowField, the caller in another
    /// group, a field sorted descending by SetAscending, marks with MarkedOnly off, MarkedOnly on without marks,
    /// SetAutoCalcFields or ReadIsolation ([`plain_state`]), and any other SetLoadFields.
    fn own_table_view_measured(&self, source: &Rec) -> bool {
        let s = &*source.borrow();
        let fields = self.engine.program.objects[s.table as usize]
            .table
            .as_ref()
            .map(|t| &t.fields);
        let measured_field = |i: usize| fields.and_then(|f| f.get(i)).is_some_and(|f| f.stored || f.flow_filter);
        s.filters
            .iter()
            .all(|f| matches!(f.group, -1 | 0 | 2 | 4) && measured_field(f.field))
            && matches!(s.filter_group, 0 | 2)
            && s.field_descending == 0
            && s.marks.is_empty() != s.marked_only
            && (s.load.list.request().is_none()
                || (s.filters.is_empty()
                    && s.load
                        .buffer
                        .as_ref()
                        .is_some_and(|b| b.row_cache.held_by(source).is_some())))
            && plain_state(s)
    }

    /// Gives `copy`, the by-value copy of `source` for a parameter of type `param` of the procedure of `call`, the view BC
    /// hands it. The entry is one allowlist: `source` is not temporary and of no other company, the parameter is a
    /// Record of the same table, not temporary and of a table that is not TableType = Temporary, and `source` carries no
    /// link filter. Every other copy keeps main's view (`record_by_value`).
    /// - An event subscriber's copy: [`subscriber_view`], told what [`Session::event_args`] says of parameter `index`.
    ///   The cases below are for a call by name or through an interface.
    /// - Caller in filter group 0, ascending, no marks, MarkedOnly off, no filter, on the primary key or an ad hoc key
    ///   (`RecordState::adhoc`), with no SetLoadFields before a read when the key is on a FlowField or the callee is a
    ///   report's procedure no cell measured, any callee: the copy has the primary key, also after an ad hoc key on a normal field, on a
    ///   FlowField whose value depends on the row (whose `FLOWFIELD_KEY` mark it does not take) or on a FlowField and then
    ///   the primary key field (record/keys-sorting/PwFlowFieldKeyRule.al:249-252 `byValue=Id order=1 2 3`). With a
    ///   SetLoadFields of a caller that read no row, handed from a codeunit to a codeunit's or a report's procedure
    ///   [`Session::measured_callee`] names, in the state [`measured_state`] names, the request is dropped and the copy marked `by-value-report-procedure`
    ///   (corpus PR 1450, record/filters/ByValueRecordView.al:1586 `ByValue_FlowFieldKeyLoadFields_CodeunitProcedure` and
    ///   :1603 `_ReportProcedure`: `key=Id first=1 amount loaded=Yes name loaded=Yes`); for any other caller, callee or state the
    ///   copy is marked [`BY_VALUE_VIEW`], as is a SetLoadFields before a read handed to a report procedure no cell measured.
    ///   A FlowField key with a filter, another order or marks is marked [`BY_VALUE_VIEW`] for every callee: no cell has it.
    /// - A callee [`Session::measured_callee`] names, no mark on `source`, a view [`measured_view`] names: the view of
    ///   [`primary_view`], and a SetLoadFields of a caller that read no row is dropped (`ByValue_SetLoadFields`
    ///   `amount loaded=Yes`). So is a SetLoadFields of a caller that holds the row a read left ([`fetched_row`]), handed from
    ///   any caller to a codeunit's procedure with the view [`group0_declared_view`] names, the copy keeping the fields the row loaded (assumption
    ///   `by-value-load-fields-after-read`, corpus PR 1543); with no filter this replaces the first case. Under
    ///   [`Evidence::Assumed`] or that assumption the copy is marked (`RecordState::view_assumptions`) so that a read of its
    ///   view marks the assumption (`by_value_view_read`, `by_value_view_handed`).
    /// - The callee of `Buffer.Proc(Entry)`, in a state [`second_key_state_measured`] names, or of a card's record in one
    ///   [`card_second_key_measured`] names: the view of [`fresh_copy`], marked `by-value-beside-pinned-cells`.
    /// - Another callee that is not a report's procedure, or the callee of `Buffer.Proc(Entry)` ([`Cells::OtherTable`]) with a view
    ///   [`measured_view`] does not name, no filter and no mark on `source`, the caller in filter group 0, ascending, with no
    ///   marks: main's view (a declared secondary key stays). A report procedure's copy is marked [`BY_VALUE_VIEW`] there,
    ///   from a measured caller or not.
    /// - Else a codeunit's call by name of a codeunit's procedure with a view [`Session::session_caller_fresh`] names: the
    ///   view of [`fresh_copy`] (assumption `by-value-session-company`).
    /// - Else, with no mark on `source`, the copy keeps main's view and is marked [`BY_VALUE_VIEW`]: a read of its view
    ///   refuses (`by_value_view_runs`, `by_value_view_handed`). A copy of a marked `source` keeps main's view and the mark.
    pub(crate) fn by_value_view(&self, source: &Rec, copy: &Rec, param: &RtType, call: &ByValueCall, index: usize) {
        let s = source.borrow();
        let stored_table = matches!(param, RtType::Record(t, false) if *t == s.table
                && !self.engine.object_facts[*t as usize].temporary())
            && !s.temporary;
        if !stored_table {
            return;
        }
        if call.dispatch == Dispatch::Subscriber {
            // A page's or report's event keeps main where the record is of another company (ChangeCompany), of a CRM table
            // or holds a page link: the caller's view, unmarked. No cell has that shape.
            if call.event_arg(index) == EventArg::PublisherByValueOther && !session_table_view(&s) {
                return;
            }
            let table = self.engine.program.objects[s.table as usize].table.as_ref();
            let pinned = event_view_measured(table, &s);
            let cell = self.cell_record(&s);
            subscriber_view(&s, &mut copy.borrow_mut(), call.event_arg(index), pinned, cell);
            return;
        }
        if !session_table_view(&s) {
            return;
        }
        let measured = self.measured_callee(call, param, source, index);
        let callee_kind = self.engine.program.objects[call.callee].kind;
        // A data item that still holds its DataItemTableView, handed from its OnAfterGetRecord to a codeunit's procedure or to
        // its report's own procedure: BC hands none of those filters (corpus PR 1450, record/filters/ByValueRecordView.al
        // :1675 `ByValue_ReportProcedure_DataItemView` and :1690 `_DataItemViewToCodeunit`: `callee f={} n=3 key=Id asc=Yes
        // grp=0`), also read descending on the primary or a secondary key and to a codeunit whose table procedure reads
        // ReadIsolation (corpus PR 1544, open, record/filters/ByValueDataItemView.al:220, :234 and :248, al-runner issue
        // 8838: `f={} n=4 key=Id asc=Yes grp=0 ... iso before=Default`), a child data item that also holds its DataItemLink
        // filter in group 4 (:476 and :490: `f={} n=5 key=RowId,Id asc=Yes`), and a procedure of another instance of the
        // same report as the callee (:504: `other instance id=4 f={} n=4 key=Id asc=Yes`). Not pinned yet, so the copy holds
        // `by-value-report-procedure`, also for a codeunit callee, whose other cells are pinned.
        let item_view = measured.is_some()
            && matches!(callee_kind, ObjKind::Codeunit | ObjKind::Report)
            && s.filters.iter().any(|f| f.group == ITEM_VIEW_GROUP)
            && self.own_item_view_handed(source);
        let measured = if item_view {
            Some(Evidence::Assumed(Assumption::ByValueReportProcedure))
        } else {
            measured
        };
        // `measured_callee` pins every codeunit's procedure called by name; a data item view turns that into an assumption.
        let pinned_codeunit = measured.is_some() && callee_kind == ObjKind::Codeunit;
        // Where no rule above names the callee, the caller or the source (`fresh_call`).
        let fresh_call = self.fresh_call(call, source, &s);
        let measured = measured.or(fresh_call.then_some(Evidence::Assumed(Assumption::ByValueCalleeView)));
        let plain_view =
            s.filter_group == 0 && s.ascending && s.field_descending == 0 && s.marks.is_empty() && !s.marked_only;
        let no_filter = s.filters.is_empty();
        let pinned_key = s.key == 0 || s.adhoc.as_ref().is_some_and(|(k, _)| *k == s.key);
        let load_pending = s.load.list.request().is_some() && s.load.buffer.is_none();
        // A report procedure from a caller no cell measured: its copy keeps main's view only where that is a fresh record's.
        let unmeasured_report = callee_kind == ObjKind::Report && measured.is_none();
        // The cells call from a codeunit, and `Buffer.Proc(Head)` also from a third table's OnInsert trigger
        // (record/filters/ByValueAutoCalcFields.al:598); a third table's procedure, and a codeunit procedure called from table
        // code, are not measured.
        let objects = &self.engine.program.objects;
        let caller = self.frames.last().zip(self.call_stack.last());
        let from_codeunit = caller.is_some_and(|(&o, _)| objects[o].kind == ObjKind::Codeunit);
        let from_third_table_insert = caller.is_some_and(|(&o, f)| {
            let r = &objects[o].routines[f.routine];
            objects[o].kind == ObjKind::Table && r.is_trigger && r.name.eq_ignore_ascii_case("OnInsert")
        });
        // A SetLoadFields and a fetched row: the copy keeps the fields the caller's row loaded and drops the request, handed
        // to a codeunit's procedure called by name (assumption `by-value-load-fields-after-read`, corpus PR 1543,
        // record/filters/ByValueLoadFieldsAfterRead.al: as handed, the copy's loaded fields are the caller's, `name loaded=Yes
        // amount loaded=No` after SetLoadFields(Name) and a read (:187) and every field after a read first (:241); after the
        // copy's own FindSet every field is loaded in every cell), in a call `fresh_call` names, or from a data item with its
        // view to a procedure `item_view` names, the report's own among them (corpus PR 2611,
        // record/filters/ByValueCopyIsolation.al `DataItem_Own_Loaded_Key`, `DataItem_OtherInstance_Loaded_Key` and
        // `DataItem_Nested_Own_Loaded_Key`).
        let load_row =
            s.unpinned_buffer.is_none() && load_after_read(&s) && fetched_row(&s) && declared_view(&s, item_view);
        // A report's data item hands its record to a codeunit's procedure from its OnAfterGetRecord (cell `p09`).
        let auto_calc_caller = from_codeunit
            || (pinned_codeunit && self.own_item_view_handed(source))
            || (measured.and_then(Evidence::cells) == Some(Cells::OtherTable) && from_third_table_insert);
        // A report's procedure drops it where the report itself calls it (cells `o1s0`, `o2s0`, `o4s0`); no cell hands the
        // record to another report's procedure. Those with a SetLoadFields hand it to a codeunit's.
        let own_report_procedure = call.dispatch == Dispatch::Direct
            && callee_kind == ObjKind::Report
            && self.frames.last() == Some(&call.callee);
        let auto_calc_dropped = measured.is_some()
            && (own_report_procedure || (auto_calc_caller && callee_kind != ObjKind::Report))
            && s.unpinned_buffer.is_none()
            && (s.load.list.request().is_none() || (load_row && pinned_codeunit))
            && self.measured_auto_calc(&s);
        let load_read =
            load_row && (pinned_codeunit || fresh_call || item_view) && (s.auto_calc.is_empty() || auto_calc_dropped);
        let load_dropped = (measured.is_some() && load_pending) || load_read;
        // A FlowField key with a SetLoadFields before any read: measured handed from a codeunit to a codeunit's and a report's
        // procedure only (corpus PR 1450, record/filters/ByValueRecordView.al:1586
        // `ByValue_FlowFieldKeyLoadFields_CodeunitProcedure` and :1603 `_ReportProcedure`, both from the test codeunit:
        // `key=Id ... amount loaded=Yes name loaded=Yes`).
        let load_key_measured = measured.is_some()
            && from_codeunit
            && measured_state(&s)
            && matches!(callee_kind, ObjKind::Codeunit | ObjKind::Report);
        // The `where()` of the data item whose record a Validate statement hands on ([`Session::own_rec_hand_on`]).
        let where_held = measured == Some(Evidence::Assumed(Assumption::ByValueValidateHandOn))
            && self.holds_item_view_filters(source);
        let session_caller = self.session_caller_fresh(call.callee, call.dispatch == Dispatch::Direct, &s);
        let second_key_fresh = match measured.and_then(Evidence::cells) {
            Some(Cells::OtherTable) => second_key_state_measured(&s, self.measured_auto_calc(&s)),
            Some(Cells::PageCode) => callee_kind == ObjKind::Page && card_second_key_measured(&s),
            _ => false,
        };
        let mut c = copy.borrow_mut();
        if auto_calc_dropped {
            c.auto_calc.clear();
            c.auto_calc_dropped = true;
        }
        // A SetLoadFields and a Get of a row the session read fully before, handed to a procedure of the table
        // (corpus:"BVF View Facts Tests"/Table_SetLoadFieldsBeforeRead, `AreFieldsLoaded(Kind)=Yes` in the copy): the copy
        // holds the row cache the caller's Get got.
        if measured.and_then(Evidence::cells) == Some(Cells::OwnTable)
            && let Some(b) = c.load.buffer.as_mut()
            && b.row_cache.held_by(source).is_some()
            && let Some((_, request)) = b.row_cache.0.take()
        {
            b.row_cache.0 = Some((Rc::downgrade(copy), request));
        }
        match s.unpinned_buffer {
            None if plain_view && no_filter && pinned_key && !load_dropped && !(unmeasured_report && load_pending) => {
                c.key = 0;
                c.adhoc = None;
                c.unpinned_buffer = None;
            }
            // A local record handed from its own table's or extension's procedure (`own_table_view_measured`): the
            // default view, whatever view facts the caller set (corpus:"BVF View Facts Tests", issue 8596).
            None if measured.and_then(Evidence::cells) == Some(Cells::OwnTable) => {
                primary_view(&mut c);
                c.view_assumptions = measured.and_then(Evidence::assumption).into_iter().collect();
            }
            Some(FLOWFIELD_KEY) if plain_view && no_filter && pinned_key && !load_pending => {
                c.key = 0;
                c.adhoc = None;
                c.unpinned_buffer = None;
            }
            Some(FLOWFIELD_KEY) if plain_view && no_filter && pinned_key && load_key_measured => {
                c.key = 0;
                c.adhoc = None;
                c.unpinned_buffer = None;
                c.load.list.replace(None);
                c.view_assumptions = [Assumption::ByValueReportProcedure].into();
            }
            None if measured.is_some()
                && measured_view(&s, auto_calc_dropped || load_read, item_view || where_held) =>
            {
                fresh_copy(&mut c);
                // Every step of the chain: the view's and, with a load request, the loaded state's.
                c.view_assumptions = load_read
                    .then_some(Assumption::ByValueLoadFieldsAfterRead)
                    .into_iter()
                    .chain(measured.and_then(Evidence::assumption))
                    .collect();
            }
            // Rec in the OnOpenPage of a page an action opened with a RunPageView, whose filters stand in group 3
            // (`run_page_link_open/action_open.rs`).
            None if measured.is_some() && measured_state(&s) && self.action_open_rec_unchanged(source) => {
                fresh_copy(&mut c);
                c.view_assumptions = std::iter::once(Assumption::RunPageActionOpenReads)
                    .chain(measured.and_then(Evidence::assumption))
                    .collect();
            }
            // `Buffer.Proc(Entry)` or a card's record on a declared secondary key without a filter: the view of a fresh record, no
            // SetLoadFields and no SetAutoCalcFields (corpus PR 3293). The fields the row loaded stay as handed.
            None if second_key_fresh => {
                fresh_copy(&mut c);
                c.view_assumptions = [Assumption::ByValueBesidePinnedCells].into();
            }
            // Another callee, or `Buffer.Proc(Entry)` with a view no cell measured: main's view. A
            // report procedure's copy refuses there, whoever calls it: its cells show BC drops a secondary key main kept
            // (record/filters/ByValueRecordView.al:1378 `ByValue_ReportProcedure_FromCodeunit_SecondaryKeyNoFilter`).
            None if measured != Some(Evidence::Pinned(Cells::AnyRecord))
                && callee_kind != ObjKind::Report
                && plain_view
                && no_filter => {}
            None if session_caller => {
                fresh_copy(&mut c);
                c.view_assumptions = [Assumption::ByValueSessionCompany].into();
            }
            // Only a copy main refused: the further states the cells of al-runner issue 12371 measure.
            None if measured.is_some() && self.handed_state_fresh(source, &s, call) => {
                fresh_copy(&mut c);
                c.view_assumptions = load_after_read(&s)
                    .then_some(Assumption::ByValueLoadFieldsAfterRead)
                    .into_iter()
                    .chain([Assumption::ByValueReportProcedure])
                    .collect();
            }
            None => c.unpinned_buffer = Some(BY_VALUE_VIEW),
            // A FlowField key with a filter, another order or marks: no cell has it (each cell of PwFlowFieldKeyRule.al and of
            // corpus PR 1450 hands a plain view), and main kept the caller's view where BC hands a fresh one.
            Some(FLOWFIELD_KEY) => c.unpinned_buffer = Some(BY_VALUE_VIEW),
            Some(_) => {}
        }
    }

    /// Whether `s` is the caller's record of the one-parameter subscriber cell
    /// (corpus:"BVV By Value View Tests"/ByValue_EventSubscriberParameter), every fact by equality: a fresh record (it read
    /// no row, no field written, no Insert of its own, no ChangeCompany) with the view [`group0_view`] names and exactly one
    /// filter, `SetRange(Status, ..)` in group 0 on a field of FieldClass Normal.
    fn cell_record(&self, s: &RecordState) -> bool {
        matches!(s.filters.as_slice(), [f] if normal_field(self.engine.program.objects[s.table as usize].table.as_ref(), f.field))
            && group0_view(s)
            && session_table_view(s)
            && s.position.is_none()
            && !s.touched
            && !s.inserted
            && !s.change_company_called
    }

    /// Whether the caller's SetAutoCalcFields of `s` is one record/filters/ByValueAutoCalcFields.al measured, which BC does
    /// not hand a by-value copy (assumption `by-value-record-no-auto-calc`, corpus PR 1473, merged, and corpus PR 1485, open; not pinned yet; lines as in PR 1485): each cell's copy has the
    /// caller's field values, its calculated FlowField included, but a FindLast of it leaves the FlowFields 0
    /// (`lastTotal=0 lastCount=0`), while the caller still calculates them (:270-730: a codeunit procedure :289-382, through a
    /// Variant to RecordRef.GetTable :383-418, `Buffer.Proc(Head)` :419-456 and :475-499, `Head.Proc(Head)` :457-474 and
    /// :500-523; a Get of the copy :524, Copy of it :542, its own SetAutoCalcFields :560, a FlowFilter formula :578,
    /// `Buffer.Proc(Head)` from a third table's OnInsert :598). Every fact the cells share, by equality: Blob
    /// fields and FlowFields with a CalcFormula of any method (Sum and Count, and Min, Max, Average, Exist and Lookup, one
    /// of them a Min a table extension declares, :627-730), every filter on a Normal field in
    /// group 0 or 2,
    /// the caller standing in group 0, the primary or a declared key, any order, marks, MarkedOnly on or off. ReadIsolation is
    /// no fact of the copy ([`default_read_isolation`]); a SetLoadFields is the caller's of this function to decide.
    fn measured_auto_calc(&self, s: &RecordState) -> bool {
        let Some(table) = self.engine.program.objects[s.table as usize].table.as_ref() else {
            return false;
        };
        let field = |i: usize| table.fields.get(i);
        !s.auto_calc.is_empty()
            && s.auto_calc.iter().all(|&i| {
                field(i).is_some_and(|f| match f.stored {
                    true => matches!(f.ty, RtType::Library(al_builtins::library_kind::LibraryKind::Blob)),
                    false => !f.flow_filter && f.calc.is_some(),
                })
            })
            && s.filters
                .iter()
                .all(|f| matches!(f.group, 0 | 2) && field(f.field).is_some_and(|d| d.stored))
            && s.filter_group == 0
            && s.adhoc.is_none()
            && s.field_descending == 0
    }

    /// Whether the call of publisher `routine` of `object` from routine `caller` of the same object, whose locals are
    /// `caller_locals`, hands the publisher's only parameter (`values`) the record a `var` parameter of `caller` holds
    /// (`Raise(var R)` calls `OnThing(R)`, corpus:"BVV Publisher"/Raise). `finish_call` asks it at each
    /// publisher call; [`Session::event_publisher`] reads the answer.
    ///
    /// [`RaiseArgs::routine_variables`]: `caller` is a procedure of the publisher's object that carries no attribute, and
    /// each Record among `values` is the record one of its parameters or local variables holds (not its named return value).
    pub(crate) fn raise_args(
        &self,
        (object, routine): (usize, usize),
        values: &[Value],
        caller: (usize, usize),
        caller_locals: &[Value],
    ) -> RaiseArgs {
        let objects = &self.engine.program.objects;
        let c = &objects[caller.0].routines[caller.1];
        if caller.0 != object {
            return RaiseArgs::default();
        }
        let held = |arg: &Rec, slots: std::ops::Range<usize>, var: bool| {
            slots.into_iter().any(|l| {
                (!var || c.by_var.get(l) == Some(&true))
                    && c.ret_local != Some(l)
                    && matches!(caller_locals.get(l), Some(Value::Record(r)) if Rc::ptr_eq(r, arg))
            })
        };
        RaiseArgs {
            var_param: matches!(values, [Value::Record(arg)] if objects[object].routines[routine].params == 1
                && held(arg, 0..c.params, true)),
            routine_variables: !c.is_trigger
                && c.attributes.is_empty()
                && values.iter().all(|v| match v {
                    Value::Record(arg) => held(arg, 0..c.locals.len(), false),
                    _ => true,
                }),
        }
    }

    /// The copy a by-value parameter that is not declared temporary, of a table that is not TableType = Temporary, of the
    /// procedure of `call` gets of the temporary record `rc`: a record of the stored table
    /// (corpus:"LT TRV Tests"/TempRecord_ByValue_ToPersistentParameter, corpus:"LT TRV Tests"/TempRecord_ByValue_ModifyAndDeleteAll),
    /// with the record's current values. The corpus pins one view
    /// (corpus:"BVV By Value View Tests"/ByValue_TemporaryToPlainParameter `ByValue_TemporaryToPlainParameter`: `temp=No f={}`): a codeunit's procedure
    /// called by name, the caller with at least one filter and the view [`group0_view`] names. That copy has no filters. The same
    /// shape through an interface call is marked [`BY_VALUE_VIEW`]. An event subscriber's copy takes [`subscriber_view`].
    /// A copy with the facts [`Session::temporary_adhoc_key_cell`] names gets the view of a fresh
    /// record, marked `by-value-temporary-adhoc-key`, and so does Rec handed on from an OnValidate a `Record.Validate`
    /// statement started ([`RowOrigin::ValidateStatement`]), marked `by-value-validate-hand-on` when its view differs from the
    /// caller (an unmarked fresh view is main's). Every other copy keeps the
    /// caller's view (main; not pinned).
    pub(crate) fn temporary_into_stored_param(&self, rc: &Rec, call: &ByValueCall, index: usize) -> Value {
        let mut st = rc
            .borrow()
            .copy_as_new_variable(al_builtins::marks::Transfer::ByValueParam);
        default_read_isolation(&mut st);
        st.temporary = false;
        st.temp_id = None;
        let unmarked = st.unpinned_buffer.is_none();
        let arg = call.event_arg(index);
        if call.dispatch == Dispatch::Subscriber && arg != EventArg::Main {
            let source = st.working_copy();
            subscriber_view(&source, &mut st, arg, false, false);
            return Value::Record(Rc::new(RefCell::new(st)));
        }
        let shape = self.engine.program.objects[call.callee].kind == ObjKind::Codeunit
            && !st.filters.is_empty()
            && group0_view(&st)
            && st.company.is_none()
            && st.run_page_link.is_none()
            && unmarked;
        if call.dispatch == Dispatch::Direct && unmarked && self.temporary_adhoc_key_cell(&st, call) {
            primary_view(&mut st);
            st.view_assumptions = [Assumption::ByValueTemporaryAdhocKey].into();
            return Value::Record(Rc::new(RefCell::new(st)));
        }
        // Rec handed on from an OnValidate a Validate statement started, by `Proc(Rec)` or `Proc(xRec)` (`Rec.Proc(Rec)` has no
        // cell on a temporary Rec): BC hands the view of a fresh record over the stored table, with the record's fields
        // (corpus PR 2060 at c8127ce14, record/filters/ByValueHandOnView.al, open: `A_Validate_Proc_HelperCodeunit_TempGroup0FindFirst`
        // :1954, `_TempFailedFindInit` :1972, the 47 cells `A_Validate_Proc_Temp*` :2990-3868 and `A_Validate_HopRead_Temp_*`
        // :4790-5168, every one `copy ... temp=No ... gs={} grp=0 key=Id asc=Yes`, the stored Count). The page route and the row's
        // source are read in `Session::own_rec_hand_on`. A caller whose view is a fresh record's already gets that copy from main
        // (`T07a_GetRow`, `T10b_AssignFromFiltered`, `T11a_ResetBefore`, `T11b_ClearBefore` of the neighbor app
        // by-value-validate-temporary of runner PR 10505): the copy is no reading of the assumption then, and holds no mark.
        if unmarked
            && session_table_view(&st)
            && !call.receiver
            && self.own_rec_origin(call, rc) == Some(RowOrigin::ValidateStatement)
        {
            let differs = !fresh_view(&st);
            primary_view(&mut st);
            st.view_assumptions = differs
                .then_some(Assumption::ByValueValidateHandOn)
                .into_iter()
                .collect();
            return Value::Record(Rc::new(RefCell::new(st)));
        }
        if unmarked && self.temporary_marked_fresh(call.callee, call.dispatch == Dispatch::Direct, &st) {
            fresh_copy(&mut st);
            st.view_assumptions = [Assumption::ByValueSessionCompany].into();
            return Value::Record(Rc::new(RefCell::new(st)));
        }
        // A temporary caller's SetAutoCalcFields is not handed on either, from a codeunit to a codeunit's procedure called by
        // name (`by-value-record-no-auto-calc`, cell `p18`).
        let objects = &self.engine.program.objects;
        if call.dispatch == Dispatch::Direct
            && unmarked
            && objects[call.callee].kind == ObjKind::Codeunit
            && (self.frames.last()).is_some_and(|&o| objects[o].kind == ObjKind::Codeunit)
            && self.measured_auto_calc(&st)
        {
            st.auto_calc.clear();
            st.auto_calc_dropped = true;
        }
        match (shape, call.dispatch) {
            (true, Dispatch::Direct) => {
                st.filters.clear();
            }
            (true, Dispatch::Interface) => st.unpinned_buffer = Some(BY_VALUE_VIEW),
            (_, Dispatch::Subscriber) | (false, _) => {}
        }
        self.ref_source_step(&rc.borrow(), &mut st, RefStep::TemporaryParam { call, index });
        Value::Record(Rc::new(RefCell::new(st)))
    }

    /// Whether `st`, the copy of a temporary record for a stored parameter of the procedure of `call`, called by name, has
    /// the facts of a cell of corpus PR 1691 (record/filters/ByValuePageProcedureView.al at corpus commit 535d9a0d, open;
    /// al-runner issue 9662), every fact by equality: a procedure of a codeunit of Subtype Normal called from a test codeunit
    /// (another object); an ad hoc key on one Normal field that is in no key of the table, which `st` stands on
    /// (`SetCurrentKey(Note)`); no filter or the one filter of a row of [`ADHOC_FILTERS`]; the caller standing
    /// in group 0, ascending, no field sorted descending, no marks, MarkedOnly off, no SetLoadFields, the state
    /// [`plain_state`] names, of the session company and with no link filter. BC gives the parameter the primary key and
    /// the view of a fresh record (`temp=No key=Head No.,Line No. filters={} view=VERSION(1) SORTING(Head No.,Line No.)`),
    /// where main kept the ad hoc key and the filter.
    fn temporary_adhoc_key_cell(&self, st: &RecordState, call: &ByValueCall) -> bool {
        let objects = &self.engine.program.objects;
        let table = objects[st.table as usize].table.as_ref();
        let Some((key, &[adhoc_field])) = st.adhoc.as_ref().map(|(k, fields)| (*k, fields.as_slice())) else {
            return false;
        };
        let filter = match st.filters.as_slice() {
            [] => None,
            [f] if f.group == 0 && normal_field(table, f.field) && f.field == adhoc_field => {
                Some(AdhocFilter::AdhocField)
            }
            [f] if f.group == 0 && normal_field(table, f.field) => {
                let position = table
                    .and_then(|t| t.keys.first())
                    .and_then(|k| k.iter().position(|&p| p == f.field));
                let Some(position) = position else {
                    return false;
                };
                Some(AdhocFilter::PrimaryKey(position))
            }
            _ => return false,
        };
        // The cells' callee, `REC BVPage Callee`, states no Subtype: a codeunit of Subtype Normal, so another object than
        // the test codeunit that calls it.
        let normal_codeunit = |o: &ir::Object| {
            o.kind == ObjKind::Codeunit
                && o.properties
                    .iter()
                    .filter(|(k, _)| k.eq_ignore_ascii_case("Subtype"))
                    .all(|(_, v)| v.trim().eq_ignore_ascii_case("Normal"))
        };
        // Every cell's ad hoc key is on Note, a field in no key of the table.
        let in_no_key = |field: usize| table.is_some_and(|t| t.keys.iter().all(|k| !k.contains(&field)));
        normal_codeunit(&objects[call.callee])
            && self.frames.last().is_some_and(|&o| Self::is_test_codeunit(&objects[o]))
            && ADHOC_FILTERS.contains(&filter)
            && key == st.key
            && normal_field(table, adhoc_field)
            && in_no_key(adhoc_field)
            && st.filter_group == 0
            && st.ascending
            && st.field_descending == 0
            && st.marks.is_empty()
            && !st.marked_only
            && st.load.list.request().is_none()
            && plain_state(st)
            && st.company.is_none()
            && st.run_page_link.is_none()
    }

    /// A record method `method` on `rec`, which holds `RecordState::view_assumptions` `assumed`: a method that reads the view
    /// marks `assumed` (every method but [`reads_no_view`]); `Reset`, `SetView` and `Clear` give it a view of its own, which
    /// ends the mark. A data item that took a stored request page view (`pages/open/item_start.rs` `item_takes_stored`) shows
    /// nothing of it to a method that only sets a part of the view or works on the marks, which the stored view leaves alone:
    /// it keeps the mark for the next read. The same for one that reads the filters alone, where the stored view changed none of them
    /// (Proc_G_V_P). `SetAscending`, which the stored sorting can make fail, is marked by
    /// `field_direction`.
    fn by_value_view_read(&self, method: RecordOp, rec: &Rec, args: &[Value], assumed: &BTreeSet<Assumption>) {
        if matches!(method, RecordOp::Reset | RecordOp::SetView | RecordOp::Clear) {
            rec.borrow_mut().view_assumptions.clear();
            return;
        }
        let writes = matches!(
            method,
            RecordOp::SetRange
                | RecordOp::SetFilter
                | RecordOp::SetRecFilter
                | RecordOp::FilterGroup
                | RecordOp::SetCurrentKey
                | RecordOp::SetAscending
                | RecordOp::Mark
                | RecordOp::MarkedOnly
                | RecordOp::ClearMarks
        ) || (method == RecordOp::Ascending && !args.is_empty());
        let reads_filters = matches!(
            method,
            RecordOp::GetFilters
                | RecordOp::GetFilter
                | RecordOp::HasFilter
                | RecordOp::GetRangeMin
                | RecordOp::GetRangeMax
        );
        let of_item = assumed.iter().eq([&Assumption::ReportExtSaveValues]);
        if of_item && (writes || (reads_filters && !self.stored_filters_show(rec))) {
            return;
        }
        if !reads_no_view(method) {
            self.mark_view_assumptions(assumed);
        }
    }

    /// The view marks `record_op_inner` checks before `method` runs on `rec` with `args`. Copy and CopyFilters give `rec` the
    /// view of their source, and with it the source's `view_assumptions` (marked now) or [`BY_VALUE_VIEW`] mark, so a later read
    /// of `rec`'s view marks or refuses; `rec` holds no other mark here (`record_op_inner` sent it to `unpinned_buffer_op`).
    /// Another method with a record as its first argument is handed it (`by_value_view_handed`), except TransferFields, which
    /// reads its fields only. Else a read of `rec`'s own view marks the assumption (`by_value_view_read`).
    pub(crate) fn by_value_view_marks(&self, method: RecordOp, rec: &Rec, args: &[Value]) -> Result<(), Signal> {
        match (method, args.first()) {
            (RecordOp::TransferFields, _) => {}
            (RecordOp::Copy | RecordOp::CopyFilters, Some(Value::Record(src))) if !Rc::ptr_eq(src, rec) => {
                serve_event_reads(src);
                let (assumed, unpinned) = {
                    let s = src.borrow();
                    (s.view_assumptions.clone(), s.unpinned_buffer == Some(BY_VALUE_VIEW))
                };
                self.mark_view_assumptions(&assumed);
                let mut r = rec.borrow_mut();
                r.view_assumptions = assumed;
                if unpinned {
                    r.unpinned_buffer = Some(BY_VALUE_VIEW);
                }
                self.ref_source_step(&src.borrow(), &mut r, RefStep::RecordMethod(method));
                return Ok(());
            }
            (_, Some(Value::Record(src))) if !Rc::ptr_eq(src, rec) => {
                self.by_value_view_handed(src, || format!("Record.{}() from a record", method.name()))?;
            }
            _ => {}
        }
        let assumed = rec.borrow().view_assumptions.clone();
        if !assumed.is_empty() {
            self.by_value_view_read(method, rec, args, &assumed);
        }
        Ok(())
    }

    /// `rec` handed to code that reads its view (`to` names it): a copy that holds `RecordState::view_assumptions` marks the
    /// assumption, one marked [`BY_VALUE_VIEW`] refuses. Callers: `by_value_view_marks` (the source of a record method other
    /// than Copy, CopyFilters and TransferFields), the record a page opens on (`pages/open/record_refusals.rs`
    /// `page_record_refusal`: Page.Run, RunModal, SetRecord or SetTableView), the view of a report (`reports.rs`
    /// `report_set_view` and `custom_layout_filter_views`, `reports/execute_args.rs`) and of an XmlPort (`xmlports/mod.rs`
    /// `xp_set_view`), FilterPageBuilder.AddRecord and AddRecordRef (`filterpage.rs`) and GetUrl (`geturl.rs`).
    pub(crate) fn by_value_view_handed(&self, rec: &Rec, to: impl FnOnce() -> String) -> Result<(), Signal> {
        self.by_value_view_into_ref(rec);
        match rec.borrow().unpinned_buffer {
            Some(why) if by_value_mark(why) => unsupported(format!("{}: {why}", to())),
            _ => Ok(()),
        }
    }

    /// `RecordRef.GetTable` of `rec`, from a Record or a Variant that holds one (`refs.rs` `gettable_record_copy`): the RecordRef
    /// takes the record's buffer (from a Record: corpus:"LT AS GetTable IsDirty"/ReadThenChanged; from a Variant:
    /// corpus:"Test RecRef Variant GetTable"/GetTableFromVariant_CopiesUnsavedBufferValue), and a copy marked [`BY_VALUE_VIEW`] hands
    /// it its mark: the RecordRef answers what reads no view ([`Session::by_value_ref_runs`]) and refuses the rest, as the
    /// copy does. An assumption the view of `rec` runs through is marked here (main's rule: GetTable reads the view). An xRec
    /// of a running call takes Rec's view first (`write_call_xrec.rs` `Session::pull_xrec_view`).
    pub(crate) fn by_value_view_into_ref(&self, rec: &Rec) {
        self.pull_xrec_view(rec);
        serve_event_reads(rec);
        self.note_session_company_handed(rec);
        self.mark_view_assumptions(&rec.borrow().view_assumptions);
    }

    /// RecordRef or FieldRef method `method` (`kind`) on a RecordRef whose record `rec` holds the mark of a by-value copy whose
    /// view is not pinned ([`by_value_mark`], handed on by [`Session::by_value_view_into_ref`]). It runs when it reads neither
    /// the view nor the marks: the table's metadata (Number: corpus:"Test RecRef Variant GetTable"/GetTableFromVariant_BindsTable_FindLoadsRow;
    /// Name: corpus:"LT P107 RecRef Names"/TryOpen; Caption: corpus:"LT Y5 MC Caption Tests"/Y5_ExtCaption_TableCaptionAndRecordRefCaption; KeyCount and
    /// FieldCount: corpus:"LT BN3 Key16 Tests"/BN3_KeyOf16FieldsPlusPrimaryKey), IsTemporary (kept by GetTable:
    /// corpus:"LT SetTblTmp Rows"/SetTable_TempIntoPermanent_State), RecordId (the buffer's primary key with no Find:
    /// corpus:"LT RfT Write"/RecordId_And_Rec_Relation), a FieldRef (Field and FieldIndex:
    /// corpus:"Test RecordRef Field"/RecordRef_Field_ByNumber_ReturnsFieldRef, corpus:"Test RecordRef Field"/RecordRef_Field_ValueSetGet_Roundtrips, corpus:"Test RecordRef Field"/RecordRef_FieldIndex_ReturnsFieldRef; FieldExist: corpus:"LT P107 RecRef Names"/P107_FieldExistByName), and a
    /// field's value and metadata (FieldRef Value read and written: corpus:"Test RecordRef Field"/RecordRef_Field_ValueSetGet_Roundtrips; Number and Name:
    /// corpus:"Test RecordRef Field"/RecordRef_Field_ByNumber_ReturnsFieldRef, corpus:"Test RecordRef Field"/RecordRef_Field_Name_ReturnsFieldName; Caption: corpus:"R6985 FieldCaption Area"/FieldRefCaption_ClaimedArea; Type:
    /// corpus:"LT PnD Removed Field Ref"/TryField; Class: corpus:"LT RfT Values"/Value_Blob_Cases; Length:
    /// corpus:"LT FLK FieldRef Length"/TryLength). Two members run under assumption `by-value-ref-keyindex-blob-calcfield` (the corpus probe of its entry: a
    /// by-value copy that reached the RecordRef through GetTable): RecordRef.KeyIndex (the key's fields are table metadata, as KeyCount is:
    /// corpus:"LT RfT Meta"/Keys_Basics, RfTMeta.al:159) and FieldRef.CalcField of a Blob field (it loads the row's Blob by its primary key:
    /// corpus:"LT AS FieldRef CalcField"/Blob_ReadWithoutCalcFields_ThenCalcField). Every other method refuses with the mark. That the copy holds the
    /// caller's row and its fields: the file header of corpus:"BVV By Value View Tests" (the copy has the primary key and all fields loaded,
    /// also after a SetLoadFields in the caller) and the field reads of a copy (`records.rs` `buffer_read_refused`).
    pub(crate) fn by_value_ref_runs(kind: &str, method: &str, rec: &Rec) -> Result<(), Signal> {
        Self::by_value_ref_gate(kind, method, false, rec)
    }

    /// [`Session::by_value_ref_runs`] for a FieldRef member, which also knows whether the field is a Blob.
    pub(crate) fn by_value_fieldref_runs(method: &str, blob_field: bool, rec: &Rec) -> Result<(), Signal> {
        Self::by_value_ref_gate("FieldRef", method, blob_field, rec)
    }

    fn by_value_ref_gate(kind: &str, method: &str, blob_field: bool, rec: &Rec) -> Result<(), Signal> {
        crate::group1_sessions::note_shown_view_read(method, rec);
        let mark = rec.borrow().unpinned_buffer;
        if mark == Some(super::xrec_operation::XREC_OPERATION_REF) {
            return super::xrec_operation::ref_method_measured(kind, method);
        }
        let Some(why) = mark.filter(|w| by_value_mark(w)) else {
            return Ok(());
        };
        // Assumption `by-value-ref-keyindex-blob-calcfield` (corpus PR 2040): the two members it adds, for a copy that holds
        // the grant of `ref_source.rs`.
        let assumed = ref_source::served_member(&rec.borrow(), why, kind, method, blob_field);
        let runs = assumed
            || match kind {
                "RecordRef" => matches!(
                    method,
                    "Number"
                        | "Name"
                        | "Caption"
                        | "KeyCount"
                        | "FieldCount"
                        | "IsTemporary"
                        | "RecordId"
                        | "Field"
                        | "FieldIndex"
                        | "FieldExist"
                ),
                "FieldRef" => matches!(
                    method,
                    "Value" | "Number" | "Name" | "Caption" | "Type" | "Class" | "Length"
                ),
                _ => false,
            };
        if assumed {
            assumptions::assume(Assumption::ByValueRefKeyIndexBlobCalcField);
        }
        if runs {
            return Ok(());
        }
        unsupported(format!("{kind}.{method}() of a RecordRef that took {why}"))
    }

    /// Whether `method` runs on `rec` with its mark kept, by `record_op_inner`, when `rec` is marked [`BY_VALUE_VIEW`] or
    /// [`BY_VALUE_EVENT_READS`] (`false`: another mark, for `unpinned_buffer_op`). It runs when it reads neither the view
    /// nor the marks ([`reads_no_view`]). Under [`BY_VALUE_EVENT_READS`] every method runs: GetFilters and Count
    /// keep the mark (corpus:"BVV Subscriber"/HandleThing), another read of the view turns it into the assumption
    /// ([`serve_event_reads`]). Under [`BY_VALUE_VIEW`] it runs when it is `CalcFields` and no filter of
    /// the copy is on a FlowFilter field (in no filter group: BC hands the copy none of group 0), and when it is `Reset`,
    /// which gives the copy the view of a reset record: the mark goes when the copy holds no marks. Every other method
    /// refuses. The triggers and events a method runs see the mark.
    pub(crate) fn by_value_view_runs(&self, method: RecordOp, rec: &Rec) -> Result<bool, Signal> {
        let mark = rec.borrow().unpinned_buffer;
        if mark == Some(BY_VALUE_EVENT_READS) {
            if !reads_no_view(method) && !matches!(method, RecordOp::GetFilters | RecordOp::Count) {
                serve_event_reads(rec);
            }
            return Ok(true);
        }
        if mark != Some(BY_VALUE_VIEW) {
            return Ok(false);
        }
        let runs = reads_no_view(method)
            || method == RecordOp::Reset
            || (method == RecordOp::CalcFields && !self.holds_flow_filter_filter(rec));
        if !runs {
            return unsupported(format!("Record.{}(): {BY_VALUE_VIEW}", method.name()));
        }
        if method == RecordOp::Reset && rec.borrow().marks.is_empty() {
            rec.borrow_mut().unpinned_buffer = None;
        }
        Ok(true)
    }

    /// Whether a filter of `rec`, in any filter group, is on a FlowFilter field.
    fn holds_flow_filter_filter(&self, rec: &Rec) -> bool {
        let r = rec.borrow();
        let Some(schema) = self.engine.program.objects[r.table as usize].table.as_ref() else {
            return true;
        };
        r.filters
            .iter()
            .any(|f| schema.fields.get(f.field).is_none_or(|field| field.flow_filter))
    }
}

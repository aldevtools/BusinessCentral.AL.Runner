//! Members of a RecordRef that is not open and of a KeyRef never assigned, where
//! corpus:"LT UH Unopened RecordRef" (codeunit 66991) measures them (al-runner issues 7760,
//! 7764, 8084, 8001), and by the call that left it not open, where corpus:"LT UH RecordRef After Calls" (codeunit 66996),
//! corpus:"LT RUO Not Open Tests" (73481) and corpus:"LT RUO Closed KeyIndex Tests" (73484) measure them (issue 10647).
//! Every other shape keeps the answer of its owner in `refs.rs` (which refuses it).
//!
//! members of a RecordRef that is not open and of a KeyRef never assigned, and `RecordRef.GetTable`
//! of a Variant that holds no record, where the corpus measures them (corpus:"LT UH Unopened RecordRef",
//! UhUntouchedStreamsAfter.al); a RecordRef keeps what left it not open
//! (`after_open_attempt`, `close`); called from `refs.rs` (`ref_op`, `recordref_op`).
//! Entry points: `record_not_open`, `recordref_not_open_measured`, `after_open_attempt`,
//! `get_table_variant_not_record`, `keyref_unassigned_measured`.
//!
//! `Page.Run(Card, V)` with a Variant that holds a RecordRef that is not open, where corpus:"LT RUO Page Run Tests" (73482)
//! measures it: `page_run_of_unopened_ref`, called from `pages/pageops.rs`.

use crate::Session;
use crate::ir::{Arg, Expr, Place};
use crate::recordref_variant::IntoVariant;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::builtin_id::{BuiltinId, ids};
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::recordref_closed::{ClosedBy, not_open};
use al_builtins::value::{EmptiedRef, LibraryValue, RecordState, RtType, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// "The record is not open." (code RecordNotOpened), the error of a RecordRef that is not open.
pub(crate) fn record_not_open() -> Signal {
    Signal::Error(Box::new(AlError {
        message: "The record is not open.".into(),
        code: "RecordNotOpened".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// Whether the corpus measured `method` raising "The record is not open." on the RecordRef `lib`, which is not open: the state it
/// is in, the call form and the arguments. `id` is the overload the call site picked, `used` whether the result is used.
///
/// The states, by the probe that built them:
/// - `row`: corpus:"LT RUO Probe"/MakeState, asserted by corpus:"LT RUO Not Open Tests" (State_Fresh, State_OpenZero,
///   State_GetEmpty, State_GetMissing, State_Closed), its members in corpus:"LT RUO Probe"/TryMember.
/// - `after`: corpus:"LT UH RecordRef After Calls"/Try (AfterFailedOpen_Members, AfterMissedGet_Members, AfterOpenZero_Members,
///   AfterOpenClear_Members), and never opened in corpus:"LT UH Unopened RecordRef"/Try (`u_` steps).
/// - `closed`: never opened and closed in corpus:"LT UH Unopened RecordRef"/Try (`u_` and `c_` steps). A RecordRef an `Open` or a
///   `Get` left not open counts as closed there.
///
/// The probes used `Open(0)` with no other argument. Another form (`EmptiedRef::ZeroOpenedOtherForm`) runs only the members it
/// ran before that state had a name: those of `after`, and FieldCount.
fn measured_member(id: &str, method: &str, lib: &LibraryValue, args: &[Value], used: bool) -> bool {
    use LibraryValue::{ClosedRecordRef, EmptiedRef as Emptied, Empty};
    let row = probe_state(lib);
    let after = matches!(
        lib,
        Empty
            | Emptied(
                EmptiedRef::ZeroOpenedRecordRef | EmptiedRef::ZeroOpenedOtherForm | EmptiedRef::ClearedOpenRecordRef
            )
            | ClosedRecordRef(ClosedBy::OpenOfMissingTable | ClosedBy::GetOfMissingRow { .. })
    );
    let closed = matches!(lib, Empty | ClosedRecordRef(_));
    let other_zero = matches!(lib, Emptied(EmptiedRef::ZeroOpenedOtherForm));
    let none = args.is_empty();
    let one = matches!(args, [Value::Integer(1)]);
    match method {
        // An open RecordRef or a Record variable as the source. A statement.
        "CopyLinks" => closed && !used && copy_links_source_measured(id, args),
        "FindSet" | "WritePermission" => closed && used && none,
        // FieldCount is also pinned by corpus:"LT RfT Open"/Closed_Errors (`fieldcount`) and, after `Open(0)`,
        // corpus:"LT RfT Open"/Open_Zero_Members#'fieldcount'.
        "FieldCount" => (closed || row || other_zero) && used && none,
        "FindFirst" | "ReadPermission" => (closed || row) && used && none,
        "FindLast" | "GetFilters" | "Next" => after && used && none,
        // After `Close`, and after `Close` of one never opened with and without an `Open(0)` after it:
        // corpus:"LT RUO Closed KeyIndex Tests" (RecordRef_KeyIndex_AfterClose_AssertError_NotOpen, RecordRef_KeyIndex_AfterClose_Plain_EndsRun,
        // RecordRef_KeyIndex_CloseNeverOpened_AssertError_NotOpen, RecordRef_KeyIndex_CloseNeverOpened_OpenZero_AssertError_NotOpen).
        "KeyIndex" => {
            let by_close = matches!(
                lib,
                ClosedRecordRef(
                    ClosedBy::Close { .. } | ClosedBy::CloseOfNeverOpened | ClosedBy::CloseOfNeverOpenedThenOpenZero
                )
            );
            (after || by_close) && used && one
        }
        "SetRecFilter" => (after || row) && !used && none,
        "SetLoadFields" => (after || row) && !used && one,
        "Duplicate" | "MarkedOnly" | "Mark" | "HasFilter" => row && used && none,
        "ClearMarks" => row && !used && none,
        "AddLoadFields" => row && !used && one,
        // The getter, and the setter of group 2.
        "FilterGroup" => row && (used && none || !used && matches!(args, [Value::Integer(2)])),
        _ => false,
    }
}

/// Whether the RecordRef `lib` is in one of the five states corpus:"LT RUO Probe"/MakeState builds that are not open: `Fresh`,
/// `OpenZero`, `Closed`, `GetEmpty` and `GetMissing`.
fn probe_state(lib: &LibraryValue) -> bool {
    matches!(
        lib,
        LibraryValue::Empty
            | LibraryValue::EmptiedRef(EmptiedRef::ZeroOpenedRecordRef)
            | LibraryValue::ClosedRecordRef(
                ClosedBy::Close { .. } | ClosedBy::GetOfBlankRecordId | ClosedBy::GetOfMissingRow { .. }
            )
    )
}

/// The Conversion error of a RecordRef that is not open, held by a Variant, where a record is wanted.
pub(crate) fn not_open_into_record() -> Signal {
    crate::transactions::al_error_code(al_builtins::ops::RECORD_REF_NOT_OPEN, "Conversion")
}

/// The sources of `CopyLinks` the probe passed (corpus:"LT UH Unopened RecordRef"/Try): the Record variable `Rec` and the RecordRef `Src`
/// just opened (`Src.Open(66990)`), each not temporary, with no filter, standing on no row and with nothing written to its buffer
/// ([`fresh_source`]). `id` is the overload the call site picked: a Variant argument picks the Variant one (`#3`), which the probe
/// did not pass; a Record or RecordRef argument picks a typed one (`#1` Record, `#2` RecordRef).
fn copy_links_source_measured(id: &str, args: &[Value]) -> bool {
    if !matches!(id, "RecordRef.CopyLinks#1" | "RecordRef.CopyLinks#2") {
        return false;
    }
    match args {
        [Value::Record(r)] => fresh_source(&r.borrow()),
        [Value::Library(_, l)] => matches!(&*l.borrow(), LibraryValue::RecordRef(r) if fresh_source(&r.borrow())),
        _ => false,
    }
}

/// The state of the probe's sources: a declared Record and a RecordRef right after `Open`, in the session's company.
fn fresh_source(r: &RecordState) -> bool {
    !r.temporary
        && r.company.is_none()
        && r.filters.is_empty()
        && r.marks.is_empty()
        && r.position.is_none()
        && r.row_origin.is_none()
        && !r.touched
}

impl Session {
    /// `Some` with "The record is not open." when `method` (by the overload `id`) on the RecordRef `lib`, which is not open, is a
    /// measured cell ([`measured_member`]); `None` to go on to `refs.rs` `recordref_op`.
    pub(crate) fn recordref_not_open_measured(
        &self,
        id: &str,
        method: &str,
        lib: &LibraryValue,
        args: &[Value],
    ) -> Option<Signal> {
        measured_member(id, method, lib, args, self.ret_used).then(record_not_open)
    }

    /// `Some` with the error of the statement `RecordRef.GetTable(V)` when the Variant `V` holds no record and the shape is
    /// measured; `None` to go on. Pinned (corpus:"RRF GetTable Variant Kinds"): `V` holds nothing, on a RecordRef
    /// never opened (corpus:"RRF GetTable Variant Kinds"/GetTable_UnassignedVariant_AssertError, corpus:"RRF GetTable Variant Kinds"/GetTable_UnassignedVariant_TryFunction: never assigned, a copy, cleared, a parameter) and on one open on a table that is not temporary
    /// (corpus:"RRF GetTable Variant Kinds"/GetTable_UnassignedVariant_OnAnOpenRecordRef, it stays open), "NavVariant variable not initialized."; `V` holds the Integer 5 or the Text 'ALT Universal' on
    /// a RecordRef never opened (corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction), the Conversion error naming NavInteger or NavText; the Boolean true, the null Guid, the
    /// Date 01-02-2020 and the RecordId of table 60000 with key 1 while that row exists (corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction) on a RecordRef never opened (corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction),
    /// the Conversion error naming NavBoolean, NavGuid, NavDate or NavRecordId; the Text '' or 'abc' on a RecordRef
    /// never opened, the Conversion error naming NavText (corpus:"LT UH Unopened RecordRef"/GetTable_VariantEmptyText
    /// GetTable_VariantEmptyText, corpus:"LT UH Unopened RecordRef"/GetTable_VariantTextNonEmpty; steps corpus:"LT UH Unopened RecordRef"/Try `gt_empty`, corpus:"LT UH Unopened RecordRef"/Try `gt_text`). A RecordRef emptied by `Clear` or
    /// `Open(0)` is not one never opened: no probe measured GetTable there.
    pub(crate) fn get_table_variant_not_record(&self, lib: &LibraryValue, arg: Option<&Value>) -> Option<Signal> {
        if self.ret_used {
            return None;
        }
        let never_opened = matches!(lib, LibraryValue::Empty);
        let open_stored = matches!(lib, LibraryValue::RecordRef(r) if !r.borrow().temporary);
        let conversion = |from: &str| {
            crate::transactions::al_error_code(
                &format!(
                    "Unable to convert from Microsoft.Dynamics.Nav.Runtime.{from} to Microsoft.Dynamics.Nav.Runtime.INavRecordHandle."
                ),
                "Conversion",
            )
        };
        match arg? {
            Value::Null if never_opened || open_stored => Some(crate::recordref_variant::variant_not_initialized()),
            Value::Integer(5) if never_opened => Some(conversion("NavInteger")),
            Value::Text(t) if never_opened && t.as_str() == "ALT Universal" => Some(conversion("NavText")),
            Value::Text(t) if never_opened && (t.as_str() == "" || t.as_str() == "abc") => Some(conversion("NavText")),
            Value::Boolean(true) if never_opened => Some(conversion("NavBoolean")),
            Value::Guid(g) if never_opened && *g == [0; 16] => Some(conversion("NavGuid")),
            Value::Date(d, false) if never_opened && *d == al_builtins::format::day_from_civil(2020, 2, 1) => {
                Some(conversion("NavDate"))
            }
            Value::Library(_, l) if never_opened && self.probe_record_id(&l.borrow()) => {
                Some(conversion("NavRecordId"))
            }
            _ => None,
        }
    }
}

impl Session {
    /// The buffer GetTable copies from a Library value `src` (`name` its type) on the RecordRef `lib`: an open RecordRef's.
    /// A RecordRef that is not open, through a Variant, is a Conversion error (corpus:"LT AS RecRef GetTable Ref"/FromNotOpen
    /// FromNotOpen); a RecordId through a Variant is one for the measured value only (corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction).
    pub(crate) fn get_table_ref_source(
        &self,
        lib: &LibraryValue,
        name: &str,
        src: &LibraryValue,
        from_variant: bool,
        arg: Option<&Value>,
    ) -> Result<crate::records::Rec, Signal> {
        match src {
            LibraryValue::RecordRef(r) => Ok(r.clone()),
            l if not_open(l) && name.eq_ignore_ascii_case("RecordRef") && from_variant => Err(not_open_into_record()),
            _ => match self.get_table_variant_not_record(lib, arg).filter(|_| from_variant) {
                Some(e) => Err(e),
                None => unsupported("RecordRef.GetTable of a RecordRef that is not open"),
            },
        }
    }
}

impl Session {
    /// The RecordId corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction hands to GetTable: table 60000 ("ALT Universal") with the key 1, while the
    /// row it names exists (the probe inserts it, corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction).
    fn probe_record_id(&self, l: &LibraryValue) -> bool {
        let LibraryValue::RecordId {
            table,
            table_no: 60000,
            key,
            ..
        } = l
        else {
            return false;
        };
        let Some(t) = self.engine.tables.get(*table as usize).cloned().flatten() else {
            return false;
        };
        matches!(key.as_slice(), [Value::Integer(1)])
            && matches!(al_data::Store::get(&self.store, &self.cx, &t, key), Ok(Some(_)))
    }

    /// `Some` with "Microsoft.Dynamics.Nav.Runtime.NavKeyRef variable not initialized." (NotInitialized) for the members of a
    /// KeyRef nothing assigned that corpus:"LT UH Unopened RecordRef" measured, each with its result used: FieldCount and Active
    /// (corpus:"LT UH Unopened RecordRef"/Try `kr_fieldcount`, `kr_active`; tests corpus:"LT UH Unopened RecordRef"/KeyRef_FieldCount, corpus:"LT UH Unopened RecordRef"/KeyRef_Active), FieldIndex(1) (corpus:"LT UH Unopened RecordRef"/Try, test corpus:"LT UH Unopened RecordRef"/KeyRef_FieldIndex) and Record (corpus:"LT UH Unopened RecordRef"/Try,
    /// test corpus:"LT UH Unopened RecordRef"/KeyRef_Record); and on a KeyRef that held a key, after `Clear`, Active with its result used (UhUntouchedStreamsAfter.al:285-299
    /// `TryKeyRef`, test :418; FieldCount there is observed, not asserted, :419). `None` to go on.
    pub(crate) fn keyref_unassigned_measured(
        &self,
        method: &str,
        lib: &LibraryValue,
        args: &[Value],
    ) -> Option<Signal> {
        if !self.ret_used {
            return None;
        }
        let measured = match (lib, method) {
            (LibraryValue::Empty, "FieldCount" | "Active" | "Record") => args.is_empty(),
            (LibraryValue::Empty, "FieldIndex") => matches!(args, [Value::Integer(1)]),
            // Only on the cleared variable itself (`keyref_receiver_measured`); a copy by assignment holds another state
            // (`recordref_closed::keyref_assigned_copy`).
            (LibraryValue::EmptiedRef(EmptiedRef::ClearedAssignedKeyRef), "Active") => {
                args.is_empty() && self.keyref_receiver_local
            }
            _ => false,
        };
        if !measured {
            return None;
        }
        let e = crate::transactions::al_error_code(
            "Microsoft.Dynamics.Nav.Runtime.NavKeyRef variable not initialized.",
            "NotInitialized",
        );
        // The flag: corpus PR 2462, LTExRaiseSitesExcludeFlag.al `FieldRefUninit_AssertError` `keyref_fieldcount`.
        Some(if matches!((lib, method), (LibraryValue::Empty, "FieldCount")) {
            al_builtins::native::flag_same_text(e)
        } else {
            e
        })
    }
}

impl Session {
    /// Whether the receiver of a KeyRef method is the variable shape UhUntouchedStreamsAfter.al measured Active on after `Clear`: a declared
    /// local variable of a procedure of a codeunit (corpus:"LT UH RecordRef After Calls"/TryKeyRef `TryKeyRef`, `KR: KeyRef`), named as such
    /// (`blob_transfer::measured_local`). A parameter, a global, an array element and a returned value are not.
    pub(crate) fn keyref_receiver_measured(&self, receiver: Option<&Arg>, f: &crate::Frame) -> bool {
        let slot = match receiver {
            Some(Arg::Ref(Place::Local(l)) | Arg::Value(Expr::Load(Place::Local(l)))) => *l,
            _ => return false,
        };
        let object = &self.engine.program.objects[f.object];
        crate::blob_transfer::measured_local(object.kind, &object.routines[f.routine], slot)
    }
}

/// Whether a call of builtin `id` is a static `Page.Run` whose record is written as a local variable, a parameter or a global of
/// type Variant (`args` as written, `ty` the declared type of such a place). For [`Session::page_run_of_unopened_ref`]: the value
/// does not show it, because a RecordRef passed directly, which BC's compiler rejects and the checker lets through in some forms
/// (al-sema `check/recordref_record_arg.rs`), arrives as the same value.
pub(crate) fn page_run_names_variant<'t>(
    id: BuiltinId,
    args: &[Arg],
    ty: impl Fn(&Place) -> Option<&'t RtType>,
) -> bool {
    matches!(
        id,
        ids::PAGE_RUN_2 | ids::PAGE_RUN_3 | ids::PAGE_RUN_4 | ids::PAGE_RUN_5
    ) && matches!(args.get(1), Some(Arg::Ref(p) | Arg::Value(Expr::Load(p))) if matches!(ty(p), Some(RtType::Variant)))
}

/// `Page.Run(Card, V)` with a Variant `V` that holds a RecordRef that is not open.
impl Session {
    /// Whether the static `Page.Run` of page `id` with `argc` arguments, whose record is the RecordRef `lib`, raises
    /// [`not_open_into_record`] before a page opens. Pinned by corpus:"LT RUO Page Run Tests"/Card_NeverOpened,
    /// corpus:"LT RUO Page Run Tests"/Card_AfterOpenZero, corpus:"LT RUO Page Run Tests"/Card_Closed,
    /// corpus:"LT RUO Page Run Tests"/Card_AfterGetEmpty and corpus:"LT RUO Page Run Tests"/Card_AfterGetMissing (BC 27.5, 28.5
    /// and 29.0). Served as they run it, and refused otherwise:
    /// - `Page.Run(Id, V)` with no field number, `V` declared as a Variant (`from_variant`, [`page_run_names_variant`]),
    /// - a RecordRef in one of the five states ([`probe_state`]),
    /// - in a test method not under `TransactionModel::None`, with no handler function and no pending `TestPage.Trap`; install code has no test method,
    /// - page `id` declares `PageType = Card` and a SourceTable, neither the page nor the table temporary.
    ///
    /// ASSUMED page-run-unopened-ref-into-variant: a RecordRef that came into the Variant another way than `V := R`, one that is a
    /// copy of the RecordRef that came to be not open, and one closed on, or not found in, another table than the page's (the
    /// cells above take the page's own). Refused: one bound to a `var`
    /// Variant parameter ([`IntoVariant::BoundToVar`]).
    pub(crate) fn page_run_of_unopened_ref(
        &self,
        id: i32,
        argc: usize,
        from_variant: bool,
        lib: &Rc<RefCell<LibraryValue>>,
    ) -> bool {
        let state = &*lib.borrow();
        let served = from_variant
            && argc == 2
            && probe_state(state)
            && !self.variant_refs.came_by(lib, IntoVariant::BoundToVar)
            && self.in_test_without_handlers()
            && self.tx_model != crate::TxModel::None
            && self.pages.traps.is_empty()
            && self.is_card_on_a_stored_table(id);
        if served
            && (self.variant_refs.came_by(lib, IntoVariant::Copied)
                || matches!(state, LibraryValue::ClosedRecordRef(ClosedBy::Close { table } | ClosedBy::GetOfMissingRow { table }) if !self.is_source_table(id, *table)))
        {
            assume(Assumption::PageRunUnopenedRefIntoVariant);
        }
        served
    }

    /// The object index of the compiled page `id`.
    fn page_index(&self, id: i32) -> Option<usize> {
        let is_page = |o: &al_ir::ObjectHead| o.is_kind(al_ir::ObjKind::Page) && o.id == u32::try_from(id).ok();
        self.engine.program.objects.heads().iter().position(is_page)
    }

    /// Whether the table of object index `table` is the SourceTable of page `id`.
    fn is_source_table(&self, id: i32, table: u32) -> bool {
        let heads = self.engine.program.objects.heads();
        self.page_index(id).is_some_and(|p| heads[p].rec_table == Some(table))
    }

    /// Whether `id` is a compiled page that declares `PageType = Card`, no `SourceTableTemporary` and a SourceTable of no
    /// special `TableType`.
    fn is_card_on_a_stored_table(&self, id: i32) -> bool {
        let heads = self.engine.program.objects.heads();
        let Some(page) = self.page_index(id) else {
            return false;
        };
        let facts = &self.engine.object_facts;
        facts[page].page_type == Some(al_ir::PageType::Card)
            && self.object_property(page, "SourceTableTemporary").is_none()
            && (heads[page].rec_table).is_some_and(|t| facts[t as usize].table_type.is_none())
    }
}

/// Whether `method` on the RecordRef `lib` is an `Open` or a `Get` on a RecordRef that is not open ([`after_open_attempt`]).
pub(crate) fn open_attempt_on_unopened_ref(method: &str, lib: &LibraryValue) -> bool {
    matches!(method, "Open" | "Get") && not_open(lib)
}

/// After an `Open` or a `Get` (`method`, with `args`, answering `r`) on a RecordRef that was not open: when it still is not, what
/// left it so. A RecordRef never opened counts as closed after an `Open` that raised or a `Get` that did not find its row, and
/// is `EmptiedRef::ZeroOpenedRecordRef` after an `Open(0)` that raised nothing (corpus:"LT RfT Open"/Open_Zero_Members), or
/// `EmptiedRef::ZeroOpenedOtherForm` after another form of it. A state no
/// probe built is `ClosedBy::Other` (from a closed one) or `EmptiedRef::OtherRecordRef` (from an emptied one).
pub(crate) fn after_open_attempt(
    method: &str,
    lib: &std::cell::RefCell<LibraryValue>,
    args: &[Value],
    r: &Result<Value, Signal>,
) {
    let zero_opened = method == "Open" && r.is_ok();
    let measured_form = matches!(args, [Value::Integer(0)]);
    let next = match &*lib.borrow() {
        LibraryValue::Empty if zero_opened => LibraryValue::EmptiedRef(if measured_form {
            EmptiedRef::ZeroOpenedRecordRef
        } else {
            EmptiedRef::ZeroOpenedOtherForm
        }),
        LibraryValue::Empty => LibraryValue::ClosedRecordRef(attempt_on_new_ref(method, args, r)),
        LibraryValue::ClosedRecordRef(ClosedBy::CloseOfNeverOpened) if zero_opened && measured_form => {
            LibraryValue::ClosedRecordRef(ClosedBy::CloseOfNeverOpenedThenOpenZero)
        }
        LibraryValue::ClosedRecordRef(_) => LibraryValue::ClosedRecordRef(ClosedBy::Other),
        LibraryValue::EmptiedRef(_) => LibraryValue::EmptiedRef(EmptiedRef::OtherRecordRef),
        _ => return,
    };
    *lib.borrow_mut() = next;
}

/// The state an `Open` that raised or a `Get` that found no row leaves a RecordRef never opened in: `Open(99999999)` in a
/// TryFunction (corpus:"LT UH RecordRef After Calls"/TryOpen), `Get` of a blank RecordId and of one whose row does not exist, each
/// with its result used (corpus:"LT RUO Probe"/MakeState).
fn attempt_on_new_ref(method: &str, args: &[Value], r: &Result<Value, Signal>) -> ClosedBy {
    match (method, args, r) {
        ("Open", [Value::Integer(_)], Err(Signal::Error(e))) if e.code == "AL:MetadataNotFound" => {
            ClosedBy::OpenOfMissingTable
        }
        ("Get", [Value::Library(_, id)], Ok(Value::Boolean(false))) => match &*id.borrow() {
            LibraryValue::Empty => ClosedBy::GetOfBlankRecordId,
            LibraryValue::RecordId { table, .. } => ClosedBy::GetOfMissingRow { table: *table },
            _ => ClosedBy::Other,
        },
        _ => ClosedBy::Other,
    }
}

/// `RecordRef.Close`: the ref is not open, and [`ClosedBy`] says what it was before. The probe closed one that `Open(table)`
/// opened (corpus:"LT RUO Probe"/MakeState `Closed`); one that was temporary or named a company is `ClosedBy::Other`.
pub(crate) fn close(lib: &std::cell::RefCell<LibraryValue>) {
    let by = match &*lib.borrow() {
        LibraryValue::RecordRef(r) if !r.borrow().temporary && r.borrow().company.is_none() => ClosedBy::Close {
            table: r.borrow().table,
        },
        LibraryValue::Empty => ClosedBy::CloseOfNeverOpened,
        _ => ClosedBy::Other,
    };
    *lib.borrow_mut() = LibraryValue::ClosedRecordRef(by);
}

impl Session {
    /// `Get(RecordId)` on a RecordRef not open: opens the table, asks `Get`, and a miss (or an open that fails) leaves the ref as
    /// it was, not open ([`after_open_attempt`] then notes what left it so).
    pub(crate) fn get_on_unopened_ref(
        &mut self,
        lib: &std::rc::Rc<std::cell::RefCell<LibraryValue>>,
        table_no: u32,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let before = std::mem::take(&mut *lib.borrow_mut());
        if let Err(e) = self.rr_open(lib, &[Value::Integer(table_no as i32)]) {
            *lib.borrow_mut() = before;
            return Err(e);
        }
        let found = self.recordref_op("Get", lib, args);
        if !matches!(found, Ok(Value::Boolean(true))) {
            *lib.borrow_mut() = before;
        }
        found
    }
}

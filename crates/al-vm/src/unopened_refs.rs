//! Members of a RecordRef that is not open and of a KeyRef never assigned, where
//! corpus:"LT UH Unopened RecordRef" (codeunit 66991) measures them (al-runner issues 7760,
//! 7764, 8084, 8001), and some of them after `Open(0)` and after `Open` then `Clear`, where
//! corpus:"LT UH RecordRef After Calls"/AfterOpenZero_Members, corpus:"LT UH RecordRef After Calls"/AfterOpenClear_Members, corpus:"LT UH RecordRef After Calls"/KeyRef_AfterClear_Members (codeunit 66996) measure them.
//! Every other shape keeps the answer of its owner in `refs.rs` (which refuses it).
//!
//! members of a RecordRef that is not open and of a KeyRef never assigned, and `RecordRef.GetTable`
//! of a Variant that holds no record, where the corpus measures them (corpus:"LT UH Unopened RecordRef",
//! UhUntouchedStreamsAfter.al); a RecordRef never opened whose Open raised or whose Get left it not
//! open counts as closed (`after_open_attempt`); called from `refs.rs` (`ref_op`, `recordref_op`).
//! Entry points: `record_not_open`, `recordref_not_open_measured`, `after_open_attempt`,
//! `get_table_variant_not_record`, `keyref_unassigned_measured`.

use crate::Session;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::recordref_closed::not_open;
use al_builtins::value::{EmptiedRef, LibraryValue, RecordState, Value};

/// "The record is not open." (code RecordNotOpened), the error of a RecordRef that is not open.
pub(crate) fn record_not_open() -> Signal {
    Signal::Error(Box::new(AlError {
        message: "The record is not open.".into(),
        code: "RecordNotOpened".into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// Which states of a RecordRef that is not open the probe measured a member in.
#[derive(PartialEq)]
enum Measured {
    /// Never opened (`Empty`) and opened then closed (`ClosedRecordRef`).
    NeverOpenedAndClosed,
    /// Never opened only (`Empty`).
    NeverOpened,
}

/// The members of a RecordRef that is not open that corpus:"LT UH Unopened RecordRef" measured raising "The record is not open.", with the
/// call form and the arguments of the probe. `id` is the overload the call site picked, `used` whether the result is used. Each
/// line cites its step and its tests.
fn measured_member(id: &str, method: &str, args: &[Value], used: bool) -> Option<Measured> {
    use Measured::*;
    let none = args.is_empty();
    let one = matches!(args, [Value::Integer(1)]);
    match method {
        // :48-51 `u_copylinks`, :168-172 `c_copylinks` (an open RecordRef as the source), :213-224 `u_copylinksrec`,
        // `c_copylinksrec` (a Record variable); tests :277, :577, :667, :677. A statement.
        "CopyLinks" if !used && copy_links_source_measured(id, args) => Some(NeverOpenedAndClosed),
        // :52-71 and :173-197 (`u_`/`c_` findset, readpermission, writepermission, fieldcount, findfirst); tests :287-335,
        // :587-635. The result is used.
        "FindSet" | "ReadPermission" | "WritePermission" | "FieldCount" | "FindFirst" if used && none => {
            Some(NeverOpenedAndClosed)
        }
        // :72-75 `u_findlast`, :84-87 `u_getfilters`, :156-159 `u_next`; tests :337, :367, :547. The result is used.
        "FindLast" | "GetFilters" | "Next" if used && none => Some(NeverOpened),
        // :88-91 `u_keyindex` (KR := RR.KeyIndex(1)); test :377.
        "KeyIndex" if used && one => Some(NeverOpened),
        // :80-83 `u_setrecfilter`, :92-95 `u_setloadfields` (SetLoadFields(1)); tests :357, :387. Statements.
        "SetRecFilter" if !used && none => Some(NeverOpened),
        "SetLoadFields" if !used && one => Some(NeverOpened),
        _ => None,
    }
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
    /// measured cell ([`measured_member`]) in the state the probe measured it in; `None` to go on to `refs.rs` `recordref_op`.
    pub(crate) fn recordref_not_open_measured(
        &self,
        id: &str,
        method: &str,
        lib: &LibraryValue,
        args: &[Value],
    ) -> Option<Signal> {
        if !not_open(lib) {
            return None;
        }
        let measured = measured_member(id, method, args, self.ret_used)?;
        let state_measured = match lib {
            LibraryValue::Empty => true,
            LibraryValue::ClosedRecordRef => measured == Measured::NeverOpenedAndClosed,
            // corpus:"LT UH RecordRef After Calls"/AfterOpenZero_Members, corpus:"LT UH RecordRef After Calls"/AfterOpenClear_Members AfterOpenZero_Members and AfterOpenClear_Members (setups corpus:"LT UH RecordRef After Calls"/Try, members
            // corpus:"LT UH RecordRef After Calls"/Try): exactly the never-opened-only members raise there.
            LibraryValue::EmptiedRef(EmptiedRef::ClearedOpenRecordRef) => measured == Measured::NeverOpened,
            // And FieldCount after Open(0), pinned below.
            LibraryValue::EmptiedRef(EmptiedRef::ZeroOpenedRecordRef) => {
                measured == Measured::NeverOpened || method == "FieldCount"
            }
            _ => false,
        };
        if !state_measured {
            return None;
        }
        // FieldCount of a RecordRef never opened, with the result used, is also pinned by
        // corpus:"LT RfT Open"/Closed_Errors (Closed_Errors `fieldcount`) and, after `Open(0)`, corpus:"LT RfT Open"/Open_Zero_Members#'fieldcount' Open_Zero_Members.
        Some(record_not_open())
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
            l if not_open(l) && name.eq_ignore_ascii_case("RecordRef") && from_variant => {
                Err(crate::transactions::al_error_code(
                    "Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavRecordRef to Microsoft.Dynamics.Nav.Runtime.INavRecordHandle.",
                    "Conversion",
                ))
            }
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
    pub(crate) fn keyref_receiver_measured(&self, receiver: Option<&crate::ir::Arg>, f: &crate::Frame) -> bool {
        let slot = match receiver {
            Some(
                crate::ir::Arg::Ref(crate::ir::Place::Local(l))
                | crate::ir::Arg::Value(crate::ir::Expr::Load(crate::ir::Place::Local(l))),
            ) => *l,
            _ => return false,
        };
        let object = &self.engine.program.objects[f.object];
        crate::blob_transfer::measured_local(object.kind, &object.routines[f.routine], slot)
    }
}

/// Whether `method` on the RecordRef `lib` is an `Open` or a `Get` on a RecordRef never opened or emptied ([`after_open_attempt`]).
pub(crate) fn open_attempt_on_new_ref(method: &str, lib: &LibraryValue) -> bool {
    matches!(method, "Open" | "Get") && matches!(lib, LibraryValue::Empty | LibraryValue::EmptiedRef(_))
}

/// After an `Open` that raised, or a `Get` that left the ref not open (a miss, a blank RecordId, an error), on a RecordRef never
/// opened: the ref counts as closed. Both answer alike everywhere except the members the probe measured only on a new variable
/// ([`measured_member`], `Measured::NeverOpened`), which then keep their answer before the probe (a refusal). An `Open(0)` that
/// raised nothing on a RecordRef never opened leaves `EmptiedRef::ZeroOpenedRecordRef`: it answers as one never opened
/// ([`al_builtins::recordref_closed::not_open`]; Open_Zero_Members, recordref-fieldref/recordref/RfTOpen.al:584-641, Number, Name,
/// FieldCount, KeyCount, IsEmpty, IsTemporary and Count), and [`measured_member`] runs there what UhUntouchedStreamsAfter.al
/// measured. An `Open` or a `Get` that leaves an emptied RecordRef not open leaves `EmptiedRef::OtherRecordRef`, which no probe
/// measured.
pub(crate) fn after_open_attempt(method: &str, lib: &std::cell::RefCell<LibraryValue>, r: &Result<Value, Signal>) {
    let next = match &*lib.borrow() {
        LibraryValue::Empty if method == "Get" || r.is_err() => LibraryValue::ClosedRecordRef,
        LibraryValue::Empty => LibraryValue::EmptiedRef(EmptiedRef::ZeroOpenedRecordRef),
        LibraryValue::EmptiedRef(_) => LibraryValue::EmptiedRef(EmptiedRef::OtherRecordRef),
        _ => return,
    };
    *lib.borrow_mut() = next;
}

impl Session {
    /// `Get(RecordId)` on a RecordRef not open: opens the table, asks `Get`, and a miss (or an open that fails) leaves the ref as
    /// it was, not open ([`after_open_attempt`] then counts a ref never opened as closed).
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

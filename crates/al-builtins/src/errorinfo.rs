//! `ErrorInfo`: a property bag describing an error (corpus:"Test ErrorInfo Type",
//! corpus:"Test ErrorInfo ErrorType"). Raising one (`Error(ErrorInfo)`), collecting errors and the
//! callback of an action are not here: they need the error pipeline.
//!
//! ErrorInfo: the property bag, Error(ErrorInfo), collected errors. Entry points: `raise`, `copy_of`,
//! `native_for`.

use crate::describe::Describe;
use crate::native::{CodeunitShape, Ctx, NativeFn, ProcedureLookup, Signal, unsupported};
use crate::signature::Signature;
use crate::value::{CollectedInternal, ErrorInfoBuilt, ErrorInfoState, LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

type Out = Result<Value, Signal>;

/// An entry of `CALLSTACKS`: the cell of an `ErrorInfo` value and its `Callstack`.
type CallstackEntry = (std::rc::Weak<RefCell<LibraryValue>>, Rc<str>);

thread_local! {
    /// The `Callstack` of a collected error, by the cell of the `ErrorInfo` value that carries it (`set_callstack_of`; `copy_of`
    /// hands it on to the copy). A side table: the state struct of an `ErrorInfo` has no field for it. A `Weak` keeps its cell's
    /// address from being reused while the entry lives; dead entries go at the next insert.
    static CALLSTACKS: RefCell<Vec<CallstackEntry>> = const { RefCell::new(Vec::new()) };
}

/// The `Callstack` an `ErrorInfo` cell carries on this thread (`set_callstack_of`); `None`: none (an error not collected).
pub fn callstack_of(cell: &Rc<RefCell<LibraryValue>>) -> Option<Rc<str>> {
    CALLSTACKS.with_borrow(|t| {
        t.iter()
            .find(|(w, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(cell)))
            .map(|(_, s)| s.clone())
    })
}

fn put_callstack(cell: &Rc<RefCell<LibraryValue>>, stack: Rc<str>) {
    CALLSTACKS.with_borrow_mut(|t| {
        t.retain(|(w, _)| w.strong_count() > 0);
        t.retain(|(w, _)| !std::ptr::eq(w.as_ptr(), Rc::as_ptr(cell)));
        t.push((Rc::downgrade(cell), stack));
    });
}

/// Sets what `Callstack` of an `ErrorInfo` value reads (a collected error: the frames of its `Error` call).
pub fn set_callstack_of(v: &Value, stack: &str) {
    if let Value::Library(_, cell) = v {
        put_callstack(cell, stack.into());
    }
}

/// `Callstack`: empty until the error is raised (corpus:"PA Misc Contracts"/ErrorInfo_Callstack_IsAvailable); a
/// collected error has the frames of its `Error` call, a CR LF after each, and on BC 27.5 the runner's frames after them
/// (corpus:"LT AG Callstack Full Text"; al-vm `collected_call_stack`). A frame whose format is not pinned stands as
/// the untracked mark, so no text function reads past it.
fn callstack(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let cell = match &r {
        Some(Value::Library(_, cell)) => Some(cell.clone()),
        _ => None,
    };
    with_state(r, |_| ())?;
    let stack = cell.and_then(|c| callstack_of(&c));
    Ok(Value::Text(stack.as_deref().unwrap_or_default().to_string().into()))
}

fn option(type_name: &str, ordinal: i32) -> Value {
    let members: std::sync::Arc<[String]> = crate::sysenum::option_members(type_name)
        .expect("a system option")
        .into();
    Value::Option(ordinal, members)
}

fn with_state<R>(r: Option<&mut Value>, f: impl FnOnce(&mut ErrorInfoState) -> R) -> Result<R, Signal> {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("ErrorInfo method without a receiver");
    };
    let mut held = cell.borrow_mut();
    // A declared but never created ErrorInfo takes a property and gives it back
    // (corpus:"Probe Http FileUpload FE"/FieldError_WithErrorInfoAndWithText sets
    // `Message` on one and raises it). It is not collectible (corpus:"PA Misc Contracts":
    // ErrorInfo_UnsetAndOrdinals).
    if matches!(&*held, LibraryValue::Empty) {
        *held = LibraryValue::ErrorInfo(fresh(String::new(), false));
    }
    match &mut *held {
        LibraryValue::ErrorInfo(s) => Ok(f(s)),
        other => unsupported(format!(
            "ErrorInfo method on an ErrorInfo nobody created ({})",
            other.describe()
        )),
    }
}

/// A write to the ErrorInfo of a property corpus PR 2462 did not set before `FieldError` (`ErrorInfoBuilt`).
fn set(r: Option<&mut Value>, f: impl FnOnce(&mut ErrorInfoState)) -> Out {
    with_state(r, |s| {
        f(s);
        s.built = ErrorInfoBuilt::Other;
    })
    .map(|()| Value::Null)
}

/// A write to the ErrorInfo of Message, Title, DetailedMessage, DataClassification or ErrorType.
fn set_measured(r: Option<&mut Value>, f: impl FnOnce(&mut ErrorInfoState)) -> Out {
    with_state(r, |s| {
        f(s);
        if s.built != ErrorInfoBuilt::Other {
            s.built = ErrorInfoBuilt::Measured;
        }
    })
    .map(|()| Value::Null)
}

fn text(a: &[Value], i: usize) -> Result<String, Signal> {
    match a.get(i).and_then(crate::native::text_of) {
        Some(t) => Ok(t.to_string()),
        None => unsupported(format!("a text argument, got {}", a.get(i).describe())),
    }
}

/// A text that is only stored (a message, a title): a call stack text is carried (`text_of_carrying_call_stack`).
fn text_stored(a: &[Value], i: usize) -> Result<String, Signal> {
    match a.get(i).and_then(crate::native::text_of_carrying_call_stack) {
        Some(t) => Ok(t.to_string()),
        None => unsupported(format!("a text argument, got {}", a.get(i).describe())),
    }
}

fn int(a: &[Value], i: usize) -> Result<i32, Signal> {
    match a.get(i) {
        Some(Value::Integer(n)) => Ok(*n),
        other => unsupported(format!("an Integer argument, got {}", other.describe())),
    }
}

fn option_arg(a: &[Value], i: usize) -> Result<i32, Signal> {
    match a.get(i) {
        Some(Value::Option(o, _)) => Ok(*o),
        other => unsupported(format!("an option argument, got {}", other.describe())),
    }
}

fn fresh(message: String, collectible: bool) -> ErrorInfoState {
    ErrorInfoState {
        message,
        title: String::new(),
        detailed_message: String::new(),
        control_name: String::new(),
        // Verbosity::Error and DataClassification::CustomerContent (the file header of corpus:"Test ErrorInfo Type").
        verbosity: 1,
        data_classification: 0,
        error_type: None,
        collectible,
        table_id: 0,
        record_id: None,
        system_id: None,
        field_no: 0,
        page_no: 0,
        custom_dimensions: None,
        actions: 0,
        built: ErrorInfoBuilt::Measured,
        collected_field_error: None,
        collected_internal: None,
    }
}

fn wrap(s: ErrorInfoState) -> Value {
    Value::Library("ErrorInfo".into(), Rc::new(RefCell::new(LibraryValue::ErrorInfo(s))))
}

/// `ErrorInfo.Create()` is collectible; `Create(Message[, Collectible, ...])` is not unless asked
/// (the file header of corpus:"Test ErrorInfo Type", corpus:"Test ErrorInfo Type"/Create_WithMessage_SetsMessageAndLeavesOtherDefaults, corpus:"Test ErrorInfo Type"/TextAccessors_RoundTrip_AndAreMutuallyIndependent).
fn create(ctx: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        let mut s = fresh(String::new(), true);
        s.built = ErrorInfoBuilt::CreateNoMessage;
        return Ok(wrap(s));
    }
    let collectible = match a.get(1) {
        None => false,
        Some(Value::Boolean(b)) => *b,
        Some(other) => return unsupported(format!("ErrorInfo.Create with Collectible {}", other.describe())),
    };
    let mut s = fresh(text_stored(a, 0)?, collectible);
    if let Some(rec @ Value::Record(_)) = a.get_mut(2) {
        let id = ctx.record(crate::record_op::RecordOp::RecordId, Some(rec), &mut [])?;
        if let Value::Library(_, l) = &id {
            if let LibraryValue::RecordId { table_no, .. } = &*l.borrow() {
                s.table_id = *table_no as i32;
            }
        }
        s.record_id = Some(id);
        // The SystemId is the record's (corpus:"BC ErrorInfo SystemId"/SystemId_From_Create_With_Record), which is not read here:
        // a read of it is refused.
        s.system_id = Some(Value::Unknown(std::sync::Arc::from(
            "the SystemId of an ErrorInfo created with a record (the record's SystemId is not carried over yet)",
        )));
    } else if a.get(2).is_some() {
        return unsupported("ErrorInfo.Create with a record argument that is not a record");
    }
    if a.len() > 3 {
        s.field_no = int(a, 3)?;
    }
    if a.len() > 4 {
        s.built = ErrorInfoBuilt::Other;
        s.page_no = int(a, 4)?;
    }
    if a.len() > 5 {
        s.control_name = text(a, 5)?;
    }
    if a.len() > 6 {
        s.verbosity = option_arg(a, 6)?;
    }
    if a.len() > 7 {
        s.data_classification = option_arg(a, 7)?;
    }
    if a.len() > 8 {
        return unsupported("ErrorInfo.Create with custom dimensions (not pinned)");
    }
    Ok(wrap(s))
}

/// `ErrorInfo.Create('literal' [, Collectible])`, the message a string literal (the lowering picks this id). It creates what
/// `Create` creates and records that it was built from a literal alone, or from a literal and Collectible true.
pub(crate) fn create_literal(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let literal_only = matches!(a.get(1), None | Some(Value::Boolean(true)));
    let v = create(ctx, r, a)?;
    if let Value::Library(_, cell) = &v
        && literal_only
    {
        if let LibraryValue::ErrorInfo(s) = &mut *cell.borrow_mut() {
            s.built = ErrorInfoBuilt::CreateLiteral;
        }
    }
    Ok(v)
}

macro_rules! text_prop {
    ($name:ident, $field:ident, $set:ident) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return with_state(r, |s| Value::Text(s.$field.clone().into()));
            }
            let t = text_stored(a, 0)?;
            $set(r, |s| s.$field = t)
        }
    };
}
text_prop!(message_set_or_read, message, set_measured);
text_prop!(title, title, set_measured);
text_prop!(detailed_message, detailed_message, set_measured);
text_prop!(control_name, control_name, set);

/// `Message`. A read of a Message that a measured collection gave runs through assumption `errorinfo-internal-text` wherever
/// it happens, also in a later test that kept the ErrorInfo (`collect_measured`).
fn message_text(c: &mut dyn Ctx, mut r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        let measured = with_state(r.as_deref_mut(), |s| {
            s.collected_internal.as_ref().is_some_and(|m| m.message == s.message)
        })?;
        assume_measured(measured);
    }
    message_set_or_read(c, r, a)
}

macro_rules! int_prop {
    ($name:ident, $field:ident) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return with_state(r, |s| Value::Integer(s.$field));
            }
            let n = int(a, 0)?;
            set(r, |s| s.$field = n)
        }
    };
}
int_prop!(field_no, field_no);
int_prop!(page_no, page_no);
int_prop!(table_id, table_id);

macro_rules! option_prop {
    ($name:ident, $field:ident, $ty:literal, $set:ident) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return with_state(r, |s| option($ty, s.$field));
            }
            let o = option_arg(a, 0)?;
            $set(r, |s| s.$field = o)
        }
    };
}
option_prop!(verbosity, verbosity, "Verbosity", set);
option_prop!(
    data_classification,
    data_classification,
    "DataClassification",
    set_measured
);

fn collectible(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_state(r, |s| Value::Boolean(s.collectible));
    }
    let Some(Value::Boolean(b)) = a.first() else {
        return unsupported(format!("Collectible with {}", a.first().describe()));
    };
    let b = *b;
    set(r, |s| s.collectible = b)
}

/// Both members round-trip (corpus:"Test ErrorInfo ErrorType"); the default is Client
/// (corpus:"Probe Property Assign Forms"/ErrorInfo_EnumProperties_AssignThenReadBothForms, BC 27.5).
fn error_type(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return with_state(r, |s| option("ErrorType", s.error_type.unwrap_or(0)));
    }
    let o = option_arg(a, 0)?;
    set_measured(r, |s| s.error_type = Some(o))
}

/// `Err.RecordId := Rid` reads back and leaves the TableId as it was (corpus:"Probe Property Assign Forms"/ErrorInfo_RecordId_AssignAndDefault).
fn record_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if let Some(id) = a.first() {
        let id = id.clone();
        return set(r, |s| s.record_id = Some(id));
    }
    Ok(with_state(r, |s| s.record_id.clone())?.unwrap_or_else(|| Value::Library("RecordId".into(), Rc::default())))
}

/// `Err.SystemId := G` reads back, a null Guid reads as null, and a fresh ErrorInfo holds a null Guid
/// (corpus:"LT EnT ErrorInfo Props"/Create_Defaults, corpus:"LT EnT ErrorInfo Props"/Create_FullOverload, corpus:"LT EnT ErrorInfo Props"/Properties_RecordId_SystemId).
fn system_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if let Some(g) = a.first() {
        let g = match g {
            Value::Guid(_) => g.clone(),
            other => return unsupported(format!("SystemId with {}", other.describe())),
        };
        return set(r, |s| s.system_id = Some(g));
    }
    Ok(with_state(r, |s| s.system_id.clone())?.unwrap_or(Value::Guid([0; 16])))
}

/// A fresh ErrorInfo carries no custom dimensions (corpus:"Test ErrorInfo Type"/CustomDimensions_FreshIsEmpty_AndRoundTripsAssignedEntries). An assigned
/// dictionary is held, not copied: an entry added to it later shows through `CustomDimensions()`
/// (corpus:"Probe Property Assign Forms"/ErrorInfo_CustomDimensions_Assign, BC 27.5). So is the empty one a read gives: `CustomDimensions.Add` on a
/// fresh ErrorInfo keeps the entry (corpus:"LT SyT Error Forms"/ErrorInfo_Properties `customdims after add`,
/// corpus:"LT PnB ErrorInfo"/RoRaiseFull, corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_And_Client, corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_NotCleared_ScopeExit `dims=1:Dim1=Val1`).
fn custom_dimensions(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        // The dictionary is handed out by reference: a later `Add` on it is a write to the ErrorInfo.
        return with_state(r, |s| {
            s.built = ErrorInfoBuilt::Other;
            s.custom_dimensions
                .get_or_insert_with(|| Value::Dictionary(Rc::new(RefCell::new(Vec::new()))))
                .clone()
        });
    }
    let Some(d @ Value::Dictionary(_)) = a.first() else {
        return unsupported(format!("CustomDimensions with {}", a.first().describe()));
    };
    let held = d.clone();
    set(r, |s| s.custom_dimensions = Some(held))
}

/// Actions are stored for the client; there is none in a test, so they only have to bind and not
/// disturb the object (corpus:"Test ErrorInfo Type"/AddAction_WithRealTarget_NoThrow_AndLeavesStateIntact, corpus:"Test ErrorInfo Type"/AddNavigationAction_NoThrow_AndLeavesStateIntact).
fn add_action(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    text(a, 0)?;
    let codeunit = int(a, 1)?;
    let method = text(a, 2)?;
    if method.eq_ignore_ascii_case("Run") {
        add_run_action(c, codeunit, &method)?;
    } else {
        add_named_action(c, codeunit, &method, a.len())?;
    }
    set(r, |s| s.actions += 1)
}

/// The method names of the classes BC generates for a codeunit that AddAction refuses, each with the type its error names
/// (assumption `errorinfo-add-action-run`, corpus PR 1601 EnTErrorInfoRunAction.al RunCell_DotNetToString,
/// RunCell_PlatformMemberNames_1, RunCell_PlatformMemberNames_2).
const REFUSED_MEMBERS: [(&str, &str); 5] = [
    ("ToString", "Microsoft.Dynamics.Nav.Runtime.NavSession"),
    ("RunAsync", "Microsoft.Dynamics.Nav.Types.DataError"),
    ("CreateHandle", "Microsoft.Dynamics.Nav.Runtime.ITreeObject"),
    ("CompareTo", "Microsoft.Dynamics.Nav.Runtime.NavValue"),
    ("StoreToBytes", "System.IO.BinaryWriter"),
];

/// Names the codeunit does not declare that AddAction takes (assumption `errorinfo-add-action-run`, corpus PR 1601
/// EnTErrorInfoRunAction.al RunAction_OnRunName, RunCell_TrailingSpace, RunCell_DotNetEquals, _GetHashCode, _GetType,
/// _Dispose, RunCell_PlatformMemberNames_1 and _2).
const ASSUMED_TAKEN: [&str; 18] = [
    "OnRun",
    "Run ",
    "Equals",
    "GetHashCode",
    "GetType",
    "Dispose",
    "RunCodeunit",
    "Invoke",
    "InvokeRun",
    "Clear",
    "BindSubscription",
    "TryInvoke",
    "HasPublicMethod",
    "SetGlobalVariable",
    "ToText",
    "GetBytes",
    "GetSqlWritableValue",
    "ToInt32",
];

/// The codeunit id an AddAction argument names, `None` for 0 and a negative number.
fn codeunit_id(codeunit: i32) -> Option<u32> {
    u32::try_from(codeunit).ok().filter(|&id| id > 0)
}

/// `AddAction` whose method is not `Run` in any letter case. Only a name of `REFUSED_MEMBERS` (any letter case) on a codeunit
/// that exists (`CodeunitShape::Normal` or `Other`) leaves main's answer. Its one measured cell is the three-argument call,
/// the name spelled as listed, on a compiled codeunit of the app under test of no Subtype with neither an OnRun trigger nor
/// TableNo that declares no procedure of the name (73027, EnTErrorInfoRaise.al:9): it raises the unknown-type error. Every
/// other shape of those five names on a codeunit that exists refuses (the issue 9543 probe measures them). Everything else
/// keeps main's answer, the action is taken: every measured name outside the five takes it (NoSuchMethod and the empty name,
/// EnTErrorInfoRaise.al:152, :154; `ASSUMED_TAKEN`), and so does codeunit 0 or an id no codeunit has (EnTErrorInfoRaise.al:148,
/// :150); a negative id is taken as main did.
fn add_named_action(c: &dyn Ctx, codeunit: i32, method: &str, args: usize) -> Result<(), Signal> {
    let id = codeunit_id(codeunit);
    let shape = id.map(|id| c.codeunit_shape(id));
    let measured_shape = args == 3
        && shape == Some(CodeunitShape::Normal { on_run: false })
        && id.map(|id| c.codeunit_procedure(id, method)) == Some(ProcedureLookup::NotDeclared { own_app: true });
    let exists = matches!(shape, Some(CodeunitShape::Normal { .. } | CodeunitShape::Other(_)));
    let refused = REFUSED_MEMBERS
        .iter()
        .find(|(name, _)| name.eq_ignore_ascii_case(method));
    match (refused, exists) {
        (Some((name, ty)), true) if measured_shape && *name == method => {
            crate::assumptions::assume(crate::assumptions::Assumption::ErrorInfoAddActionRun);
            crate::native::raise(format!("The type {ty} is unknown."), "NotSupportedType")
        }
        (Some(_), true) => unsupported(format!(
            "ErrorInfo.AddAction with the method '{method}' on codeunit {codeunit}, a shape of this name the issue 9543 probe \
             has still to measure (not measured)"
        )),
        _ => {
            if measured_shape && ASSUMED_TAKEN.contains(&method) {
                crate::assumptions::assume(crate::assumptions::Assumption::ErrorInfoAddActionRun);
            }
            Ok(())
        }
    }
}

/// `AddAction` whose method is `Run` (assumption `errorinfo-add-action-run`, corpus PR 1601
/// EnTErrorInfoRunAction.al): on a codeunit of no Subtype whose OnRun trigger and TableNo are both there or both absent
/// it fails with the unknown-type error; codeunit 0 and an id no codeunit has take the action.
fn add_run_action(c: &dyn Ctx, codeunit: i32, method: &str) -> Result<(), Signal> {
    let spelled = method == "Run" || method == "run";
    let shape = codeunit_id(codeunit).map(|id| c.codeunit_shape(id));
    match (spelled, codeunit, shape) {
        (true, 0, _) | (true, _, Some(CodeunitShape::Missing)) => {}
        (true, _, Some(CodeunitShape::Normal { .. })) => {
            crate::assumptions::assume(crate::assumptions::Assumption::ErrorInfoAddActionRun);
            return crate::native::raise(
                "The type Microsoft.Dynamics.Nav.Types.DataError is unknown.",
                "NotSupportedType",
            );
        }
        (true, _, Some(CodeunitShape::Other(why))) => {
            return unsupported(format!(
                "ErrorInfo.AddAction with the method '{method}' on codeunit {codeunit}, {why} (not measured)"
            ));
        }
        _ => {
            return unsupported(format!(
                "ErrorInfo.AddAction with the method '{method}' on codeunit {codeunit} (not measured)"
            ));
        }
    }
    crate::assumptions::assume(crate::assumptions::Assumption::ErrorInfoAddActionRun);
    Ok(())
}

fn add_navigation_action(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    set(r, |s| s.actions += 1)
}

/// `Error(ErrorInfo)`: raises the message as it is for a client error
/// (corpus:"Test ErrorInfo ErrorType"/ErrorType_RoundTrips_BothMembers, corpus:"Test ErrorInfo ErrorType"/ClientErrorType_ReportsTheMessageVerbatim). A collectible one is collected inside a collecting scope.
pub fn raise(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let Some(info @ Value::Library(_, cell)) = a.first() else {
        return unsupported(format!("Error with {} as an ErrorInfo", a.first().describe()));
    };
    let (message, internal, collectible) = match &*cell.borrow() {
        LibraryValue::ErrorInfo(s) => (s.message.clone(), s.error_type == Some(1), s.collectible),
        _ => return unsupported("Error with an ErrorInfo nobody created"),
    };
    if internal {
        return raise_internal(c, info, collectible);
    }
    // A collectible error inside a `[ErrorBehavior(Collect)]` scope is kept and execution goes on
    // (corpus:"Test ErrorInfo Type"/CollectibleError_UnderCollectScope_DoesNotAbortCaller); a non-collectible one unwinds even there (corpus:"Test ErrorInfo Type"/NonCollectibleError_InCollectScope_IsNotCollected).
    if collectible && c.collect_error(info) {
        return Ok(Value::Null);
    }
    Err(dialog_error(message, None, None))
}

/// `Error(ErrorInfo)` of an Internal ErrorInfo. It hides its message behind a fixed text and a correlation id (session/
/// corpus:"PA Misc Contracts"/ErrorInfo_ErrorClientAndInternal; the id changes from run to run). Collected, its
/// Message is that text with a line break before the id (corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_And_Client, corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_NotCleared_ScopeExit `internal message`).
/// Main shows the id in braces; where the probes measured the shape (assumption `errorinfo-internal-text`, corpus PR 1666
/// and corpus PR 1674) it is bare:
/// - collected with the scopes as `(open, held, held Internal)` (1, 0, 0) (PR 1666 ErrorInfoInternalText.al:339; PR 1674
///   ErrorInfoInternalTextScopes.al:364, :506, :524), (1, 1, 0) (:311) or (2, 0, 0) (:280);
/// - raised while not collectible with the scopes (0, 0, 0) (PR 1666 ErrorInfoInternalText.al:164-335; PR 1674
///   ErrorInfoInternalTextScopes.al:332, :413-481) or (1, 1, 0) (:397). Its exception Message is the collected form
///   (PR 1674 GetLastErrorObjectInternal.al:200, :221).
fn raise_internal(c: &mut dyn Ctx, info: &Value, collectible: bool) -> Out {
    let (measured, scopes) = (internal_measured(info), c.error_scopes_open_and_held());
    let id = crate::pagefmt::guid_text(&c.new_guid());
    if collectible {
        let copy = copy_of(info).expect("an ErrorInfo");
        let collected = matches!((measured, scopes), (true, (1, 0, 0) | (1, 1, 0) | (2, 0, 0)));
        let main_message = collected_text(&id);
        state_mut_of(&copy, |s| {
            if collected {
                collect_measured(s, &id, main_message);
            } else {
                s.message = main_message;
                s.collected_internal = None;
            }
        });
        if c.collect_error(&copy) {
            assume_measured(collected);
            return Ok(Value::Null);
        }
    }
    let raised = matches!((measured, collectible, scopes), (true, false, (0, 0, 0) | (1, 1, 0)));
    // The shapes measured on the raised text only: raised while not collectible with no scope open.
    let raised_only =
        !measured && !collectible && scopes == (0, 0, 0) && state_of(info, raised_text_measured).unwrap_or(false);
    assume_measured(raised || raised_only);
    Err(if raised {
        dialog_error(
            raised_text(bare(&id)),
            Some(collected_text(bare(&id))),
            Some(raised_text(&id)),
        )
    } else if raised_only {
        dialog_error(raised_text(bare(&id)), None, Some(raised_text(&id)))
    } else {
        dialog_error(raised_text(&id), None, None)
    })
}

/// The error `Error(ErrorInfo)` raises. The flag's text for any classification, the default one, custom dimensions included
/// (corpus:"LT P86 Last Error"/ErrorInfo_CustomerContent, corpus:"LT P86 Last Error"/ErrorInfo_OtherClassifications, corpus:"LT P86 Last Error"/ErrorInfo_DefaultClassification, corpus:"LT P86 Last Error"/ErrorInfo_CustomDimensions, corpus:"LT P86 Last Error"/ErrorInfo_DimensionsAndCustomerContent).
fn dialog_error(message: String, exception_message: Option<String>, main_text: Option<String>) -> Signal {
    Signal::Error(Box::new(crate::native::AlError {
        message,
        code: "Dialog".into(),
        origin: crate::native::ErrorOrigin::Redacted(crate::native::PERSONAL_DATA_REMOVED.into()),
        exception_message,
        main_text,
        ..Default::default()
    }))
}

/// `TestField(Field, [Value,] ErrorInfo)` about to collect `copy` of `info` (al-vm `recmeta.rs`), where the same call without
/// an ErrorInfo raises `raised`. For an Internal `info` of a measured shape, while exactly one collecting scope is open and
/// holds no error, the copy gets the Message a measured collection gives (`collect_measured`; corpus PR 1674
/// ErrorInfoInternalTextScopes.al:569, :596, GetLastErrorObjectInternal.al:266, :292, :323; without a Message corpus PR 1724
/// ErrorInfoInternalTextProperties.al:1126, GetLastErrorObjectInternalProperties.al:1044), through assumption
/// `errorinfo-internal-text`, and the answer is true. Any other one keeps its Message (main's answer) and the answer is false.
pub fn testfield_collect_internal(c: &mut dyn Ctx, info: &Value, copy: &Value, raised: &str) -> bool {
    let measured = matches!(
        (internal_measured(info), c.error_scopes_open_and_held()),
        (true, (1, 0, 0))
    );
    let id = measured.then(|| crate::pagefmt::guid_text(&c.new_guid()));
    state_mut_of(copy, |s| match &id {
        Some(id) => {
            // What main collected: the ErrorInfo's Message, or without one the text the call raises.
            let main_message = match &s.collected_internal {
                Some(m) => m.main_message.clone(),
                None if s.message.is_empty() => raised.to_string(),
                None => s.message.clone(),
            };
            collect_measured(s, id, main_message);
        }
        None => s.collected_internal = None,
    });
    assume_measured(measured);
    measured
}

/// A measured collection of an Internal ErrorInfo: one never collected gets the generic text, CR LF, `Correlation ID: `
/// and the bare id `id`, whatever Message it had (corpus PR 1674 ErrorInfoInternalTextScopes.al:569,
/// GetLastErrorObjectInternal.al:323); one a measured collection collected before, Message unchanged, keeps that Message,
/// id included (ErrorInfoInternalTextScopes.al:364, :596). `main_message` is what main collected in its place.
fn collect_measured(s: &mut ErrorInfoState, id: &str, main_message: String) {
    if s.collected_internal.is_none() {
        s.message = collected_text(bare(id));
    }
    s.collected_internal = Some(CollectedInternal {
        message: s.message.clone(),
        main_message,
    });
}

/// Whether an `ErrorInfo` is an Internal one whose shape and history the probes measured: every property but Message and
/// DetailedMessage as a fresh ErrorInfo has it (`internal_text_measured`), and either never collected (no collected call
/// stack) or collected by a measured collection with its Message unchanged since (corpus PR 1674
/// ErrorInfoInternalTextScopes.al:332, :364, :596).
fn internal_measured(v: &Value) -> bool {
    let Value::Library(_, cell) = v else { return false };
    let never_collected = callstack_of(cell).is_none();
    state_of(v, |s| {
        internal_text_measured(s)
            && match &s.collected_internal {
                Some(m) => m.message == s.message,
                None => never_collected,
            }
    })
    .unwrap_or(false)
}

/// Whether an `ErrorInfo` is an Internal one of a shape the probes measured (assumption `errorinfo-internal-text`). Either
/// every property but Message and DetailedMessage as a fresh ErrorInfo has it, any Message and DetailedMessage, and no action
/// (corpus PR 1666 errors/errorinfo/ErrorInfoInternalText.al; corpus PR 1674 ErrorInfoInternalTextScopes.al:413-481 for the
/// properties set to their default value; corpus PR 1724 ErrorInfoInternalTextProperties.al:1012, :1126, :1164 with a Message,
/// without one and with a DetailedMessage). Or the same with exactly one of DataClassification and Verbosity set to another
/// member, a Message and no DetailedMessage: every member was measured on every path, set before ErrorType and set after it,
/// so the order does not matter (corpus PR 1724 ErrorInfoInternalTextProperties.al:556-974, :1050, :1088, :1202-1468;
/// GetLastErrorObjectInternalProperties.al:324-948, :1140-1476). Any other Internal shape keeps main's braced id: an
/// open-valued property set or both enums set (measured on the raised text only, ErrorInfoInternalTextProperties.al:387-543),
/// an enum property with a DetailedMessage or without a Message (:519, :531).
fn internal_text_measured(s: &ErrorInfoState) -> bool {
    let others_fresh = s.error_type == Some(1)
        && s.title.is_empty()
        && s.control_name.is_empty()
        && s.table_id == 0
        && s.record_id.is_none()
        && s.system_id.is_none()
        && s.field_no == 0
        && s.page_no == 0
        && s.custom_dimensions.is_none()
        && s.actions == 0;
    // Verbosity::Error and DataClassification::CustomerContent are a fresh ErrorInfo's (`fresh`).
    let one_enum_member = match (s.data_classification, s.verbosity) {
        (0, 1) => return others_fresh,
        // ToBeClassified to SystemMetadata; AnonymousData (7) was not measured.
        (1..=6, 1) => true,
        // Critical, Warning, Normal, Verbose.
        (0, 0 | 2..=4) => true,
        _ => false,
    };
    others_fresh && one_enum_member && !s.message.is_empty() && s.detailed_message.is_empty()
}

/// Whether an `ErrorInfo` is an Internal one whose raised text, and only that, the probes measured as the bare id: raised while not
/// collectible with no scope open. Either exactly one of Title, ControlName, TableId, FieldNo, PageNo, RecordId, SystemId, CustomDimensions
/// (set or only read) and one action set, with a Message and no DetailedMessage and both enums as a fresh ErrorInfo has them (corpus:"LT EIP Internal Props"/Title_Set_RaisedText,
/// ControlName_Set_RaisedText, TableId_Set_RaisedText, FieldNo_Set_RaisedText, PageNo_Set_RaisedText, RecordId_Set_RaisedText,
/// SystemId_Set_RaisedText, CustomDimensions_OneEntry_RaisedText, CustomDimensions_Read_RaisedText, AddAction_One_RaisedText,
/// AddNavigationAction_One_RaisedText); or none of them and DataClassification SystemMetadata with a Message and a DetailedMessage,
/// with neither, or with Verbosity Verbose and a Message and no DetailedMessage (SystemMetadata_WithDetailedMessage_RaisedText,
/// SystemMetadata_NoMessage_RaisedText, SystemMetadata_AndVerbose_RaisedText). Its collected and scope-end readings are not measured.
fn raised_text_measured(s: &ErrorInfoState) -> bool {
    if s.error_type != Some(1) {
        return false;
    }
    let set = [
        !s.title.is_empty(),
        !s.control_name.is_empty(),
        s.table_id != 0,
        s.record_id.is_some(),
        s.system_id.is_some(),
        s.field_no != 0,
        s.page_no != 0,
        s.custom_dimensions.is_some(),
        s.actions != 0,
    ];
    let (message, detailed) = (!s.message.is_empty(), !s.detailed_message.is_empty());
    match (
        set.into_iter().filter(|&b| b).count(),
        s.data_classification,
        s.verbosity,
    ) {
        (1, 0, 1) => message && !detailed && s.actions <= 1,
        (0, 6, 1) => message == detailed,
        (0, 6, 4) => message && !detailed,
        _ => false,
    }
}

/// The measured form of a correlation id: 36 characters, lower case hex with dashes and no braces (corpus PR 1666
/// ErrorInfoInternalText.al:177-187, :352-362).
fn bare(braced: &str) -> &str {
    braced.trim_matches(['{', '}'])
}

/// The Message of a collected Internal error: the generic text, CR LF, `Correlation ID: ` and its correlation id.
fn collected_text(id: &str) -> String {
    format!("{INTERNAL_ERROR_TEXT}\r\nCorrelation ID: {id}")
}

/// The text an Internal error raises: the generic text, a backslash and its correlation id.
fn raised_text(id: &str) -> String {
    format!("{INTERNAL_ERROR_TEXT}\\Correlation ID: {id}")
}

/// Marks a measured Internal error as running through the assumption, where it is collected or raised.
fn assume_measured(measured: bool) {
    if measured {
        crate::assumptions::assume(crate::assumptions::Assumption::ErrorInfoInternalText);
    }
}

/// The text an Internal error shows instead of its message (corpus:"PA Misc Contracts":
/// ErrorInfo_ErrorClientAndInternal).
pub const INTERNAL_ERROR_TEXT: &str =
    "An error has occurred. If the error persists, please contact your system administrator.";

/// A copy of an `ErrorInfo` value that shares nothing with the original, its `Callstack` included.
pub fn copy_of(v: &Value) -> Option<Value> {
    let Value::Library(name, cell) = v else { return None };
    let copy = match &*cell.borrow() {
        LibraryValue::ErrorInfo(s) => Rc::new(RefCell::new(LibraryValue::ErrorInfo(s.clone()))),
        _ => return None,
    };
    if let Some(stack) = callstack_of(cell) {
        put_callstack(&copy, stack);
    }
    Some(Value::Library(name.clone(), copy))
}

/// The error a collecting scope raises when it ends holding one Internal error `held`, whose Message is `collected`, code
/// Dialog (session-system/TestProbeSessionMiscContracts.al:ErrorCollection_ScopeExitText). The raised text has a backslash
/// where the collected Message has a line break (corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_NotCleared_ScopeExit;
/// corpus PR 1666 ErrorInfoInternalText.al:365-389). Where the held Message is still the one a measured collection gave
/// (`collect_measured`), through assumption `errorinfo-internal-text`: the exception `GetLastErrorObject` answers has the
/// collected Message (corpus PR 1674 GetLastErrorObjectInternal.al:245, :266, :292, :323; corpus PR 1724
/// GetLastErrorObjectInternalProperties.al:304-320), `GetLastErrorText(true)` answers the not-classified text (corpus PR 1724
/// ErrorInfoInternalTextProperties.al:341, :351, :358, :360, :369, :374, and GetLastErrorText(false) the raised text, :342,
/// :352, :370), and main's text and origin are kept for the readers the
/// probes did not measure (`AlError::read_after_test_run`). Any other held Message gets main's answer, and the flag refuses it.
pub fn internal_scope_end_error(held: &Value, collected: &str) -> crate::native::AlError {
    let main_message = state_of(held, |s| {
        let stored = s.collected_internal.as_ref().filter(|m| m.message == collected);
        stored.map(|m| m.main_message.clone())
    })
    .flatten();
    assume_measured(main_message.is_some());
    let raised = |m: &str| m.replace("\r\n", "\\");
    let measured = main_message.is_some();
    crate::native::AlError {
        message: raised(collected),
        code: "Dialog".into(),
        origin: if measured {
            crate::native::ErrorOrigin::Redacted(crate::native::NOT_CLASSIFIED.into())
        } else {
            crate::native::ErrorOrigin::Unknown
        },
        exception_message: measured.then(|| collected.to_string()),
        main_text: main_message.as_deref().map(raised),
        main_origin: measured.then_some(crate::native::ErrorOrigin::Unknown),
        ..Default::default()
    }
}

/// `f` on the state of an `ErrorInfo` value; `None` for any other value.
fn state_of<R>(v: &Value, f: impl FnOnce(&ErrorInfoState) -> R) -> Option<R> {
    let Value::Library(_, cell) = v else { return None };
    match &*cell.borrow() {
        LibraryValue::ErrorInfo(s) => Some(f(s)),
        _ => None,
    }
}

/// `f` on the state of an `ErrorInfo` value, to change it; `None` for any other value.
fn state_mut_of<R>(v: &Value, f: impl FnOnce(&mut ErrorInfoState) -> R) -> Option<R> {
    let Value::Library(_, cell) = v else { return None };
    match &mut *cell.borrow_mut() {
        LibraryValue::ErrorInfo(s) => Some(f(s)),
        _ => None,
    }
}

/// Whether an `ErrorInfo` value has ErrorType Internal.
pub fn is_internal(v: &Value) -> bool {
    state_of(v, |s| s.error_type == Some(1)).unwrap_or(false)
}

/// Sets the message of an `ErrorInfo` value and answers whether it is collectible.
pub fn set_message_of(v: &Value, message: &str) -> bool {
    state_mut_of(v, |s| {
        s.message = message.to_string();
        s.collectible
    })
    .unwrap_or(false)
}

/// Sets the table and field an `ErrorInfo` value names (what `TestField` records on a collected error) and
/// answers whether it is collectible.
pub fn set_origin_of(v: &Value, table_id: i32, field_no: i32) -> bool {
    state_mut_of(v, |s| {
        s.table_id = table_id;
        s.field_no = field_no;
        s.collectible
    })
    .unwrap_or(false)
}

/// Sets the RecordId an `ErrorInfo` value names (what a collected `TestField` records).
pub fn set_record_id_of(v: &Value, record_id: Value) {
    state_mut_of(v, |s| s.record_id = Some(record_id));
}

/// The message of an `ErrorInfo` value.
pub fn message_of(v: &Value) -> Option<String> {
    state_of(v, |s| s.message.clone())
}

/// How an `ErrorInfo` value was built. One with custom dimensions is `Other` (corpus PR 2462 ran none). A line break in
/// its Message changes nothing: the Message never shows.
pub fn built_of(v: &Value) -> Option<ErrorInfoBuilt> {
    state_of(v, |s| {
        if s.custom_dimensions.is_some() {
            ErrorInfoBuilt::Other
        } else {
            s.built
        }
    })
}

/// Marks the copy a measured `FieldError` is about to collect, with the Message it holds.
pub fn mark_collected_field_error(copy: &Value) {
    state_mut_of(copy, |s| s.collected_field_error = Some(s.message.clone()));
}

/// The copy of a collected error that AL code receives: it no longer carries the `FieldError` mark, so that raising it
/// again leaves the scope-end text unknown (no cell measured that).
pub fn copy_handed_out(held: &Value) -> Option<Value> {
    let copy = copy_of(held)?;
    state_mut_of(&copy, |s| s.collected_field_error = None);
    Some(copy)
}

/// Whether the copy still holds the Message a measured `FieldError` collected it with.
pub fn is_collected_field_error(held: &Value) -> bool {
    state_of(held, |s| s.collected_field_error.as_ref() == Some(&s.message)).unwrap_or(false)
}

pub fn native_for(sig: &Signature) -> Option<NativeFn> {
    if sig.receiver != "ErrorInfo" {
        return None;
    }
    Some(match sig.name.as_str() {
        "Create" => create,
        "Message" => message_text,
        "Title" => title,
        "DetailedMessage" => detailed_message,
        "ControlName" => control_name,
        "FieldNo" => field_no,
        "PageNo" => page_no,
        "TableId" => table_id,
        "Verbosity" => verbosity,
        "DataClassification" => data_classification,
        "Collectible" => collectible,
        "ErrorType" => error_type,
        "RecordId" => record_id,
        "SystemId" => system_id,
        "CustomDimensions" => custom_dimensions,
        "AddAction" => add_action,
        "AddNavigationAction" => add_navigation_action,
        "Callstack" => callstack,
        _ => return None,
    })
}

#[cfg(test)]
mod tests;

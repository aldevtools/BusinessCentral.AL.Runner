//! `ErrorInfo`: a property bag describing an error (corpus:"Test ErrorInfo Type",
//! corpus:"Test ErrorInfo ErrorType"). Raising one (`Error(ErrorInfo)`), collecting errors and the
//! callback of an action are not here: they need the error pipeline.
//!
//! ErrorInfo: the property bag, Error(ErrorInfo), collected errors. Entry points: `raise`, `copy_of`,
//! `native_for`.

use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, unsupported};
use crate::signature::Signature;
use crate::value::{ErrorInfoBuilt, ErrorInfoState, LibraryValue, Value};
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

/// A write to the ErrorInfo: it is no longer built by `Create` alone (`ErrorInfoBuilt`).
fn set(r: Option<&mut Value>, f: impl FnOnce(&mut ErrorInfoState)) -> Out {
    with_state(r, |s| {
        f(s);
        s.built = ErrorInfoBuilt::Other;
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
        built: ErrorInfoBuilt::Other,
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

/// `ErrorInfo.Create('literal')`: one string literal and no other argument (the lowering picks this id). It creates what
/// `Create(Message)` creates and records that it was built so.
pub(crate) fn create_literal(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let v = create(ctx, r, a)?;
    if let Value::Library(_, cell) = &v {
        if let LibraryValue::ErrorInfo(s) = &mut *cell.borrow_mut() {
            s.built = ErrorInfoBuilt::CreateLiteral;
        }
    }
    Ok(v)
}

macro_rules! text_prop {
    ($name:ident, $field:ident) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return with_state(r, |s| Value::Text(s.$field.clone().into()));
            }
            let t = text_stored(a, 0)?;
            set(r, |s| s.$field = t)
        }
    };
}
text_prop!(message_text, message);
text_prop!(title, title);
text_prop!(detailed_message, detailed_message);
text_prop!(control_name, control_name);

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
    ($name:ident, $field:ident, $ty:literal) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return with_state(r, |s| option($ty, s.$field));
            }
            let o = option_arg(a, 0)?;
            set(r, |s| s.$field = o)
        }
    };
}
option_prop!(verbosity, verbosity, "Verbosity");
option_prop!(data_classification, data_classification, "DataClassification");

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
    set(r, |s| s.error_type = Some(o))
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
    }
    set(r, |_| ())
}

/// `AddAction` whose method is `Run` (assumption `errorinfo-add-action-run`, corpus PR 1601
/// EnTErrorInfoRunAction.al): on a codeunit of no Subtype whose OnRun trigger and TableNo are both there or both absent
/// it fails with the unknown-type error; codeunit 0 and an id no codeunit has take the action.
fn add_run_action(c: &dyn Ctx, codeunit: i32, method: &str) -> Result<(), Signal> {
    use crate::native::CodeunitShape;
    let spelled = method == "Run" || method == "run";
    let shape = u32::try_from(codeunit)
        .ok()
        .filter(|&id| id > 0)
        .map(|id| c.codeunit_shape(id));
    match (spelled, codeunit, shape) {
        (true, 0, _) | (true, _, Some(CodeunitShape::Missing)) => {}
        (true, _, Some(CodeunitShape::Normal)) => {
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
    set(r, |_| ())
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
    // An internal error hides its message behind a fixed text and a correlation id (session/
    // corpus:"PA Misc Contracts"/ErrorInfo_ErrorClientAndInternal; the id changes from run to run). Collected, its Message
    // is that text with a line break before the id (corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_And_Client, corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_NotCleared_ScopeExit `internal message`).
    let (message, collected_message) = if internal {
        let g = c.new_guid();
        let id = crate::pagefmt::guid_text(&g);
        (
            format!("{INTERNAL_ERROR_TEXT}\\Correlation ID: {id}"),
            Some(format!("{INTERNAL_ERROR_TEXT}\r\nCorrelation ID: {id}")),
        )
    } else {
        (message, None)
    };
    // A collectible error inside a `[ErrorBehavior(Collect)]` scope is kept and execution goes on
    // (corpus:"Test ErrorInfo Type"/CollectibleError_UnderCollectScope_DoesNotAbortCaller); a non-collectible one unwinds even there (corpus:"Test ErrorInfo Type"/NonCollectibleError_InCollectScope_IsNotCollected).
    if collectible {
        let collected = match &collected_message {
            Some(m) => {
                let copy = copy_of(info).expect("an ErrorInfo");
                set_message_of(&copy, m);
                copy
            }
            None => info.clone(),
        };
        if c.collect_error(&collected) {
            return Ok(Value::Null);
        }
    }
    // The flag's text for any classification, the default one, custom dimensions included (corpus:"LT P86 Last Error"/ErrorInfo_CustomerContent, corpus:"LT P86 Last Error"/ErrorInfo_OtherClassifications,
    // corpus:"LT P86 Last Error"/ErrorInfo_DefaultClassification, corpus:"LT P86 Last Error"/ErrorInfo_CustomDimensions, corpus:"LT P86 Last Error"/ErrorInfo_DimensionsAndCustomerContent).
    Err(Signal::Error(Box::new(crate::native::AlError {
        message,
        code: "Dialog".into(),
        origin: crate::native::ErrorOrigin::Redacted(crate::native::PERSONAL_DATA_REMOVED.into()),
        ..Default::default()
    })))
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

/// Whether an `ErrorInfo` value has ErrorType Internal.
pub fn is_internal(v: &Value) -> bool {
    let Value::Library(_, cell) = v else { return false };
    matches!(&*cell.borrow(), LibraryValue::ErrorInfo(s) if s.error_type == Some(1))
}

/// Sets the message of an `ErrorInfo` value and answers whether it is collectible.
pub fn set_message_of(v: &Value, message: &str) -> bool {
    let Value::Library(_, cell) = v else { return false };
    match &mut *cell.borrow_mut() {
        LibraryValue::ErrorInfo(s) => {
            s.message = message.to_string();
            s.collectible
        }
        _ => false,
    }
}

/// Sets the table and field an `ErrorInfo` value names (what `TestField` records on a collected error) and
/// answers whether it is collectible.
pub fn set_origin_of(v: &Value, table_id: i32, field_no: i32) -> bool {
    let Value::Library(_, cell) = v else { return false };
    match &mut *cell.borrow_mut() {
        LibraryValue::ErrorInfo(s) => {
            s.table_id = table_id;
            s.field_no = field_no;
            s.collectible
        }
        _ => false,
    }
}

/// Sets the RecordId an `ErrorInfo` value names (what a collected `TestField` records).
pub fn set_record_id_of(v: &Value, record_id: Value) {
    let Value::Library(_, cell) = v else { return };
    if let LibraryValue::ErrorInfo(s) = &mut *cell.borrow_mut() {
        s.record_id = Some(record_id);
    }
}

/// The message of an `ErrorInfo` value.
pub fn message_of(v: &Value) -> Option<String> {
    let Value::Library(_, cell) = v else { return None };
    match &*cell.borrow() {
        LibraryValue::ErrorInfo(s) => Some(s.message.clone()),
        _ => None,
    }
}

/// How an `ErrorInfo` value was built.
pub fn built_of(v: &Value) -> Option<ErrorInfoBuilt> {
    let Value::Library(_, cell) = v else { return None };
    match &*cell.borrow() {
        LibraryValue::ErrorInfo(s) => Some(s.built),
        _ => None,
    }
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

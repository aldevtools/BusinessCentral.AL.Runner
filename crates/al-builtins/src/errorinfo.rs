//! `ErrorInfo`: a property bag describing an error (corpus:"Test ErrorInfo Type",
//! corpus:"Test ErrorInfo ErrorType"). Raising one (`Error(ErrorInfo)`), collecting errors and the
//! callback of an action are not here: they need the error pipeline.
//!
//! ErrorInfo: the property bag, Error(ErrorInfo), collected errors. Entry points: `raise`, `copy_of`,
//! `native_for`.

use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, unsupported};
use crate::signature::Signature;
use crate::value::{CollectedInternal, ErrorInfoBuilt, ErrorInfoState, LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

mod add_action;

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
    read(r, Prop::Other, |_| ())?;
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

/// The properties of an ErrorInfo, and what a pinned use left behind: one bit each in `ErrorInfoState::history`.
#[derive(Clone, Copy, PartialEq)]
enum Prop {
    Message,
    DetailedMessage,
    Verbosity,
    DataClassification,
    ErrorType,
    Collectible,
    /// Title, ControlName, TableId, RecordId, SystemId, FieldNo, PageNo, CustomDimensions, Callstack and the actions: no pinned test
    /// on every path writes or reads one.
    Other,
    /// It was raised, or it is what was collected beside other errors: the pinned tests read its Message and do nothing else with it
    /// (corpus:"LT EIT Internal Text"/Internal_Asserterror_MessageMethod_Text, corpus:"LT EIS Internal Scopes"/SecondCollected_InternalMessage).
    Used,
    /// It was given to an `Error` or a `TestField` that collected a copy of it: the pinned tests go on with that copy only, unless it
    /// was itself collected before (`note_use`).
    Given,
}

const fn bit(p: Prop) -> u16 {
    1 << p as u16
}

/// Whether a pinned test on every path makes this write, `s` holding the new value and the history before it. They all build an
/// Internal ErrorInfo in one order (`Build` of corpus:"LT EIP Internal Props" and of corpus:"LT EIP Last Error Object"): a Message or
/// none, then one of DetailedMessage, DataClassification and Verbosity or none, ErrorType, one of the two enums if none was written, and
/// Collectible. Each value is another one than a fresh ErrorInfo has. Of a collected one they only clear Collectible, once
/// (corpus:"LT EIS Internal Scopes"/Collected_RaisedAgain_NotCollectible_Text). `ErrorInfo.Create`, a value a fresh ErrorInfo has and
/// any other order are pinned on the raised text only, or not at all.
fn pinned_write(s: &ErrorInfoState, p: Prop) -> bool {
    let only_after = |allowed: u16| s.history & !allowed == 0;
    if s.collected_internal.is_some() {
        return p == Prop::Collectible && !s.collectible && only_after(0);
    }
    match p {
        Prop::Message => !s.message.is_empty() && only_after(0),
        Prop::DetailedMessage => !s.detailed_message.is_empty() && only_after(bit(Prop::Message)),
        Prop::DataClassification => s.data_classification != 0 && only_after(bit(Prop::Message) | bit(Prop::ErrorType)),
        Prop::Verbosity => s.verbosity != 1 && only_after(bit(Prop::Message) | bit(Prop::ErrorType)),
        Prop::ErrorType => {
            s.error_type == Some(1)
                && s.history & (bit(Prop::ErrorType) | bit(Prop::Collectible) | bit(Prop::Used) | bit(Prop::Given)) == 0
        }
        Prop::Collectible => {
            s.history & bit(Prop::ErrorType) != 0
                && s.history & (bit(Prop::Collectible) | bit(Prop::Used) | bit(Prop::Given)) == 0
        }
        Prop::Other | Prop::Used | Prop::Given => false,
    }
}

/// Notes a write of `p`, after it.
fn note_write(s: &mut ErrorInfoState, p: Prop) {
    s.unpinned |= !pinned_write(s, p);
    s.history |= bit(p);
}

/// Notes a use of `v` as an error: `Used` or `Given` after a pinned one, `None` after any other, also as a Client error. The pinned
/// tests give one that was collected to several collecting procedures and then raise it (`collected again` to `raised again` in
/// corpus:"LT EIP Internal Props"/NoProperty_Fresh_EveryPath), so `Given` closes only the history of one never collected.
fn note_use(v: &Value, pinned: Option<Prop>) {
    state_mut_of(v, |s| match pinned {
        Some(Prop::Given) if s.collected_internal.is_some() => (),
        Some(p) => s.history |= bit(p),
        None => s.unpinned = true,
    });
}

/// Notes that `v` was raised or collected in a way no pinned test of an Internal ErrorInfo covers.
pub fn note_unpinned_use(v: &Value) {
    note_use(v, None);
}

/// A read of `p`. After a pinned use, the pinned tests read the Message of the ErrorInfo they raised, and Message, Collectible and
/// ErrorType of the collected one (corpus:"LT EIS Internal Scopes"/Collected_CollectedAgain_Message), nothing of the one they gave. Any
/// other read runs through assumption `errorinfo-internal-text`, wherever it happens, also in a later test that kept the ErrorInfo.
fn read<R>(r: Option<&mut Value>, p: Prop, f: impl FnOnce(&mut ErrorInfoState) -> R) -> Result<R, Signal> {
    let (answer, unpinned) = with_state(r, |s| {
        let collected = s.collected_internal.is_some();
        let after = |p: Prop| s.history & bit(p) != 0;
        let unpinned = after(Prop::Given)
            || collected && (s.unpinned || !matches!(p, Prop::Message | Prop::Collectible | Prop::ErrorType))
            || after(Prop::Used) && p != Prop::Message;
        (f(s), unpinned)
    })?;
    assume_if(unpinned);
    Ok(answer)
}

/// A write to the ErrorInfo of a property corpus PR 2462 did not set before `FieldError` (`ErrorInfoBuilt`).
fn set(r: Option<&mut Value>, p: Prop, f: impl FnOnce(&mut ErrorInfoState)) -> Out {
    with_state(r, |s| {
        f(s);
        note_write(s, p);
        s.built = ErrorInfoBuilt::Other;
    })
    .map(|()| Value::Null)
}

/// A write to the ErrorInfo of Message, Title, DetailedMessage, DataClassification or ErrorType.
fn set_measured(r: Option<&mut Value>, p: Prop, f: impl FnOnce(&mut ErrorInfoState)) -> Out {
    with_state(r, |s| {
        f(s);
        note_write(s, p);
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
        history: 0,
        unpinned: false,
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
        s.unpinned = true;
        s.built = ErrorInfoBuilt::CreateNoMessage;
        return Ok(wrap(s));
    }
    let collectible = match a.get(1) {
        None => false,
        Some(Value::Boolean(b)) => *b,
        Some(other) => return unsupported(format!("ErrorInfo.Create with Collectible {}", other.describe())),
    };
    let mut s = fresh(text_stored(a, 0)?, collectible);
    // On the raised text only (corpus:"LT EIT Internal Text"/Internal_Asserterror_Create_Text); see `pinned_write`.
    s.unpinned = true;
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
    ($name:ident, $field:ident, $prop:ident, $set:ident) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return read(r, Prop::$prop, |s| Value::Text(s.$field.clone().into()));
            }
            let t = text_stored(a, 0)?;
            $set(r, Prop::$prop, |s| s.$field = t)
        }
    };
}
text_prop!(message_text, message, Message, set_measured);
text_prop!(title, title, Other, set_measured);
text_prop!(detailed_message, detailed_message, DetailedMessage, set_measured);
text_prop!(control_name, control_name, Other, set);

macro_rules! int_prop {
    ($name:ident, $field:ident) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return read(r, Prop::Other, |s| Value::Integer(s.$field));
            }
            let n = int(a, 0)?;
            set(r, Prop::Other, |s| s.$field = n)
        }
    };
}
int_prop!(field_no, field_no);
int_prop!(page_no, page_no);
int_prop!(table_id, table_id);

macro_rules! option_prop {
    ($name:ident, $field:ident, $prop:ident, $ty:literal, $set:ident) => {
        fn $name(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
            if a.is_empty() {
                return read(r, Prop::$prop, |s| option($ty, s.$field));
            }
            let o = option_arg(a, 0)?;
            $set(r, Prop::$prop, |s| s.$field = o)
        }
    };
}
option_prop!(verbosity, verbosity, Verbosity, "Verbosity", set);
option_prop!(
    data_classification,
    data_classification,
    DataClassification,
    "DataClassification",
    set_measured
);

fn collectible(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return read(r, Prop::Collectible, |s| Value::Boolean(s.collectible));
    }
    let Some(Value::Boolean(b)) = a.first() else {
        return unsupported(format!("Collectible with {}", a.first().describe()));
    };
    let b = *b;
    with_state(r, |s| {
        s.collectible = b;
        note_write(s, Prop::Collectible);
        s.built = ErrorInfoBuilt::Other;
    })
    .map(|()| Value::Null)
}

/// Both members round-trip (corpus:"Test ErrorInfo ErrorType"); the default is Client
/// (corpus:"Probe Property Assign Forms"/ErrorInfo_EnumProperties_AssignThenReadBothForms, BC 27.5).
fn error_type(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        return read(r, Prop::ErrorType, |s| option("ErrorType", s.error_type.unwrap_or(0)));
    }
    let o = option_arg(a, 0)?;
    set_measured(r, Prop::ErrorType, |s| s.error_type = Some(o))
}

/// `Err.RecordId := Rid` reads back and leaves the TableId as it was (corpus:"Probe Property Assign Forms"/ErrorInfo_RecordId_AssignAndDefault).
fn record_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if let Some(id) = a.first() {
        let id = id.clone();
        return set(r, Prop::Other, |s| s.record_id = Some(id));
    }
    Ok(read(r, Prop::Other, |s| s.record_id.clone())?
        .unwrap_or_else(|| Value::Library("RecordId".into(), Rc::default())))
}

/// `Err.SystemId := G` reads back, a null Guid reads as null, and a fresh ErrorInfo holds a null Guid
/// (corpus:"LT EnT ErrorInfo Props"/Create_Defaults, corpus:"LT EnT ErrorInfo Props"/Create_FullOverload, corpus:"LT EnT ErrorInfo Props"/Properties_RecordId_SystemId).
fn system_id(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if let Some(g) = a.first() {
        let g = match g {
            Value::Guid(_) => g.clone(),
            other => return unsupported(format!("SystemId with {}", other.describe())),
        };
        return set(r, Prop::Other, |s| s.system_id = Some(g));
    }
    Ok(read(r, Prop::Other, |s| s.system_id.clone())?.unwrap_or(Value::Guid([0; 16])))
}

/// A fresh ErrorInfo carries no custom dimensions (corpus:"Test ErrorInfo Type"/CustomDimensions_FreshIsEmpty_AndRoundTripsAssignedEntries). An assigned
/// dictionary is held, not copied: an entry added to it later shows through `CustomDimensions()`
/// (corpus:"Probe Property Assign Forms"/ErrorInfo_CustomDimensions_Assign, BC 27.5). So is the empty one a read gives: `CustomDimensions.Add` on a
/// fresh ErrorInfo keeps the entry (corpus:"LT SyT Error Forms"/ErrorInfo_Properties `customdims after add`,
/// corpus:"LT PnB ErrorInfo"/RoRaiseFull, corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_And_Client, corpus:"LT PnB ErrorInfo"/RO_CollectedErrorInfo_Internal_NotCleared_ScopeExit `dims=1:Dim1=Val1`).
fn custom_dimensions(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    if a.is_empty() {
        // The dictionary is handed out by reference: a later `Add` on it is a write to the ErrorInfo.
        return read(r, Prop::Other, |s| {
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
    set(r, Prop::Other, |s| s.custom_dimensions = Some(held))
}

/// Actions are stored for the client; there is none in a test, so they only have to bind and not
/// disturb the object (corpus:"Test ErrorInfo Type"/AddAction_WithRealTarget_NoThrow_AndLeavesStateIntact, corpus:"Test ErrorInfo Type"/AddNavigationAction_NoThrow_AndLeavesStateIntact).
fn add_action(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    text(a, 0)?;
    let codeunit = int(a, 1)?;
    let method = text(a, 2)?;
    add_action::check(c, codeunit, &method, a.len() > 3)?;
    set(r, Prop::Other, |s| s.actions += 1)
}

fn add_navigation_action(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    set(r, Prop::Other, |s| s.actions += 1)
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
    note_unpinned_use(info);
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
/// The id is shown in braces, but bare for the measured shapes (`internal_measured`):
/// - collected with the scopes as `(open, held, held Internal)` (1, 0, 0) (corpus:"LT EIT Internal Text"/Internal_Collected_Message,
///   corpus:"LT EIS Internal Scopes"/Collected_CollectedAgain_Message, corpus:"LT EIS Internal Scopes"/ClearThenCollect_Message,
///   corpus:"LT EIS Internal Scopes"/TakeThenCollect_Message), (1, 1, 0) (corpus:"LT EIS Internal Scopes"/SecondCollected_InternalMessage)
///   or (2, 0, 0) (corpus:"LT EIS Internal Scopes"/Nested_CollectedMessage_AndOuterEndText);
/// - raised while not collectible with the scopes (0, 0, 0) (corpus:"LT EIT Internal Text"/Internal_Asserterror_MessageMethod_Text,
///   corpus:"LT EIT Internal Text"/Internal_TryFunction_Text, corpus:"LT EIT Internal Text"/Internal_CodeunitRun_Text,
///   corpus:"LT EIS Internal Scopes"/Collected_RaisedAgain_NotCollectible_Text) or (1, 1, 0)
///   (corpus:"LT EIS Internal Scopes"/NotCollectible_AfterCollected_Text). Its exception Message is the collected form
///   (corpus:"LT EIO Last Error Object"/Internal_Asserterror_LastErrorObject, corpus:"LT EIO Last Error Object"/Internal_CodeunitRun_LastErrorObject,
///   corpus:"LT EIO Last Error Object"/Internal_TryFunction_LastErrorObject).
///
/// A measured shape or history without a pinned test (`pinned_state`), and a step `after_measured`, run through assumption
/// `errorinfo-internal-text`.
fn raise_internal(c: &mut dyn Ctx, info: &Value, collectible: bool) -> Out {
    let (measured, scopes) = (internal_measured(info), c.error_scopes_open_and_held());
    let (pinned, after) = (pinned_state(info, scopes), after_measured(c, info));
    let id = crate::pagefmt::guid_text(&c.new_guid());
    if collectible {
        let copy = copy_of(info).expect("an ErrorInfo");
        let collected = matches!((measured, scopes), (true, (1, 0, 0) | (1, 1, 0) | (2, 0, 0)));
        let main_message = collected_text(&id);
        state_mut_of(&copy, |s| {
            if collected {
                collect_measured(s, &id, main_message, pinned);
                if scopes != (1, 0, 0) {
                    s.history = bit(Prop::Used);
                }
            } else {
                s.message = main_message;
                s.collected_internal = None;
            }
        });
        if c.collect_error(&copy) {
            assume_if(if collected { !pinned } else { after });
            note_use(info, (collected && pinned).then_some(Prop::Given));
            return Ok(Value::Null);
        }
    }
    let raised = matches!((measured, collectible, scopes), (true, false, (0, 0, 0) | (1, 1, 0)));
    // The shapes measured on the raised text only: raised while not collectible with no scope open.
    let raised_only =
        !measured && !collectible && scopes == (0, 0, 0) && state_of(info, raised_text_measured).unwrap_or(false);
    assume_if(if raised { !pinned } else { raised_only || after });
    note_use(info, (raised && pinned).then_some(Prop::Used));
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
/// holds no error, the copy gets the Message a measured collection gives (`collect_measured`;
/// corpus:"LT EIS Internal Scopes"/TestField_FreshMessage_CollectedAndEndText, corpus:"LT EIS Internal Scopes"/TestField_ReturnedErrorInfo_CollectedAndEndText,
/// corpus:"LT EIO Last Error Object"/TestField_WrittenMessage_LastErrorObject; without a Message corpus:"LT EIP Internal Props"/NoProperty_NoMessage_EveryPath,
/// corpus:"LT EIP Last Error Object"/NoProperty_NoMessage_LastErrorObject), without a pinned test (`pinned_state`) through assumption
/// `errorinfo-internal-text`, and the answer is true. Any other one keeps its Message and the answer is false.
pub fn testfield_collect_internal(c: &mut dyn Ctx, info: &Value, copy: &Value, raised: &str) -> bool {
    let scopes = c.error_scopes_open_and_held();
    let (measured, pinned) = (
        internal_measured(info) && scopes == (1, 0, 0),
        pinned_state(info, scopes),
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
            collect_measured(s, id, main_message, pinned);
        }
        None => s.collected_internal = None,
    });
    assume_if(if measured { !pinned } else { after_measured(c, info) });
    note_use(info, (measured && pinned).then_some(Prop::Given));
    measured
}

/// A measured collection of an Internal ErrorInfo: one never collected gets the generic text, CR LF, `Correlation ID: `
/// and the bare id `id`, whatever Message it had (corpus:"LT EIS Internal Scopes"/TestField_FreshMessage_CollectedAndEndText,
/// corpus:"LT EIO Last Error Object"/TestField_WrittenMessage_LastErrorObject); one a measured collection collected before, Message
/// unchanged, keeps that Message, id included (corpus:"LT EIS Internal Scopes"/Collected_CollectedAgain_Message,
/// corpus:"LT EIS Internal Scopes"/TestField_ReturnedErrorInfo_CollectedAndEndText). `main_message` is what main collected in its place,
/// `pinned` whether a pinned test covers this collection.
fn collect_measured(s: &mut ErrorInfoState, id: &str, main_message: String, pinned: bool) {
    if s.collected_internal.is_none() {
        s.message = collected_text(bare(id));
    }
    s.collected_internal = Some(CollectedInternal {
        message: s.message.clone(),
        main_message,
    });
    s.unpinned |= !pinned;
    s.history = 0;
}

/// Whether pinned tests cover the history of an Internal `ErrorInfo` that `internal_measured` answers, used with the open scopes
/// `scopes`: built as they build one (`pinned_write`), not used before, and not a DetailedMessage without a Message. One that was
/// collected (by the only open scope, which held nothing) they raise with no scope open, or collect or give to TestField in such a scope
/// (corpus:"LT EIP Internal Props"/NoProperty_Fresh_EveryPath, `collected again` to `raised again`).
fn pinned_state(v: &Value, scopes: (usize, usize, usize)) -> bool {
    internal_measured(v)
        && state_of(v, |s| {
            !s.unpinned
                && s.history & (bit(Prop::Used) | bit(Prop::Given)) == 0
                && match s.collected_internal {
                    Some(_) => matches!(scopes, (0, 0, 0) | (1, 0, 0)),
                    None => !s.message.is_empty() || s.detailed_message.is_empty(),
                }
        })
        .unwrap_or(false)
}

/// Whether a step that is not measured follows a measured collection: of the same ErrorInfo, changed since, or of one the open scopes
/// still hold. It gives the braced id, but not as a clean pass: that collection was measured and this step is not pinned.
fn after_measured(c: &dyn Ctx, info: &Value) -> bool {
    collected_measured(info) || c.error_scopes_hold_measured_internal()
}

/// Whether a measured collection of an Internal ErrorInfo gave `v` (`collect_measured`).
pub fn collected_measured(v: &Value) -> bool {
    state_of(v, |s| s.collected_internal.is_some()).unwrap_or(false)
}

/// Whether an `ErrorInfo` is an Internal one whose shape and history the probes measured: every property but Message and
/// DetailedMessage as a fresh ErrorInfo has it (`internal_text_measured`), and either never collected (no collected call
/// stack) or collected by a measured collection with its Message unchanged since
/// (corpus:"LT EIS Internal Scopes"/Collected_RaisedAgain_NotCollectible_Text, corpus:"LT EIS Internal Scopes"/Collected_CollectedAgain_Message,
/// corpus:"LT EIS Internal Scopes"/TestField_ReturnedErrorInfo_CollectedAndEndText).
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

/// Whether an `ErrorInfo` is an Internal one of a shape the probes measured. Either every property but Message and DetailedMessage as a
/// fresh ErrorInfo has it, and no action (corpus:"LT EIS Internal Scopes"/DefaultProperties_OneByOne_TextA,
/// corpus:"LT EIS Internal Scopes"/DefaultProperties_OneByOne_TextB, corpus:"LT EIS Internal Scopes"/DefaultProperties_All_Text for the
/// properties set to their default value): with a Message (corpus:"LT EIP Internal Props"/NoProperty_Fresh_EveryPath), without one
/// (corpus:"LT EIP Internal Props"/NoProperty_NoMessage_EveryPath) or with both
/// (corpus:"LT EIP Internal Props"/NoProperty_DetailedMessage_EveryPath); a DetailedMessage alone is not pinned (`pinned_state`). Or
/// the same with exactly one of DataClassification and Verbosity set to another member, a Message and no DetailedMessage: every member
/// was measured on every path, set before ErrorType and set after it, so the order does not matter (the tests
/// `DataClassification_*_EveryPath` and `Verbosity_*_EveryPath` of corpus:"LT EIP Internal Props" and `*_LastErrorObject` of
/// corpus:"LT EIP Last Error Object"). Any other Internal shape keeps the braced id: an open-valued property set, both enums set, an
/// enum property with a DetailedMessage or without a Message (pinned on the raised text only, `raised_text_measured`).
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
/// SystemMetadata_NoMessage_RaisedText, SystemMetadata_AndVerbose_RaisedText). Its collected and scope-end readings are not pinned, nor is its `GetLastErrorObject`: the raise
/// does not know which reader comes, so it runs through assumption `errorinfo-internal-text`.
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

/// The measured form of a correlation id: 36 characters, lower case hex with dashes and no braces (corpus:"LT EIT Internal Text"/Internal_Asserterror_MessageMethod_Text,
/// corpus:"LT EIT Internal Text"/Internal_Collected_Message).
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

/// Marks an Internal error no pinned test covers, where it is collected, raised or read.
fn assume_if(unpinned: bool) {
    if unpinned {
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
/// corpus:"LT EIT Internal Text"/Internal_CollectedLeave_Text). Where the held Message is still the one a measured collection gave
/// (`collect_measured`; not pinned: through assumption `errorinfo-internal-text`), the exception `GetLastErrorObject` answers has the
/// collected Message (corpus:"LT EIO Last Error Object"/Internal_CollectedLeave_LastErrorObject, corpus:"LT EIO Last Error Object"/TestField_FreshMessage_LastErrorObject,
/// corpus:"LT EIO Last Error Object"/TestField_ReturnedErrorInfo_LastErrorObject, corpus:"LT EIP Last Error Object"/NoProperty_Fresh_LastErrorObject),
/// `GetLastErrorText(true)` answers the not-classified text and `GetLastErrorText(false)` the raised text
/// (corpus:"LT EIP Internal Props"/NoProperty_Fresh_EveryPath), and main's text and origin are kept for the reader the probes did
/// not measure (`AlError::read_after_test_run`). Any other held Message gets main's answer, and the flag refuses it.
pub fn internal_scope_end_error(held: &Value, collected: &str) -> crate::native::AlError {
    let stored = state_of(held, |s| {
        let stored = s.collected_internal.clone().filter(|m| m.message == collected);
        stored.map(|m| (m.main_message, s.unpinned))
    })
    .flatten();
    assume_if(stored.as_ref().is_some_and(|(_, unpinned)| *unpinned));
    let main_message = stored.map(|(main_message, _)| main_message);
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

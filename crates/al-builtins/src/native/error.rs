use super::*;

/// The error state AL code can read back (`GetLastErrorText`, ...).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct AlError {
    pub message: String,
    pub code: String,
    pub call_stack: String,
    /// How the error was raised, which `GetLastErrorText(true)` needs.
    pub origin: ErrorOrigin,
    /// The .NET exception BC holds for the error, which `GetLastErrorObject` needs.
    pub exception: ExceptionKind,
    /// The Message of the exception `GetLastErrorObject` answers, where it is not `message`; `None`: it is `message`.
    pub exception_message: Option<String>,
    /// The text of the error where it holds half of a surrogate pair, which `message` cannot: only `GetLastErrorText` reads
    /// it. `message` is then one whose text is not pinned ([`unpinned_text_error`]), so every other reader refuses.
    pub exact_text: Option<crate::text::Txt>,
    /// The text main gave for the error where `message` is a measured text that a reader the probes did not measure must
    /// not see: the failure text a TestRunner's OnAfterTestRun reads (`read_after_test_run`; assumption
    /// `errorinfo-internal-text`). `None`: it is `message`.
    pub main_text: Option<String>,
    /// How main raised the error where `origin` is a measured one that a reader the probes did not measure must not see (the same
    /// reader as `main_text`). `None`: it is `origin`.
    pub main_origin: Option<ErrorOrigin>,
    /// The last error this one took the place of, where the readers no cell measured for this one still answer that
    /// ([`AlError::for_unmeasured_reader`]). Set only for a subscriber's own error raised by a StartSession statement (al-vm
    /// `started_open.rs` `caught_not_opened`).
    pub earlier: Option<Box<AlError>>,
    /// BC gives the error no AL call stack: `GetLastErrorCallStack` answers `''` (every other reader keeps the frames the VM
    /// adds). Set only at measured raise sites: `RecordRef.Get` of a RecordId of no table and of a blank RecordId
    /// (format-evaluate/RecordRefGetNoTableLastError.al:119-355, RecordRefGetNoTableForms.al:92-1010, corpus PR 1877). Its
    /// readers, `GetLastErrorCallStack` and `GetLastErrorText(true)`, mark assumption `recordref-get-record-id-no-table-error`.
    pub stackless: bool,
    /// The assumptions whose answer is the text, code or frames of this error where the rest of the call kept main's answer:
    /// each reader of the last error marks them (`AlError::mark_read`), so a test that reads only the call's result stays
    /// clean. Set only for the error an empty-stream `ImportStream` with its result used leaves (`media.rs` `empty_import`),
    /// and for the last error a used result of false leaves after a pinned filter text into a number
    /// (`evaluate/filter_text.rs`) or after a short US date (`evaluate/short_us_date.rs` `read`).
    pub read_hits: crate::assumptions::HitBits,
    /// Like `read_hits`, for an error whose raise and code are pinned and whose text alone is the assumption's answer:
    /// `GetLastErrorCode` and `GetLastErrorCallStack` do not mark them, every other reader does (`http/messages.rs`
    /// `status_refusal`).
    pub text_hits: crate::assumptions::HitBits,
    /// The assumption whose answer is the code of this error where its text is pinned: `GetLastErrorCode` marks it, the
    /// readers of the text do not. Set for example for the Commit that AutoRollback refuses (al-vm `transactions.rs`
    /// `commit_builtin`, assumption `autorollback-commit-error-code`). With `relation-where-self-code` the reader also answers
    /// another code than `code` (`error_fns.rs` `get_last_error_code`).
    pub code_read_hit: Option<crate::assumptions::Assumption>,
    /// The assumption whose answer is the text `GetLastErrorText(true)` gives for this error, where the message is not empty:
    /// only that reader marks it (`GetLastErrorText(false)` and `GetLastErrorCode` keep main's answer, and so does the true
    /// reader of an empty message). Set only by `Error(<global Text variable>)` (`ErrorTextForm::GlobalText`, assumption
    /// `error-global-text-forms`).
    pub text_read_hit: Option<crate::assumptions::Assumption>,
    /// Raised by `Error(<global Text or Code variable>)`: at a boundary no probe measured the error takes main's origin
    /// (`AlError::at_unmeasured_boundary`).
    pub global_text: bool,
    /// Raised by `Error` with a string literal as its only argument (not a Label, a variable, a call or arguments to
    /// substitute), and its text was not empty where it was raised. Read by al-vm `bgsession.rs` `failed_session_served`.
    pub bare_literal: bool,
    /// Where each line of `call_stack` stood, in the same order: al-vm `callstack.rs` pushes a frame where it pushes a
    /// line ([`AlError::push_frame`]). AL code cannot read it; tools get each frame's file, line and column from it
    /// (issue 9985).
    pub frames: ErrorFrames,
    /// The builtin call that raised the error itself ([`AlError::note_raised_by`]). AL code cannot read it; al-vm
    /// `pages/part_refill_from_host.rs` `measured_error` serves an error at a refilled part's close read only from a call the
    /// cells measure.
    pub raised_by: RaisedBy,
    /// BC aborted a page with this error: only an `asserterror` catches it (al-vm `caught_errors.rs`). `None`: any other error.
    pub page_abort: Option<Box<PageAbort>>,
}

/// [`AlError::page_abort`]: what is known of the FormAbortException around the error.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PageAbort {
    /// `Page <caption> has to close.`
    pub text: String,
    /// The class of the error inside it, as raised: a test page boundary that rewraps the code on the way out does not
    /// change what the abort answers (local BC runs for runner PR 10778, cells PT_Plain, PT_Deeper and PT_OnOpen).
    pub class: String,
    /// The call depth of the frame that opened the page: an `asserterror` in a frame above it reads the abort, one in the
    /// same frame the error inside it.
    pub opened_at: usize,
}

/// Where an error was raised ([`AlError::raised_by`]), each part noted by the innermost call while the error has no frame:
/// `call` and `record` stay `None` for an error AL code raised other than by a builtin call (it left a routine first). Like
/// [`ErrorFrames`] it takes no part in the error's equality.
#[derive(Clone, Copy, Default)]
pub struct RaisedBy {
    /// The builtin call that raised it (al-vm `exec/run.rs` `op_builtin`).
    pub call: Option<crate::builtin_id::BuiltinId>,
    /// The record the raising record method ran on (al-vm `records.rs` `record_op`).
    pub record: Option<RaisedOnRecord>,
    /// The shape of the TableRelation whose check raised it (al-vm `relations.rs`).
    pub relation: Option<RelationShape>,
    /// How the error relates to the error collection (al-vm `errorcollect.rs`).
    pub collection: Collection,
    /// Whether the error left a handler function, or is the conversion of a value to a handler's parameter (al-vm
    /// `callstack.rs` `add_leaving_frame`, `ui.rs`). Noted on the way out, not only while the error has no frame.
    pub handler: bool,
    /// Whether the use of an interface value raised it ([`interface_use`]): a read of or a call on one that holds no
    /// implementation, or a search for one, assigned or not, in a List. A TryFunction traps it in its receiver and its
    /// arguments (al-vm `exec/run.rs` `op_try_args`).
    pub interface_use: bool,
    /// Which delivery of a failed OnQueryClosePage's message raised it, where no handler took that message (al-vm
    /// `pages/state/close.rs` `query_message_failed`): two errors with the same text and code differ here.
    pub query_message: Option<std::num::NonZeroU64>,
    /// Which end of a chain of sessions a StartSession statement raised it for (al-vm `bgsession.rs`).
    pub chain_end: Option<ChainEnd>,
}

/// [`RaisedBy::chain_end`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ChainEnd {
    /// The chain was as deep as BC allows: no session started.
    TooDeep,
    /// The session started and did not open its company, because of a chain end inside it.
    NotOpened,
}

/// [`RaisedBy::collection`].
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum Collection {
    /// Neither of the others.
    #[default]
    None,
    /// Left a procedure with `[ErrorBehavior(ErrorBehavior::Collect)]`, or was rethrown by the end of its scope.
    Scope,
}

/// The state of the record a record method that raised an error ran on ([`RaisedBy::record`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RaisedOnRecord {
    pub temporary: bool,
    /// Moved to another company by `ChangeCompany`.
    pub other_company: bool,
}

/// The shape of a TableRelation whose check raised an error ([`RaisedBy::relation`]); every relation is one arm without an
/// if() condition, with one where() at most, unless `KeyPartlyNamedByConst` or `Other`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RelationShape {
    /// No where(): the related field is the related table's one-field primary key.
    ToOneFieldKey,
    /// To the Field table, with one const() where().
    ToFieldTableByOneConst,
    /// One const() where() on the related table's one-field primary key, the related field outside the key.
    ByOneConstOnOneFieldKey,
    /// The related table's key is one field: no where() and the related field outside it, or the key as the related field
    /// and a const() where() on a field outside it.
    ByFieldOutsideKey,
    /// The related table's key is two fields: the related field is one, a field() where() is on the other.
    OverWholeKey,
    /// Any arm, with or without a condition: every where() is a const() on a primary key field of the related table, the
    /// related field is another field of that key, and at least one key field has neither.
    KeyPartlyNamedByConst,
    Other,
}

impl PartialEq for RaisedBy {
    fn eq(&self, _: &RaisedBy) -> bool {
        true
    }
}

impl Eq for RaisedBy {}

impl std::fmt::Debug for RaisedBy {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let call = self.call.map_or("none", |id| id.name());
        f.debug_struct("RaisedBy")
            .field("call", &call)
            .field("record", &self.record)
            .field("relation", &self.relation)
            .field("collection", &self.collection)
            .field("handler", &self.handler)
            .field("query_message", &self.query_message.is_some())
            .field("chain_end", &self.chain_end)
            .finish()
    }
}

/// The frames of an error ([`AlError::frames`]), innermost first: boxed, and nothing until the first frame, so an error
/// that never unwinds pays one pointer. They are tooling data AL code cannot read, so they take no part in the error's
/// equality (two errors that differ only in their frames are equal: the background-task code compares errors to decide
/// whether a later last-error read is flagged, `pages/background.rs`), and their `Debug` shows how many there are, not
/// the numbers: those are indexes of one compile, and an error prints the same from two compiles of the same code.
#[derive(Clone, Default)]
#[allow(
    clippy::box_collection,
    reason = "the box keeps the field one pointer wide on every AlError; a Vec alone is three"
)]
pub struct ErrorFrames(Option<Box<Vec<ErrorFrame>>>);

impl PartialEq for ErrorFrames {
    fn eq(&self, _: &ErrorFrames) -> bool {
        true
    }
}

impl Eq for ErrorFrames {}

impl std::fmt::Debug for ErrorFrames {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "ErrorFrames({})", self.0.as_ref().map_or(0, |v| v.len()))
    }
}

/// One frame of an error's call stack ([`AlError::frames`]): routine `routine` of object `object` (indexes of the
/// program's objects and of that object's routines) at statement position `pos` (the statement that was running).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ErrorFrame {
    pub object: u32,
    pub routine: u32,
    pub pos: u32,
}

impl AlError {
    /// The frames of the error's call stack ([`AlError::frames`]), innermost first.
    pub fn frames(&self) -> &[ErrorFrame] {
        self.frames.0.as_deref().map_or(&[], Vec::as_slice)
    }

    /// Adds the next frame, outward, of the error's call stack.
    pub fn push_frame(&mut self, frame: ErrorFrame) {
        self.frames.0.get_or_insert_with(Default::default).push(frame);
    }

    /// Notes `id` as the call that raised the error, as builtin call `id` returns it (al-vm `exec/run.rs` `op_builtin`): only
    /// the first builtin, and only while the error has no frame, so a builtin that ran AL code (a trigger, a codeunit) keeps
    /// the call inside it that raised the error, and an error AL code raised otherwise keeps `None`.
    #[cold]
    pub fn note_raised_by(&mut self, id: crate::builtin_id::BuiltinId) {
        if self.raised_by.call.is_none() && self.frames().is_empty() {
            self.raised_by.call = Some(id);
        }
    }

    /// Notes the state of `rec`, as a record method on it returns the error (al-vm `records.rs` `record_op`), on the same terms
    /// as [`AlError::note_raised_by`].
    #[cold]
    pub fn note_raised_on(&mut self, rec: &crate::value::RecordState) {
        if self.raised_by.record.is_none() && self.frames().is_empty() {
            self.raised_by.record = Some(RaisedOnRecord {
                temporary: rec.temporary,
                other_company: rec.company.is_some(),
            });
        }
    }

    /// The error `GetLastErrorCallStack`, `GetLastErrorText(true)` and `GetLastErrorObject` read: `earlier` where it is set.
    pub fn for_unmeasured_reader(self) -> AlError {
        match self.earlier {
            Some(earlier) => *earlier,
            None => self,
        }
    }

    /// The error with the assumption marks of `inner` added, for a fresh error that stands for it (`read_hits`, `text_hits`,
    /// `code_read_hit`, `text_read_hit`): a reader of the new error marks what a reader of `inner` would.
    pub fn with_marks_of(mut self, inner: &AlError) -> AlError {
        self.read_hits = self.read_hits | inner.read_hits;
        self.text_hits = self.text_hits | inner.text_hits;
        self.code_read_hit = self.code_read_hit.or(inner.code_read_hit);
        self.text_read_hit = self.text_read_hit.or(inner.text_read_hit);
        self
    }

    /// Marks the assumptions of `read_hits` and `text_hits`: each reader of the last error that shows its text
    /// (`GetLastErrorText`, `GetLastErrorObject`) calls it.
    pub fn mark_read(&self) {
        crate::assumptions::add_hit_bits(self.read_hits | self.text_hits);
    }

    /// Marks the assumptions of `text_hits` alone: a place that passes the text on to AL code without reading the last error.
    pub fn mark_text(&self) {
        crate::assumptions::add_hit_bits(self.text_hits);
    }

    /// Marks the assumptions of `read_hits` alone: the readers that show no text (`GetLastErrorCode`,
    /// `GetLastErrorCallStack`) call it.
    pub fn mark_read_beside_text(&self) {
        crate::assumptions::add_hit_bits(self.read_hits);
    }

    /// The text of a test this error ends: its message, for a page abort BC's text of an exception that is no AL error
    /// (corpus PR 2602 (open), PageOpenModesDialogMatrix.al, the Bare_*Tf* and Bare_*Div* cells).
    pub fn test_failure_text(&self) -> String {
        match &self.page_abort {
            Some(abort) => format!(
                "Unexpected CLR exception thrown.: Microsoft.Dynamics.Framework.UI.FormAbortException: {}",
                abort.text
            ),
            None => self.message.clone(),
        }
    }

    /// The last error after an `asserterror` at call depth `depth` caught this error: a page abort answers the error inside it
    /// with the code `<class>:TargetInvocation`, or itself (`FormAbort:<class>`, no text for `GetLastErrorText(true)`) when a
    /// deeper frame opened the page (local BC runs for runner PR 10778: R_*, PT_Same and PT_RunSame in the same frame; T_*,
    /// A_*, U1_*, G1_*, EV_Tf, PT_Plain, PT_Deeper and PT_OnOpen in a deeper one). Any other error is unchanged.
    pub fn caught_by_assert_error(mut self, depth: usize) -> AlError {
        let Some(abort) = self.page_abort.take() else {
            return self;
        };
        let class = abort.class;
        if abort.opened_at > depth {
            self.code = format!("FormAbort:{class}");
            self.message = abort.text;
            self.origin = ErrorOrigin::Redacted(String::new());
            self.exception = ExceptionKind::Unknown;
        } else {
            self.code = format!("{class}:TargetInvocation");
        }
        self
    }

    /// The last error a TestRunner's OnAfterTestRun reads for a test method that failed with this error
    /// (corpus:"LT RP Reader"/P2_LastErrorInOnAfterTestRun P2): the error itself, with main's text and origin where `main_text`
    /// and `main_origin` hold them (the uncaught failure text of an Internal ErrorInfo was not measured, corpus PR 1674).
    pub fn read_after_test_run(&self) -> AlError {
        let mut e = self.clone();
        if let Some(text) = e.main_text.take() {
            e.message = text;
            e.exception_message = None;
        }
        if let Some(origin) = e.main_origin.take() {
            e.origin = origin;
        }
        if e.page_abort.is_some() {
            e.message = e.test_failure_text();
            e.page_abort = None;
        }
        e.at_unmeasured_boundary()
    }

    /// The error as it leaves a boundary the probes of `Error(<global Text variable>)` did not measure ([`leave_builtin`] names
    /// the measured ones; a TestRunner's OnAfterTestRun is none: a test cannot run a TestRunner, so no probe reaches it,
    /// events/platform-triggers/PTestRunnerTriggers.al:6): main's origin (refused for the true reader) and no assumption mark.
    /// Any other error is unchanged.
    pub fn at_unmeasured_boundary(mut self) -> AlError {
        if self.global_text {
            self.origin = ErrorOrigin::Unknown;
            self.text_read_hit = None;
        }
        self
    }
}

/// The .NET exception type behind an error, for `GetLastErrorObject`. Only the kinds the corpus pins are named
/// (corpus:"LT LEO Tests"); an error raised any other way is
/// `Unknown` and `GetLastErrorObject` refuses it, naming the code.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum ExceptionKind {
    #[default]
    Unknown,
    /// `Error('literal', args)`: NavNCLDialogException, code `Dialog` (corpus:"LT LEO Tests").
    Dialog,
    /// `Error(Text, ...)` with a text that is not a literal (a Label, a variable): assumed the same exception.
    DialogComputed,
    /// A failed `BindSubscription` or `UnbindSubscription` (`unbind`): NavNCLEventBindingException, no inner exception; set
    /// only by al-vm `dispatch.rs` `binding_error` (assumption `subscription-failure-last-error`). `raised`: the statement
    /// form, whose .NET trace goes on past the two platform frames.
    EventBinding { unbind: bool, raised: bool },
    /// `Get` without a row: NavCSideRecordNotFoundException, code `DB:RecordNotFound` (corpus:"LT LEO Tests"/GetLastErrorObject_AfterGetWithoutRow).
    RecordNotFound,
    /// A division by zero: NavALException with an inner exception, code `AL:DivideByZero` (corpus:"LT LEO Tests"/GetLastErrorObject_AfterDivisionByZero).
    DivideByZero,
    /// Set by `ClearLastError`: no error, as opposed to the default of a session where no error has happened yet.
    Cleared,
    /// A .NET exception of a DotNet call whose text is pinned: NavNCLDotNetInvokeException, the .NET exception as its inner
    /// exception (al-vm `dotnet/invoke_exception.rs`).
    DotNetInvoke,
    /// The inconsistency error a guarded run end raised for a page-view record argument (al-vm
    /// `consistent_marks/page_view.rs`): read by the test page's action error code; `GetLastErrorObject` refuses it.
    ConsistentPageViewEnd,
    /// `RecordRef.Get` of a RecordId of no table with the result used: NavMetadataNotFoundException, its Message the text
    /// with a line break for each backslash (al-vm `refs.rs` `rr_get_record_id_no_table`; corpus PR 1877,
    /// RecordRefGetNoTableErrorObject.al:77, :102, :157, :182; assumption `recordref-get-record-id-no-table-error`).
    MetadataNotFound,
    /// The same Get as a statement, from a caller corpus PR 1906 measures (al-vm `missing_object.rs`
    /// `missing_table_of_record_ref_get`): a NavALException whose Message is the text, on every version
    /// (RecordRefGetCallerName.al:160-161, :2150-2151); only `Message` and `GetType` are served.
    MissingObject,
    /// The copy-filters error `SetTableView` raises for a record of another table (al-vm `pages/page_var_view.rs`):
    /// code `DB:Ok`, and `TestWrapped:CSide` once it leaves a test page's action (al-vm `pages/actions.rs`).
    CopyAllFilters,
}

/// How the text of `Error(Text, ...)` or `FieldError(Field, Text)` is written in the code: the text `GetLastErrorText(true)`
/// answers depends on it (corpus:"LT Err Text Exclude Label", error-handling/
/// lt-last-error-text-forms/). Lowering decides it from the syntax.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ErrorTextForm {
    /// A string literal.
    Literal,
    /// A Label or TextConst variable of the object.
    Constant,
    /// A Text or Code variable of the routine, a concatenation with `+` or a `StrSubstNo` call.
    Computed,
    /// Any other form: the flag's text for it is not pinned.
    Other,
}

/// How an error was raised, for the text `GetLastErrorText(true)` answers (corpus
/// corpus:"LT P86 Last Error", corpus:"LT P70 LastErr Flag Rt",
/// corpus:"LT PnF LastErr Flag"). An origin the corpus does not pin is `Unknown` and refused.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub enum ErrorOrigin {
    #[default]
    Unknown,
    /// The flag leaves the text as it is (a runtime error without customer content: a division by zero, an empty table).
    SameText,
    /// The text the flag answers instead (the personal data removed from it).
    Redacted(String),
}

/// The text of `Error(ErrorInfo)` for the flag (corpus:"LT P86 Last Error"/ErrorInfo_CustomerContent, corpus:"LT P86 Last Error"/ErrorInfo_OtherClassifications, corpus:"LT P86 Last Error"/ErrorInfo_DefaultClassification, corpus:"LT P86 Last Error"/ErrorInfo_CustomDimensions, corpus:"LT P86 Last Error"/ErrorInfo_DimensionsAndCustomerContent).
pub const PERSONAL_DATA_REMOVED: &str = "This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.";

/// The text of `Error('literal', args)` for the flag (corpus:"LT P86 Last Error"/PlainError_Exclude, corpus:"LT PnF LastErr Flag"/Flag_ErrorWithArgument, corpus:"LT PnF LastErr Flag"/Flag_ErrorPlain).
pub const USE_ERROR_WITH_A_TEXT_CONSTANT: &str = "Use ERROR with a text constant to improve telemetry details";

/// Raises an AL error with a pinned text and code, and the pinned text `GetLastErrorText(true)` answers for it.
pub fn raise_redacted<T>(message: impl Into<String>, code: &str, redacted: impl Into<String>) -> Result<T, Signal> {
    Err(Signal::Error(Box::new(AlError {
        message: message.into(),
        code: code.into(),
        origin: ErrorOrigin::Redacted(redacted.into()),
        ..Default::default()
    })))
}

/// The text `GetLastErrorText(true)` answers for an error .NET raised without a privacy classification
/// (corpus:"ERR LastErr Codes Test"/ArgumentOutOfRange_ExcludeFlag, corpus:"ERR LastErr Codes Test"/Dictionary_ExcludeFlag). Only measured raise sites carry it.
pub const NOT_CLASSIFIED: &str =
    "Message not shown because the NavBaseException constructor was used without privacy classification";

/// Raises an AL error with a pinned text and code whose text `GetLastErrorText(true)` leaves as it is. Only for a raise site
/// the corpus measured for the flag (the caller cites it); every other site raises with `raise` and the flag refuses.
pub fn raise_same_text<T>(message: impl Into<String>, code: &str) -> Result<T, Signal> {
    Err(Signal::Error(Box::new(AlError {
        message: message.into(),
        code: code.into(),
        origin: ErrorOrigin::SameText,
        ..Default::default()
    })))
}

/// `r` with the origin `origin` on its AL error, for a measured raise site whose error a shared helper builds.
pub fn with_origin<T>(r: Result<T, Signal>, origin: ErrorOrigin) -> Result<T, Signal> {
    r.map_err(|s| match s {
        Signal::Error(mut e) => {
            e.origin = origin;
            Signal::Error(e)
        }
        other => other,
    })
}

/// `s` as the error of a raise site whose `GetLastErrorText(true)` text corpus PR 2462 measured: the flag answers `origin`
/// through assumption `last-error-flag-runtime-errors`. Only that reader marks it. Each caller cites its cell; a signal
/// that is no AL error is unchanged.
pub fn flag_measured(mut s: Signal, origin: ErrorOrigin) -> Signal {
    if let Signal::Error(e) = &mut s {
        e.origin = origin;
        e.text_read_hit = Some(crate::assumptions::Assumption::LastErrorFlagRuntimeErrors);
    }
    s
}

/// [`flag_measured`] where the flag leaves the text as it is.
pub fn flag_same_text(s: Signal) -> Signal {
    flag_measured(s, ErrorOrigin::SameText)
}

/// Refuses what the runtime does not implement (ADR-071 decision 4: the one helper; do not add a private copy). Takes
/// free text (key `legacy`) or a keyed refusal: `unsupported(refuse!(keys::NAME, "text {}", value))`.
pub fn unsupported<T>(what: impl Into<Refusal>) -> Result<T, Signal> {
    Err(Signal::unsupported(what))
}

/// Raises "The date is not valid." (code DateInvalid). Each caller cites the pin of its raise site.
pub(crate) fn date_invalid<T>() -> Result<T, Signal> {
    raise("The date is not valid.", "DateInvalid")
}

/// Raises "The operation cannot be performed on a closing date value." (code ClosingDateOperation; the text and code of a
/// for loop over a closing date, corpus:"LT SyT Control Flow"/QX_ForLoop_DateControlVariable). Each caller cites the pin of its raise site.
pub fn closing_date_operation<T>() -> Result<T, Signal> {
    raise(
        "The operation cannot be performed on a closing date value.",
        "ClosingDateOperation",
    )
}

/// The text of the InvalidGuidFormat error: a text that is no Guid where a Guid is needed (corpus:"W7 Scalars"/TextToGuid_AssignmentForms).
pub const INVALID_GUID_FORMAT: &str = "Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits.";

/// Raises the InvalidGuidFormat error. Each caller cites the pin of its raise site.
pub fn invalid_guid_format<T>() -> Result<T, Signal> {
    raise(INVALID_GUID_FORMAT, "InvalidGuidFormat")
}

/// Raises an AL error with a pinned text and code.
pub fn raise<T>(message: impl Into<String>, code: &str) -> Result<T, Signal> {
    // A division by zero carries no customer content: the flag leaves its text (corpus:"LT P86 Last Error"/RuntimeError_Other `div_excl`).
    let (origin, exception) = if code == "AL:DivideByZero" {
        (ErrorOrigin::SameText, ExceptionKind::DivideByZero)
    } else {
        (ErrorOrigin::Unknown, ExceptionKind::Unknown)
    };
    Err(Signal::Error(Box::new(AlError {
        message: message.into(),
        code: code.into(),
        origin,
        exception,
        ..Default::default()
    })))
}

/// Marks the error of `r` as raised by the use of an interface value ([`RaisedBy::interface_use`]).
pub fn interface_use<T>(r: Result<T, Signal>) -> Result<T, Signal> {
    r.map_err(|s| match s {
        Signal::Error(mut e) => {
            e.raised_by.interface_use = true;
            Signal::Error(e)
        }
        other => other,
    })
}

/// Marks the error of `r` as raised from the error collection ([`RaisedBy::collection`] is `how`).
pub fn mark_collection<T>(r: Result<T, Signal>, how: Collection) -> Result<T, Signal> {
    if let Err(Signal::Error(mut e)) = r {
        e.raised_by.collection = how;
        return Err(Signal::Error(e));
    }
    r
}

/// Non-local control flow (ADR-002, ADR-011).
#[derive(Debug, Clone)]
pub enum Signal {
    Error(Box<AlError>),
    Exit(Option<Value>),
    Break,
    /// `continue`: go on with the next round of the innermost loop.
    Continue,
    /// Behaviour the runtime does not implement yet, met at run time (an edge
    /// case no corpus test pins). The runner reports the test as not run.
    /// ADR-071: the refusal carries a key (`legacy` for free text) and the text.
    Unsupported(Refusal),
    /// An error BC raises that no AL code catches (a .NET exception): it passes `asserterror`, a TryFunction,
    /// `Codeunit.Run`, a page background task and an isolated event, which match [`Signal::Error`] only, and the test
    /// fails with its message. A reader that asks whether the code raised at all uses [`Signal::raised`].
    Uncatchable(Box<AlError>),
}

impl Signal {
    /// The error BC raised in the code that ran, catchable ([`Signal::Error`]) or not ([`Signal::Uncatchable`]);
    /// `None` for control flow and a refusal.
    pub fn raised(&self) -> Option<&AlError> {
        match self {
            Signal::Error(e) | Signal::Uncatchable(e) => Some(e),
            _ => None,
        }
    }

    /// A refusal from free text (ADR-071 decision 5: the key `legacy`) or a keyed `Refusal`.
    #[cold]
    #[inline(never)]
    pub fn unsupported(what: impl Into<Refusal>) -> Signal {
        Signal::Unsupported(what.into())
    }
}

/// The builtins an error of `Error(<global Text or Code variable>)` leaves with its mark: the raise itself and the transfers the
/// probe cells measured (corpus PR 2326, `GlobalTextErrorForms.al`): `Codeunit.Run`, a table trigger through `Insert`, `Modify`,
/// `Delete`, `DeleteAll`, `Rename` or `Validate` (a table field's OnValidate), `Xmlport.Export`, a page's OnOpenPage and OnAfterGetRecord through `TestPage.OpenView`.
/// A procedure call, an event, `asserterror` and a TryFunction are no builtin and keep the mark. Every other builtin (a Message
/// or Confirm handler, `TestPage.Invoke`, `SetValue` or `OpenNew`, a report, an xmlport, a query, `RecordRef` and `FieldRef`
/// operations ...) is a boundary no cell measured: the mark goes.
const MARK_KEPT_BY: &[&str] = &[
    "Dialog.ErrorGlobalText",
    "Dialog.ErrorGlobalTextPinned",
    "Codeunit.Run",
    "Record.Insert",
    "Record.Modify",
    "Record.Delete",
    "Record.Validate",
    "Record.Rename",
    "Record.DeleteAll",
    "Xmlport.Export",
    "TestPage.OpenView",
];

/// `r`, the result of builtin `id`, as the error leaves it: the error notes `id` as the call that raised it
/// ([`AlError::note_raised_by`]), and an error of a global Text or Code variable keeps its answer only through the builtins of
/// [`MARK_KEPT_BY`] (`AlError::at_unmeasured_boundary` drops it).
pub fn leave_builtin<T>(id: crate::builtin_id::BuiltinId, r: Result<T, Signal>) -> Result<T, Signal> {
    match r {
        Err(Signal::Error(mut e)) => {
            e.note_raised_by(id);
            let name = id.name().split('#').next().unwrap_or_default();
            if e.global_text && !MARK_KEPT_BY.contains(&name) {
                Err(Signal::Error(Box::new(e.at_unmeasured_boundary())))
            } else {
                Err(Signal::Error(e))
            }
        }
        r => r,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A fresh error that stands for another one (a report column's wrapped error) carries its assumption marks.
    #[test]
    fn an_error_standing_for_another_keeps_its_marks() {
        use crate::assumptions::Assumption;
        let inner = AlError {
            read_hits: crate::assumptions::HitBits::EMPTY.with(Assumption::MediaImportEmptyStream),
            code_read_hit: Some(Assumption::AutorollbackCommitErrorCode),
            text_read_hit: Some(Assumption::ErrorGlobalTextForms),
            ..Default::default()
        };
        let e = AlError::default().with_marks_of(&inner);
        assert!(e.read_hits.has(Assumption::MediaImportEmptyStream));
        assert_eq!(e.code_read_hit, Some(Assumption::AutorollbackCommitErrorCode));
        assert_eq!(e.text_read_hit, Some(Assumption::ErrorGlobalTextForms));
    }

    /// Issue 9985: an error's frames cost one pointer and no allocation until it unwinds, and `Signal` (what moves through
    /// every `Result` of the VM) does not grow with `AlError`, which it boxes. Measured on 64-bit: `AlError` 176 bytes
    /// before the field, 184 with it; `Signal` 40 both times.
    #[test]
    #[cfg(target_pointer_width = "64")]
    fn the_frames_cost_one_pointer_and_signal_keeps_its_size() {
        assert_eq!(std::mem::size_of::<ErrorFrames>(), 8);
        assert_eq!(std::mem::size_of::<Signal>(), 40);
        assert!(AlError::default().frames().is_empty());
    }

    /// Issue 9985, review: two errors that differ only in their frames are equal. AL code cannot read the frames, and
    /// the background-task code compares two errors to decide whether a later last-error read is flagged.
    #[test]
    fn errors_that_differ_only_in_their_frames_are_equal() {
        let frame = |pos| ErrorFrame {
            object: 1,
            routine: 0,
            pos,
        };
        let (mut a, mut b) = (AlError::default(), AlError::default());
        a.push_frame(frame(3));
        b.push_frame(frame(7));
        assert_eq!(a, b);
        assert_eq!(a, AlError::default());
        b.message = "boom".into();
        assert_ne!(a, b);
    }
}

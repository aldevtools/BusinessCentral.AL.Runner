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
    /// The text main gave for the error where `message` is a measured text that a reader the probes did not measure must
    /// not see: the failure text a TestRunner's OnAfterTestRun reads (`read_after_test_run`; assumption
    /// `errorinfo-internal-text`). `None`: it is `message`.
    pub main_text: Option<String>,
    /// How main raised the error where `origin` is a measured one that a reader the probes did not measure must not see (the same
    /// reader as `main_text`). `None`: it is `origin`.
    pub main_origin: Option<ErrorOrigin>,
    /// BC gives the error no AL call stack: `GetLastErrorCallStack` answers `''` (every other reader keeps the frames the VM
    /// adds). Set only at measured raise sites: `RecordRef.Get` of a RecordId of no table and of a blank RecordId
    /// (format-evaluate/RecordRefGetNoTableLastError.al:119-355, RecordRefGetNoTableForms.al:92-1010, corpus PR 1877). Its
    /// readers, `GetLastErrorCallStack` and `GetLastErrorText(true)`, mark assumption `recordref-get-record-id-no-table-error`.
    pub stackless: bool,
    /// The assumptions whose answer is the text, code or frames of this error where the rest of the call kept main's answer:
    /// each reader of the last error marks them (`AlError::mark_read`), so a test that reads only the call's result stays
    /// clean. Set only for a key value Evaluate into a RecordId rejects where main rejected the text too (al-vm
    /// `recordid_key_values.rs` `measured_key_values`, `refs.rs` `evaluate_record_id_text` on the number path).
    pub read_hits: crate::assumptions::HitBits,
}

impl AlError {
    /// Marks the assumptions of `read_hits`: every reader of the last error (`GetLastErrorText`, `GetLastErrorCode`,
    /// `GetLastErrorCallStack`, `GetLastErrorObject`) calls it.
    pub fn mark_read(&self) {
        crate::assumptions::add_hit_bits(self.read_hits);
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
        e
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
}

impl Signal {
    /// A refusal from free text (ADR-071 decision 5: the key `legacy`) or a keyed `Refusal`.
    #[cold]
    #[inline(never)]
    pub fn unsupported(what: impl Into<Refusal>) -> Signal {
        Signal::Unsupported(what.into())
    }
}

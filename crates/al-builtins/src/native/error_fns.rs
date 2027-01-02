use super::*;

pub(super) fn get_last_error_text(ctx: &mut dyn Ctx, _: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let e = ctx.last_error();
    e.mark_read();
    if let Some(text) = e.exact_text {
        return Ok(Value::Text(text));
    }
    refuse_unpinned_text(&e, "GetLastErrorText")?;
    Ok(Value::Text(e.message.into()))
}

/// `GetLastErrorText(true)`: the text with the personal data removed. Which text depends on how the error was raised; the
/// pinned origins are in [`ErrorOrigin`]. No error pending, or an empty text, answers the empty text (corpus:"LT P86 Last Error"/ErrorInfo_CustomerContent
/// `cleared_excl`, corpus:"LT P86 Last Error"/PlainError_Exclude#'empty_excl' `empty_excl`, corpus:"LT P86 Last Error"/CallStack_NoError#'text_excl' `text_excl`); an origin the corpus does not pin is refused.
pub(super) fn get_last_error_text_without_customer_content(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    a: &mut [Value],
) -> Result<Value, Signal> {
    if matches!(a.first(), Some(Value::Boolean(false))) {
        return get_last_error_text(ctx, r, &mut []);
    }
    let mut e = ctx.last_error().for_unmeasured_reader();
    ctx.redacted_text_read(&e)?;
    // The redacted text stays English, so it does not rely on the worded one.
    let worded = crate::assumptions::HitBits::EMPTY.with(crate::assumptions::Assumption::RecordGetMissLanguage);
    e.text_hits = e.text_hits.without(worded);
    e.mark_read();
    refuse_unpinned_text(&e, "GetLastErrorText(true)")?;
    if e.stackless {
        // RecordRef.Get of a RecordId of no table or of a blank RecordId: the text (`ErrorOrigin::SameText`), where main
        // refused (corpus PR 1877, RecordRefGetNoTableForms.al:92-1010).
        crate::assumptions::assume(crate::assumptions::Assumption::RecordRefGetRecordIdNoTableError);
    }
    if e.message.is_empty() {
        return Ok(Value::Text(String::new().into()));
    }
    if let Some(a) = e.text_read_hit {
        crate::assumptions::assume(a);
    }
    match e.origin {
        ErrorOrigin::SameText => Ok(Value::Text(e.message.into())),
        ErrorOrigin::Redacted(t) => Ok(Value::Text(t.into())),
        ErrorOrigin::Unknown => unsupported(format!(
            "GetLastErrorText(true) of an error raised in a way the corpus does not pin for the flag (code {})",
            e.code
        )),
    }
}

pub(super) fn get_last_error_code(ctx: &mut dyn Ctx, _: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let e = ctx.last_error();
    e.mark_read_beside_text();
    if let Some(a) = e.code_read_hit {
        crate::assumptions::assume(a);
    }
    refuse_unpinned(&e, "GetLastErrorCode")?;
    // Only the reader of the code sees this one: the other readers of `code` are unmeasured with it and keep main's.
    if e.code_read_hit == Some(crate::assumptions::Assumption::RelationWhereSelfCode) && e.code == "DB:RecordNotFound" {
        return Ok(Value::Text("DB:PrimRecordNotFound".into()));
    }
    Ok(Value::Text(e.code.into()))
}

/// Slots of the state of a last-error exception object (`DotNetKind::Internal`): the message, the AL call stack
/// text (`GetLastErrorCallStack` form without the trailing backslashes, `\n` between frames; may be empty).
pub const EXC_MESSAGE: usize = 0;
pub const EXC_CALL_STACK: usize = 1;
/// The error code, kept only for a NavNCLDotNetInvokeException: its inner exception follows from it.
pub const EXC_CODE: usize = 2;

/// `GetLastErrorObject()`: the last error as the .NET exception BC holds, or null when there is none.
/// Pinned by corpus:"LT LEO Tests" for `Error('literal', args)`
/// (corpus:"LT LEO Tests"), `Get` without a row (corpus:"LT LEO Tests"/GetLastErrorObject_AfterGetWithoutRow) and a division by zero (corpus:"LT LEO Tests"/GetLastErrorObject_AfterDivisionByZero); null after `ClearLastError`
/// (corpus:"LT LEO Tests"/GetLastErrorObject_AfterClearLastError_EachFieldGuarded), and in a page background task's worker before an error of its own (corpus PR 1516,
/// BgTaskWorkerLastErrorObject.al:91, :103). Any other error is refused, naming its code.
pub(super) fn get_last_error_object(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    _: &mut [Value],
) -> Result<Value, Signal> {
    use crate::dotnet_sigs::{
        AL_EXCEPTION, METADATA_NOT_FOUND_EXCEPTION, MISSING_OBJECT_EXCEPTION, NCL_DIALOG_EXCEPTION,
        NCL_DOTNET_INVOKE_EXCEPTION, NCL_EVALUATE_EXCEPTION, NCL_EVENT_BINDING_EXCEPTION, RECORD_NOT_FOUND_EXCEPTION,
        TEST_FIELD_EXCEPTION,
    };
    let e = ctx.last_error().for_unmeasured_reader();
    e.mark_read();
    refuse_unpinned(&e, "GetLastErrorObject")?;
    if e.message.is_empty() && e.code.is_empty() {
        if e.exception != ExceptionKind::Cleared && !ctx.session_without_error() {
            return unsupported(
                "GetLastErrorObject before any error happened in the session (what BC answers is not pinned; only the answer after ClearLastError is)",
            );
        }
        return Ok(Value::DotNet(Rc::new(crate::value::DotNetObject::new(
            crate::value::DotNetKind::Internal {
                type_name: crate::dotnet_sigs::NULL_EXCEPTION.into(),
                state: std::cell::RefCell::new(Vec::new()),
            },
        ))));
    }
    let type_name = match e.exception {
        ExceptionKind::Dialog => NCL_DIALOG_EXCEPTION,
        // Error(Label, ...) and Error(Variable) raise the same exception as a literal (corpus:"LT LEK Tests"/Kind_ErrorWithLabel,
        // _ErrorWithTextVariable, _ErrorWithErrorInfo).
        ExceptionKind::DialogComputed => NCL_DIALOG_EXCEPTION,
        ExceptionKind::RecordNotFound => RECORD_NOT_FOUND_EXCEPTION,
        ExceptionKind::DivideByZero => AL_EXCEPTION,
        // Corpus PR 1365 (open), onprem-dotnet corpus:"DnExc Outcome"; set only by al-vm
        // `dotnet/invoke_exception.rs` under its assumption.
        ExceptionKind::DotNetInvoke => NCL_DOTNET_INVOKE_EXCEPTION,
        // Set only by al-vm `refs.rs` `rr_get_record_id_no_table` (corpus PR 1877, RecordRefGetNoTableErrorObject.al).
        ExceptionKind::MetadataNotFound => METADATA_NOT_FOUND_EXCEPTION,
        ExceptionKind::MissingObject => MISSING_OBJECT_EXCEPTION,
        ExceptionKind::EventBinding { .. } => {
            // The statement form's error carries no read mark, so the object marks it here.
            crate::assumptions::assume(crate::assumptions::Assumption::SubscriptionFailureLastError);
            NCL_EVENT_BINDING_EXCEPTION
        }
        // The class follows the error code for these (corpus:"LT LEK Tests"/Kind_FailingTestFieldWithValue, corpus:"LT LEK Tests"/Kind_FailingTestFieldWithoutValue,
        // _ModifyOfMissingRow, _DeleteOfMissingRow, _EvaluateWithoutReturnValue).
        ExceptionKind::Unknown if e.code == "Dialog" => NCL_DIALOG_EXCEPTION,
        ExceptionKind::Unknown if matches!(e.code.as_str(), "TestField" | "TestField:TargetInvocation") => {
            TEST_FIELD_EXCEPTION
        }
        ExceptionKind::Unknown if e.code == "Evaluate" => NCL_EVALUATE_EXCEPTION,
        ExceptionKind::Unknown if e.code == "DB:RecordNotFound" => RECORD_NOT_FOUND_EXCEPTION,
        ExceptionKind::Unknown
        | ExceptionKind::Cleared
        | ExceptionKind::ConsistentPageViewEnd
        | ExceptionKind::CopyAllFilters => {
            return unsupported(format!(
                "GetLastErrorObject after an error of code '{}' (the .NET exception BC holds for it is not pinned; only Error() with a text, Get without a row and a division by zero are)",
                if e.code == UNPINNED_ERROR {
                    "unpinned"
                } else {
                    e.code.as_str()
                }
            ));
        }
    };
    let message = e.exception_message.unwrap_or(e.message);
    // The object's stack is .NET's, which for a failed bind or unbind is not the AL one `GetLastErrorCallStack` answers.
    let stack = match e.exception {
        ExceptionKind::EventBinding { unbind, raised } => event_binding_trace(unbind, raised),
        _ => e.call_stack,
    };
    let mut state = vec![Value::Text(message.into()), Value::Text(stack.into())];
    if e.exception == ExceptionKind::DotNetInvoke {
        state.push(Value::Text(e.code.into()));
    }
    Ok(Value::DotNet(Rc::new(crate::value::DotNetObject::new(
        crate::value::DotNetKind::Internal {
            type_name: type_name.into(),
            state: std::cell::RefCell::new(state),
        },
    ))))
}

/// The frames of `Exception.ToString()` of a failed bind or unbind, one per line: the two platform frames, which are all
/// that a used Boolean result has wherever the call stands (measured in BC, assumption `subscription-failure-last-error`).
/// A raised one goes on with frames that name compiler-made classes and depend on what catches it: the untracked mark.
fn event_binding_trace(unbind: bool, raised: bool) -> String {
    let (method, session_method) = if unbind {
        ("UnBindSubscription", "ALUnbindSubscription")
    } else {
        ("BindSubscription", "ALBindSubscription")
    };
    let mut out = format!(
        "Microsoft.Dynamics.Nav.Runtime.NavCodeunit.{method}()\n\
         Microsoft.Dynamics.Nav.Runtime.ALSession.{session_method}(DataError errorLevel, Object codeunit)"
    );
    if raised {
        out.push('\n');
        out.push_str(super::UNTRACKED_CALL_STACK);
    }
    out
}

pub(super) fn get_last_error_call_stack(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    _: &mut [Value],
) -> Result<Value, Signal> {
    let e = ctx.last_error().for_unmeasured_reader();
    e.mark_read_beside_text();
    if e.stackless {
        crate::assumptions::assume(crate::assumptions::Assumption::RecordRefGetRecordIdNoTableError);
        return Ok(Value::Text(String::new().into()));
    }
    if e.call_stack.is_empty() && !(e.message.is_empty() && e.code.is_empty()) {
        // BC returns the AL frames of the error (corpus:"Test Codeunit Al Call Stack"). The VM adds
        // them as the error unwinds (al-vm/src/callstack.rs), so an error with no frame at all
        // (raised outside any AL routine) is the only one that gets here. The answer is non-empty,
        // as in BC, but its content is a marker that every text function refuses to read
        // ([`text_of`]), so a test that inspects the frames is not run while one that only calls
        // the function (corpus:"Test GetLastError") still passes.
        return Ok(Value::Text(UNTRACKED_CALL_STACK.to_string().into()));
    }
    if e.call_stack.is_empty() {
        return Ok(Value::Text(String::new().into()));
    }
    // The frames are separated by a backslash and the text ends with one, the runner's frames
    // below the test's (corpus:"Probe Session Callstack"/Callstack_InTriggersCodeunitRunsAndSubscribers).
    let mut out = String::with_capacity(e.call_stack.len() + 64);
    for frame in e.call_stack.split('\n') {
        out.push_str(frame);
        out.push('\\');
    }
    out.push_str(&ctx.runner_call_stack());
    Ok(Value::Text(out.into()))
}

/// `CodeCoverageRefresh()`: loads what was recorded into the Code Coverage tables. While logging is on a read of the table holds
/// nothing until this call or until logging stops; after logging stopped the call changes nothing (metadata/code-coverage/
/// corpus:"LT CodeCoverage Refresh": CodeCoverageRefresh_WhileLogging_Result, _AfterLoggingStopped_Result, _NeverLogging_Result).
pub(super) fn code_coverage_refresh(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    _: &mut [Value],
) -> Result<Value, Signal> {
    ctx.code_coverage_refresh()?;
    Ok(Value::Null)
}

pub(super) fn clear_last_error(ctx: &mut dyn Ctx, _: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    ctx.set_last_error(AlError {
        exception: ExceptionKind::Cleared,
        ..Default::default()
    });
    Ok(Value::Null)
}

/// `Error(Text, Args...)`. The code is `Dialog` (probes-needed: Microsoft's
/// test libraries and the corpus Assert's DialogTxt use it; no corpus test
/// pins it directly).
pub(super) fn error_text(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    error_text_with(ctx, args, ErrorTextForm::Literal)
}

/// `Error(Text, ...)` with a text written in a form whose flag text the corpus does not pin (a field, a global variable
/// of a shape `lower/error_global_text.rs` does not measure, a local Label).
pub(super) fn error_text_not_literal(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    error_text_with(ctx, args, ErrorTextForm::Other)
}

/// `Error(Label, ...)` and `Error(TextConst, ...)` of a global variable: the flag answers the text as written, before the
/// arguments are substituted (corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelNoArgs, corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelWithArgs, corpus:"LT Err Text Exclude Label"/ExcludeFlag_AsserterrorLabelAndStackAfterwards; lt-last-error-text-forms/
/// corpus:"LT LET TextConst"/ErrorTextConst_TryFunction_ExcludeFlag, corpus:"LT LET TextConst"/ErrorTextConst_Asserterror_ExcludeFlag).
pub(super) fn error_text_constant(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    error_text_with(ctx, args, ErrorTextForm::Constant)
}

/// `Error(<global Text or Code variable>)` of a shape al-sema `lower/error_global_text.rs` measures: the answers of the
/// computed form, the true reader marks assumption `error-global-text-forms`.
pub(super) fn error_text_global_text(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    error_text_with_hit(ctx, args, GlobalTextHit::Always)
}

/// `Error(<global Text variable>)` of the shape the corpus pins: as `error_text_global_text`, and the true reader marks nothing
/// when a TryFunction whose result is used caught the error it raised (corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag).
pub(super) fn error_text_global_text_pinned(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    error_text_with_hit(ctx, args, GlobalTextHit::UnlessCaughtByOwnTry)
}

/// `Error(Text, ...)` of a local Text or Code variable, a concatenation or a `StrSubstNo` call: the flag
/// answers what it answers for a literal (corpus:"LT LET TextVar"/ErrorTextVariable_TryFunction_ExcludeFlag, corpus:"LT LET TextVar"/ErrorTextVariable_Asserterror_ExcludeFlag; corpus:"LT Err Text Exclude Label"/ExcludeFlag_LabelWithArgs).
pub(super) fn error_text_computed(
    ctx: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    error_text_with(ctx, args, ErrorTextForm::Computed)
}

/// `Record.FieldError(Field, Label)` of a global Label or TextConst (`ErrorTextForm::Constant`).
pub(super) fn field_error_constant(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    ctx.field_error_with_form(r, args, ErrorTextForm::Constant)
}

/// `FieldRef.FieldError(Text)` of a string literal.
pub(super) fn field_error_literal(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    ctx.field_error_with_form(r, args, ErrorTextForm::Literal)
}

/// `Record.FieldError(Field, Text)` of a local Text or Code variable, a concatenation or a literal
/// (`ErrorTextForm::Computed`; a literal answers the same, corpus:"LT P86 Last Error"/FieldError_Exclude).
pub(super) fn field_error_computed(
    ctx: &mut dyn Ctx,
    r: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    ctx.field_error_with_form(r, args, ErrorTextForm::Computed)
}

/// Whether the true reader of an `Error(<global variable>)` marks assumption `error-global-text-forms`.
#[derive(Clone, Copy)]
enum GlobalTextHit {
    /// A form that is not a global variable's.
    No,
    Always,
    /// The pinned shape: not when a TryFunction whose result is used caught the error it raised.
    UnlessCaughtByOwnTry,
}

pub(super) fn error_text_with(ctx: &mut dyn Ctx, args: &mut [Value], form: ErrorTextForm) -> Result<Value, Signal> {
    raise_error_text(ctx, args, form, GlobalTextHit::No)
}

fn error_text_with_hit(ctx: &mut dyn Ctx, args: &mut [Value], hit: GlobalTextHit) -> Result<Value, Signal> {
    raise_error_text(ctx, args, ErrorTextForm::Computed, hit)
}

fn raise_error_text(
    ctx: &mut dyn Ctx,
    args: &mut [Value],
    form: ErrorTextForm,
    hit: GlobalTextHit,
) -> Result<Value, Signal> {
    ctx.error_text_raise()?;
    let template = text_arg(args, 0)?;
    let values = super::messages::composite_args(ctx, &args[1..])?;
    let mut message = substitute(&template, &values, ctx)?;
    // The error text of `Error(Text)` without arguments shows a CR LF as one backslash (corpus:"LT SyT Message"/LT_BU_Message_BackslashAndAppendLine:
    // 17 characters), and so does a CR LF in an argument, alone, between other text
    // or after a backslash the text holds (corpus:"LT SyT Message"/PYC_Error_CrLfAndLoneCrLf: `a\b`, `xa\by`, `p\q a\b`). A
    // CR LF in the text itself next to arguments is not pinned.
    if message.contains("\r\n") {
        if args.len() > 1 && template.contains("\r\n") {
            return unsupported(
                "Error with arguments whose own text holds a CR LF: the error text is not pinned (docs/probes-needed.md)",
            );
        }
        message = message.replace("\r\n", "\\");
    }
    let (origin, exception) = match form {
        ErrorTextForm::Literal => (
            ErrorOrigin::Redacted(USE_ERROR_WITH_A_TEXT_CONSTANT.into()),
            ExceptionKind::Dialog,
        ),
        ErrorTextForm::Computed => (
            ErrorOrigin::Redacted(USE_ERROR_WITH_A_TEXT_CONSTANT.into()),
            ExceptionKind::DialogComputed,
        ),
        // A CR LF in the label is not pinned for the flag.
        ErrorTextForm::Constant if !template.contains("\r\n") => (
            ErrorOrigin::Redacted(template.to_string()),
            ExceptionKind::DialogComputed,
        ),
        ErrorTextForm::Constant | ErrorTextForm::Other => (ErrorOrigin::Unknown, ExceptionKind::DialogComputed),
    };
    let text_read_hit = match hit {
        GlobalTextHit::Always => Some(crate::assumptions::Assumption::ErrorGlobalTextForms),
        GlobalTextHit::UnlessCaughtByOwnTry if !ctx.raised_in_own_used_try() => {
            Some(crate::assumptions::Assumption::ErrorGlobalTextForms)
        }
        GlobalTextHit::UnlessCaughtByOwnTry | GlobalTextHit::No => None,
    };
    // Decided here, not from the text later: a trigger boundary may rewrite the text of an `Error('')`.
    let bare_literal = matches!(form, ErrorTextForm::Literal) && args.len() == 1 && !message.is_empty();
    Err(Signal::Error(Box::new(AlError {
        message,
        code: "Dialog".into(),
        origin,
        exception,
        text_read_hit,
        global_text: !matches!(hit, GlobalTextHit::No),
        bare_literal,
        ..Default::default()
    })))
}

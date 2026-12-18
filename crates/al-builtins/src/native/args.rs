use super::*;

pub(super) fn vm_only(_: &mut dyn Ctx, _: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    unsupported("a builtin the VM runs itself")
}

pub(super) fn int_arg(args: &[Value], i: usize) -> Option<i64> {
    match args.get(i)? {
        Value::Integer(n) => Some(i64::from(*n)),
        Value::BigInteger(n) => Some(*n),
        Value::Byte(n) => Some(i64::from(*n)),
        Value::Char(n) => Some(i64::from(*n)),
        // An Option takes the place of an Integer (corpus:"LT P98 OptCopyStr": CopyStr('abcdef', Opt)).
        Value::Option(n, _) => Some(i64::from(*n)),
        _ => None,
    }
}

/// `System.HeldDecimalAsInteger#1`: the argument of an Integer parameter of a builtin that is a Variant (al-sema
/// `lower::call`). A Variant that holds a Decimal converts as a checked cast to Integer: a whole value converts, a fraction
/// or a value past Int32 raises ConversionCast with the value as written, no rounding (assumption `decimal-in-integer-parameter`,
/// corpus pull request 2110, ArgVariantFormat.al, ArgVariantCopyStr.al, ArgVariantOther.al). A BigInteger within Int32 converts too (`List.Get(V)`, ArgVariantOther.al `ListGet_VBig3`). A Variant that holds anything
/// else reaches the builtin as it is: no cell measures another kind.
pub(super) fn held_decimal_as_integer(
    _: &mut dyn Ctx,
    _: Option<&mut Value>,
    args: &mut [Value],
) -> Result<Value, Signal> {
    let v = args.first().cloned().unwrap_or(Value::Null);
    let holds_int32_big = matches!(v, Value::BigInteger(n) if i32::try_from(n).is_ok());
    if matches!(v, Value::Decimal(_)) || holds_int32_big {
        crate::assumptions::assume(crate::assumptions::Assumption::DecimalInIntegerParameter);
        return crate::ops::convert(v, &crate::value::RtType::Integer);
    }
    Ok(v)
}

/// Text of a Text/Code/Char argument (Text parameters accept all three). Text that holds the
/// untracked call stack marker is refused, so its content is never silently wrong.
pub fn text_of(v: &Value) -> Option<crate::text::Txt> {
    match v {
        Value::Text(s) | Value::Code(s) if s.has_marker() => None,
        Value::Text(s) | Value::Code(s) => Some(s.clone()),
        Value::Char(c) => char::from_u32(u32::from(*c)).map(|c| c.to_string().into()),
        _ => None,
    }
}

/// Like [`text_of`], and a call stack text (it holds `CALL_STACK_MARK`) is carried: for a builtin that only stores or writes its
/// text argument and never looks at its characters, so the mark travels on with the text and every later read of it is refused
/// (al-runner issue 6853; the corpus pins that the call stack text of a collected error is not empty and round-trips through a
/// stream, corpus:"LT WD Call Stack To Blob"/WD_CallStack_Collected_ToWindowsBlob). Text that carries unread bytes (`CARRIED_TEXT_MARK`) is still refused.
pub fn text_of_carrying_call_stack(v: &Value) -> Option<crate::text::Txt> {
    match v {
        Value::Text(s) | Value::Code(s)
            if s.audited_str().contains(CALL_STACK_MARK) && !s.audited_str().contains(CARRIED_TEXT_MARK) =>
        {
            Some(s.clone())
        }
        // Rendered content reaches a native only where `rendered_text::guard` allows it (ADR-040 amendment 2026-11-12, A5).
        Value::Text(s) | Value::Code(s) if s.has_marker() && crate::rendered_text::carried(s.audited_str()) => {
            Some(s.clone())
        }
        _ => text_of(v),
    }
}

pub(super) fn text_arg(args: &[Value], i: usize) -> Result<crate::text::Txt, Signal> {
    // A Guid where a Text is expected is its text form, as in an assignment (types/guid/
    // corpus:"LT Guid As Text Argument": CopyStr, StrLen, UpperCase, StrPos, Notification.SetData and more; record/
    // corpus:"LT Y70 Probes"/GuidAsText_OtherFunctions, corpus:"LT Y70 Probes"/GuidAsText_RecordAndFormat, corpus:"LT Y70 Probes"/RecordGet_BooleanOnTextKey: EndsWith, LastIndexOf, Split, TextBuilder, Trim*, IndexOfAny, Replace, StrSubstNo).
    if let Some(Value::Guid(g)) = args.get(i) {
        return Ok(crate::format::format_guid(g).into());
    }
    args.get(i).and_then(text_of).map_or_else(
        || unsupported(format!("text argument {i} of type {}", args.get(i).describe())),
        Ok,
    )
}

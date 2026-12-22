use super::*;

/// A placeholder's text (`%1`, `#1`) under a session culture: a Text or Code is its text (measured on a de-DE
/// session on 2026-12-09: `StrSubstNo('%1.%2', 'NS', 'Nop')` gives `NS.Nop`); a Decimal, a Date, a Time or a
/// DateTime takes its measured `Format(value, 0, 0)` cell (`13,5671`); an Integer, a BigInteger, a Char and a Guid
/// take theirs, which a de-DE session measured on 2026-12-12 as the en-US text (`10000`, `A`,
/// `{11223344-5566-7788-99AA-BBCCDDEEFF00}`). A hash field (`#n`, `hash`) was measured only for a Text, a Code, an
/// Integer and a Guid: the other kinds refuse it. Every other kind refuses: no probe measured its placeholder under a
/// culture. A served cell records `SessionCultureDePlaceholders` as well as any `Format` assumption (review round 4).
fn placeholder_text(v: &Value, hash: bool, ctx: &dyn crate::format::FormatCtx) -> Result<String, Signal> {
    if let Some(culture) = ctx.session_culture() {
        match v {
            Value::Text(s) | Value::Code(s) => {
                crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDePlaceholders);
                return Ok(s.to_string());
            }
            // The hash width was measured for an Integer and a Guid only.
            Value::Integer(_) | Value::Guid(_) => {
                crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDePlaceholders);
                return try_format(v, 0, 0, ctx).map_err(Signal::unsupported);
            }
            // The percent placeholder was measured for these; no probe measured a hash width for them.
            Value::Decimal(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::BigInteger(_)
            | Value::Char(_)
                if !hash =>
            {
                crate::assumptions::assume(crate::assumptions::Assumption::SessionCultureDePlaceholders);
                return try_format(v, 0, 0, ctx).map_err(Signal::unsupported);
            }
            other => {
                return Err(crate::culture::refusal_named(
                    &format!("a placeholder of type {}", other.describe()),
                    culture,
                ));
            }
        }
    }
    try_format(v, 0, 0, ctx).map_err(Signal::unsupported)
}

/// `Message(String, Values...)`: the text is substituted like `StrSubstNo`
/// before it reaches the UI (corpus:"Test Message Handler"
/// Message_FormattedString_HandlerGetsFormatted).
pub(super) fn message(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let values = composite_args(ctx, &args[1..])?;
    let mut text = substitute(&text_arg(args, 0)?, &values, ctx)?;
    // A CR LF in the text or in an argument reaches the handler as one backslash (corpus:"LT SyT Message"/LT_BU_Message_BackslashAndAppendLine,
    // LT_BU_Message_BackslashAndAppendLine).
    if text.contains("\r\n") {
        text = text.replace("\r\n", "\\");
    }
    ctx.ui_message(text)?;
    Ok(Value::Null)
}

/// `Confirm(String, Default, Values...)`. Values are not substituted into the
/// question a handler sees (corpus:"Test Confirm Format Args"). An
/// omitted Default is false (docs/probes-needed.md).
pub(super) fn confirm(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let question = text_arg(args, 0)?;
    let default = match args.get(1) {
        None => false,
        Some(Value::Boolean(b)) => *b,
        Some(other) => return unsupported(format!("Confirm default {}", other.describe())),
    };
    Ok(Value::Boolean(ctx.ui_confirm(question.to_string(), default)?))
}

/// `StrMenu(Options, Default, Instruction)`. An omitted Default is 1 and an
/// omitted Instruction is empty (docs/probes-needed.md).
pub(super) fn str_menu(ctx: &mut dyn Ctx, _: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let options = text_arg(args, 0)?;
    let default = match args.get(1) {
        None => 1,
        Some(_) => int_arg(args, 1).map_or_else(|| unsupported("StrMenu default"), |n| Ok(n as i32))?,
    };
    let instruction = match args.get(2) {
        None => String::new(),
        Some(_) => text_arg(args, 2)?.to_string(),
    };
    Ok(Value::Integer(ctx.ui_str_menu(
        options.to_string(),
        default,
        instruction,
    )?))
}

/// The arguments of a substitution with each Record, RecordRef and FieldRef replaced by its `Format` text: BC writes such an
/// argument exactly as `Format` of it writes it, in StrSubstNo, Message and Error, with a literal, a Text or a Label template, and
/// a record in a Variant too (corpus:"FMT Record Subst Arg", every RecordArg_* test from corpus:"FMT Record Subst Arg"/RecordArg_KeyOnLastField_EmptyAndFilled;
/// al-runner issue 6922).
pub(super) fn composite_args(ctx: &mut dyn Ctx, args: &[Value]) -> Result<Vec<Value>, Signal> {
    args.iter()
        .map(|v| match ctx.format_composite(v) {
            Some(text) => Ok(Value::Text(text?.into())),
            None => Ok(v.clone()),
        })
        .collect()
}

/// `%n` replaced by `Format(arg n)`. A placeholder without an argument stays as written, `%0`, `%10` of one argument and a
/// `%` at the end of the text too; an argument is not scanned again (corpus:"LT VaT TextConst"/TextConst_StrSubstNo
/// `one_arg_only`, `no_args`, `pct10`, `pct0`, `pct5_not_given`, `pct_end`, `arg_has_percent`;
/// corpus:"Test Text Processing Contracts"/StrSubstNo_FewerArgsThanPlaceholders_NoError). `#n` fields are pinned for
/// `StrSubstNo` only ([`substitute_fields`]); here they are refused.
pub fn substitute(template: &str, args: &[Value], ctx: &dyn FormatCtx) -> Result<String, Signal> {
    substitute_with(template, args, ctx, false)
}

/// [`substitute`] that also fills `#n` fields, as `StrSubstNo` does (format-evaluate/
/// corpus:"LT P86 StrSubstNo"/Sub_FieldWidth, corpus:"LT TxB StrSubstNo"/SubstNoHash): a run of `#`, one digit
/// n and a run of `#` is a field as wide as that run (`#1` 2, `##1##` 5, `#1#1` is `#1#` then `1`). `Format(arg n)` fills
/// it from the left, padded with spaces; a value longer than the field gives `*` over the whole width. A field whose
/// digit is 0 or names no argument, a `#` run without a digit and `# 1` stay as written. Two or more digits are not
/// pinned and are refused.
pub fn substitute_fields(template: &str, args: &[Value], ctx: &dyn FormatCtx) -> Result<String, Signal> {
    substitute_with(template, args, ctx, true)
}

pub(super) fn substitute_with(
    template: &str,
    args: &[Value],
    ctx: &dyn FormatCtx,
    fields: bool,
) -> Result<String, Signal> {
    let b = template.as_bytes();
    if !fields && b.windows(2).any(|w| w[0] == b'#' && w[1].is_ascii_digit()) {
        return unsupported("a #n field in an Error or Message text (pinned for StrSubstNo only)");
    }
    let mut out = String::new();
    // `lit` is the start of the text not yet copied; `i` scans. The markers are ASCII, so every cut is a char boundary.
    let (mut lit, mut i) = (0, 0);
    while i < b.len() {
        match b[i] {
            b'%' => {
                out.push_str(&template[lit..i]);
                let rest = &template[i + 1..];
                // A number that starts with 0 is no placeholder (`%0`, `%01`, `%001` stay as written:
                // corpus:"LT P86 StrSubstNo"/Sub_Percent t11, t19, t20).
                let digits = if rest.starts_with('0') {
                    0
                } else {
                    rest.bytes().take_while(u8::is_ascii_digit).count()
                };
                let n: usize = rest[..digits].parse().unwrap_or(0);
                match args.get(n.wrapping_sub(1)).filter(|_| digits > 0 && n >= 1) {
                    Some(v) => out.push_str(&placeholder_text(v, false, ctx)?),
                    None => {
                        out.push('%');
                        out.push_str(&rest[..digits]);
                    }
                }
                i += 1 + digits;
                lit = i;
            }
            b'#' if fields => {
                let start = i;
                while i < b.len() && b[i] == b'#' {
                    i += 1;
                }
                let ds = i;
                while i < b.len() && b[i].is_ascii_digit() {
                    i += 1;
                }
                if i == ds {
                    continue;
                }
                if i - ds > 1 {
                    return unsupported("StrSubstNo with a #n field of more than one digit (not pinned)");
                }
                let n = usize::from(b[ds] - b'0');
                while i < b.len() && b[i] == b'#' {
                    i += 1;
                }
                let Some(v) = args.get(n.wrapping_sub(1)).filter(|_| n >= 1) else {
                    continue;
                };
                out.push_str(&template[lit..start]);
                let width = i - start;
                let text = placeholder_text(v, true, ctx)?;
                let len = text.encode_utf16().count();
                if len > width {
                    out.extend(std::iter::repeat_n('*', width));
                } else {
                    out.push_str(&text);
                    out.extend(std::iter::repeat_n(' ', width - len));
                }
                lit = i;
            }
            _ => i += 1,
        }
    }
    out.push_str(&template[lit..]);
    Ok(out)
}

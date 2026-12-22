//! An `InStream` or `OutStream` variable that holds no stream: one never created (`LibraryValue::Empty`) or one cleared
//! (`LibraryValue::ClearedStream`, `Clear` in native/values.rs). The corpus measured more uses of the first than of the second.

use crate::native::Signal;
use crate::value::{LibraryValue, RecordState, Value};

/// Whether a stream handle holds no stream, never created or cleared.
pub(crate) fn holds_no_stream(l: &LibraryValue) -> bool {
    matches!(l, LibraryValue::Empty | LibraryValue::ClearedStream)
}

/// `Length` and `ReadText` of an InStream that holds no stream raise NotInitialized, cleared
/// (corpus:"LT Y62 Gone InStream"/GoneStream_Clear `after clear`, `readtext after clear`, writer Y62) or never
/// created (corpus:"STR Uncreated Use Test"/UncreatedInStream_EveryMethod `in_length`, `in_readtext`).
pub(crate) fn refuse_cleared(r: Option<&Value>) -> Result<(), Signal> {
    match r {
        Some(Value::Library(_, h)) if holds_no_stream(&h.borrow()) => Err(crate::xml::uninitialized("InStream")),
        _ => Ok(()),
    }
}

/// `EOS`, `Position` and `Read(Text)` of an InStream that was never created raise NotInitialized
/// (corpus:"STR Uncreated Use Test"/UncreatedInStream_EveryMethod, corpus:"STR Uncreated Use Test"/UncreatedInStream_EveryMethod `in_eos`, `in_position`, `in_read`); of a cleared one they are
/// not measured and refused. `method` names the call for the refusal.
pub(crate) fn refuse_uncreated(r: Option<&Value>, method: &str) -> Result<(), Signal> {
    match r {
        Some(Value::Library(_, h)) => match &*h.borrow() {
            LibraryValue::Empty => Err(crate::xml::uninitialized("InStream")),
            LibraryValue::ClearedStream => Err(Signal::unsupported(format!(
                "InStream.{method} of a cleared stream (only a stream never created is pinned)"
            ))),
            _ => Ok(()),
        },
        _ => Ok(()),
    }
}

/// Whether `v` is a stream variable that was never created (not a cleared one).
pub(crate) fn never_created(v: Option<&Value>) -> bool {
    matches!(v, Some(Value::Library(_, h)) if matches!(&*h.borrow(), LibraryValue::Empty))
}

/// A write to, or a `CopyStream` from or into, a stream that was never created (`nav` names the stream that holds none:
/// `InStream` or `OutStream`). Used, `WriteText(Text)` and `Write(Integer)` answer 0 and `CopyStream` false, without writing
/// (corpus:"STR Uncreated Use Test"/TryOut, corpus:"STR Uncreated Use Test"/UncreatedOutStream_EveryMethod `out_writetext`, `out_write`; corpus:"STR Uncreated Use Test"/TryOut, corpus:"STR Uncreated Use Test"/UncreatedOutStream_EveryMethod
/// `out_copystream`; corpus:"STR Uncreated Use Test"/TryIn, corpus:"STR Uncreated Use Test"/UncreatedInStream_EveryMethod#'in_copystream' `in_copystream`); as a statement they raise NotInitialized (UncreatedStreams_StatementForms,
/// corpus:"STR Uncreated Use Test"/TryStatement, corpus:"STR Uncreated Use Test"/ObserveStatement, corpus:"STR Uncreated Use Test"/UncreatedStreams_StatementForms).
pub(crate) fn uncreated_result(used: bool, nav: &str, answer: Value) -> Result<Value, Signal> {
    if used {
        Ok(answer)
    } else {
        Err(crate::xml::uninitialized(nav))
    }
}

/// The NotInitialized error of a statement on a stream never created whose `GetLastErrorText(true)` corpus PR 2462
/// measured as the text itself (LTExRaiseSitesExcludeFlag.al `OutStreamUncreated_AssertError`,
/// `InStreamUncreated_AssertError`: `WriteText`, `Write(Integer)`, `Write(Text)`, `ReadText`, `Read(Integer)` and
/// `CopyStream` of two such streams). `r` is what the call gave; any other signal is unchanged.
pub(crate) fn measured_uncreated(r: Result<Value, Signal>) -> Result<Value, Signal> {
    r.map_err(crate::native::flag_same_text)
}

/// `InStream.ReadText` and `Read(Text)`: a cleared stream refuses; with one argument, one never created has the measured
/// flag text ([`measured_uncreated`]).
pub(crate) fn refuse_cleared_read_text(r: Option<&Value>, a: &[Value]) -> Result<(), Signal> {
    let cleared = refuse_cleared(r);
    if a.len() == 1 && never_created(r) {
        cleared.map_err(crate::native::flag_same_text)
    } else {
        cleared
    }
}

/// `InStream.Read(Integer)` as a statement on a stream never created ([`measured_uncreated`]).
pub(crate) fn read_integer_uncreated(r: Option<&Value>, a: &[Value], used: bool) -> Result<(), Signal> {
    if matches!(a, [Value::Integer(_)]) && !used && never_created(r) {
        return measured_uncreated(Err(crate::xml::uninitialized("InStream"))).map(|_| ());
    }
    Ok(())
}

/// `OutStream.WriteText` on a stream never created: `WriteText(Text)` is measured used and as a statement
/// ([`uncreated_result`]), `WriteText()` as a statement. `None`: the call goes on.
pub(crate) fn write_text_uncreated(r: Option<&Value>, a: &[Value], used: bool) -> Option<Result<Value, Signal>> {
    let measured = matches!(a, [Value::Text(_) | Value::Code(_)]) || (a.is_empty() && !used);
    (measured && never_created(r)).then(|| measured_uncreated(uncreated_result(used, "OutStream", Value::Integer(0))))
}

/// `OutStream.Write` on a stream never created: `Write(Integer)` is measured used and as a statement
/// ([`uncreated_result`]), `Write(Text)` as a statement. `None`: the call goes on.
pub(crate) fn write_uncreated(r: Option<&Value>, a: &[Value], used: bool) -> Option<Result<Value, Signal>> {
    let measured = matches!(a, [Value::Integer(_)]) || (matches!(a, [Value::Text(_)]) && !used);
    (measured && never_created(r)).then(|| measured_uncreated(uncreated_result(used, "OutStream", Value::Integer(0))))
}

/// `InStream.ResetPosition()` as a statement on an InStream never created raises NotInitialized naming NavInStream
/// (corpus:"LT UH Untouched Streams"/Untouched_InStream_ResetPosition `Untouched_InStream_ResetPosition`, step `inreset`
/// corpus:"LT UH Untouched Streams"/Try). Other forms and a cleared stream go on (and refuse there).
pub(crate) fn reset_uncreated(r: Option<&Value>, used: bool) -> Result<(), Signal> {
    if !used && never_created(r) {
        return Err(crate::xml::uninitialized("InStream"));
    }
    Ok(())
}

/// `CopyStream(OutStream, InStream)` with both streams never created: as a statement it raises NotInitialized naming NavInStream,
/// with the result used it answers false (tests/al-language/streams/instream-outstream/UhUntouchedStreams.al:108
/// `Untouched_CopyStream_BothUntouched_Statement`, :118 `_Value`; steps `copy_stmt`, `copy_value` :51-56).
pub(crate) fn copy_both_uncreated(used: bool) -> Result<Value, Signal> {
    uncreated_result(used, "InStream", Value::Boolean(false))
}

/// The `RecordState::unpinned_buffer` reason of a record after [`import_from_uncreated`] answered: what the record holds after
/// the import is not implemented (corpus:"LT UH Streams After Import" measures it), so its field, a write of it to the store and a copy of it refuse (al-vm `records.rs`
/// `unpinned_buffer_op` and `copy_refused_mark`, `interp.rs` `read_record_field`, `refs.rs` `gettable_record_copy`, `recmeta.rs`
/// `format_composite_value`) until a read fills the buffer again. A `Clear` of the variable keeps it.
pub const UNCREATED_IMPORT_BUFFER: &str = "a record after Media or MediaSet ImportStream from an InStream never created: what its field holds afterwards is not implemented (streams/instream-outstream/UhUntouchedStreamsAfter.al, codeunit 66995)";

/// `Media.ImportStream` and `MediaSet.ImportStream` with the result used, from an InStream never created into a field that holds
/// no media, with the arguments the probe passed, on the record the probe used: `Some` with the empty Guid
/// (tests/al-language/streams/instream-outstream/UhUntouchedStreams.al:128 `Untouched_InStream_Media_ImportStream`, :138
/// `_MediaSet_ImportStream`, :148 `_Media_ImportStream_NoName`; steps :58-72 `media_import` (InS, 'icon'), `media_import2` (InS,
/// 'icon', 'image/png'), `mediaset_import` (InS, 'icon')). The record (`receiver`, the record that holds
/// the field, from the call site in al-vm `exec/run.rs`) must be in the state of the probe's `Pic` (:37-40, :58-72), as
/// [`measured_receiver`] lists it (the key field the probe assigned is not checked). The record then
/// carries [`UNCREATED_IMPORT_BUFFER`]. `set`: a MediaSet. `None` to go on (the builtin
/// refuses an InStream never created).
pub fn import_from_uncreated(
    used: bool,
    set: bool,
    field_blank: bool,
    receiver: &mut RecordState,
    a: &[Value],
) -> Option<Value> {
    let text = |v: &Value, t: &str| matches!(v, Value::Text(s) if s.as_str() == t);
    let args_measured = match a {
        [s, d] => never_created(Some(s)) && text(d, "icon"),
        [s, d, m] if !set => never_created(Some(s)) && text(d, "icon") && text(m, "image/png"),
        _ => false,
    };
    if !(used && field_blank && args_measured && measured_receiver(receiver)) {
        return None;
    }
    receiver.unpinned_buffer = Some(UNCREATED_IMPORT_BUFFER);
    Some(Value::Guid([0; 16]))
}

/// The probe's `Pic` (corpus:"LT UH Untouched Streams"/Try): a record of a stored table that no Insert, Get or Find reached, in the
/// session's company, with no other unpinned buffer.
fn measured_receiver(r: &RecordState) -> bool {
    !r.temporary
        && !r.inserted
        && r.row_origin.is_none()
        && r.position.is_none()
        && r.company.is_none()
        && r.unpinned_buffer.is_none()
}

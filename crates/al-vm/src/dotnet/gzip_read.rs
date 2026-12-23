//! `GZipStream.Read(Byte[], Offset, Count)` and `GZipStream.CopyTo(MemoryStream)` on a decompressing stream
//! (corpus:"GZip DotNet Bad Trailer": how many bytes each call gives and where it raises). The decoder is `gzip_inflate`; the array
//! and the `MemoryStream` are objects of the .NET host.
//!
//! What corpus:"GZip DotNet Bad Trailer" does not pin runs through the assumption `gzip-read-content` (corpus PR 2641, which
//! adds 14 tests to that codeunit): the bytes themselves, Offset and Count and their errors, the array after a raise, calls after the end,
//! a raise or `Dispose`, a compressing stream, the target's position, and AL's `InStream`, which stays where it was.
//!
//! Refused, because no cell measures it: AL used the `InStream`, created it again or wrote its Blob between two calls (`Stamp`); an
//! `InStream` that reads no Blob; two faults in one call; an array other than `Byte[]`; a target other than a writable
//! `MemoryStream`; a call after a `CopyTo` that raised; a second `CopyTo`; `CopyTo(OutStream)` after a Read and `Dispose`.
//!
//! Entry points: `read`, `copy_to_memory`, `copy_rest_out`, `opened`, `copied_out`.

use super::compression::{is_compressing, is_disposed, source_of, touch};
use super::gzip_inflate::{Copied, ReadAnswer, Reader, invalid_data};
use super::policy::Access;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, raise, unsupported};
use al_builtins::stream_borrowed::{Stamp, peek_rest, stamp};
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use al_host::dotnet::{DotNetFailure, DotNetHandle, DotNetReply, DotNetTarget, DotNetValue};
use std::rc::Rc;

const BYTE_ARRAY: &str = "System.Byte[]";
const MEMORY_STREAM: &str = "System.IO.MemoryStream";

/// Where a decompressing `GZipStream` stands (`DotNetObject::native`).
struct Progress {
    /// The wrapped `InStream` after the last .NET call on it; `None` when it reads no Blob.
    seen: Option<Stamp>,
    stage: Stage,
}

enum Stage {
    /// No call read from it yet.
    Fresh,
    Reading(Box<Reader>),
    /// `CopyTo(OutStream)` copied everything.
    CopiedOut,
}

/// The progress of a `GZipStream` just made over `source`.
pub(super) fn opened(source: &Value) -> Box<dyn std::any::Any> {
    Box::new(Progress {
        seen: stamp(source),
        stage: Stage::Fresh,
    })
}

/// Runs `f` on the progress of `this`, after the check that AL left the wrapped `InStream` alone.
fn progress<T>(this: &DotNetObject, f: impl FnOnce(&mut Stage, &mut Value) -> Result<T, Signal>) -> Result<T, Signal> {
    let mut native = this.native.borrow_mut();
    let Some(p) = native.as_mut().and_then(|n| n.downcast_mut::<Progress>()) else {
        return unsupported("DotNet GZipStream without its reading state");
    };
    let mut source = source_of(this)?;
    let now = stamp(&source);
    if now.is_none() {
        return unsupported(
            "DotNet GZipStream.Read or CopyTo(MemoryStream) over an InStream that reads no Blob (not measured)",
        );
    }
    if now != p.seen {
        return unsupported(
            "a DotNet GZipStream whose InStream or Blob AL used after the GZipStream was made (what .NET reads then is not measured)",
        );
    }
    let done = f(&mut p.stage, &mut source);
    p.seen = stamp(&source);
    touch(this)?;
    done
}

/// The decoder of `stage`, made at the first call over what the `InStream` gives from the AL position on.
fn reader<'a>(stage: &'a mut Stage, source: &mut Value) -> Result<&'a mut Reader, Signal> {
    if let Stage::Fresh = stage {
        *stage = Stage::Reading(Box::new(Reader::new(peek_rest(source)?)));
    }
    match stage {
        Stage::Reading(r) => Ok(r),
        _ => unsupported("DotNet GZipStream.CopyTo(MemoryStream) after CopyTo(OutStream) (not measured)"),
    }
}

/// A `CopyTo(OutStream)` that ran before any Read copied the whole stream and moved the `InStream`.
pub(super) fn copied_out(this: &DotNetObject) -> Result<(), Signal> {
    if let Some(p) = (this.native.borrow_mut().as_mut()).and_then(|n| n.downcast_mut::<Progress>()) {
        p.seen = stamp(&source_of(this)?);
        p.stage = Stage::CopiedOut;
    }
    Ok(())
}

/// `CopyTo(OutStream)` after a Read: the rest of the stream; `None` when no Read ran.
pub(super) fn copy_rest_out(this: &DotNetObject, buffer: usize) -> Result<Option<Copied>, Signal> {
    let reading = (this.native.borrow().as_ref())
        .and_then(|n| n.downcast_ref::<Progress>())
        .is_some_and(|p| matches!(p.stage, Stage::Reading(_)));
    if !reading {
        return Ok(None);
    }
    if is_disposed(this)? {
        return unsupported("DotNet GZipStream.CopyTo(OutStream) after a Read and Dispose (not measured)");
    }
    assume(Assumption::GZipReadContent);
    progress(this, |stage, source| reader(stage, source)?.copy_rest(buffer)).map(Some)
}

/// What is wrong with a call before it reads: the .NET exception's text and its AL error code.
type CallFault = (&'static str, &'static str);

const DISPOSED: CallFault = (
    "Cannot access a disposed object.\nObject name: 'System.IO.Compression.GZipStream'.",
    "DotNetInvoke:ObjectDisposed",
);
const READ_WHILE_COMPRESSING: CallFault = (
    "Reading from the compression stream is not supported.",
    "DotNetInvoke:InvalidOperation",
);
const COPY_WHILE_COMPRESSING: CallFault = ("Specified method is not supported.", "DotNetInvoke:NotSupported");
const CLOSED_TARGET: CallFault = (
    "Cannot access a closed Stream.\nObject name: 'MemoryStream'.",
    "DotNetInvoke:ObjectDisposed",
);
const NEGATIVE_OFFSET: CallFault = (
    "Non-negative number required. (Parameter 'offset')",
    "DotNetInvoke:ArgumentOutOfRange",
);
const COUNT_OUT_OF_RANGE: CallFault = (
    "Offset and length were out of bounds for the array or count is greater than the number of elements from index to the end of the source collection. (Parameter 'count')",
    "DotNetInvoke:ArgumentOutOfRange",
);

/// Raises the one fault of a call; which of two .NET names is not measured.
fn check(member: &str, faults: &[(bool, CallFault)]) -> Result<(), Signal> {
    let mut found = faults.iter().filter(|(yes, _)| *yes).map(|(_, fault)| fault);
    match (found.next(), found.next()) {
        (None, _) => Ok(()),
        (Some((text, code)), None) => raise(
            format!("A call to System.IO.Compression.GZipStream.{member} failed with this message: {text}"),
            *code,
        ),
        _ => unsupported(format!(
            "DotNet GZipStream.{member} with two faults in one call (which error BC gives is not measured)"
        )),
    }
}

/// The handle of an argument the .NET host holds as a `want`.
fn host_object(v: &Value, want: &str) -> Option<DotNetHandle> {
    match v {
        Value::DotNet(o) => match &o.kind {
            DotNetKind::Host { handle, clr_type } if clr_type == want => Some(*handle),
            _ => None,
        },
        _ => None,
    }
}

/// `Read(Byte[], Offset, Count)`: the decoded bytes go into the array at Offset, also those of the call that raises.
pub(super) fn read(s: &mut Session, this: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    let (Some(this), [array, Value::Integer(offset), Value::Integer(count)]) = (this, args) else {
        return unsupported("DotNet GZipStream.Read takes (Byte[], Offset, Count) here");
    };
    let Some(handle) = host_object(array, BYTE_ARRAY) else {
        return unsupported("DotNet GZipStream.Read into something that is not a .NET Byte[]");
    };
    assume(Assumption::GZipReadContent);
    let len = i64::from(s.byte_array_len(handle)?);
    let (offset, count) = (i64::from(*offset), i64::from(*count));
    check(
        "Read",
        &[
            (is_disposed(this)?, DISPOSED),
            (is_compressing(this)?, READ_WHILE_COMPRESSING),
            (offset < 0, NEGATIVE_OFFSET),
            (count < 0 || count > len - offset, COUNT_OUT_OF_RANGE),
        ],
    )?;
    let answer = progress(this, |stage, source| match stage {
        Stage::CopiedOut => Ok(ReadAnswer::Bytes(Vec::new())),
        _ => reader(stage, source)?.read(count as usize),
    })?;
    let (bytes, raised) = match answer {
        ReadAnswer::Bytes(bytes) => (bytes, false),
        ReadAnswer::Raised(lost) => (lost, true),
    };
    if !bytes.is_empty() {
        let session = s.gzip_host(BYTE_ARRAY, "CopyTo")?;
        served("Read", session.array_write(handle, offset as usize, &bytes))?;
    }
    if raised {
        return invalid_data("Read");
    }
    Ok(Value::Integer(bytes.len() as i32))
}

/// `CopyTo(MemoryStream)` and `CopyTo(MemoryStream, bufferSize)`: the decoded bytes go to the target's position, also those
/// before a raise.
pub(super) fn copy_to_memory(
    s: &mut Session,
    this: &DotNetObject,
    target: &Value,
    buffer: usize,
) -> Result<Value, Signal> {
    let Some(handle) = host_object(target, MEMORY_STREAM) else {
        return unsupported("DotNet GZipStream.CopyTo into something that is not an OutStream or a MemoryStream");
    };
    assume(Assumption::GZipReadContent);
    let closed = s.target_closed(handle)?;
    check(
        "CopyTo",
        &[
            (closed, CLOSED_TARGET),
            (is_disposed(this)?, DISPOSED),
            (is_compressing(this)?, COPY_WHILE_COMPRESSING),
        ],
    )?;
    let copied = progress(this, |stage, source| reader(stage, source)?.copy_rest(buffer))?;
    let session = s.gzip_host(MEMORY_STREAM, "Write")?;
    for run in &copied.runs {
        served("CopyTo", session.stream_write(handle, run))?;
    }
    if copied.raised {
        return invalid_data("CopyTo");
    }
    Ok(Value::Null)
}

/// What the .NET host answered to a step of `GZipStream.<member>`; every failure is a refusal.
fn served<T>(member: &str, r: Result<T, DotNetFailure>) -> Result<T, Signal> {
    r.or_else(|e| {
        unsupported(match e {
            DotNetFailure::Refused(why) => format!("DotNet GZipStream.{member}: {why}"),
            DotNetFailure::Exception(e) => format!(
                "DotNet GZipStream.{member}: the .NET host raised {}: {}",
                e.clr_type, e.message
            ),
        })
    })
}

impl Session {
    /// The .NET host session, for a member of a type this module calls itself.
    fn gzip_host(&mut self, clr_type: &str, member: &str) -> Result<&mut dyn al_host::dotnet::DotNetSession, Signal> {
        let engine = self.engine.clone();
        if let Err(why) = engine.dotnet.policy.check(None, clr_type, Access::Member(member)) {
            return unsupported(format!("DotNet {clr_type}.{member}: {why}"));
        }
        self.dotnet_ready(clr_type, member)?;
        Ok(self.dotnet.session.as_deref_mut().expect("opened by dotnet_ready"))
    }

    /// Whether the `MemoryStream` is closed, before anything is read. Any other one the host cannot write to is refused.
    fn target_closed(&mut self, handle: DotNetHandle) -> Result<bool, Signal> {
        let session = self.gzip_host(MEMORY_STREAM, "Write")?;
        let Err(e) = session.stream_write(handle, &[]) else {
            return Ok(false);
        };
        // An open stream that is not writable still reads.
        let can_read = session.get_property(DotNetTarget::Instance(handle), "CanRead");
        if can_read.is_ok_and(|r| r.value == DotNetValue::Bool(false)) {
            return Ok(true);
        }
        served("CopyTo", Err(e))
    }

    fn byte_array_len(&mut self, handle: DotNetHandle) -> Result<i32, Signal> {
        let session = self.gzip_host(BYTE_ARRAY, "Length")?;
        match served("Read", session.get_property(DotNetTarget::Instance(handle), "Length"))? {
            DotNetReply {
                value: DotNetValue::Int32(n),
                ..
            } => Ok(n),
            _ => unsupported("the Length of a .NET Byte[] came back as something that is not an Integer"),
        }
    }
}

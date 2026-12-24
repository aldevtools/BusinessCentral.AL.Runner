//! `GZipStream.Read(Byte[], Offset, Count)` and `GZipStream.CopyTo(MemoryStream)` on a decompressing stream
//! (corpus:"GZip DotNet Bad Trailer": how many bytes each call gives and where it raises). The decoder is `gzip_inflate`; the array
//! and the `MemoryStream` are objects of the .NET host.
//!
//! What corpus:"GZip DotNet Bad Trailer" does not pin runs through the assumption `gzip-read-content` (corpus PR 2641, which
//! adds 80 tests to that codeunit): the bytes themselves, Offset and Count and their errors, the array after a raise, calls after the
//! end, a raise or `Dispose`, a compressing stream, the target's position, and where .NET and AL stand in the wrapped `InStream`
//! (`stream_borrowed`).
//!
//! Refused, because no cell measures it: AL used the `InStream` between two Reads or before the first one, or changed the Blob between
//! two of its calls; an `InStream` that reads no Blob or a `File`; two faults in one call; an array other than `Byte[]`; a target other than
//! a writable `MemoryStream`. `CopyTo(OutStream)` over such an `InStream` keeps main's answer; after a use or a write it goes on from
//! the .NET position of the Blob.
//!
//! Entry points: `read`, `copy_to_memory`, `copy_to_out`, `opened`, `note_stream_reader`.

use super::compression::{is_compressing, is_disposed, source_of, touch};
use super::gzip_inflate::{self, Copied, ReadAnswer, Reader, invalid_data};
use super::policy::Access;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, raise, unsupported};
use al_builtins::stream::drain_in;
use al_builtins::stream_borrowed::{self, Kept, Lent};
use al_builtins::value::{DotNetKind, DotNetObject, Value};
use al_host::dotnet::{DotNetFailure, DotNetHandle, DotNetReply, DotNetTarget, DotNetValue};
use std::rc::Rc;

const BYTE_ARRAY: &str = "System.Byte[]";
const MEMORY_STREAM: &str = "System.IO.MemoryStream";

/// Where a decompressing `GZipStream` stands (`DotNetObject::native`).
struct Progress {
    /// The wrapped `InStream` after the last call on it; `None` when it reads no Blob.
    lent: Option<Lent>,
    /// The decoder, from the first call on, and the byte of the wrapped stream it started at.
    reader: Option<(Reader, usize)>,
    /// The first call was a `CopyTo(OutStream)`.
    copied_out: bool,
    /// A call found bytes to read. Before that `CopyTo` starts as the first one does (GZipDotNet_CopyToOutStream_AUseThenBlobWritten
    /// `byte before the write, eos after`).
    fed: bool,
}

/// The progress of a `GZipStream` just made over `source`.
pub(super) fn opened(source: &Value) -> Box<dyn std::any::Any> {
    Box::new(Progress {
        lent: stream_borrowed::open(source),
        reader: None,
        copied_out: false,
        fed: false,
    })
}

/// Runs `f` on the progress of `this` and the wrapped stream.
fn progress<T>(
    this: &DotNetObject,
    f: impl FnOnce(&mut Progress, &mut Value) -> Result<T, Signal>,
) -> Result<T, Signal> {
    let mut native = this.native.borrow_mut();
    let Some(p) = native.as_mut().and_then(|n| n.downcast_mut::<Progress>()) else {
        return unsupported("DotNet GZipStream without its reading state");
    };
    let done = f(p, &mut source_of(this)?);
    touch(this)?;
    done
}

const NOT_KNOWN: &str = "a DotNet GZipStream on an InStream another GZipStream read part way (not measured)";
const NO_POSITION: &str = "DotNet GZipStream.CopyTo(OutStream) whose InStream variable holds another stream now and whose own Blob is gone or replaced (BC keeps reading its own)";
const USED: &str = "a DotNet GZipStream whose InStream or Blob AL used after the GZipStream was made (what .NET reads then is not measured)";

/// Runs `f` on the decoder of `this`, made at the first call over what the wrapped stream gives from its .NET position on.
fn reading<T>(this: &DotNetObject, f: impl FnOnce(&mut Reader) -> Result<T, Signal>) -> Result<T, Signal> {
    progress(this, |p, source| {
        let Some(lent) = &mut p.lent else {
            return unsupported(
                "DotNet GZipStream.Read or CopyTo(MemoryStream) over an InStream that reads no Blob (not measured)",
            );
        };
        if !lent.untouched(source) {
            return unsupported(USED);
        }
        if !p.reader.as_ref().is_some_and(|(r, _)| r.raised()) {
            match &p.reader {
                None => {
                    let Some((from, rest)) = lent.rest(source, <[u8]>::to_vec)? else {
                        return unsupported(USED);
                    };
                    p.reader = Some((Reader::new(rest), from));
                }
                Some((r, base)) => {
                    let Some((from, at_end)) = lent.rest(source, <[u8]>::is_empty)? else {
                        return unsupported(USED);
                    };
                    // Another GZipStream moved the stream. One that has nothing left to read does not see it.
                    if base + r.taken() != from && !(r.took_all() && at_end) {
                        return unsupported(NOT_KNOWN);
                    }
                }
            }
        }
        let (reader, base) = p.reader.as_mut().expect("made above");
        let done = f(reader);
        lent.took(source, *base + reader.taken());
        done
    })
}

/// `CopyTo(OutStream)`: what it writes. As the first call it is main's `CopyTo`; after another `CopyTo(OutStream)` it gives nothing,
/// or what stands at the .NET position when AL or a new `GZipStream` set that back.
pub(super) fn copy_to_out(this: &DotNetObject, buffer: usize) -> Result<Copied, Signal> {
    if is_disposed(this)? {
        assume(Assumption::GZipReadContent);
        check("CopyTo", &[(true, DISPOSED)])?;
    }
    let later = progress(this, |p, _| Ok(p.reader.is_some() && !p.copied_out))?;
    if later {
        assume(Assumption::GZipReadContent);
        return reading(this, |r| r.copy_rest(buffer));
    }
    progress(this, |p, source| copy_whole(p, source, buffer))
}

/// `CopyTo(OutStream)` while no other call read from the `GZipStream`.
fn copy_whole(p: &mut Progress, source: &mut Value, buffer: usize) -> Result<Copied, Signal> {
    let Some(lent) = &mut p.lent else {
        return gzip_inflate::copy_to(&drain_in(source)?, buffer);
    };
    if p.copied_out || !lent.untouched(source) {
        assume(Assumption::GZipReadContent);
    }
    if p.reader.as_ref().is_some_and(|(r, _)| r.raised()) {
        return Ok(Copied {
            raised: true,
            ..Copied::default()
        });
    }
    // Main reads the stream now in the variable, from AL's position (corpus PR 2641: BC does neither,
    // GZipDotNet_CopyToOutStream_AnotherInStreamOnTheBlob).
    let Some((from, rest)) = lent.rest(source, <[u8]>::to_vec)? else {
        return unsupported(NO_POSITION);
    };
    let copied = if p.fed && !gzip_inflate::starts_member(&rest) {
        Copied {
            taken: rest.len(),
            ..Copied::default()
        }
    } else {
        gzip_inflate::copy_to(&rest, buffer)?
    };
    lent.took(source, from + copied.taken);
    p.reader = Some((Reader::ended(copied.raised), from + copied.taken));
    p.copied_out = true;
    p.fed |= !rest.is_empty();
    Ok(copied)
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
            code,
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
    let answer = reading(this, |r| r.read(count as usize))?;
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
    let copied = reading(this, |r| r.copy_rest(buffer))?;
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

/// A `StreamReader` was made over an `InStream` or read it, which moves where .NET stands in the Blob
/// (GZipDotNet_CopyToOutStream_AfterDotNetUsedTheInStream `net reader made`, `net reader`: `StreamReader(InStream)` after the
/// `GZipStream`, then `ReadToEnd`). `recv`, `args` and `result` are those of the call that ended. Another constructor or member, and a
/// reader made before the `GZipStream`, are not measured: they keep main's answer, marked.
pub(super) fn note_stream_reader(clr_type: &str, member: &str, recv: &Value, args: &[Value], result: &Value) {
    if clr_type != "System.IO.StreamReader" {
        return;
    }
    if let (Value::DotNet(made), Some(stream)) = (result, args.first()) {
        if let Some(kept) = stream_borrowed::kept_by_dotnet(stream, args.len() == 1) {
            *made.native.borrow_mut() = Some(Box::new(kept));
        }
    } else if let Value::DotNet(reader) = recv
        && let Some(kept) = reader.native.borrow().as_ref().and_then(|n| n.downcast_ref::<Kept>())
    {
        kept.read(member == "ReadToEnd");
    }
}

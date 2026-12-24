//! `System.IO.Compression.GZipStream` and `CompressionMode`, the DotNet types behind System
//! Application's "Data Compression" codeunit (`GZipCompress`, `GZipDecompress`). The runtime provides
//! them itself (ADR-014 section 1), so a run needs no .NET host.
//!
//! Pinned by corpus:"PZ Gzip Probe": text and all 256 byte values round trip; the packed bytes start with
//! 31 and 139; empty input compresses to no bytes. What decompression gives and raises: `gzip_inflate`.
//!
//! Not pinned, so refused: a byte count in `CopyStream`, `CopyTo(OutStream)` of a compressing stream or writing to a
//! decompressing one. The bytes of the gzip header after the two magic numbers (modification time, operating system)
//! are whatever the encoder writes; the corpus observes only the first four (corpus:"LT P170 GZip Edges"/P170_GZip_CorruptAfterValidCompressedData).
//!
//! `GZipStream` and `CompressionMode` behind Data Compression's GZip methods (corpus:"PZ Gzip Probe"): construct,
//! `CopyStream` into a compressing stream, `Dispose`/`Close`, `CopyTo`. `Read` and `CopyTo(MemoryStream)`: `gzip_read`.

use super::registry::{MemberKind, Pin, RegistryMember, RegistryType};
use crate::Session;
use al_builtins::dotnet_sigs::{COMPRESSION_MODE, GZIP_STREAM};
use al_builtins::native::{Signal, unsupported};
use al_builtins::stream::{drain_in, new_blob, write_bytes, write_raw_bytes};
use al_builtins::value::{DotNetKind, DotNetObject, LibraryValue, Value};
use flate2::Compression;
use flate2::write::GzEncoder;
use std::cell::RefCell;
use std::io::Write;
use std::rc::Rc;

const PIN: &str = "tests/al-language/types/PZGzip.al:11";
const READ_PIN: &str = "tests/al-language-onprem-dotnet/dotnet/dotnet/GZipDotNetBadTrailer.al:187";

// State of a GZipStream: the stream it wraps, the mode (`CompressionMode` ordinal), the bytes written
// so far (compressing), whether it was disposed, and how many `gzip_read` calls ran (what they left is in
// `DotNetObject::native`, which no comparison reads).
const S_STREAM: usize = 0;
const S_MODE: usize = 1;
const S_BUFFER: usize = 2;
const S_DISPOSED: usize = 3;
const S_CALLS: usize = 4;

const DECOMPRESS: i64 = 0;
/// What `ArrayPool<byte>.Shared.Rent(81920)` gives, the buffer of `CopyTo` without a size.
const DEFAULT_COPY_BUFFER: usize = 131072;
const COMPRESS: i64 = 1;

fn pin() -> Pin {
    Pin::Corpus(PIN.into())
}

fn mode_value(name: &str, ordinal: i64) -> Value {
    Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Enum {
        clr_type: COMPRESSION_MODE.into(),
        name: name.into(),
        ordinal,
    })))
}

fn mode_compress(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
    Ok(mode_value("Compress", COMPRESS))
}

fn mode_decompress(_: &mut Session, _: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
    Ok(mode_value("Decompress", DECOMPRESS))
}

fn gzip_new(_: &mut Session, _: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    let [stream, Value::DotNet(mode)] = args else {
        return unsupported("DotNet GZipStream takes (stream, CompressionMode) here");
    };
    let DotNetKind::Enum { ordinal, clr_type, .. } = &mode.kind else {
        return unsupported("DotNet GZipStream with a mode that is not a CompressionMode");
    };
    if clr_type != COMPRESSION_MODE || (*ordinal != COMPRESS && *ordinal != DECOMPRESS) {
        return unsupported("DotNet GZipStream with a mode that is not a CompressionMode");
    }
    let expected = if *ordinal == COMPRESS { "OutStream" } else { "InStream" };
    match stream {
        Value::Library(kind, _) if kind == expected => {}
        other => {
            return unsupported(format!(
                "DotNet GZipStream({}) over {}: only an {expected} is supported",
                if *ordinal == COMPRESS { "Compress" } else { "Decompress" },
                al_builtins::describe::Describe::describe(other)
            ));
        }
    }
    let made = DotNetObject::new(DotNetKind::Internal {
        type_name: GZIP_STREAM.into(),
        state: RefCell::new(vec![
            stream.clone(),
            Value::BigInteger(*ordinal),
            Value::Blob(new_blob()),
            Value::Boolean(false),
            Value::BigInteger(0),
        ]),
    });
    if *ordinal == DECOMPRESS {
        *made.native.borrow_mut() = Some(super::gzip_read::opened(stream));
    }
    Ok(Value::DotNet(Rc::new(made)))
}

/// The stream a `GZipStream` wraps.
pub(super) fn source_of(this: &DotNetObject) -> Result<Value, Signal> {
    Ok(state_of(Some(this))?.borrow()[S_STREAM].clone())
}

pub(super) fn is_disposed(this: &DotNetObject) -> Result<bool, Signal> {
    Ok(matches!(
        state_of(Some(this))?.borrow()[S_DISPOSED],
        Value::Boolean(true)
    ))
}

pub(super) fn is_compressing(this: &DotNetObject) -> Result<bool, Signal> {
    Ok(mode_of(state_of(Some(this))?) == COMPRESS)
}

/// Counts a call of `gzip_read`.
pub(super) fn touch(this: &DotNetObject) -> Result<(), Signal> {
    if let Value::BigInteger(n) = &mut state_of(Some(this))?.borrow_mut()[S_CALLS] {
        *n += 1;
    }
    Ok(())
}

fn state_of(this: Option<&DotNetObject>) -> Result<&RefCell<Vec<Value>>, Signal> {
    match this.map(|o| &o.kind) {
        Some(DotNetKind::Internal { state, .. }) => Ok(state),
        _ => unsupported("DotNet GZipStream member on something that is not a GZipStream"),
    }
}

fn mode_of(state: &RefCell<Vec<Value>>) -> i64 {
    match state.borrow()[S_MODE] {
        Value::BigInteger(n) => n,
        _ => -1,
    }
}

/// `CopyTo(OutStream)` (Data Compression's `GZipDecompress`) and `CopyTo(OutStream, bufferSize)`. .NET rents the copy
/// buffer from `ArrayPool<byte>.Shared`: the default 81920 bytes give 131072 (corpus:"GZZ GZip Trailer Sizes"/GZipDecompress_TrailerWrong_MoreSizes2 keeps 131072 of
/// 131073 bytes). The bytes `gzip_inflate` keeps before a raise are written as any decoded bytes are: from the `InStream`'s
/// position on, appended to the `OutStream`. An explicit size is measured for 81920 and 4096 only (the copyto81920 and copyto4096
/// cells of corpus:"GZip DotNet Bad Trailer").
///
/// `CopyTo(MemoryStream)`: `gzip_read`.
fn gzip_copy_to(s: &mut Session, this: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    let Some(this) = this.map(Rc::as_ref) else {
        return unsupported("DotNet GZipStream.CopyTo without a GZipStream");
    };
    let (target, buffer) = match args {
        [target] => (target, DEFAULT_COPY_BUFFER),
        [target, Value::Integer(81920)] => (target, DEFAULT_COPY_BUFFER),
        [target, Value::Integer(4096)] => (target, 4096),
        [_, _] => {
            return unsupported("DotNet GZipStream.CopyTo with a buffer size other than 81920 or 4096 (not pinned)");
        }
        _ => {
            return unsupported("DotNet GZipStream.CopyTo takes an OutStream or a MemoryStream and a buffer size here");
        }
    };
    if !matches!(target, Value::Library(kind, _) if kind == "OutStream") {
        return super::gzip_read::copy_to_memory(s, this, target, buffer);
    }
    if is_compressing(this)? {
        return unsupported("GZipStream.CopyTo(OutStream) on a stream that compresses (not pinned)");
    }
    let (bytes, raised) = match super::gzip_read::copy_rest_out(this, buffer)? {
        Some(rest) => (rest.runs.concat(), rest.raised),
        None => {
            let stream = drain_in(&mut source_of(this)?)?;
            let decoded = super::gzip_inflate::copy_to(&stream, buffer)?;
            if !decoded.raised {
                super::gzip_read::copied_out(this)?;
            }
            (decoded.bytes, decoded.raised)
        }
    };
    write_raw_bytes(&mut target.clone(), &bytes)?;
    if raised {
        return super::gzip_inflate::invalid_data("CopyTo");
    }
    Ok(Value::Null)
}

fn gzip_dispose(_: &mut Session, this: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
    let state = state_of(this.map(Rc::as_ref))?;
    if matches!(state.borrow()[S_DISPOSED], Value::Boolean(true)) {
        return Ok(Value::Null);
    }
    state.borrow_mut()[S_DISPOSED] = Value::Boolean(true);
    if mode_of(state) != COMPRESS {
        return Ok(Value::Null);
    }
    let Value::Blob(buffer) = state.borrow()[S_BUFFER].clone() else {
        return unsupported("GZipStream without its buffer");
    };
    // An opaque copy (`write_into`) packs to an opaque package in the wrapped stream.
    if let Some(mark) = buffer.borrow().render_pending.clone() {
        let target = state.borrow()[S_STREAM].clone();
        let Value::Library(_, h) = &target else {
            return unsupported("GZipStream over a stream that is not an OutStream");
        };
        let LibraryValue::OutStream(blob, ..) = &*h.borrow() else {
            return unsupported("GZipStream over a stream that is not an OutStream");
        };
        al_builtins::stream::mark_carried(blob, mark);
        return Ok(Value::Null);
    }
    let raw = buffer.borrow().bytes.clone();
    // Empty input gives no bytes at all, not even a header (corpus:"PZ Gzip Probe": GZip_EmptyInput).
    if raw.is_empty() {
        return Ok(Value::Null);
    }
    let mut enc = GzEncoder::new(Vec::new(), Compression::default());
    enc.write_all(&raw)
        .and_then(|()| enc.try_finish())
        .map_err(|_| Signal::unsupported("GZipStream compression failed"))?;
    let packed = enc
        .finish()
        .map_err(|_| Signal::unsupported("GZipStream compression failed"))?;
    let mut target = state.borrow()[S_STREAM].clone();
    write_raw_bytes(&mut target, &packed)?;
    Ok(Value::Null)
}

/// `Close`: as `Dispose` for a compressing stream. Measured on Windows BC 29.0 (probe cu 61289
/// SC_GZipStream_Close_ConfigPackageShape, the shape of Config. Pckg. Compression Mgt.ProcessGZip,
/// ConfigPckgCompressionMgt.Codeunit.al:80: no error, the bytes start 1F 8B 08 00, GZipDecompress gives the source back); no
/// corpus test pins it yet, so it marks `gzipstream-close-is-dispose`. Close of a decompressing stream is not measured.
fn gzip_close(s: &mut Session, this: Option<&Rc<DotNetObject>>, a: &[Value]) -> Result<Value, Signal> {
    if mode_of(state_of(this.map(Rc::as_ref))?) != COMPRESS {
        return unsupported("GZipStream.Close of a decompressing stream (not pinned)");
    }
    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GZipStreamCloseIsDispose);
    gzip_dispose(s, this, a)
}

/// `CopyStream(GZipStream, InStream)`: the bytes wait in the stream until `Dispose` packs them.
pub(super) fn write_into(out: &Value, src: &Value, count: Option<i64>, carry: bool) -> Option<Result<(), Signal>> {
    let Value::DotNet(o) = out else { return None };
    let DotNetKind::Internal { type_name, state } = &o.kind else {
        return None;
    };
    if type_name != GZIP_STREAM {
        return None;
    }
    Some((|| {
        if count.is_some() {
            return unsupported("CopyStream with a byte count into a GZipStream (not pinned)");
        }
        if mode_of(state) != COMPRESS {
            return unsupported("CopyStream into a GZipStream that decompresses (not pinned)");
        }
        if !matches!(src, Value::Library(al_builtins::library_kind::LibraryKind::InStream, _)) {
            return unsupported("CopyStream into a GZipStream from something that is not an InStream");
        }
        let Value::Blob(buffer) = state.borrow()[S_BUFFER].clone() else {
            return unsupported("GZipStream without its buffer");
        };
        // Content carried unread in the company build (owner decision 2026-10-23 "Carry bytes unread"): the stream holds an
        // opaque copy, and Dispose writes an opaque package.
        if carry && let Some(mark) = al_builtins::stream::carried_mark_of_in(src) {
            al_builtins::stream::mark_carried(&buffer, mark);
            return Ok(());
        }
        let bytes = drain_in(&mut src.clone())?;
        write_bytes(&buffer, &bytes);
        Ok(())
    })())
}

fn getter(name: &str, f: super::registry::MemberFn) -> RegistryMember {
    RegistryMember {
        name: name.into(),
        kind: MemberKind::Get,
        pin: pin(),
        call: f,
        call_ref: None,
    }
}

fn call(name: &str, f: super::registry::MemberFn) -> RegistryMember {
    RegistryMember {
        kind: MemberKind::Call,
        ..getter(name, f)
    }
}

pub fn types() -> Vec<RegistryType> {
    vec![
        RegistryType {
            clr_name: COMPRESSION_MODE.into(),
            members: vec![getter("Compress", mode_compress), getter("Decompress", mode_decompress)],
        },
        RegistryType {
            clr_name: GZIP_STREAM.into(),
            members: vec![
                RegistryMember {
                    kind: MemberKind::Construct,
                    ..call("GZipStream", gzip_new)
                },
                call("CopyTo", gzip_copy_to),
                RegistryMember {
                    pin: Pin::Corpus(READ_PIN.into()),
                    ..call("Read", super::gzip_read::read)
                },
                call("Dispose", gzip_dispose),
                call("Close", gzip_close),
            ],
        },
    ]
}

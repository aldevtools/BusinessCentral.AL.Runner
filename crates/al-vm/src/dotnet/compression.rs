//! `System.IO.Compression.GZipStream` and `CompressionMode`, the DotNet types behind System
//! Application's "Data Compression" codeunit (`GZipCompress`, `GZipDecompress`). The runtime provides
//! them itself (ADR-014 section 1), so a run needs no .NET host.
//!
//! Pinned by tests/al-language/types/PZGzip.al: text and all 256 byte values round trip; the packed bytes start with
//! 31 and 139; empty input compresses to no bytes. What decompression gives and raises: `gzip_inflate`.
//!
//! Not pinned, so refused: a byte count in `CopyStream`, reading from a compressing stream or writing to a
//! decompressing one. The bytes of the gzip header after the two magic numbers (modification time, operating system)
//! are whatever the encoder writes; the corpus observes only the first four (GZipShortAndJoined.al:277).
//!
//! `GZipStream` and `CompressionMode` behind Data Compression's GZip methods (PZGzip.al): construct,
//! `CopyStream` into a compressing stream, `Dispose`/`Close`, `CopyTo`.

use super::registry::{MemberKind, Pin, RegistryMember, RegistryType};
use crate::Session;
use al_builtins::dotnet_sigs::{COMPRESSION_MODE, GZIP_STREAM};
use al_builtins::native::{Signal, unsupported};
use al_builtins::stream::{drain_in, in_stream_pos, new_blob, out_stream_is_empty, write_bytes, write_raw_bytes};
use al_builtins::value::{DotNetKind, DotNetObject, LibraryValue, Value};
use flate2::Compression;
use flate2::write::GzEncoder;
use std::cell::RefCell;
use std::io::Write;
use std::rc::Rc;

const PIN: &str = "tests/al-language/types/PZGzip.al:11";

// State of a GZipStream: the stream it wraps, the mode (`CompressionMode` ordinal), the bytes written
// so far (compressing), and whether it was disposed.
const S_STREAM: usize = 0;
const S_MODE: usize = 1;
const S_BUFFER: usize = 2;
const S_DISPOSED: usize = 3;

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
    Ok(Value::DotNet(Rc::new(DotNetObject::new(DotNetKind::Internal {
        type_name: GZIP_STREAM.into(),
        state: RefCell::new(vec![
            stream.clone(),
            Value::BigInteger(*ordinal),
            Value::Blob(new_blob()),
            Value::Boolean(false),
        ]),
    }))))
}

fn state_of(this: Option<&Rc<DotNetObject>>) -> Result<&RefCell<Vec<Value>>, Signal> {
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
/// buffer from `ArrayPool<byte>.Shared`: the default 81920 bytes give 131072 (GZipTrailerSizes.al:219-236 keeps 131072 of
/// 131073 bytes). A raise keeps what `gzip_inflate` says, only over an `InStream` at its start and an `OutStream` that holds
/// nothing yet, the state every pin measures; an explicit size is measured for 81920 and 4096 only (corpus PR 1888,
/// GZipDotNetBadTrailer.al:176-177), so it marks `gzipstream-copyto-buffer-size`.
fn gzip_copy_to(_: &mut Session, this: Option<&Rc<DotNetObject>>, args: &[Value]) -> Result<Value, Signal> {
    let state = state_of(this)?;
    if mode_of(state) != DECOMPRESS {
        return unsupported("GZipStream.CopyTo on a stream that compresses (not pinned)");
    }
    let (target, buffer) = match args {
        [target] => (target, DEFAULT_COPY_BUFFER),
        [target, Value::Integer(81920)] => (target, DEFAULT_COPY_BUFFER),
        [target, Value::Integer(4096)] => (target, 4096),
        [_, _] => return unsupported("DotNet GZipStream.CopyTo with a buffer size other than 81920 or 4096 (not pinned)"),
        _ => return unsupported("DotNet GZipStream.CopyTo takes an OutStream and a buffer size here"),
    };
    let Value::Library(kind, _) = target else {
        return unsupported("DotNet GZipStream.CopyTo into something that is not an OutStream");
    };
    if kind != "OutStream" {
        return unsupported("DotNet GZipStream.CopyTo into something that is not an OutStream");
    }
    if args.len() == 2 {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GZipStreamCopyToBufferSize);
    }
    let mut source = state.borrow()[S_STREAM].clone();
    let fresh = in_stream_pos(&mut source)? == 0 && out_stream_is_empty(target)?;
    let bytes = drain_in(&mut source)?;
    let decoded = super::gzip_inflate::copy_to(&bytes, buffer)?;
    if decoded.raised && !fresh {
        return unsupported(
            "GZipStream.CopyTo that raises over an InStream that was read from or into an OutStream that holds bytes: what BC keeps is not pinned",
        );
    }
    write_raw_bytes(&mut target.clone(), &decoded.bytes)?;
    if decoded.raised {
        return super::gzip_inflate::invalid_data();
    }
    Ok(Value::Null)
}

fn gzip_dispose(_: &mut Session, this: Option<&Rc<DotNetObject>>, _: &[Value]) -> Result<Value, Signal> {
    let state = state_of(this)?;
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
    // Empty input gives no bytes at all, not even a header (PZGzip.al: GZip_EmptyInput).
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
    if mode_of(state_of(this)?) != COMPRESS {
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
                call("Dispose", gzip_dispose),
                call("Close", gzip_close),
            ],
        },
    ]
}

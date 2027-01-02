//! `CopyStream(OutStream, InStream [, BytesToRead])`: the copy of the remaining bytes, and the same-Blob copy that reads from the
//! position the streams of one Blob share (`stream_self_copy`, assumption `copystream-same-blob-doubles`).

use crate::describe::Describe;
use crate::native::{Ctx, Signal, unsupported};
use crate::stream::*;
use crate::stream_self_copy::Start;
use crate::value::{LibraryValue, Value};

type NResult = Result<Value, Signal>;

/// What the Blob holds from the shared position `p` (`stream_self_copy`), with the write position moved to its end: a same-Blob
/// copy reads that and writes it after the end.
fn held_from(out: &BlobRef, start: Start) -> Vec<u8> {
    let mut buf = out.borrow_mut();
    if !start.detached {
        buf.write_pos = buf.visible().len();
    }
    buf.visible()[start.at..].to_vec()
}

/// `CopyStream(OutStream, InStream [, BytesToRead])`: copies what remains of the source.
pub(crate) fn copy_stream(ctx: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // One side is a .NET stream: the context copies the bytes through its host (ADR-024).
    if matches!(&a[0], Value::DotNet(_)) || matches!(&a[1], Value::DotNet(_)) {
        let count = match a.get(2) {
            None => None,
            Some(Value::Integer(n)) if *n >= 0 => Some(i64::from(*n)),
            Some(other) => return unsupported(format!("CopyStream with a byte count of {}", other.describe())),
        };
        return match ctx.copy_stream_dotnet(&a[0], &a[1], count) {
            Some(r) => r.map(|()| Value::Boolean(true)),
            None => unsupported("CopyStream with a DotNet stream needs a .NET host"),
        };
    }
    if a.len() > 2 {
        return copy_stream_count(ctx, a);
    }
    match (
        crate::stream_cleared::never_created(Some(&a[0])),
        crate::stream_cleared::never_created(Some(&a[1])),
    ) {
        (true, true) => {
            return crate::stream_cleared::measured_uncreated(crate::stream_cleared::copy_both_uncreated(
                ctx.ret_used(),
            ));
        }
        (true, false) => {
            return crate::stream_cleared::uncreated_result(ctx.ret_used(), "OutStream", Value::Boolean(false));
        }
        (false, true) => {
            return crate::stream_cleared::uncreated_result(ctx.ret_used(), "InStream", Value::Boolean(false));
        }
        (false, false) => {}
    }
    // Content carried unread in the company build (owner decision 2026-10-23 "Carry bytes unread", `is_carried_mark`): the
    // target becomes an opaque copy; the source has no bytes to drain.
    if ctx.company_build()
        && let Some(mark) = carried_mark_of_in(&a[1])
    {
        let (out, _) = copy_target(&mut a[0])?;
        mark_carried(&out, mark);
        return Ok(Value::Boolean(true));
    }
    // A placeholder report output is copied byte for byte and the copy carries its mark (ADR-040 amendment 2026-11-11).
    if let Some(mark) = crate::placeholder_output::of_in(&a[1]) {
        let (out, _) = copy_target(&mut a[0])?;
        // A source that shows nothing (drained, never loaded, cleared) gives nothing, and the target is no output and takes
        // no mark: a marked empty buffer would say its size is greater than 0 (corpus:"LT StT CopyStream"/CopyFromMidPosition,
        // a copy takes the bytes from the source's position; corpus:"Test Blob"/Blob_CopyStream_WithoutCalcFields_DestinationIsEmpty).
        let (nothing, bytes) = match &mut *in_state(Some(&mut a[1]))? {
            LibraryValue::InStream(s) if s.nothing_left() => (true, Vec::new()),
            LibraryValue::InStream(s) => (false, s.drain_placeholder()),
            _ => unreachable!("of_in found an InStream"),
        };
        let appended = write_bytes_at(&out, &bytes);
        if nothing {
            return Ok(Value::Boolean(true));
        }
        // Another mark the target holds refuses more than this one and stays.
        let mut buf = out.borrow_mut();
        if crate::rendered_text::is_written(&mark) {
            // A copy of a text with rendered content is that text only when it was appended (`rendered_text::mark_written`).
            crate::rendered_text::mark_written(&mut buf, mark, appended);
        } else if buf.render_pending.is_none() {
            buf.put_mark(mark);
        }
        return Ok(Value::Boolean(true));
    }
    let (out, enc) = copy_target(&mut a[0])?;
    let mut call_stack = false;
    let mut end = crate::stream_copy_cut::End::Kept;
    let (start, bytes) = with_in(Some(&mut a[1]), |s| {
        crate::stream_after_stop::before_whole_copy(&out, enc, s);
        end = crate::stream_copy_cut::end(&out, s);
        if end == crate::stream_copy_cut::End::AfterGZip {
            // The cut goes by the stream's position, main's unless the copy is measured after a stop.
            crate::stream_after_stop::before_other_writer(&out);
        }
        let start = crate::stream_self_copy::shared_start(&out, s);
        call_stack = s.copies_call_stack_text(s.pos.get(), s.len().saturating_sub(s.pos.get()));
        // A resource or legacy layout stream at its start stays there (`stream_resource_copy`).
        let rest = if crate::stream_resource_copy::stays_after_whole_copy(s) {
            s.rest()
        } else {
            s.drain()
        };
        let bytes = match start {
            // One Blob's streams share one position (`stream_self_copy`): the copy reads from it and writes after what it read,
            // which leaves the shared position at the end (OutCreated_CopyTwice: a second copy adds nothing).
            Some(start) => held_from(&out, start),
            None => rest,
        };
        Ok((start, bytes))
    })?;
    match start {
        Some(start) => {
            if start.detached {
                // Left behind by a `CalcFields` of a temporary row: the Blob keeps its bytes and the position goes where the copy
                // would have left it (CalcFieldsAfterOutStream_Copy_TempRow: 13 for 6 bytes).
                crate::stream_self_copy::end_detached(&out);
            } else {
                crate::stream_self_copy::copy_writes_after_load(&out);
                crate::stream_self_copy::carry(&out, crate::stream_self_copy::After::Written, || {
                    write_bytes(&out, &bytes);
                    Ok(())
                })?;
            }
            // The copy-from InStream stands at the end of the Blob it grew (InStreamAfter_FullCopy_*: EOS Yes, Position one
            // past the 12 bytes, no text, nothing to copy elsewhere).
            let end = out.borrow().visible().len() + if start.detached { bytes.len() } else { 0 };
            if let LibraryValue::InStream(s) = &mut *in_state(Some(&mut a[1]))? {
                crate::stream_borrowed::move_to(s, end);
            }
        }
        None => {
            let measured = crate::stream_borrowed::measured_next(&out.borrow());
            write_bytes(&out, &bytes);
            crate::stream_copy_cut::cut(&out, &a[0], end);
            // BC ends the Blob behind the copied bytes; a copy that kept older bytes there is not the measured one.
            let ends_here = out.borrow().write_pos == out.borrow().bytes.len();
            crate::stream_borrowed::note_measured(&mut out.borrow_mut(), measured && ends_here);
            crate::stream_call_stack::carry(&out, call_stack, &bytes);
        }
    }
    Ok(Value::Boolean(true))
}

/// The buffer a `CopyStream` writes into: what it holds from now on came through a copy (`BlobBuf::saved_mark`).
fn copy_target(out: &mut Value) -> Result<(BlobRef, Encoding), Signal> {
    let (out, enc) = out_buf(Some(out))?;
    out.borrow_mut().saved_output = None;
    Ok((out, enc))
}

/// `CopyStream(OutStream, InStream, BytesToRead)` (corpus:"LT StT CopyStream"): a count the source still holds copies that many
/// bytes, moves the source on and answers true (corpus:"LT StT CopyStream"/CopyWithLength `copied` Yes, `source-pos` 5; corpus:"LT StT CopyStream"/CopyFromMidPosition copies `ab`); 0 copies nothing and
/// answers true (corpus:"LT StT CopyStream"/CopyZeroAndNegativeLength `copied0`, `pos0` 1); from an empty source it answers false and writes nothing (corpus:"LT StT CopyStream"/CopyFromEmpty, corpus:"LT StT CopyStream"/CopyFromMidPosition). A count
/// beyond what is left of a source with data (corpus:"LT StT CopyStream"/CopyWithLength answers false but leaves EOS No), a negative count and a false answer in
/// statement form are not pinned.
fn copy_stream_count(ctx: &mut dyn Ctx, a: &mut [Value]) -> NResult {
    let Value::Integer(n) = a[2] else {
        return unsupported("CopyStream with a byte count that is not an Integer (not pinned)");
    };
    let given = n;
    let Ok(n) = usize::try_from(n) else {
        return unsupported("CopyStream with a negative byte count (not pinned)");
    };
    if ctx.company_build() && carried_mark_of_in(&a[1]).is_some() {
        return unsupported("CopyStream with a byte count of content carried unread (not pinned)");
    }
    let used = ctx.ret_used();
    let (out, _) = copy_target(&mut a[0])?;
    let mut detached = false;
    let mut call_stack = false;
    let bytes = with_in(Some(&mut a[1]), |s| {
        // One Blob's streams share one position (`stream_self_copy`): the copy reads from it and writes after what it read.
        let shared = if n > 0 {
            crate::stream_after_stop::before_counted_copy(&out, s);
            crate::stream_self_copy::shared_start(&out, s)
        } else {
            None
        };
        let from = shared.map_or(s.pos.get(), |start| start.at);
        let left = s.len().saturating_sub(from);
        // A shared start answers for an empty Blob too (a stored row read without CalcFields, StoredRowGet_CopyCount3_Error: the
        // error below), so the empty-stream answers of main apply only without one.
        if shared.is_none() && s.is_empty() && n > 0 {
            if !used {
                return unsupported("CopyStream with a byte count from an empty stream, result unused (not pinned)");
            }
            return Ok(None);
        }
        if let Some(start) = shared.filter(|_| n > left) {
            if start.detached {
                return unsupported(
                    "CopyStream with a byte count beyond what the Blob holds, after CalcFields of a temporary row (not pinned)",
                );
            }
            // The copy writes what the Blob holds from the shared position after its end, then errors with that count
            // (`stream_self_copy`, CopyCount40_MoreThanHeld: 40 of 33 bytes from 0, the Blob then holds 66;
            // OutWritten_CopyCount40_MoreThanHeld: from 1, 32 expected, the Blob then holds 65).
            let held = held_from(&out, start);
            crate::stream_self_copy::copy_writes_after_load(&out);
            if !held.is_empty() {
                write_bytes(&out, &held);
            }
            return Err(invalid_stream_length(given, held.len()));
        }
        if s.is_empty() || n > left {
            return unsupported("CopyStream with a byte count beyond what the stream holds (not pinned)");
        }
        call_stack = s.copies_call_stack_text(from, n);
        let taken = match shared {
            Some(start) => {
                // Counts 3, 4 and 5 are the cells' (ImageHandlerSelfCopyAfterCount.al AfterCount_*; ImageHandlerSelfCopy.al CopyCount3,
                // assumption `copystream-same-blob-doubles`): where the copy writes and where the InStream stands is not measured for
                // another Count within the Blob.
                if !(3..=5).contains(&n) {
                    return unsupported(
                        "CopyStream with a byte count other than 3 to 5 on the Blob its OutStream writes (not measured)",
                    );
                }
                let p = start.at;
                detached = start.detached;
                if start.detached {
                    // Nothing is written (CalcFieldsAfterOutStream_Copy_TempRow, Count 3: the Blob stays, Position 7).
                    crate::stream_self_copy::end_detached(&out);
                } else {
                    crate::stream_self_copy::copy_writes_after_load(&out);
                }
                let mut buf = out.borrow_mut();
                if !start.detached {
                    buf.write_pos = p + n;
                }
                // The copy-from InStream stands at p + 2n afterwards, Position 2n + 1 from 0 (corpus PR 1978
                // ImageHandlerSelfCopyAfterCount.al, Counts 3 to 5 on Blobs of 6 and 10 bytes, after a read of 2 and after
                // WriteText('X'): AfterCount_*; the copy writes at p + n, so p + 2n is where it stopped writing).
                s.pos.set(p + 2 * n);
                buf.visible()[p..p + n].to_vec()
            }
            None => {
                let taken = s.rest()[..n].to_vec();
                s.pos.advance(n);
                taken
            }
        };
        Ok(Some(taken))
    })?;
    match bytes {
        Some(b) => {
            if !b.is_empty() && !detached {
                write_bytes(&out, &b);
                crate::stream_call_stack::carry(&out, call_stack, &b);
            }
            Ok(Value::Boolean(true))
        }
        None => Ok(Value::Boolean(false)),
    }
}

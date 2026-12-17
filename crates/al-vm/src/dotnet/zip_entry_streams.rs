//! The stream `ZipArchiveEntry.Open()` returns is closed at the end of the statement when no variable keeps it: a later
//! `CreateEntry` of the same archive then works. A stream kept in a variable stays open, also after `CopyStream` into it
//! (corpus:"LT Y44 Zip Create Mode", corpus PR 962: Zip_TwoEntries_CopyStreamIntoOpen corpus:"LT Y44 Zip Create Mode"/Zip_TwoEntries_CopyStreamIntoOpen
//! `CopyStream(ZipArchiveEntry.Open(), InS)` three times, Zip_OpenTemporaryNoCopy_SecondCreate corpus:"LT Y44 Zip Create Mode"/Zip_OpenTemporaryNoCopy_SecondCreate
//! `ZipArchiveEntry.Open().WriteByte(65)`, Zip_OpenKeptInVariable_SecondCreate corpus:"LT Y44 Zip Create Mode"/Zip_OpenKeptInVariable_SecondCreate a kept stream blocks the next CreateEntry).
//!
//! A value nobody else holds (its `Rc` count is one when it is used) is the statement's temporary. Only the streams of
//! `ZipArchiveEntry.Open` are closed this way; what BC does with other temporaries is not pinned.
//!
//! The temporary stream of `ZipArchiveEntry.Open()` is closed at the end of its statement; CopyStream
//! from it reads it whole. Entry points: `Session::dotnet_apply_closing_entry_streams`.

use super::{DotNetFailure, DotNetHandle, DotNetTarget, unsupported};
use crate::{Frame, Session};
use al_builtins::native::Signal;
use al_builtins::value::{DotNetKind, Value};
use al_ir as ir;
use std::rc::Rc;

/// The host handle of `v` when it is an entry stream that only `v` holds.
fn temporary_entry_stream(open: &std::collections::HashSet<DotNetHandle>, v: &Value) -> Option<(DotNetHandle, String)> {
    let Value::DotNet(o) = v else { return None };
    match &o.kind {
        DotNetKind::Host { handle, clr_type } if Rc::strong_count(o) == 1 && open.contains(handle) => {
            Some((*handle, clr_type.clone()))
        }
        _ => None,
    }
}

impl Session {
    /// `dotnet_apply`, plus: the result of `ZipArchiveEntry.Open()` is noted as an entry stream, and an entry stream that is
    /// the call's temporary receiver is closed after the call.
    pub(crate) fn dotnet_apply_closing_entry_streams(
        &mut self,
        ty: Option<usize>,
        recv: Value,
        values: Vec<Value>,
        places: Vec<Option<ir::Place>>,
        op: &ir::DotNetOp,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        let opens = matches!(op, ir::DotNetOp::Call(m) if m.eq_ignore_ascii_case("Open"))
            && matches!(&recv, Value::DotNet(o) if matches!(&o.kind,
                DotNetKind::Host { clr_type, .. } if clr_type == "System.IO.Compression.ZipArchiveEntry"));
        let temporary = temporary_entry_stream(&self.dotnet.entry_streams, &recv);
        // Kept until the stream is closed, so the handle is not released before.
        let keep = temporary.as_ref().map(|_| recv.clone());
        let result = self.dotnet_apply(ty, recv, values, places, op, f)?;
        if let Some((handle, clr_type)) = temporary {
            self.close_entry_stream(handle, &clr_type)?;
        }
        drop(keep);
        if opens
            && let Value::DotNet(o) = &result
            && let DotNetKind::Host { handle, .. } = &o.kind
        {
            self.dotnet.entry_streams.insert(*handle);
        }
        Ok(result)
    }

    /// After `CopyStream(target, ...)` into a .NET stream: a temporary entry stream is closed.
    pub(super) fn close_temporary_entry_stream(&mut self, target: &Value) -> Result<(), Signal> {
        match temporary_entry_stream(&self.dotnet.entry_streams, target) {
            Some((handle, clr_type)) => self.close_entry_stream(handle, &clr_type),
            None => Ok(()),
        }
    }

    /// CopyStream from a .NET stream that is no MemoryStream: only a temporary entry stream (nothing read it before), read
    /// whole, is pinned (corpus:"LT Y44 Zip Create Mode" ReadZip `CopyStream(BufOut, ZipArchiveEntry.Open())`, Zip_TwoEntries_CopyStreamIntoOpen
    /// corpus:"LT Y44 Zip Create Mode"/Zip_TwoEntries_CopyStreamIntoOpen `content_<i>`). Anything else is refused.
    pub(super) fn entry_stream_read_allowed(
        &self,
        src: &Value,
        clr_type: &str,
        count: Option<i64>,
    ) -> Result<(), Signal> {
        if clr_type == "System.IO.MemoryStream" {
            return Ok(());
        }
        match (count, temporary_entry_stream(&self.dotnet.entry_streams, src)) {
            (None, Some(_)) => Ok(()),
            _ => unsupported(format!(
                "DotNet CopyStream on {clr_type}: reading it is pinned only for the temporary stream of ZipArchiveEntry.Open() without a count"
            )),
        }
    }

    fn close_entry_stream(&mut self, handle: DotNetHandle, clr_type: &str) -> Result<(), Signal> {
        self.dotnet.entry_streams.remove(&handle);
        self.dotnet_ready(clr_type, "Dispose")?;
        let session = self.dotnet.session.as_mut().expect("opened by dotnet_ready");
        let reply = match session.invoke(DotNetTarget::Instance(handle), "Dispose", Vec::new()) {
            Ok(r) => r,
            Err(DotNetFailure::Refused(why)) => return unsupported(format!("DotNet {clr_type}.Dispose: {why}")),
            Err(DotNetFailure::Exception(e)) => {
                return unsupported(format!(
                    "DotNet {clr_type}.Dispose of a temporary entry stream raised the .NET exception {}: {}",
                    e.clr_type, e.message
                ));
            }
        };
        // Closing the entry writes its bytes through the archive into the AL stream behind it, and writes the entry's header
        // again over bytes the Blob may already hold.
        self.apply_stream_effects(&reply.streams, &format!("{clr_type}.Dispose"))
    }
}

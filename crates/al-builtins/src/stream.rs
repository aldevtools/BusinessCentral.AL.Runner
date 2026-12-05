//! In-memory streams over Blob fields, plus the array helpers that share their
//! corpus folder (`streams/`).
//!
//! A Blob field holds a shared buffer (`BlobRef`); `CreateOutStream` returns a
//! stream that appends to that same buffer, so a write is visible through the
//! field at once. Whether a table keeps the record's own buffer (temporary
//! tables) or a copy (database tables) is decided by the VM at the store
//! boundary (corpus:"Test Blob Uncomm Isolation"). An `InStream`
//! is a live view of that buffer (corpus:"Probe Streams Contracts"/InStream_CreatedBeforeAWrite_SeesTheWrite).
//!
//! `CreateOutStream` does not empty the buffer: a stream writes from the start and overwrites what
//! was there (:BlobField_CreateOutStream_DoesNotEmptyExistingData). Text is written in
//! Windows-1252 unless an encoding says otherwise (:WriteText_DefaultEncodingIsWindows1252_NotUtf8).
//!
//! Entry points: `BlobBuf`, `BlobRef`, `new_blob`, `copy_blob`.

use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, raise, unsupported};
use crate::signature::Signature;
use crate::value::{LibraryValue, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// The assignment a Blob buffer came from (`BlobBuf::assigned_write`). `CalcFields` of a database record never inserted reads
/// it (al-vm `Session::load_blobs`).
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub enum AssignedWrite {
    /// Not an assigned copy, or saved, fetched or written since.
    #[default]
    No,
    /// An assigned copy outside the two shapes below (no content a stream wrote in memory): `CalcFields` as for any buffer.
    Other,
    /// The pinned shape: another record's content one stream WriteText wrote in memory, into the fresh Blob of a record that is
    /// not temporary and has no write. `CalcFields` of the record without filters then reads it empty
    /// (corpus:"LT BC4 Sequences"/HByValueAssignedNeverInserted, corpus:"LT BC4 Sequences"/HCopyAssignedNeverInserted, corpus:"LT BC4 Sequences"/CalcFields_AfterAssign_ByValueAndCopy); with a filter it refuses.
    NeverInsertedEmpties,
    /// Content a stream wrote in memory, in a shape no cell measures (a chained or repeated assignment, a target with a write,
    /// a temporary target, a source filled otherwise than by one WriteText, a field of the same record, a copy by
    /// TransferFields or a RecordRef, a failed write of the record since): `CalcFields` of the record never inserted refuses.
    Unmeasured,
}

/// What a Blob field holds.
#[derive(Debug, Default, Clone)]
pub struct BlobBuf {
    pub bytes: Vec<u8>,
    /// Where the most recent `OutStream` on this buffer writes next. `CreateOutStream` sets it to 0.
    pub write_pos: usize,
    /// False after the record was read from a table: the content then has to be
    /// fetched with `CalcFields` before a stream reads it
    /// (corpus:"Test Blob" Blob_Get_WithoutCalcFields_InStreamReadsEmpty).
    pub loaded: bool,
    /// The content is what the database holds or was saved there, or the buffer never came from a row: a stream write does not
    /// change it. `CalcFields` fetches a Blob that is not (a `Get` row written in memory is read back from the database:
    /// corpus:"LT BlobCalc"/BlobCalcFields_UnsavedContent_Result) and leaves one that is
    /// (corpus:"Test Blob CalcFields Uncomm"/Blob_CalcFields_AfterUncommittedWriteWithoutModify_KeepsWrite).
    pub fetched: bool,
    /// The buffer is the copy a record assignment made: its bytes show, but `CalcFields` fetches the Blob from the stored
    /// row (corpus:"Probe Type Forms"/FormatRecord_AssignmentCopiesBlobBytes) unless a write came first.
    pub refetch: bool,
    /// A `Modify` of a temporary record wrote this content to the row; a write through a stream clears it.
    pub persisted: bool,
    /// The buffer is the unloaded copy a Get of a temporary record handed out: its `Length` is the content's, not the
    /// stored size of a database row (corpus:"LT PnA Blob Length"/Length_InMemoryAndFindVariants `temporary-regot`).
    pub temp_row: bool,
    /// The Blob field of the table has `Compressed = false` (set when a read hands out the row's copy): its stored size is the
    /// content's (corpus:"LT BSS Probe" StoredSize_*_Result, `U-` observations).
    pub uncompressed: bool,
    /// A stream wrote to the buffer since it was fetched or saved: `Modify` counts the Blob as changed whatever it holds now
    /// (corpus:"LT PnA SF Tests"/Modify_StampsOnlyWhenStoredFieldDiffers `same-blob-content-keeps-stamp`).
    pub written: bool,
    /// The content the buffer held when the first stream write after the last save or fetch began: what the row held then.
    /// `CalcFields` reads the row again when it holds something else now, because another variable of the row modified the
    /// Blob since, unsaved write or not (corpus:"LT Blob CalcFields Stale"/Stale_UnsavedWriteInA_OtherModifies_CalcFields `Stale_UnsavedWriteInA_OtherModifies_CalcFields`);
    /// it keeps the write when the row is as it was (corpus:"Test Blob CalcFields Uncomm").
    pub written_base: Option<Vec<u8>>,
    /// ADR-040: a report on the allow-list was saved to this buffer in a rendered format and nothing was written:
    /// the name of the report. Any look at the buffer is refused (`observe`); a copy of the buffer carries the mark
    /// (`copy_blob`, a record assignment, `CalcFields`); creating the stream again clears it.
    pub render_pending: Option<std::sync::Arc<str>>,
    /// The content is what an `Insert` stored, and no `Modify` or stream write came after. `Media.ImportStream` from a stream on
    /// such a Blob of the same record is refused (corpus:"LT PnE Media Import"/ImportStream_ThreeArguments_ForComparison against streams/
    /// corpus:"LT P102 Media"/P102_MediaImportStreamPng, see `refuse_media_import_from_own_blob` in al-vm).
    pub inserted: bool,
    /// A temporary table's `Insert` stored this buffer, which held content then, as the row's own Blob, and no stream was
    /// created on it since: the next `CreateOutStream` on the record writes to a copy, and the row keeps its content
    /// (corpus:"LT QR XP Container Tests" TT_ImportTwice_Direct).
    pub temp_inserted: bool,
    /// The buffer is the unloaded copy a read of a database row handed out (`copy_blob_db_row`): the first stream write
    /// after `CreateOutStream` replaces the stored content (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_ShorterWrite_Modify, corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_LongerWrite_Modify, corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_EmptyStoredBlob_Write_Modify, corpus:"LT BlobCalc"/RF_CalcFieldsBeforeWrite_ShorterWrite_Modify, corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_TwoWrites, corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_OutStreamNotWritten_Modify).
    pub db_row: bool,
    /// `CreateOutStream` was called on an unloaded database-row Blob and nothing was written yet: the next write empties
    /// the buffer first (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_ShorterWrite_Modify 'new' over 'a long stored value' is 'new'); until then the stored value
    /// stays (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_OutStreamNotWritten_Modify RF_GetWithoutCalcFields_OutStreamNotWritten_Modify).
    pub first_write_truncates: bool,
    /// The buffer is the content of a `File` (on-premises): writes of a Record, a RecordId or a BigText raise another text
    /// there (corpus:"LT Q File Probes"/Write_Record_RecordId_BinaryAndTextMode `invalid stream mode: FileBinary`).
    pub file: bool,
    /// The id of the `DotNet` System.IO.Stream an `OutStream` on this buffer was given to (al-vm `dotnet/blob_stream.rs`), or 0.
    /// `CreateOutStream` and `Import` set it back to 0: what the .NET stream does after that is not pinned.
    pub dotnet_view: u32,
    /// A .NET rewrite the VM served under an assumption made these bytes (al-vm `dotnet/zip_blob_writes.rs`). BC keeps the
    /// AL and the .NET write positions apart (corpus:"LT SG DotNet Streams"/SG_OutStreamToStream_MixedWithALWrites) and no cell measures where a later write lands:
    /// the next write marks the buffer ([`note_write`]), and al-vm refuses to hand a stream of it to .NET. A Clear in place
    /// and a copy drop it.
    pub dotnet_rewritten: bool,
    /// The buffer is the copy `Target.Field := Source.Blob` stored, in the measured cell (al-vm
    /// `blob_transfer::assigned_copy`, al-runner issue 7961, corpus:"LT BACF Matrix"/Assign_Ins_FromTmpIns (Assign_Ins_FromTmpIns)), and nothing saved, fetched or wrote it since:
    /// `CalcFields` keeps it as it keeps an unsaved stream write (al-vm `Session::load_blobs`). A copy does not keep it.
    pub assigned_unsaved: bool,
    /// Whether the buffer is a copy `Target.Field := Source.Blob` stored, and in which shape (al-vm
    /// `blob_transfer::assigned_copy`), while nothing saved, fetched or wrote it since. Copies of the buffer keep it.
    pub assigned_write: AssignedWrite,
    /// The empty Blob `FieldRef.Value` hands out for a stored row's Blob that holds content and was not read with CalcFields
    /// ([`unread_content_blob`]): `Format` shows `*` (corpus:"LT Y49 FieldRef Text"/TbAppend_FieldIndexValue_AllTypes) and a comparison
    /// sees a Blob with content (`blob_compare`). A copy does not keep it.
    pub unread_content: bool,
    /// An Insert did not store this Blob the record never loaded (al-vm `records/blob_saves.rs`, assumption
    /// `blob-never-loaded-not-stored`, issue 9286, corpus pull request 1631): the bytes stay, so it answers HasValue
    /// Yes. A temporary row's buffer loads empty at `CalcFields` (T12, T13, I1); a database record's own keeps it (I4).
    /// A stream write clears it; a copy does not keep it.
    pub never_loaded_insert: bool,
    /// The buffer is the unloaded copy (`temp_row`) a temporary Get, GetBySystemId or FindFirst handed out (al-vm
    /// `Session::measured_temp_read`, BlobInsertUnloadedTemp.al:286 of corpus pull request 1670), or the unloaded Blob a
    /// temporary Rename kept (`Session::renamed_blob`). Other temporary reads keep main's answer. A copy does not keep it.
    pub temp_read: bool,
    /// A Write of a value other than a Text went through a UTF-16 OutStream to this buffer. A UTF-16 Read(Text) of such bytes
    /// reads less than corpus:"LT TF Stream Read Matrix" shows for the same bytes written through a stream of the default encoding
    /// (corpus:"LT PnE Stream Read"/TO_ReadText_NonAscii_NoTerminator `utf16` and `utf16terminated` read `4|w` of 77 00 F6 00 72 00, corpus:"LT PnE Stream Read"/ReadTextLength_Encodings `utf16len4`
    /// reads `4|h` of `hey!`), and what it reads then is not pinned (`stream_read_len::utf16`). A copy keeps it.
    pub utf16_binary: bool,
    /// The encoding (UTF-8 or UTF-16) of the first `ReadText` through a UTF-8 or UTF-16 stream on this buffer since it was
    /// last written, while a stream write is not saved or fetched yet (`written`). A later `ReadText` through a stream of the other of the two encodings does not decode as that stream
    /// says, and what it does is not pinned (`refuse_unicode_switch`). A copy does not keep it.
    pub unicode_read: Option<Encoding>,
    /// Counts the changes of the bytes of this buffer (a stream write, an `Import`, a `CalcFields` load, a `Clear` in place)
    /// and each `CreateOutStream` on it: an `InStream` remembers it at its creation, so `line_break_source` sees a buffer
    /// written or opened for writing after the stream was created.
    pub content_edits: u32,
    /// The position the streams of this Blob share (`stream_self_copy`): set by `CreateOutStream`, carried on only by the
    /// measured writers. Any other change of the bytes leaves it behind.
    pub shared_pos: Option<crate::stream_self_copy::SharedPos>,
    /// The streams opened and used on this buffer since it was made or cleared (`stream_line_breaks`).
    pub line_breaks: crate::stream_line_breaks::LineBreakHistory,
}

thread_local! {
    /// The report of a pending buffer that AL looked at through a path that cannot return the error itself (a read
    /// of a stream by a parser, a hash, a .NET call, `Format`). The caller of the builtin turns it into the refusal
    /// (`take_pending_observation`), so such a read never gives a result.
    static OBSERVED: std::cell::RefCell<Option<std::sync::Arc<str>>> = const { std::cell::RefCell::new(None) };
    static OBSERVED_ANY: std::cell::Cell<bool> = const { std::cell::Cell::new(false) };
}

/// The mark `Media.ExportStream` puts on a buffer before BC 29: BC re-encodes an imported PNG into bytes the corpus does not pin
/// (corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture), and other content is not probed on those majors.
pub const MEDIA_REENCODED: &str = "Media.ExportStream";

/// The mark `MediaSet.ExportFile` puts on the file of an item BC re-encodes (a PNG, a .jpg holding a PNG, a JPEG before BC
/// 29; al-builtins media.rs `set_export_file`): the file exists, its bytes are not pinned.
pub const MEDIA_SET_FILE_REENCODED: &str = "MediaSet.ExportFile";

/// The mark on a Word package imported as a Word document: BC stores it re-zipped on every major, with bytes that depend on the
/// host (al-builtins `media_word_package`).
pub const MEDIA_DOCX_REZIPPED: &str = "a Word package in a Media";

/// The mark on the Layout media of a Tenant Report Layout row of format RDLC, Word or Excel: BC rewrites the stored bytes
/// (corpus:"LT TRL Resource Rows" `length equals the file` No for all three, version-dependent lengths), so any look at
/// them is refused.
pub const TENANT_LAYOUT_STORED: &str = "the stored Layout of a Tenant Report Layout row";

/// The mark on the Tenant Media Content of an imported PNG: BC stores the picture re-encoded (the Guided Experience Icon an
/// app's logo is imported into, onprem the file header of corpus:"LT US App Logo"; an exported PNG, corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture), bytes not pinned.
pub const MEDIA_PNG_STORED_REENCODED: &str = "the Tenant Media Content of an imported PNG";

/// The mark on the Tenant Media Content of a .jpg file holding a PNG (`media::jpg_holding_png`): BC re-encodes it.
pub const MEDIA_JPG_HOLDING_PNG: &str = "Media.ImportFile of a .jpg holding a PNG";

/// The mark a stream write puts on a Blob of a record read without `CalcFields` while the stored content is longer than what
/// was written: what the Blob holds then is not pinned (AL Runner issue 5681). A write that reaches the stored content's end
/// clears it (`write_bytes`): both readings agree then (corpus:"LT BlobCalc":
/// BlobCalcFields_UnsavedContent_Result, BlobCalcFields_AfterModifyAndClear_Result).
pub const UNLOADED_WRITE: &str = "Blob.CreateOutStream without CalcFields";

/// The mark a stream write puts on a Blob when `CalcFields` (or another load) came between `CreateOutStream` on the unloaded
/// database-row Blob and the first write: whether the write still replaces the content is not pinned.
pub const UNLOADED_THEN_LOADED: &str = "Blob.CreateOutStream without CalcFields, loaded before the write";

/// The mark a `DotNet` System.IO.Stream over an `OutStream` puts on the Blob when it is written to after `Close` or `Dispose`:
/// the write succeeds (corpus:"LT SG DotNet Streams"/SG_OutStreamToStream_CloseThenALWrite#'stream write after close ok', `stream write after close ok`), what
/// it leaves in the Blob is not pinned (al-vm `dotnet/blob_stream.rs`).
pub const DOTNET_WRITE_AFTER_CLOSE: &str = "System.IO.Stream write after Close";

/// The mark a `DotNet` call puts on the Blob behind an `OutStream` argument when .NET wrote over bytes it had already handed back
/// to the Blob after an earlier call, or set the stream's length below them: the call succeeds
/// (corpus:"LT Y44 Zip Create Mode", Zip_OpenTemporaryNoCopy_SecondCreate), what the Blob
/// then holds is not pinned (al-runner issue 7947; the bridge is in tools/dotnet-sidecar/Marshal.cs).
pub const DOTNET_BRIDGE_OVERWRITTEN: &str = "a DotNet write over bytes an OutStream had handed back";

/// Whether a mark says a .NET stream left bytes in the Blob that no later `CreateOutStream` makes known.
fn dotnet_bytes_unknown(mark: Option<&str>) -> bool {
    matches!(mark, Some(DOTNET_WRITE_AFTER_CLOSE | DOTNET_BRIDGE_OVERWRITTEN))
}

/// The mark on the Metadata Blob of a query's Application Object Metadata row: the bytes hold only the query's id, for
/// Microsoft's `QueryMetadataReader.FromStream` (al-vm `dotnet/query_metadata.rs`). What BC stores there is not pinned, so
/// every other look at the Blob is refused; `HasValue` is Yes (ODataUtility.GetTenantWebServiceMetadata reads it before
/// FromStream, and the reader is not null: corpus:"LT QX DotNet Demo Shapes"/QX_QueryMetadataReader_TenantWebServiceColumns).
pub const QUERY_METADATA: &str = "Application Object Metadata.Metadata of a query";

/// Whether the content behind a mark moves unread in the company build (owner decision 2026-10-23 "Carry bytes unread"): a file
/// MediaSet.ExportFile wrote for an item BC re-encodes (PNG and the like; its bytes differ by platform, 103 on Windows BC 29.0
/// and 108 on the Linux image for a 1x1 PNG: windows-check-results 2026-10-23 RJ item B) moves through File.Exists, File.Open
/// and CreateInStream, CopyStream, a Blob field (Config. Media Buffer) and the package export as an opaque value. Any read of
/// its bytes, length, hash or text is still refused with the mark. Only the company build (`Ctx::company_build`) carries it.
/// Also the .docx a Media.ExportStream re-zips (`MEDIA_DOCX_REZIPPED`: Windows BC re-zips it on every major, probe cu 61288 case
/// DX and corpus PR 1469) and a file .NET saved with such content in it (`PACKAGE_CARRIED`).
pub fn is_carried_mark(what: &str) -> bool {
    what == MEDIA_SET_FILE_REENCODED || what == MEDIA_DOCX_REZIPPED || what == PACKAGE_CARRIED
}

/// The mark of a file a .NET `WorkbookWriter.Create(fileName)` made while the writer is open (ADR-056): the bytes become the
/// file at `Close`; what it holds before is not pinned.
pub const WORKBOOK_OPEN: &str = "a workbook file whose WorkbookWriter is open";

/// The mark of a file .NET saved (XmlDocument.Save) with content carried unread in it, and of what is made from it (a GZip
/// package): the RapidStart package the DemoTool exports.
pub const PACKAGE_CARRIED: &str = "a file holding content carried unread";

/// Whether the AL routine that asked is System Application's "Base64 Convert Impl.": its ToBase64(InStream) only tests the
/// stream for content (`Length < 1`, `EOS`) and for more than 10 MB (a telemetry warning) before the platform encodes it
/// (Base64ConvertImpl.Codeunit.al:75-79). For content carried unread those tests come out the same on every platform (a
/// re-encoded picture or a re-zipped package is never empty and far below 10 MB), and the number never reaches other code.
fn base64_impl_asks(ctx: &dyn Ctx) -> bool {
    ctx.company_build()
        && ctx
            .calling_object()
            .is_some_and(|(app, object)| app == "System Application" && object == "Base64 Convert Impl.")
}

/// The mark on the Option Data of the Object Options row the runtime writes for the values a SaveValues request page's OK
/// confirmed (al-vm `pages/open/saved_row.rs`): only that it holds the value as UTF-8 text is pinned
/// (corpus:"OBO Object Options Tests"/SavedRun_WritesOneRow), not the text, so every look at it is refused.
pub const SAVED_OPTION_DATA: &str = "the Option Data of an Object Options row of saved request page values";

/// Makes `blob` an opaque copy of content behind `mark`: no bytes, and any look refused with the mark.
pub fn mark_carried(blob: &BlobRef, mark: std::sync::Arc<str>) {
    let mut buf = blob.borrow_mut();
    buf.bytes.clear();
    buf.write_pos = 0;
    buf.loaded = true;
    buf.written = true;
    buf.render_pending = Some(mark);
}

/// The carried mark (`is_carried_mark`) of the buffer an InStream value reads, if it reads one.
pub fn carried_mark_of_in(v: &Value) -> Option<std::sync::Arc<str>> {
    let Value::Library(_, h) = v else { return None };
    match &*h.borrow() {
        LibraryValue::InStream(s) => s.render_pending().filter(|m| is_carried_mark(m)),
        _ => None,
    }
}

/// Whether a mark is one of the two unpinned Blob writes above (they refuse any look, not only a report column).
pub fn is_unloaded_write_mark(what: &str) -> bool {
    what == UNLOADED_WRITE || what == UNLOADED_THEN_LOADED
}

/// The refusal for a look at the output of a report that was run for its effects only (ADR-040).
pub fn render_pending_error(report: &str) -> Signal {
    if crate::placeholder_output::is_placeholder(report) {
        return crate::placeholder_output::refusal(report);
    }
    if report == UNLOADED_WRITE {
        return Signal::Unsupported(
            "a Blob written through a stream after the record was read without CalcFields, shorter than its stored content \
             (whether the stored bytes stay after the new ones is not pinned)"
                .into(),
        );
    }
    if report == UNLOADED_THEN_LOADED {
        return Signal::Unsupported(
            "a Blob written through a stream created before CalcFields loaded it, after a read without CalcFields \
             (whether the write replaces the content is not pinned)"
                .into(),
        );
    }
    if report == PACKAGE_CARRIED {
        return Signal::Unsupported(
            "a file .NET saved with content carried unread in it (a re-encoded or re-zipped media whose bytes are not pinned)".into(),
        );
    }
    if report == MEDIA_SET_FILE_REENCODED {
        return Signal::Unsupported(
            "a file MediaSet.ExportFile wrote for an item BC re-encodes (its bytes are not pinned)".into(),
        );
    }
    if report == MEDIA_REENCODED {
        return Signal::Unsupported(
            "the bytes Media.ExportStream gives on a major that re-encodes an imported PNG (not pinned)".into(),
        );
    }
    if report == MEDIA_PNG_STORED_REENCODED {
        return Signal::Unsupported(
            "the stored Tenant Media content of an imported PNG (BC re-encodes it; UsAppLogo.al and W7Media.al do not pin the bytes)"
                .into(),
        );
    }
    if report == MEDIA_JPG_HOLDING_PNG {
        return Signal::Unsupported(
            "the stored content of a .jpg file holding a PNG that Media.ImportFile read (BC re-encodes it; ReMediaJpgHoldingPng.al:108 \
             does not pin the bytes)"
                .into(),
        );
    }
    if report == WORKBOOK_OPEN {
        return Signal::Unsupported(
            "a file a DotNet WorkbookWriter created by its name, before the writer is closed (what the file holds then is not \
             pinned)"
                .into(),
        );
    }
    if report == DOTNET_BRIDGE_OVERWRITTEN {
        return Signal::Unsupported(
            "a Blob whose bytes a DotNet call wrote over after it had handed them back (the call succeeds; what the Blob holds \
             then is not pinned)"
                .into(),
        );
    }
    if report == DOTNET_WRITE_AFTER_CLOSE {
        return Signal::Unsupported(
            "a Blob a DotNet System.IO.Stream wrote to after Close or Dispose (the write succeeds; what the Blob holds then is not \
             pinned)"
                .into(),
        );
    }
    if report == QUERY_METADATA {
        return Signal::Unsupported(
            "the bytes of the Metadata Blob of Application Object Metadata (not pinned; only QueryMetadataReader.FromStream \
             reads it)"
                .into(),
        );
    }
    if report == TENANT_LAYOUT_STORED {
        return Signal::Unsupported(
            "the stored layout bytes of a Tenant Report Layout row (BC rewrites them; not pinned)".into(),
        );
    }
    if report == MEDIA_DOCX_REZIPPED {
        return Signal::Unsupported(
            "the Tenant Media row and the exported bytes of a Word package (.docx, .dotx, .docm) imported into a Media or MediaSet \
             (BC stores a re-zipped package whose bytes depend on the host: corpus PR 1469, MediaDocxRezip.al)"
                .into(),
        );
    }
    if report == SAVED_OPTION_DATA {
        return Signal::Unsupported(
            "the Option Data of the Object Options row a SaveValues request page's OK wrote (only that it holds the value is \
             pinned, not its text)"
                .into(),
        );
    }
    if report.starts_with(LAYOUT_FILE_GENERATED) {
        return Signal::Unsupported(
            "the bytes of a report layout file the AL compiler generates (the app does not hold the file; not pinned)"
                .into(),
        );
    }
    // ADR-044 uses the same mark for the picture a `System.Drawing.Bitmap` was asked to save: the name is the .NET type.
    if report.starts_with("System.Drawing.") {
        return Signal::unsupported(format!("picture drawn by {report} is not produced"));
    }
    Signal::unsupported(format!("rendered output of report {report} is not produced"))
}

/// Records that AL looked at a pending buffer.
pub fn note_pending_observation(report: &std::sync::Arc<str>) {
    OBSERVED.with(|o| *o.borrow_mut() = Some(report.clone()));
    OBSERVED_ANY.with(|c| c.set(true));
}

/// The refusal for a look at a pending buffer that happened since the last call, if one did. One branch on a
/// thread-local flag in the usual case.
pub fn take_pending_observation() -> Option<Signal> {
    if !OBSERVED_ANY.with(|c| c.get()) {
        return None;
    }
    OBSERVED_ANY.with(|c| c.set(false));
    OBSERVED
        .with(|o| o.borrow_mut().take())
        .map(|r| render_pending_error(&r))
}

impl BlobBuf {
    /// Refuses a look at the buffer when it is pending (ADR-040).
    pub fn observe(&self) -> Result<(), Signal> {
        match &self.render_pending {
            Some(report) => Err(render_pending_error(report)),
            None => Ok(()),
        }
    }

    /// The bytes a stream on the buffer sees when no render is pending: none while the content was not loaded.
    pub(crate) fn visible(&self) -> &[u8] {
        if self.loaded { &self.bytes } else { &[] }
    }
}

/// A buffer that follows the borrowing rules of a `RefCell` (any number of readers or one writer,
/// else a panic) and can be shared between threads: the platform listings hold blob columns, and
/// the test threads read them.
#[derive(Debug, Default)]
pub struct BlobCell(std::sync::RwLock<BlobBuf>);

impl BlobCell {
    pub fn new(buf: BlobBuf) -> BlobCell {
        BlobCell(std::sync::RwLock::new(buf))
    }

    /// Shared access; panics while the buffer is borrowed mutably, as `RefCell::borrow` does.
    pub fn borrow(&self) -> std::sync::RwLockReadGuard<'_, BlobBuf> {
        match self.0.try_read() {
            Ok(g) => g,
            Err(std::sync::TryLockError::Poisoned(p)) => p.into_inner(),
            Err(std::sync::TryLockError::WouldBlock) => panic!("already mutably borrowed"),
        }
    }

    /// Exclusive access; panics while the buffer is borrowed, as `RefCell::borrow_mut` does.
    pub fn borrow_mut(&self) -> std::sync::RwLockWriteGuard<'_, BlobBuf> {
        match self.0.try_write() {
            Ok(g) => g,
            Err(std::sync::TryLockError::Poisoned(p)) => p.into_inner(),
            Err(std::sync::TryLockError::WouldBlock) => panic!("already borrowed"),
        }
    }
}

pub type BlobRef = std::sync::Arc<BlobCell>;

pub fn new_blob() -> BlobRef {
    std::sync::Arc::new(BlobCell::new(BlobBuf {
        bytes: Vec::new(),
        write_pos: 0,
        shared_pos: None,
        loaded: true,
        fetched: true,
        refetch: false,
        persisted: false,
        temp_row: false,
        uncompressed: false,
        written: false,
        written_base: None,
        render_pending: None,
        inserted: false,
        temp_inserted: false,
        db_row: false,
        first_write_truncates: false,
        file: false,
        dotnet_view: 0,
        dotnet_rewritten: false,
        unread_content: false,
        never_loaded_insert: false,
        temp_read: false,
        assigned_unsaved: false,
        assigned_write: AssignedWrite::No,
        utf16_binary: false,
        unicode_read: None,
        content_edits: 0,
        line_breaks: Default::default(),
    }))
}

/// A copy with its own buffer (what a database table stores and returns).
/// The unloaded copy a Get of a temporary record hands out for a persisted Blob.
pub fn copy_blob_temp_row(b: &BlobRef) -> BlobRef {
    let c = copy_blob(b, false);
    c.borrow_mut().temp_row = true;
    c
}

/// The value `FieldRef.Value` hands out for a stored row's Blob with content that was not read with CalcFields: empty
/// (`HasValue` No, `Length` 0, corpus:"LT RfT Values"/QP_Blob_GetTable_ValueWithoutCalcFields), marked `unread_content`.
pub fn unread_content_blob() -> BlobRef {
    let b = new_blob();
    b.borrow_mut().unread_content = true;
    b
}

pub fn copy_blob(b: &BlobRef, loaded: bool) -> BlobRef {
    let b = b.borrow();
    // The marks a copy keeps; every other field starts as a buffer's default (not written, not a row's, no stream).
    std::sync::Arc::new(BlobCell::new(BlobBuf {
        bytes: b.bytes.clone(),
        loaded,
        fetched: loaded,
        render_pending: b.render_pending.clone(),
        inserted: b.inserted,
        utf16_binary: b.utf16_binary,
        ..Default::default()
    }))
}

/// The value `Target.Field := Source` stores when the source Blob is held elsewhere too (a field of another record, a
/// Variant): a buffer of its own with everything the source shows, so a later Clear of the source or a new write to it does
/// not reach the target, and the reverse (al-runner issue 7128): corpus:"LT BFA Blob Assign Copy"/RunCase
/// RunCase, corpus:"LT BFA Blob Assign Copy"/Importer Importer, expected at corpus:"LT BFA Blob Assign Copy"/ExpectAll (temporary and stored tables). A record assignment copies its Blobs as
/// well (corpus:"LT PnA Blob AssignRename"/Assign_Temporary Assign_Temporary `copy-after-source-change`).
pub fn copy_for_assignment(b: &BlobRef) -> BlobRef {
    let mut copy = b.borrow().clone();
    copy.dotnet_view = 0;
    copy.dotnet_rewritten = false;
    copy.temp_inserted = false;
    copy.assigned_unsaved = false;
    copy.never_loaded_insert = false;
    copy.temp_read = false;
    copy.shared_pos = None;
    copy.line_breaks = crate::stream_line_breaks::LineBreakHistory::cleared(copy.content_edits);
    std::sync::Arc::new(BlobCell::new(copy))
}

/// The unloaded copy a read of a database row hands out (`BlobBuf::db_row`).
pub fn copy_blob_db_row(b: &BlobRef) -> BlobRef {
    copy_blob_db_row_of(b, false)
}

/// [`copy_blob_db_row`] of a field whose `Compressed` property is false when `uncompressed`.
pub fn copy_blob_db_row_of(b: &BlobRef, uncompressed: bool) -> BlobRef {
    let c = copy_blob(b, false);
    {
        let mut c = c.borrow_mut();
        c.db_row = true;
        c.uncompressed = uncompressed;
    }
    c
}

/// Writes `bytes` at the buffer's write position (over what is there, then past the end) and
/// moves the position on.
pub fn write_bytes(b: &BlobRef, bytes: &[u8]) {
    write_bytes_at(b, bytes);
}

/// Replaces the buffer's bytes with `bytes`, the position at their end: a .NET writer rewrote the whole content of the stream
/// it was handed (al-runner issue 8360). It counts as a write from position 0, then the buffer is cut to the new length.
pub fn replace_bytes(b: &BlobRef, bytes: &[u8]) {
    b.borrow_mut().write_pos = 0;
    write_bytes_at(b, bytes);
    b.borrow_mut().bytes.truncate(bytes.len());
}

/// Every write into a buffer, AL's or .NET's, after a served .NET rewrite ([`BlobBuf::dotnet_rewritten`]): what the buffer then
/// holds is not measured, so it gets main's mark for an unmeasured .NET write, and a read refuses (al-runner issue 7947).
pub fn note_write(buf: &mut BlobBuf) {
    if buf.dotnet_rewritten {
        buf.render_pending = Some(DOTNET_BRIDGE_OVERWRITTEN.into());
    }
}

/// [`write_bytes`]; answers whether the write started at the end of what the buffer held (an append). A write that is no
/// append into a buffer a marked text was written to leaves bytes that no longer stand for what BC holds: the buffer's mark
/// becomes `rendered_text::WRITTEN_OVER_KIND` (ADR-040 amendment 2026-11-12, A4).
fn write_bytes_at(b: &BlobRef, bytes: &[u8]) -> bool {
    let mut buf = b.borrow_mut();
    buf.unicode_read = None;
    buf.assigned_unsaved = false;
    buf.assigned_write = AssignedWrite::No;
    buf.never_loaded_insert = false;
    if !buf.written {
        buf.written_base = Some(buf.bytes.clone());
    }
    if buf.first_write_truncates {
        buf.first_write_truncates = false;
        if buf.loaded {
            buf.render_pending = Some(UNLOADED_THEN_LOADED.into());
        } else {
            // corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_ShorterWrite_Modify, corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_LongerWrite_Modify, corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_EmptyStoredBlob_Write_Modify: the record held none of the stored content, the write is all of it.
            buf.bytes.clear();
            buf.write_pos = 0;
            buf.render_pending = None;
        }
    }
    note_write(&mut buf);
    let at = buf.write_pos.min(buf.bytes.len());
    let appended = at == buf.bytes.len();
    if !appended
        && !bytes.is_empty()
        && let Some(over) = buf
            .render_pending
            .as_deref()
            .filter(|m| crate::rendered_text::is_written(m))
            .map(crate::rendered_text::written_over)
    {
        buf.render_pending = Some(over);
    }
    let overlap = bytes.len().min(buf.bytes.len() - at);
    buf.bytes[at..at + overlap].copy_from_slice(&bytes[..overlap]);
    buf.bytes.extend_from_slice(&bytes[overlap..]);
    buf.content_edits = buf.content_edits.wrapping_add(1);
    buf.write_pos = at + bytes.len();
    buf.loaded = true;
    buf.refetch = false;
    buf.persisted = false;
    buf.written = true;
    buf.inserted = false;
    if buf.write_pos == buf.bytes.len() && buf.render_pending.as_deref() == Some(UNLOADED_WRITE) {
        buf.render_pending = None;
    }
    appended
}

/// How text becomes bytes in a stream. MSDos is code page 437 and the default (corpus:"Probe Streams Contracts":
/// WriteText_DefaultEncodingIsWindows1252_NotUtf8: 'é' is 82, WriteText_ExplicitEncodings_Bytes); Windows is cp1252;
/// UTF16 is little endian without a byte order mark.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum Encoding {
    Utf8,
    Windows,
    #[default]
    MsDos,
    Utf16,
}

/// Unicode of the code page 437 bytes 0x80..=0xFF.
pub(crate) const CP437_HIGH: [char; 128] = [
    'Ç', 'ü', 'é', 'â', 'ä', 'à', 'å', 'ç', 'ê', 'ë', 'è', 'ï', 'î', 'ì', 'Ä', 'Å', 'É', 'æ', 'Æ', 'ô', 'ö', 'ò', 'û',
    'ù', 'ÿ', 'Ö', 'Ü', '¢', '£', '¥', '₧', 'ƒ', 'á', 'í', 'ó', 'ú', 'ñ', 'Ñ', 'ª', 'º', '¿', '⌐', '¬', '½', '¼', '¡',
    '«', '»', '░', '▒', '▓', '│', '┤', '╡', '╢', '╖', '╕', '╣', '║', '╗', '╝', '╜', '╛', '┐', '└', '┴', '┬', '├', '─',
    '┼', '╞', '╟', '╚', '╔', '╩', '╦', '╠', '═', '╬', '╧', '╨', '╤', '╥', '╙', '╘', '╒', '╓', '╫', '╪', '┘', '┌', '█',
    '▄', '▌', '▐', '▀', 'α', 'ß', 'Γ', 'π', 'Σ', 'σ', 'µ', 'τ', 'Φ', 'Θ', 'Ω', 'δ', '∞', 'φ', 'ε', '∩', '≡', '±', '≥',
    '≤', '⌠', '⌡', '÷', '≈', '°', '∙', '·', '√', 'ⁿ', '²', '■', '\u{a0}',
];

/// What the Windows tier reads for the code page 437 bytes whose character code page 1252 does not have (corpus
/// corpus:"LT StT Encodings"/CrossEncodingUtf8ToOthers and CrossEncodingWindowsToOthers, corpus:"W7 Stream Read":
/// ReadTextWithLength_Utf8Sequences, corpus:"PE BigText Probe"): and corpus:"Probe RP SaveAsXml"/FileText (EF BB BF): and corpus:"LT StT Encodings"/RoundTripSameEncoding (B1 is the euro sign): XmlPort byte order mark FF FE (xmlports/import, corpus:"LT PnC XmlPort Format", corpus:"LT PnC XmlPort Triggers"): only these fifteen bytes are pinned.
const CP437_AS_READ: [(u8, char); 18] = [
    (0xFE, '\u{FE}'),
    (0xB1, '\u{20AC}'),
    (0xBB, '\u{2039}'),
    (0xBF, '\u{8F}'),
    (0xEF, '\u{D9}'),
    (0xA9, '\u{14}'),
    (0xB6, '\u{2020}'),
    (0xBC, '\u{152}'),
    (0xC3, '\u{201C}'),
    (0xDF, '\u{C8}'),
    (0xE2, '\u{CB}'),
    (0xE4, '\u{CD}'),
    (0xE9, '\u{D2}'),
    (0xFC, '\u{FD}'),
    // corpus:"LT BTW Tests"/Write_NonAscii_Utf8Stream (D0 reads as 168).
    (0xD0, '\u{A8}'),
    // reports/runtime/YReportPropsTests.al:96, the UTF-8 bytes of `年` (E5 B9 B4) read as `\u00CE\u2030\u201E`.
    (0xE5, '\u{CE}'),
    (0xB9, '\u{2030}'),
    (0xB4, '\u{201E}'),
];

/// The byte from 128 up an MS-DOS stream writes for a character the Byte to Char table gives (`conv::byte_char`): the
/// byte it came from (corpus:"LT Byte Char High"/ByteChar_139_Details, corpus:"LT Byte Char High"/TryCharToByte, `stream_write_char200` and `stream_writetext_char200`
/// write 200 for the Char 732 the Byte 200 gives, 139 for 239, 255 for 160; corpus:"LT Byte Char High"/ByteChar_CharAbove255_ToByte `char8364_write` 177).
fn msdos_table_byte(c: char) -> Option<u8> {
    u16::try_from(c as u32)
        .ok()
        .and_then(crate::conv::byte_char::char_to_byte)
        .filter(|b| *b >= 0x80)
}

/// The bytes a Windows stream keeps the call stack mark (`native::CALL_STACK_MARK`, U+FDD0) as: its UTF-8 form. In code page
/// 1252 they would be `ï·` and the undefined byte 0x90, which no text a Windows stream wrote holds next to each other
/// (0x90 is written only for U+0090).
const CALL_STACK_MARK_BYTES: &[u8] = "\u{FDD0}".as_bytes();

/// Unicode of cp1252 bytes 0x80..=0x9F (the undefined ones map to themselves, as .NET does).
const CP1252_HIGH: [u16; 32] = [
    0x20AC, 0x0081, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, 0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x008D,
    0x017D, 0x008F, 0x0090, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, 0x02DC, 0x2122, 0x0161, 0x203A,
    0x0153, 0x009D, 0x017E, 0x0178,
];

impl Encoding {
    pub fn encode(self, s: &str) -> Vec<u8> {
        match self {
            Encoding::Utf8 => s.as_bytes().to_vec(),
            Encoding::Utf16 => s.encode_utf16().flat_map(u16::to_le_bytes).collect(),
            Encoding::MsDos => s
                .chars()
                .flat_map(|c| match c {
                    c if (c as u32) < 0x80 => vec![c as u8],
                    // The euro sign is written as 0xB1 (corpus:"Probe Streams Contracts":
                    // WriteText_ExplicitEncodings_Bytes, corpus:"PA Stream Contracts" `61 84 94 B1 00`).
                    '€' => vec![0xB1],
                    // `¶` is the code page's 0x14, U+0080 has no byte and is `?`, `Ā` (U+0100) is written as `A`
                    // (corpus:"LT Q Stream Len Oth" Char_WriteReadLength_High_1, _2, Text_WriteLength_NonAscii,
                    // corpus PR 1248; al-runner issue 7387).
                    '\u{B6}' => vec![0x14],
                    '\u{80}' => vec![b'?'],
                    '\u{100}' => vec![b'A'],
                    // The call stack mark, kept as for a Windows stream (`CALL_STACK_MARK_BYTES`). It stands for untracked
                    // frames whose bytes are not known; what reads them is refused (`stream_call_stack`).
                    crate::native::CALL_STACK_MARK => CALL_STACK_MARK_BYTES.to_vec(),
                    c if msdos_table_byte(c).is_some() => vec![msdos_table_byte(c).expect("checked")],
                    // π is written as `p` (corpus:"LT StT Encodings"/UnmappableCharacters `msdos`: it reads back as `p`).
                    'π' => vec![b'p'],
                    // A character outside the BMP is two UTF-16 units and becomes two `?` (streams/instream-outstream/
                    // corpus:"LT P175 Stream Written"/P175_Written_None, corpus:"LT P175 Stream Written"/P175_Written_MsDos: 'aéü€😀b' is 7 bytes on the default and the MS-DOS stream).
                    c if (c as u32) > 0xFFFF => vec![b'?', b'?'],
                    c => vec![CP437_HIGH.iter().position(|u| *u == c).map_or(b'?', |i| 0x80 + i as u8)],
                })
                .collect(),
            Encoding::Windows => {
                let mut out = Vec::with_capacity(s.len());
                for c in s.chars() {
                    let cp = c as u32;
                    if cp < 0x80 || (0xA0..=0xFF).contains(&cp) {
                        out.push(cp as u8);
                    } else if c == crate::native::CALL_STACK_MARK {
                        // The runtime's mark of an untracked call stack frame has no code page 1252 byte; a call stack text
                        // written to a Windows stream reads back equal (corpus:"LT WD Call Stack To Blob"
                        // WD_CallStack_Collected_ToWindowsBlob, corpus branch al-runtime-rs-staging-1030c, al-runner issue
                        // 6310). Its bytes are not pinned: the mark is kept as its UTF-8 bytes, which `decode` reads back.
                        out.extend_from_slice(CALL_STACK_MARK_BYTES);
                    } else if c == 'π' {
                        // Written as `p` (corpus:"LT StT Encodings"/UnmappableCharacters `windows`: it reads back as `p`).
                        out.push(b'p');
                    } else if cp > 0xFFFF {
                        // Two UTF-16 units, two `?` (corpus:"LT P175 Stream Written"/P175_Written_Windows: 'aéü€😀b' is 7 bytes).
                        out.extend_from_slice(b"??");
                    } else {
                        out.push(
                            CP1252_HIGH
                                .iter()
                                .position(|u| u32::from(*u) == cp)
                                .map_or(b'?', |i| 0x80 + i as u8),
                        );
                    }
                }
                out
            }
        }
    }

    pub fn decode(self, b: &[u8]) -> String {
        match self {
            Encoding::Utf8 => String::from_utf8_lossy(b).into_owned(),
            Encoding::Utf16 => {
                let units: Vec<u16> = b.chunks_exact(2).map(|p| u16::from_le_bytes([p[0], p[1]])).collect();
                String::from_utf16_lossy(&units)
            }
            Encoding::MsDos => {
                let mut out = String::with_capacity(b.len());
                let mut i = 0;
                while i < b.len() {
                    if b[i..].starts_with(CALL_STACK_MARK_BYTES) {
                        out.push(crate::native::CALL_STACK_MARK);
                        i += CALL_STACK_MARK_BYTES.len();
                        continue;
                    }
                    out.push(match b[i] {
                        x @ 0..=0x7F => char::from(x),
                        // Every byte from 0x80 up reads as the Byte to Char table gives it (`conv::byte_char`): ReadText and BigText.Read of
                        // each byte 128 to 255 (corpus branch al-runtime-rs-staging-r6963, streams/instream-outstream/
                        // corpus:"STR ReadText MsDos High Bytes" ReadText_NoEncoding_Bytes128To159, _160To191, _192To223, _224To255).
                        x => char::from_u32(u32::from(crate::conv::byte_char::byte_to_char(x))).unwrap_or('?'),
                    });
                    i += 1;
                }
                out
            }
            Encoding::Windows => {
                let mut out = String::with_capacity(b.len());
                let mut i = 0;
                while i < b.len() {
                    if b[i..].starts_with(CALL_STACK_MARK_BYTES) {
                        out.push(crate::native::CALL_STACK_MARK);
                        i += CALL_STACK_MARK_BYTES.len();
                        continue;
                    }
                    let x = b[i];
                    out.push(match x {
                        0x80..=0x9F => char::from_u32(u32::from(CP1252_HIGH[usize::from(x - 0x80)])).unwrap_or('?'),
                        x => char::from(x),
                    });
                    i += 1;
                }
                out
            }
        }
    }

    /// Whether `decode` of `b` gives what the Windows tier gives: every code page 437 byte whose character is also in
    /// code page 1252 reads as that character, and the bytes of `CP437_AS_READ` as pinned; the rest is not pinned.
    pub fn decode_pinned(self, b: &[u8]) -> bool {
        if self != Encoding::MsDos {
            return true;
        }
        // The bytes of the call stack mark read back as the mark (`decode`), whatever code page 437 would make of them.
        let mut rest = b;
        let mut plain = Vec::with_capacity(b.len());
        while let Some((&x, tail)) = rest.split_first() {
            if rest.starts_with(CALL_STACK_MARK_BYTES) {
                rest = &rest[CALL_STACK_MARK_BYTES.len()..];
            } else {
                plain.push(x);
                rest = tail;
            }
        }
        plain.iter().all(|&x| {
            x < 0x80 || CP437_AS_READ.iter().any(|(p, _)| *p == x) || {
                let c = CP437_HIGH[usize::from(x - 0x80)] as u32;
                c <= 0xFF || u16::try_from(c).is_ok_and(|u| CP1252_HIGH.contains(&u))
            }
        })
    }

    /// Whether `encode` of `t` is pinned: ASCII, the characters code page 1252 has for a Windows stream, and for an MS-DOS
    /// stream the characters of the Byte to Char table (which read back from their byte, `decode`), the euro sign and π. A code
    /// page 437 character outside the table (a box-drawing or Greek letter) would be written as its code page 437 byte, which
    /// reads back as another character: not pinned.
    pub fn encode_pinned(self, t: &str) -> bool {
        t.is_ascii()
            || match self {
                // A call stack text with the untracked mark reads back equal from a UTF-8 stream too (corpus:"LT WD Call Stack To Blob"
                // WD_CallStack_Collected_ToWindowsBlob `utf8 round trip equal`); its other characters as for any text.
                Encoding::Utf8 => {
                    t.contains(crate::native::CALL_STACK_MARK)
                        && t.chars().all(|c| c.is_ascii() || c == crate::native::CALL_STACK_MARK)
                }
                Encoding::Windows => t.chars().all(|c| {
                    let one = c.to_string();
                    c == 'π' || self.decode(&self.encode(&one)) == one
                }),
                // `é` (0x82), `ÿ` (0x98), `¶`, U+0080 and `Ā` (corpus:"LT Q Stream Len Oth", corpus PR 1248).
                Encoding::MsDos => t.chars().all(|c| {
                    c.is_ascii()
                        || matches!(c, '€' | 'π' | 'é' | 'ÿ' | '\u{B6}' | '\u{80}' | '\u{100}')
                        || msdos_table_byte(c).is_some()
                }),
                _ => false,
            }
    }

    /// Whether the bytes `OutStream.Write(Text)` gives for `t` are pinned: what `encode_pinned` accepts, and also, on a UTF-8 or
    /// UTF-16 stream, every character of the Basic Multilingual Plane as its plain encoding, and on a Windows, MS-DOS or default
    /// stream a Cyrillic or Japanese character as '?' (corpus:"LT Y38 UW Tests" UW_Write_Utf8_Cyrillic_TableBlob,
    /// UW_Write_Cyrillic_PerEncoding; corpus:"LT P132 OutStream Unicode"/P132_Write_Default_NonLatin, corpus:"LT P132 OutStream Unicode"/P132_Write_PerEncoding_Japanese). Other characters a
    /// code page lacks may take a best-fit byte instead ('α' is 61 on MS-DOS, corpus:"LT P132 OutStream Unicode"/P132_Write_Default_NonLatin#'greek' `greek`): `write_best_fit` gives those the
    /// corpus measured, the others stay refused.
    pub fn write_text_pinned(self, t: &str) -> bool {
        let question_mark =
            |c: char| matches!(c, '\u{410}'..='\u{44F}' | '\u{3040}'..='\u{30FF}' | '\u{4E00}'..='\u{9FFF}');
        self.encode_pinned(t)
            || match self {
                // A character outside the Basic Multilingual Plane: its plain encoding on a UTF-8 or UTF-16 stream, two `?` on
                // a Windows or MS-DOS stream (corpus:"LT P129 Stream Write"/P129_WriteText_Surrogate_PerEncoding P129_WriteText_Surrogate_PerEncoding;
                // corpus:"LT P132 OutStream Unicode"/P132_Write_Default_Emoji_Surrogates on the default stream).
                Encoding::Utf8 | Encoding::Utf16 => true,
                Encoding::Windows | Encoding::MsDos => t
                    .chars()
                    .all(|c| question_mark(c) || (c as u32) > 0xFFFF || self.encode_pinned(c.encode_utf8(&mut [0; 4]))),
            }
    }

    /// Bytes per code unit of the line terminator search.
    fn unit(self) -> usize {
        if self == Encoding::Utf16 { 2 } else { 1 }
    }

    /// From the `Encoding` argument of `CreateOutStream` / `CreateInStream` (an option value).
    pub(crate) fn from_arg(a: &[Value]) -> Result<Encoding, Signal> {
        match a.get(1) {
            None => Ok(Encoding::default()),
            // Ordinals: MSDos 0, UTF8 1, UTF16 2, Windows 3 (:TextEncoding_Ordinals).
            Some(Value::Option(0, _)) => Ok(Encoding::MsDos),
            Some(Value::Option(1, _)) => Ok(Encoding::Utf8),
            Some(Value::Option(2, _)) => Ok(Encoding::Utf16),
            Some(Value::Option(3, _)) => Ok(Encoding::Windows),
            Some(other) => unsupported(format!("text encoding {}", other.describe())),
        }
    }
}

/// Where an `InStream` reads from.
#[derive(Debug)]
enum Source {
    /// Bytes taken once (a resource, a download).
    Snapshot(Vec<u8>),
    /// A Blob buffer: later writes show (the content of a buffer that was not loaded is empty).
    Live(BlobRef),
}

/// Read position over a source.
#[derive(Debug)]
pub struct InState {
    source: Source,
    pub pos: usize,
    pub enc: Encoding,
    /// A read already found the stream at its end: the next typed read there raises (corpus:"LT StT Streams"/ReadPastEnd against
    /// corpus:"LT P102 Read Typed" `pastend`: the first one answers 0).
    pub hit_end: bool,
    /// `HttpContent.WriteFrom` took the stream: only `EOS` is pinned afterwards (see [`hand_to_content`]).
    pub handed_to_content: bool,
    /// The local that owned the stream's bytes went out of scope: only `Length`, `EOS` and `ReadText` are pinned afterwards
    /// (see [`owner_out_of_scope`]).
    pub owner_gone: bool,
    /// A stream that was never created, handed to a `Report.*Layout` call that found no layout (see
    /// [`mark_not_initialized`]): only `EOS` is pinned on it.
    pub not_initialized: bool,
    /// A UTF-8 `Read(Text, 0)` at a byte order mark: the next read skips the mark, but the Position in between is not pinned
    /// (see `stream_read_len::utf8`).
    pub len0_over_mark: bool,
    /// A ReadText returned the mark of untracked call stack frames: where the stream stands now is not known
    /// (`stream_call_stack::position_unknown`). Moving the position clears it.
    pub past_call_stack_mark: bool,
    /// `Base64Convert.ToBase64(InStream, true[, OutStream])` ran on the stream: where it stands now is not measured, so every
    /// use is refused, `ResetPosition` and `Position := n` too (see `stream_line_breaks`).
    pub after_line_break_call: bool,
    /// `Blob.CreateInStream` made the stream, on a record's Blob field (see [`InState::of_blob_field`]).
    pub on_blob_field: bool,
    /// The buffer's [`BlobBuf::content_edits`] when the stream was created.
    pub created_edits: u32,
    /// Where `ReadText(Text, Length)` calls alone moved the stream from 0: equal to `pos` while no other read moved it
    /// (`in_read_text`).
    pub text_len_pos: usize,
    /// The `ReadText(Text, Length)` calls on the stream.
    pub text_len_reads: u32,
    /// The uses of the stream: every call that reaches it through `with_in_core`.
    pub uses: u32,
    /// A `:=` gave the stream to another variable, which shares it (al-vm `exec/run.rs` `mark_assigned_stream`).
    pub shared_by_assign: bool,
}

impl InState {
    pub fn snapshot(data: Vec<u8>, enc: Encoding) -> InState {
        InState {
            source: Source::Snapshot(data),
            pos: 0,
            enc,
            hit_end: false,
            handed_to_content: false,
            owner_gone: false,
            not_initialized: false,
            len0_over_mark: false,
            past_call_stack_mark: false,
            after_line_break_call: false,
            on_blob_field: false,
            created_edits: 0,
            text_len_pos: 0,
            text_len_reads: 0,
            uses: 0,
            shared_by_assign: false,
        }
    }

    /// The stream `Blob.CreateInStream` makes on a record's Blob field.
    pub fn of_blob_field(blob: BlobRef, enc: Encoding) -> InState {
        let created_edits = blob.borrow().content_edits;
        InState {
            on_blob_field: true,
            created_edits,
            ..InState::live(blob, enc)
        }
    }

    pub fn live(blob: BlobRef, enc: Encoding) -> InState {
        InState {
            source: Source::Live(blob),
            pos: 0,
            enc,
            hit_end: false,
            handed_to_content: false,
            owner_gone: false,
            not_initialized: false,
            len0_over_mark: false,
            past_call_stack_mark: false,
            after_line_break_call: false,
            on_blob_field: false,
            created_edits: 0,
            text_len_pos: 0,
            text_len_reads: 0,
            uses: 0,
            shared_by_assign: false,
        }
    }

    /// Marks the buffer a live stream reads as holding output that was never produced (ADR-040, ADR-044) and clears
    /// it of bytes. Answers false for a stream that does not read a live buffer.
    pub fn mark_render_pending(&self, what: std::sync::Arc<str>) -> bool {
        match &self.source {
            Source::Live(b) => {
                let mut buf = b.borrow_mut();
                buf.bytes.clear();
                buf.loaded = true;
                buf.render_pending = Some(what);
                true
            }
            Source::Snapshot(_) => false,
        }
    }

    /// The Blob buffer the stream reads, when it reads one.
    pub fn live_blob(&self) -> Option<&BlobRef> {
        match &self.source {
            Source::Live(b) => Some(b),
            Source::Snapshot(_) => None,
        }
    }

    /// The report whose unproduced output the stream looks at (ADR-040), if it does.
    pub fn render_pending(&self) -> Option<std::sync::Arc<str>> {
        match &self.source {
            Source::Live(b) => b.borrow().render_pending.clone(),
            Source::Snapshot(_) => None,
        }
    }

    /// Runs `f` on the bytes the stream sees now.
    pub fn with_data<T>(&self, f: impl FnOnce(&[u8]) -> T) -> T {
        match &self.source {
            Source::Snapshot(d) => f(d),
            Source::Live(b) => {
                let buf = b.borrow();
                if let Some(report) = &buf.render_pending {
                    // The stream sees nothing; the builtin that asked is refused when it returns.
                    note_pending_observation(report);
                    return f(&[]);
                }
                f(buf.visible())
            }
        }
    }

    pub fn len(&self) -> usize {
        self.with_data(<[u8]>::len)
    }

    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }

    /// The bytes from the read position on.
    /// Whether a Write of a value other than a Text went through a UTF-16 OutStream to the buffer (`BlobBuf::utf16_binary`).
    pub fn utf16_binary(&self) -> bool {
        match &self.source {
            Source::Snapshot(_) => false,
            Source::Live(b) => b.borrow().utf16_binary,
        }
    }

    /// Remembers the encoding of a `ReadText` through a UTF-8 or UTF-16 stream on a Blob a stream wrote since it was last saved
    /// or fetched, and refuses one through the other of the two encodings after it. BC then does not decode as the new stream says: on the 7 bytes of a text written with no
    /// encoding, `ReadText` through a UTF-16 stream raises InvalidStreamData after one through a UTF-8 stream raised
    /// (corpus:"LT P175 Stream Written"/P175_Written_None P175_Written_None), where the same kind of bytes on a Blob read
    /// only as UTF-16 decode with the odd byte dropped (corpus:"LT StT Encodings" CrossEncodingWindowsToOthers
    /// `windows-as-utf16`); 13 UTF-8 bytes read through a UTF-16 stream after a UTF-8 one give the UTF-8 text
    /// (corpus:"LT P175 Stream Written"/P175_Written_Utf8), and 14 UTF-16 bytes through a UTF-8 stream after a UTF-16 one the UTF-16 text (corpus:"LT P175 Stream Written"/P175_Written_Utf16).
    /// Which read decides, and whether the write's encoding counts, is not pinned.
    fn refuse_unicode_switch(&self) -> Result<(), Signal> {
        let Source::Live(b) = &self.source else {
            return Ok(());
        };
        if !matches!(self.enc, Encoding::Utf8 | Encoding::Utf16) {
            return Ok(());
        }
        let mut buf = b.borrow_mut();
        // Once the content was saved or fetched, each stream decodes as it says: E9 00 68 00 reads `éh` through a UTF-16 stream
        // after a UTF-8 one raised (corpus:"LT Y68 Small Tests" Q6_ReadText_Utf8_OfUtf16Bytes `e-acute utf16`, after Insert and CalcFields).
        if !buf.written {
            return Ok(());
        }
        match buf.unicode_read {
            Some(e) if e != self.enc => unsupported(
                "InStream.ReadText through a UTF-8 or UTF-16 stream on a Blob that an earlier ReadText read with the other of the two encodings (not pinned)",
            ),
            Some(_) => Ok(()),
            None => {
                buf.unicode_read = Some(self.enc);
                Ok(())
            }
        }
    }

    pub fn rest(&self) -> Vec<u8> {
        let pos = self.pos;
        self.with_data(|d| d[pos.min(d.len())..].to_vec())
    }

    /// Takes the bytes of a placeholder report output from the read position on and moves to the end, for a byte copy that
    /// does not look at them (`placeholder_output`). Empty for any other stream.
    pub fn drain_placeholder(&mut self) -> Vec<u8> {
        let Source::Live(b) = &self.source else {
            return Vec::new();
        };
        let buf = b.borrow();
        if crate::placeholder_output::of(&buf).is_none() {
            return Vec::new();
        }
        let rest = buf.bytes[self.pos.min(buf.bytes.len())..].to_vec();
        self.pos = buf.bytes.len();
        rest
    }

    /// Takes the bytes from the read position on and moves to the end.
    pub fn drain(&mut self) -> Vec<u8> {
        let rest = self.rest();
        self.pos = self.len();
        rest
    }
}

type NResult = Result<Value, Signal>;

fn blob_of(r: Option<&mut Value>) -> Result<BlobRef, Signal> {
    match r {
        Some(Value::Blob(b)) => Ok(b.clone()),
        other => unsupported(format!("Blob method on {}", other.describe())),
    }
}

/// What the VM kept when `Blob.CreateOutStream` opened a stream on a Blob field of a temporary record (al-vm
/// `temp_blob_share.rs`): a later call that takes the stream is checked against it, as the record may have moved to another
/// key or a row may have come to hold the buffer since.
#[derive(Debug)]
pub struct OutOpen {
    /// The record whose field the stream was opened on.
    pub record: std::rc::Weak<std::cell::RefCell<crate::value::RecordState>>,
    /// The position of the Blob field in the record.
    pub field: usize,
    /// The record's primary key when the stream was opened.
    pub key: Vec<Value>,
    /// The stream writes to the buffer the VM gave the record at the open (al-vm `temp_blob_share.rs`).
    pub detached: bool,
}

pub(crate) fn set_stream(slot: &Value, content: LibraryValue) -> Result<(), Signal> {
    match slot {
        Value::Library(_, h) => {
            *h.borrow_mut() = content;
            Ok(())
        }
        other => unsupported(format!("a stream variable was expected, got {}", other.describe())),
    }
}

fn blob_create_out(_: &mut dyn Ctx, mut r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let enc = Encoding::from_arg(a)?;
    // A Blob that held content when a temporary table's Insert stored it: the stream writes to a copy, and the stored row
    // keeps what the Insert stored (corpus:"LT QR XP Container Tests" TT_ImportTwice_Direct:
    // row 1 written `A` and inserted, then written `C` under key 2 and inserted; Get(1) reads `A`). A Blob empty at the
    // Insert stays the row's own (corpus:"Test Blob Uncomm Isolation"/TempBlob_UncommittedWrite_SameInstanceReGet_KeepsWrite).
    if let Some(Value::Blob(b)) = r.as_deref_mut() {
        let shared = b.borrow().temp_inserted;
        if shared {
            b.borrow_mut().temp_inserted = false;
            if std::sync::Arc::strong_count(b) > 1 {
                let mut copy = b.borrow().clone();
                copy.inserted = false;
                *b = std::sync::Arc::new(BlobCell::new(copy));
            }
        }
    }
    let b = blob_of(r)?;
    let edits = {
        // The content stays (:BlobField_CreateOutStream_DoesNotEmptyExistingData).
        let mut buf = b.borrow_mut();
        buf.dotnet_view = 0;
        // An InStream created before reads a buffer a new OutStream may write over (`stream_line_breaks`).
        buf.content_edits = buf.content_edits.wrapping_add(1);
        let empty = buf.bytes.is_empty();
        let edits = buf.content_edits;
        buf.line_breaks.note_out_open(enc, empty);
        if !buf.loaded && buf.db_row {
            // A record read from the database without CalcFields: the stream replaces the stored content at its first
            // write, and leaves it while nothing is written (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_ShorterWrite_Modify, corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_OutStreamNotWritten_Modify). The Blob stays unloaded
            // until then (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_OutStreamNotWritten_Modify 'after create' is the stored size).
            buf.first_write_truncates = true;
            buf.write_pos = 0;
            buf.refetch = false;
            crate::stream_self_copy::open(&mut buf);
            drop(buf);
            set_stream(&a[0], LibraryValue::OutStream(b, enc, None, Some(edits)))?;
            return Ok(Value::Null);
        }
        // That case writes over content the record holds. Another unloaded Blob (a temporary record's, a copy of an unloaded
        // one) is not pinned: it is marked until a write reaches the stored content's end (`UNLOADED_WRITE`). A mark from an
        // earlier stream stays, as the stored bytes still decide what the Blob holds.
        let unloaded_content = !buf.loaded && !buf.bytes.is_empty();
        buf.dotnet_view = 0;
        if unloaded_content || buf.render_pending.as_deref().is_some_and(is_unloaded_write_mark) {
            buf.render_pending = Some(UNLOADED_WRITE.into());
        } else if !dotnet_bytes_unknown(buf.render_pending.as_deref()) && crate::placeholder_output::of(&buf).is_none()
        {
            // The bytes a .NET stream wrote after Close or over handed-back bytes stay unknown: the new stream writes over
            // the content, so the mark stays and a later read still refuses. So do a placeholder report output's: the stream
            // writes over its first bytes and the rest stays (`placeholder_output`).
            buf.render_pending = None;
        }
        buf.write_pos = 0;
        buf.loaded = true;
        buf.refetch = false;
        buf.persisted = false;
        crate::stream_self_copy::open(&mut buf);
        edits
    };
    set_stream(&a[0], LibraryValue::OutStream(b, enc, None, Some(edits)))?;
    Ok(Value::Null)
}

fn blob_create_in(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let enc = Encoding::from_arg(a)?;
    let b = blob_of(r)?;
    // A query's metadata is only handed to QueryMetadataReader.FromStream; a read of the stream refuses (`with_data`). Content
    // carried unread in the company build (`is_carried_mark`) gives a stream that only CopyStream moves on.
    let pending = b.borrow().render_pending.clone();
    let carried = ctx.company_build() && pending.as_deref().is_some_and(is_carried_mark);
    // A stream on a placeholder report output is no look at it; a read from the stream is (`placeholder_output`).
    let placeholder = pending
        .as_deref()
        .is_some_and(crate::placeholder_output::is_placeholder);
    if pending.as_deref() != Some(QUERY_METADATA) && !carried && !placeholder {
        b.borrow().observe()?;
    }
    {
        let mut buf = b.borrow_mut();
        buf.line_breaks.in_creates += 1;
        crate::stream_self_copy::in_created(&mut buf);
    }
    set_stream(&a[0], LibraryValue::InStream(InState::of_blob_field(b, enc)))?;
    Ok(Value::Null)
}

/// `CreateInStream(var InStream [, Encoding])` over no bytes (a `FileUpload` no client filled).
pub(crate) fn create_empty_in_stream(a: &mut [Value]) -> Result<(), Signal> {
    let enc = Encoding::from_arg(a)?;
    let b = BlobCell::new(BlobBuf {
        bytes: Vec::new(),
        write_pos: 0,
        shared_pos: None,
        loaded: true,
        fetched: true,
        refetch: false,
        persisted: false,
        temp_row: false,
        uncompressed: false,
        written: false,
        written_base: None,
        render_pending: None,
        inserted: false,
        temp_inserted: false,
        db_row: false,
        first_write_truncates: false,
        file: false,
        dotnet_view: 0,
        dotnet_rewritten: false,
        unread_content: false,
        never_loaded_insert: false,
        temp_read: false,
        assigned_unsaved: false,
        assigned_write: AssignedWrite::No,
        utf16_binary: false,
        unicode_read: None,
        content_edits: 0,
        line_breaks: Default::default(),
    });
    set_stream(
        &a[0],
        LibraryValue::InStream(InState::live(std::sync::Arc::new(b), enc)),
    )
}

fn blob_has_value(ctx: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    // corpus:"Test InOutStream" InOutStream_WriteText_BlobHasValue: true after Get without CalcFields.
    let b = blob_of(r)?;
    let buf = b.borrow();
    if buf.render_pending.as_deref() == Some(QUERY_METADATA) {
        return Ok(Value::Boolean(true));
    }
    // The stored content of an imported PNG has a value (corpus:"W6 Tenant Media Probe"/TenantMedia_RowAfterImportStream,
    // onprem corpus:"LT S Media Files"/Media_ImportFile_ExportFile `hascontent=Yes`); its bytes are not pinned.
    if buf.render_pending.as_deref() == Some(MEDIA_PNG_STORED_REENCODED) {
        return Ok(Value::Boolean(true));
    }
    // Content carried unread in the company build is never empty (Temp Blob.FromFieldRef asks, TempBlobImpl.Codeunit.al:76).
    if ctx.company_build() && buf.render_pending.as_deref().is_some_and(is_carried_mark) {
        crate::assumptions::assume(crate::assumptions::Assumption::CompanyBuildCarriedContentNotEmpty);
        return Ok(Value::Boolean(true));
    }
    // A placeholder report output exists and is not empty, as BC's rendering (ADR-040 amendment 2026-11-11).
    if crate::placeholder_output::of(&buf).is_none() {
        buf.observe()?;
    }
    Ok(Value::Boolean(!buf.bytes.is_empty()))
}

/// `Blob.Import(Name)` (al-language-onprem/session-system/database-and-blob-operations/OBlobAndSession.al:27-58): the blob holds the bytes of the
/// file, read through the host file system. A missing file raises `FileNotFound` and the blob keeps what it held (:74-103,
/// `import missing|code`, `blob length after failed import` 1); the text names the server's path and only its start and end
/// are pinned, so it is raised as an unpinned text. The name it returns is pinned only by its end (`return ends with file
/// name`): a call that uses it is refused, as is a blank name (pinned for Export only).
fn blob_import(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let name = match a.first().and_then(crate::native::text_of) {
        Some(t) => t.to_string(),
        None => return unsupported(format!("Blob.Import of {}", a.first().describe())),
    };
    if name.trim().is_empty() {
        return unsupported("Blob.Import with a blank file name (the error is pinned for Blob.Export only)");
    }
    if c.ret_used() {
        return unsupported("the file name Blob.Import returns (only its end is pinned)");
    }
    let Some(bytes) = c.fs_read(&name)? else {
        return Err(Signal::Error(Box::new(crate::native::unpinned_text_error(
            "FileNotFound",
            "the text of Blob.Import's FileNotFound error, which names the server's path (only `File ` and ` was not found.` are pinned)",
        ))));
    };
    let b = blob_of(r)?;
    let mut buf = b.borrow_mut();
    buf.bytes = bytes;
    buf.content_edits = buf.content_edits.wrapping_add(1);
    buf.write_pos = 0;
    buf.dotnet_view = 0;
    buf.loaded = true;
    buf.refetch = false;
    buf.persisted = false;
    buf.written = true;
    buf.inserted = false;
    buf.render_pending = None;
    Ok(Value::Text(name.into()))
}

fn blob_length(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    blob_length_of(c, r, false)
}

/// `Blob.Length` written as an operand of a comparison with the literal 0 (al-sema `blob_length_sign.rs`): only its sign is
/// observed, so the stored size of non-empty content that is not pinned is answered with a positive number.
pub fn blob_length_sign(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    blob_length_of(c, r, true)
}

fn blob_length_of(c: &mut dyn Ctx, r: Option<&mut Value>, sign_only: bool) -> NResult {
    let b = blob_of(r)?;
    let buf = b.borrow();
    // The size of a placeholder report output is known only to be greater than 0 (`placeholder_output::size`).
    if let Some(mark) = crate::placeholder_output::of(&buf) {
        return Ok(crate::placeholder_output::size(mark));
    }
    buf.observe()?;
    // Only the sign is pinned for a call stack text: it is not empty (corpus:"LT WD Call Stack To Blob"/WD_CallStack_Collected_ToWindowsBlob).
    if !sign_only {
        crate::stream_call_stack::refuse_length(&buf.bytes, "Blob.Length")?;
    }
    if !buf.loaded {
        // Before CalcFields the length is the stored size. An empty blob is 0 (corpus:"PA Stream Contracts":
        // BlobLength_EmptyUnloaded); a temporary row's is its content's (corpus:"LT PnA Blob Length":
        // Length_InMemoryAndFindVariants). The stored size is the content plus 6 on every major for 4 bytes (corpus:"LT StT Streams"/LengthNeedsCalcFields,
        // LengthNeedsCalcFields), 5 bytes (corpus:"Probe Streams Contracts"/Blob_Length_WithoutCalcFields_ReportsTheStoredSize, Blob_Length_WithoutCalcFields_ReportsTheStoredSize),
        // 8 bytes (corpus:"LT BAC Tests"/Persistent_InsertedRecord_Blob, Persistent_InsertedRecord_Blob) and 12 bytes (corpus:"LT BAC Tests"/Persistent_WithoutSetAutoCalcFields_Blob, corpus:"LT BAC Tests"/Persistent_CalcFields_Blob;
        // corpus:"LT TB Temporary Blob"/RealTable_ModifyThenGet), and for 1 and 2 bytes from BC 29 (misc/lt-probes-needed-1/
        // corpus:"LT PnA Blob Length"/Length_ByStoredSize, Length_ByStoredSize; the test is BC 29 only). 100 bytes and more are a compressed size (corpus:"LT PnA Blob Length"/Length_ByStoredSize:
        // 10, 31, 118 for 100, 10000, 100000 `x`). The other sizes are not pinned and are refused. Probe wanted (docs/probes-needed.md).
        let n = buf.bytes.len();
        if n == 0 || buf.temp_row {
            return Ok(Value::Integer(n as i32));
        }
        // A field with `Compressed = false` stores the content size on every host
        // (corpus:"LT BSS Probe" StoredSize_*_Result, the `U-` observations g, fs and mg).
        if buf.uncompressed {
            return Ok(Value::Integer(n as i32));
        }
        // 2 and 3 bytes on every major: corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_LongerWrite_Modify ('ab' 8), corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_ShorterWrite_Modify ('new' 9).
        // The stored size is compressed (40 repeated digits are 19 at corpus:"LT BlobCalc"/RF_CompanyInformationPicture_GetWithoutCalcFields_Write), so for longer content only the texts the corpus
        // stored are given: 'stored' 12 (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_OutStreamNotWritten_Modify) and 'a long stored value' 25 (corpus:"LT BlobCalc"/RF_GetWithoutCalcFields_ShorterWrite_Modify).
        let pinned = matches!(n, 2 | 3 | 4 | 5 | 8 | 12)
            || (n == 1 && c.gate(al_version::Gate::ProbedValuesDifferFrom29))
            || matches!(&buf.bytes[..], b"stored" | b"a long stored value");
        if is_y57_three_mb(&buf.bytes) {
            return Ok(Value::Integer(3072));
        }
        if let Some(size) = measured_stored_size(&buf.bytes, c.gate(al_version::Gate::ProbedValuesDifferFrom29)) {
            return Ok(Value::Integer(size));
        }
        if !pinned && sign_only {
            // The stored size of non-empty content is positive whenever HasValue is Yes, for every content measured (1 byte to 5 MB;
            // text, XML, random, zero and repeated bytes; Compressed true and false; Get, FindSet and Modify): the `g=`, `fs=` and `mg=`
            // values of corpus:"LT BSS Probe" StoredSize_*_Result (`p` = positive; Windows 27.5, 28.5). An
            // empty or cleared blob is 0 with HasValue No (corpus:"LT BSS Probe"/StoredSize_EmptyAndCleared_Result). Assumed until that file is in the pinned corpus
            // (`blob-stored-size-positive`). Any positive number answers the comparison.
            crate::assumptions::assume(crate::assumptions::Assumption::BlobStoredSizePositive);
            return Ok(Value::Integer(n as i32 + 6));
        }
        if !pinned {
            return unsupported(format!(
                "Blob.Length before CalcFields of a stored blob of {n} bytes (the stored size is not pinned)"
            ));
        }
        return Ok(Value::Integer(n as i32 + 6));
    }
    Ok(Value::Integer(buf.bytes.len() as i32))
}

/// The stored size of a content the corpus measured whose size the other rules do not give: 40 digits `0123456789` four times
/// are 19 (corpus:"LT BlobCalc"/RF_CompanyInformationPicture_GetWithoutCalcFields_Write, `before write`), `into field` is 16 (corpus:"LT DE Blob ToRecordRef":
/// 52-60, `modified length before calcfields`); from BC 29 (`from_29`), 100, 10000 and 100000 `x` are 10, 31 and 118
/// (corpus:"LT PnA Blob Length"/Length_ByStoredSize, Length_ByStoredSize, a BC 29 test: Linux and BC 29 compress to other sizes than Windows
/// 27 and 28, the file header of corpus:"LT BSS Probe").
fn measured_stored_size(b: &[u8], from_29: bool) -> Option<i32> {
    match b {
        b"0123456789012345678901234567890123456789" => Some(19),
        b"into field" => Some(16),
        _ if from_29 && b.iter().all(|c| *c == b'x') => match b.len() {
            100 => Some(10),
            10_000 => Some(31),
            100_000 => Some(118),
            _ => None,
        },
        _ => None,
    }
}

/// The characters `OutStream.Write(Text)` on an MS-DOS (or default) stream writes as another character of code page 437 (.NET's
/// best fit), for those corpus:"LT P132 OutStream Unicode"/P132_Write_Default_NonLatin P132_Write_Default_NonLatin measured: `αβγ` is `61 E1 3F`
/// (`a`, `ß`, `?`), `Āā` is `41 61`; and `Ω` is `O` on an MS-DOS and a Windows stream (corpus:"LT AU Edge Tests"/OtherChars, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_DefaultStream, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_WindowsStream).
/// Other encodings, and other characters, are left as they are.
fn write_best_fit(enc: Encoding, t: &str) -> std::borrow::Cow<'_, str> {
    let fit = |c: char| match (c, enc) {
        ('Ω', Encoding::MsDos | Encoding::Windows) => Some('O'),
        (_, Encoding::Utf8 | Encoding::Utf16 | Encoding::Windows) => None,
        ('α' | 'ā', _) => Some('a'),
        ('β', _) => Some('ß'),
        ('γ', _) => Some('?'),
        ('Ā', _) => Some('A'),
        _ => None,
    };
    if !t.chars().any(|c| fit(c).is_some()) {
        return std::borrow::Cow::Borrowed(t);
    }
    std::borrow::Cow::Owned(t.chars().map(|c| fit(c).unwrap_or(c)).collect())
}

/// The one large content whose stored size is pinned: 3 MB of `x` and 7 `y`, stored as 3072 bytes
/// (corpus:"LT Y57 Blob Length Integer"/BlobLength_IntoInteger `after_get_int`).
fn is_y57_three_mb(b: &[u8]) -> bool {
    const X: usize = 3 * 1024 * 1024;
    b.len() == X + 7 && b[..X].iter().all(|c| *c == b'x') && b[X..].iter().all(|c| *c == b'y')
}

fn in_state<'a>(r: Option<&'a mut Value>) -> Result<std::cell::RefMut<'a, LibraryValue>, Signal> {
    match r {
        Some(Value::Library(_, h)) => Ok(h.borrow_mut()),
        other => unsupported(format!("InStream method on {}", other.describe())),
    }
}

/// Refuses a stream that looks at the output of a report that was never produced (ADR-040), without reading it.
pub fn refuse_pending_in(v: &mut Value) -> Result<(), Signal> {
    with_in(Some(v), |_| Ok(()))
}

/// The whole content of an `InStream` for the constructor of the server class `ImageHandler` (al-vm `dotnet/image_handler.rs`,
/// assumption `image-handler-measured-images`), whatever the stream's position, with the stream left as it was (position, EOS and
/// the later readers of it are unchanged: ImageHandlerGetSize.al GetImageSize_Png_StreamNotAtStart, GetImageSize_ThenNextReader).
/// So this is no use of the stream: it counts none (`uses`, `in_uses`). The refusals of [`with_in`] apply that the probe does
/// not lift: a pending render. The states the probe measured are served: an InStream after `HttpContent.WriteFrom` and after
/// `ToBase64(InStream, true)` (ImageHandlerStreamStates.al GetImageSize_AfterHttpContentWriteFrom, GetImageSize_AfterToBase64: 8x4),
/// and a stream a Report layout call left uncreated raises NotInitialized like a never created one (GetImageSize_AfterRdlcLayout...,
/// GetImageSize_AfterWordLayout...). A stream whose owner went out of scope, and a Blob a stored row did not load, stay refused.
pub fn peek_whole(v: &mut Value) -> Result<Vec<u8>, Signal> {
    let g = in_state(Some(v))?;
    match &*g {
        LibraryValue::Empty => Err(crate::xml::uninitialized("InStream")),
        LibraryValue::InStream(s) => {
            if s.not_initialized {
                return Err(crate::xml::uninitialized("InStream"));
            }
            if let Source::Live(b) = &s.source {
                let buf = b.borrow();
                if let Some(report) = &buf.render_pending {
                    return Err(render_pending_error(report));
                }
                if !buf.loaded {
                    return unsupported(
                        "DotNet ImageHandler of an InStream on a Blob a stored row did not load (not measured)",
                    );
                }
            }
            if s.owner_gone {
                return unsupported("DotNet ImageHandler of an InStream whose owner went out of scope (not measured)");
            }
            Ok(s.with_data(<[u8]>::to_vec))
        }
        _ => unsupported("DotNet ImageHandler of a stream that is not open (not measured)"),
    }
}

/// Reads the rest of an `InStream` value and moves its position to the end.
/// `HttpContent.WriteFrom(InStream)`: the bytes the stream has left, and the stream stays where it was, not at its end
/// (corpus:"LT DB Http Content Leads"/WriteFromStream_ReadAsTwice). What a read, `Length`, `Position` or `ResetPosition` of it gives
/// afterwards is not pinned: they are refused.
pub fn hand_to_content(v: &mut Value) -> Result<Vec<u8>, Signal> {
    with_in(Some(v), |s| {
        let pos = s.pos;
        let bytes = s.with_data(|d| d.get(pos..).map(<[u8]>::to_vec).unwrap_or_default());
        s.handed_to_content = true;
        Ok(bytes)
    })
}

pub fn drain_in(v: &mut Value) -> Result<Vec<u8>, Signal> {
    with_in(Some(v), |s| Ok(s.drain()))
}

fn with_in<T>(r: Option<&mut Value>, f: impl FnOnce(&mut InState) -> Result<T, Signal>) -> Result<T, Signal> {
    with_in_of(r, false, f)
}

/// `InStream.OwnerOutOfScope` (invented): the routine that created the stream on its own local (a Temp Blob, the Blob field
/// of a temporary record) hands it back and ends. BC reads it as empty: Length 0, EOS Yes, ReadText gives '' and EOS stays
/// Yes (corpus:"LT DC InStream Scope"/Item60_InStreamFromLocalTempBlob, corpus:"LT DC InStream Scope"/Item60_InStreamFromLocalTempRecord, corpus:"LT DC InStream Scope"/ViaLocalSource, corpus:"LT DC InStream Scope"/RH_VarInStreamFromOtherCodeunitLocalTempBlob, al-runner issue 5688). It is an empty stream for every
/// other use too: HttpContent.WriteFrom, CopyStream into an OutStream or a Blob field, Read, ReadText with a length, Position 1,
/// ResetPosition, Position(1) out of range, a `var` parameter and an assignment (corpus:"LT Y62 Gone InStream",
/// writer Y62). Only the DotNet uses of it stay refused (`owner_gone`, dotnet/blob_stream.rs).
pub(crate) fn owner_out_of_scope(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    with_in(r, |s| {
        s.source = Source::Snapshot(Vec::new());
        s.pos = 0;
        s.hit_end = false;
        s.owner_gone = true;
        Ok(Value::Null)
    })
}

/// A `Report.RdlcLayout`, `WordLayout` or `ExcelLayout` call whose result is used found no layout: a stream that was never
/// created stays so, and `EOS` of it then raises NotInitialized (see `in_eos_plain`). Answers false, and changes nothing, for a
/// stream that was created (what the call does to it is not pinned).
pub fn mark_not_initialized(v: &Value) -> bool {
    let Value::Library(_, h) = v else {
        return false;
    };
    let mut g = h.borrow_mut();
    if !crate::stream_cleared::holds_no_stream(&g) {
        return false;
    }
    let mut s = InState::snapshot(Vec::new(), Encoding::default());
    s.not_initialized = true;
    *g = LibraryValue::InStream(s);
    true
}

/// A stream that was never created becomes one that reads `bytes` (`Report.RdlcLayout` of a report with an RDLC layout file).
/// Answers false, and changes nothing, for a stream that was created.
pub fn create_in_of(v: &Value, bytes: Vec<u8>) -> bool {
    let Value::Library(_, h) = v else {
        return false;
    };
    let mut g = h.borrow_mut();
    if !crate::stream_cleared::holds_no_stream(&g) {
        return false;
    }
    *g = LibraryValue::InStream(InState::snapshot(bytes, Encoding::default()));
    true
}

/// The mark of the stream `Report.WordLayout` (or Rdlc, Excel) gives as a statement for a layout whose file the app does not
/// hold: the AL compiler generates a missing layout file when it builds the app, and its bytes are not pinned. A Media field
/// imports it with a value (corpus:"LT UDL Tests"/UDL_UserDefinedWordLayout_ReportLayoutListRow `has layout Yes`); any look at its
/// bytes is refused. The mark ends with the layout kind ([`layout_file_generated_mark`]).
pub const LAYOUT_FILE_GENERATED: &str = "a report layout file the AL compiler generates";

/// The mark of a generated layout file of `kind` (`RDLC`, `Word`, `Excel`).
pub fn layout_file_generated_mark(kind: &str) -> String {
    format!("{LAYOUT_FILE_GENERATED} ({kind})")
}

/// A stream that was never created becomes one that reads content behind `mark`: no bytes, and any look refused with the mark.
/// Answers false, and changes nothing, for a stream that was created.
pub fn create_in_pending(v: &Value, mark: &str) -> bool {
    let Value::Library(_, h) = v else {
        return false;
    };
    let mut g = h.borrow_mut();
    if !crate::stream_cleared::holds_no_stream(&g) {
        return false;
    }
    let blob = new_blob();
    {
        let mut b = blob.borrow_mut();
        b.loaded = true;
        b.render_pending = Some(mark.into());
    }
    *g = LibraryValue::InStream(InState::live(blob, Encoding::default()));
    true
}

/// A `Report.RdlcLayout` call as a statement on a report whose only layout is `DefaultLayout = RDLC` without a file: a stream
/// that was never created becomes an empty one (corpus:"LT P91 Static Tests"/RdlcLayout_Reports `eos=Yes`). Answers
/// false, and changes nothing, for a stream that was created.
pub fn create_empty_in(v: &Value) -> bool {
    let Value::Library(_, h) = v else {
        return false;
    };
    let mut g = h.borrow_mut();
    if !crate::stream_cleared::holds_no_stream(&g) {
        return false;
    }
    *g = LibraryValue::InStream(InState::snapshot(Vec::new(), Encoding::default()));
    true
}

/// [`with_in`]; `handed_ok` lets a stream HttpContent.WriteFrom took through (only `EOS` and `Length` read it).
fn with_in_of<T>(
    r: Option<&mut Value>,
    handed_ok: bool,
    f: impl FnOnce(&mut InState) -> Result<T, Signal>,
) -> Result<T, Signal> {
    with_in_core(r, handed_ok, false, f)
}

/// A use that may reach a stream whose position a `ToBase64(InStream, true ...)` call left unknown: the call itself, and
/// `ResetPosition` and `Position := n`, which then refuse with their own reason (`stream_line_breaks::refuse_move_after_call`).
pub(crate) fn with_in_unknown_ok<T>(
    r: Option<&mut Value>,
    f: impl FnOnce(&mut InState) -> Result<T, Signal>,
) -> Result<T, Signal> {
    with_in_core(r, false, true, f)
}

fn with_in_core<T>(
    r: Option<&mut Value>,
    handed_ok: bool,
    unknown_ok: bool,
    f: impl FnOnce(&mut InState) -> Result<T, Signal>,
) -> Result<T, Signal> {
    let mut g = in_state(r)?;
    match &mut *g {
        LibraryValue::InStream(s) => {
            // One borrow of the buffer for the pending render and the use count.
            if let Source::Live(b) = &s.source {
                let mut buf = b.borrow_mut();
                if let Some(report) = &buf.render_pending {
                    return Err(render_pending_error(report));
                }
                buf.line_breaks.in_uses += 1;
            }
            s.uses += 1;
            refuse_use(s, handed_ok, unknown_ok)?;
            f(s)
        }
        _ => unsupported("use of an InStream that was never created"),
    }
}

/// The refusals of a use of the stream, after its use counts went up (`with_in_core`, [`read_fixed`]).
fn refuse_use(s: &InState, handed_ok: bool, unknown_ok: bool) -> Result<(), Signal> {
    if s.handed_to_content && !handed_ok {
        return unsupported("use of an InStream after HttpContent.WriteFrom took it (only EOS is pinned)");
    }
    if s.not_initialized {
        return unsupported("use of an InStream a Report layout call left uncreated (only EOS is pinned)");
    }
    if !unknown_ok && s.after_line_break_call {
        return unsupported(
            "use of an InStream after Base64Convert.ToBase64(InStream, true ...) (where it stands is not measured)",
        );
    }
    Ok(())
}

/// `Read` into a type `width` bytes wide (not a Char) with the buffer borrowed once (every Read of a byte passes here). It
/// does what the end check and the read of `in_read`'s general path do, each a use of the stream through `with_in`: the use
/// counts go up once for a first read at the end, which answers `None`, and twice for a read, which answers the bytes.
/// `None` outside: a value that is no created InStream, or a buffer with a pending render or a placeholder, which
/// the general path answers.
fn read_fixed(r: Option<&mut Value>, width: usize) -> Option<Result<Option<[u8; 16]>, Signal>> {
    let Some(Value::Library(_, h)) = r else {
        return None;
    };
    let mut g = h.borrow_mut();
    let LibraryValue::InStream(s) = &mut *g else {
        return None;
    };
    let mut live = match &s.source {
        Source::Live(b) => Some(b.borrow_mut()).filter(|buf| buf.render_pending.is_none())?.into(),
        Source::Snapshot(_) => None,
    };
    let count_use = |live: &mut Option<std::sync::RwLockWriteGuard<'_, BlobBuf>>, uses: &mut u32| {
        if let Some(buf) = live {
            buf.line_breaks.in_uses += 1;
        }
        *uses += 1;
    };
    // The end check.
    count_use(&mut live, &mut s.uses);
    if let Err(e) = refuse_use(s, false, false) {
        return Some(Err(e));
    }
    let len = match (&live, &s.source) {
        (Some(buf), _) => buf.visible().len(),
        (None, Source::Snapshot(d)) => d.len(),
        (None, Source::Live(_)) => unreachable!("a live source is borrowed"),
    };
    // An empty stream is at its end like any other; the first read there answers 0, one after it raises (see `in_read`).
    let at = s.pos >= len;
    let first = at && !s.hit_end;
    if at {
        s.hit_end = true;
    }
    if first {
        return Some(Ok(None));
    }
    // The read.
    count_use(&mut live, &mut s.uses);
    let data = match (&live, &s.source) {
        (Some(buf), _) => buf.visible(),
        (None, Source::Snapshot(d)) => d.as_slice(),
        (None, Source::Live(_)) => unreachable!("a live source is borrowed"),
    };
    let pos = s.pos;
    let Some(got) = data.get(pos..pos + width) else {
        return Some(Err(crate::stream_read_len::invalid_data()));
    };
    let mut buf = [0u8; 16];
    // A Byte, the common case, without the call of a copy of variable length.
    match got {
        [b] => buf[0] = *b,
        _ => buf[..width].copy_from_slice(got),
    }
    s.pos += width;
    Some(Ok(Some(buf)))
}

/// `BigText.Read(InStream)`: the rest of the stream as text, in the stream's encoding, and the stream
/// is drained (corpus:"PE BigText Probe", probed on BC 27.5). A UTF-8 stream drops a
/// byte order mark (EF BB BF), a UTF-16 stream is little endian and drops FF FE, a Windows stream, and
/// a stream created without an encoding (MS-DOS, code page 437) keep a mark as characters.
/// A stream read part way, invalid UTF-8 and an odd UTF-16 length are not pinned.
pub(crate) fn read_all_text(stream: &mut Value) -> Result<String, Signal> {
    with_in(Some(stream), |s| {
        let (enc, pos, len) = (s.enc, s.pos, s.len());
        if pos != 0 && pos < len {
            return unsupported("BigText.Read of a stream that was read part way (not pinned)");
        }
        let bytes = s.drain();
        let body: &[u8] = match enc {
            Encoding::Utf8 if bytes.starts_with(&[0xEF, 0xBB, 0xBF]) => &bytes[3..],
            Encoding::Utf16 if bytes.starts_with(&[0xFF, 0xFE]) => &bytes[2..],
            // The text of a stream created without an encoding ends at the first NUL byte: the UTF-16 bytes `E4 00 AC 20 16 04`
            // read as one character (corpus:"LT BTW Tests"/Write_NonAscii_ExplicitEncodings, utf16.readlen).
            Encoding::MsDos => bytes.split(|b| *b == 0).next().unwrap_or(&[]),
            _ => &bytes[..],
        };
        match enc {
            // Bytes that are no UTF-8 raise the stream data error, as ReadText does (corpus pages/pages-xmlports-upload-members/
            // corpus:"LT P112 Xml Tests"/P112_Export_TriggerOrder, af379: the UTF-16 bytes of an export read through a UTF-8 stream).
            Encoding::Utf8 if std::str::from_utf8(body).is_err() => Err(crate::stream_read_len::invalid_data()),
            Encoding::Utf16 if body.len() % 2 != 0 => {
                unsupported("BigText.Read of a UTF-16 stream with an odd number of bytes (not pinned)")
            }
            // Every MS-DOS byte reads as `decode` gives (corpus:"STR ReadText MsDos High Bytes", corpus branch al-runtime-rs-staging-r6963).
            _ => Ok(enc.decode(body)),
        }
    })
}

fn in_eos(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = r.as_deref()
        && carried_mark_of_in(v).is_some()
        && base64_impl_asks(ctx)
    {
        crate::assumptions::assume(crate::assumptions::Assumption::CompanyBuildCarriedContentNotEmpty);
        return Ok(Value::Boolean(false));
    }
    in_eos_plain(r, a)
}

fn in_eos_plain(r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    crate::stream_cleared::refuse_uncreated(r.as_deref(), "EOS")?;
    // EOS of a stream a Report layout call found no layout for: the variable was never initialized
    // (corpus:"LT P105 LytRdlc Tests"/P105_RdlcLayout_Instance, corpus:"LT P105 LytWord Tests"/P105_WordLayout_Instance, corpus:"LT P105 LytXls Tests"/P105_ExcelLayout_Instance).
    if let Some(Value::Library(_, h)) = r.as_deref()
        && matches!(&*h.borrow(), LibraryValue::InStream(s) if s.not_initialized)
    {
        return Err(crate::xml::uninitialized("InStream"));
    }
    if let Some(answer) =
        crate::placeholder_output::pdf_in(r.as_deref(), &mut [], crate::placeholder_output::PdfRead::Eos)
    {
        return answer;
    }
    // A stream HttpContent.WriteFrom took is not at its end (corpus:"LT DB Http Content Leads"/WriteFromStream_ReadAsTwice): its position
    // did not move.
    with_in_of(r, true, |s| {
        crate::stream_call_stack::refuse_position(s, "EOS")?;
        Ok(Value::Boolean(s.pos >= s.len()))
    })
}

fn in_reset(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    crate::stream_cleared::reset_uncreated(r.as_deref(), c.ret_used())?;
    with_in_unknown_ok(r, |s| {
        crate::stream_line_breaks::refuse_move_after_call(s, "ResetPosition")?;
        s.pos = 0;
        s.past_call_stack_mark = false;
        Ok(Value::Boolean(true))
    })
}

fn in_length(ctx: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    // Only for "Base64 Convert Impl." (`base64_impl_asks`): content carried unread answers 1, which passes its two tests as the
    // real length does on every platform and goes nowhere else.
    if let Some(v) = r.as_deref()
        && carried_mark_of_in(v).is_some()
        && base64_impl_asks(ctx)
    {
        crate::assumptions::assume(crate::assumptions::Assumption::CompanyBuildCarriedContentNotEmpty);
        return Ok(Value::BigInteger(1));
    }
    // A cleared stream raises (corpus:"LT Y62 Gone InStream"/GoneStream_Clear); the length of a stream WriteFrom took is its whole length
    // (GoneStream_HttpContentWriteFrom `kept stream after` len=23).
    crate::stream_cleared::refuse_cleared(r.as_deref())?;
    with_in_of(r, true, |s| {
        s.with_data(|d| crate::stream_call_stack::refuse_length(d, "InStream.Length"))?;
        Ok(Value::BigInteger(s.len() as i64))
    })
}

/// `Position` is 1-based: 1 at the start, the length plus one after the last byte (corpus:"PA Stream Contracts":
/// ReadText_LengthPositionAndTerminators). `Position := P` outside 1 to the length raises.
fn group_thousands(n: i64) -> String {
    let digits = n.unsigned_abs().to_string();
    let mut out = String::new();
    for (i, c) in digits.chars().enumerate() {
        if i > 0 && (digits.len() - i) % 3 == 0 {
            out.push(',');
        }
        out.push(c);
    }
    if n < 0 { format!("-{out}") } else { out }
}

fn in_position(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    if let Some(v) = a.first() {
        let p = match v {
            Value::Integer(n) => i64::from(*n),
            Value::BigInteger(n) => *n,
            other => return unsupported(format!("InStream.Position := {}", other.describe())),
        };
        return with_in_unknown_ok(r, |s| {
            crate::stream_line_breaks::refuse_move_after_call(s, "Position :=")?;
            let len = s.len() as i64;
            if p < 1 || p > len {
                return crate::native::raise(
                    format!(
                        "The value of Position parameter 1 is outside of the permitted range. The current value is: {}. The permitted range is: from 1 to {len}.",
                        group_thousands(p)
                    ),
                    "OutsidePermittedRange",
                );
            }
            s.pos = (p - 1) as usize;
            s.past_call_stack_mark = false;
            Ok(Value::Null)
        });
    }
    crate::stream_cleared::refuse_uncreated(r.as_deref(), "Position")?;
    with_in(r, |s| {
        if s.len0_over_mark && s.pos == 0 {
            return unsupported("InStream.Position after Read(Text, 0) at a UTF-8 byte order mark (not pinned)");
        }
        crate::stream_call_stack::refuse_position(s, "Position")?;
        Ok(Value::BigInteger(s.pos as i64 + 1))
    })
}

/// Reads up to the next line feed or the end of the stream. The line feed is consumed and every
/// carriage return in the line is dropped, so CR LF is one terminator, a lone CR is not one, and a
/// final CR adds no line (corpus:"Probe Streams Contracts"/InStream_ReadText_SplitsAtLineFeed_AndDropsALoneCarriageReturn).
fn in_read_text(ctx: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // `ReadText(Text, Length)` reads at most Length characters, and stops after a line feed
    // (corpus:"PA Stream Contracts"/ReadText_LengthPositionAndTerminators).
    let max_chars = match a.get(1) {
        None => usize::MAX,
        Some(Value::Integer(n)) if *n > 0 => *n as usize,
        // A length of 0 or less raises and leaves the text and the position alone (corpus:"LT StT Streams":
        // ReadTextLengthZeroAndNegative, `An invalid length 0 was specified in stream function...` for 0 and -1).
        Some(Value::Integer(n)) => {
            return crate::native::raise(
                format!(
                    "An invalid length {n} was specified in stream function. Length must be in range 1 to 2147483647."
                ),
                "InvalidStreamLength",
            );
        }
        Some(_) => {
            return unsupported("InStream.ReadText with a length that is not an Integer (not pinned)");
        }
    };
    if a.len() > 2 {
        return unsupported("InStream.ReadText with more arguments (not pinned)");
    }
    // The PDF placeholder answers inside its pinned prefix (`placeholder_output::pdf_read`).
    if max_chars != usize::MAX
        && let Some(answer) =
            crate::placeholder_output::pdf_in(r.as_deref(), a, crate::placeholder_output::PdfRead::Text(max_chars))
    {
        return answer;
    }
    let mut enc_used = Encoding::Windows;
    crate::stream_cleared::refuse_cleared(r.as_deref())?;
    let text = with_in_of(r, false, |s| {
        s.refuse_unicode_switch()?;
        // A UTF-8 mark is taken as one only by a stream created with `TextEncoding::UTF8` (handlers/
        // corpus:"Probe Report SaveAs Dataset"/DatasetLines); a stream with the default encoding reads it as the three
        // characters 239, 187, 191 (corpus:"Probe RP SaveAsXml"/FileText). A UTF-16 mark
        // is no mark to ReadText: the default encoding reads `FF FE` as two characters (misc/lt-probes-needed-3/
        // corpus:"LT PnC XmlPort Format"/Export_BothFormatEvaluates, ` þ`).
        if s.pos == 0 {
            let utf8 = s.enc == Encoding::Utf8;
            let s_enc = s.enc;
            let bom = s.with_data(|d| {
                // A stream created as UTF-8 does not take a UTF-16 mark: it reads the bytes as UTF-8 and fails on them (xmlport/
                // corpus:"LT XpT Export Basic"/Export_ThreeRows).
                if utf8 && d.starts_with(&[0xEF, 0xBB, 0xBF]) {
                    Some((Encoding::Utf8, 3))
                } else if s_enc == Encoding::Utf16 && d.starts_with(&[0xFF, 0xFE]) {
                    // A stream created as UTF-16 skips the mark (corpus:"Probe XmlPort Contracts"/ExportedText).
                    Some((Encoding::Utf16, 2))
                } else {
                    None
                }
            });
            if let Some((e, n)) = bom {
                s.enc = e;
                s.pos = n;
            }
        }
        crate::stream_call_stack::refuse_position(s, "ReadText")?;
        let (enc, pos) = (s.enc, s.pos);
        if pos >= s.len() {
            s.hit_end = true;
        }
        let unit = enc.unit();
        let text = s.with_data(|data| {
            let rest = &data[pos.min(data.len())..];
            let mut end = 0;
            // A NUL ends the text like a line feed does and is consumed with it: the UTF-16 bytes of an export read one
            // character per call (corpus:"LT XpT Export Basic"/Export_StaticWithRecordNoRows,
            // corpus:"LT PnC XmlPort Format"/Export_BothFormatEvaluates, corpus:"LT StT Encodings"/CrossEncodingMsDosAndUtf16).
            let ends = |u: &[u8]| is_unit(u, b'\n') || u.iter().all(|b| *b == 0);
            // On UTF-8 the length counts characters, a surrogate pair once (corpus:"LT Stream Utf8 Chars"/Utf8_Euro_ReadVariants
            // Utf8_Euro_ReadVariants `ReadText(Text,1)`, corpus:"LT Stream Utf8 Chars"/Utf8_Euro_ReadVariants, corpus:"LT Stream Utf8 Chars"/Utf8_U4E2D_ReadVariants, corpus:"LT Stream Utf8 Chars"/Utf8_CjkRun_ThreeChars_LengthArguments the other characters); a byte that starts no
            // character steps one byte and raises below.
            let step = |b: u8| match b {
                0xC2..=0xDF if enc == Encoding::Utf8 => 2,
                0xE0..=0xEF if enc == Encoding::Utf8 => 3,
                0xF0..=0xF4 if enc == Encoding::Utf8 => 4,
                _ => unit,
            };
            let mut chars = 0;
            while end + unit <= rest.len() && chars < max_chars && !ends(&rest[end..end + unit]) {
                end = (end + step(rest[end])).min(rest.len());
                chars += 1;
            }
            // Stopping on the length leaves the line feed unread.
            let at_lf = end + unit <= rest.len() && ends(&rest[end..end + unit]);
            // Stopping on the length before the end of the line after a non-ASCII character is pinned only for one character per
            // stream (corpus:"LT Stream Utf8 Chars"); with more text after it, it is not.
            let cut_unpinned = enc == Encoding::Utf8 && end < rest.len() && !at_lf && !rest[..end].is_ascii();
            let line: Vec<u8> = rest[..end]
                .chunks(unit)
                .filter(|u| !is_unit(u, b'\r'))
                .flatten()
                .copied()
                .collect();
            let consumed = if at_lf || end + unit > rest.len() {
                (end + unit).min(rest.len())
            } else {
                end
            };
            // Bytes that are no UTF-8 cannot be read from a stream created as UTF-8 (xmlports/import/
            // corpus:"LT XpT Export Basic"/Export_ThreeRows: the UTF-16 bytes of an export).
            let invalid_utf8 = enc == Encoding::Utf8 && std::str::from_utf8(&line).is_err();
            (
                // Every MS-DOS byte reads as `decode` gives (corpus:"STR ReadText MsDos High Bytes", corpus branch
                // al-runtime-rs-staging-r6963).
                if invalid_utf8 { String::new() } else { enc.decode(&line) },
                consumed,
                invalid_utf8,
                cut_unpinned,
            )
        });
        let (text, consumed, invalid_utf8, cut_unpinned) = text;
        if cut_unpinned {
            return unsupported(
                "InStream.ReadText(Text, Length) on UTF-8 that stops on the length after a non-ASCII character (not pinned)",
            );
        }
        if invalid_utf8 {
            return Err(crate::stream_read_len::invalid_data());
        }
        s.pos = pos + consumed;
        if max_chars != usize::MAX {
            s.text_len_reads += 1;
            if s.text_len_pos == pos {
                s.text_len_pos = s.pos;
            }
        }
        // The line holds the mark of untracked call stack frames, which may hold line breaks: where the line ends in BC is not
        // known (a JSON text of a call stack has none and reads back equal, corpus:"LT WD Call Stack Write Text"/WD_ReporterShapes).
        s.past_call_stack_mark |= crate::stream_call_stack::holds_mark(&text);
        enc_used = enc;
        Ok(text)
    })?;
    if crate::stream_call_stack::holds_mark(&text) && ctx.ret_used() {
        crate::stream_call_stack::refuse_count("InStream.ReadText")?;
    }
    // The count is the bytes of the text in the stream's encoding, without the terminators (a UTF-16 `ab` is 4).
    // UTF-8 counts its own bytes: `aéb` is 4 (corpus:"LT P175 Stream Raw"/P175_Raw_EAcute_ReadText `utf8 utf8`).
    let n = if enc_used == Encoding::Utf8 {
        text.len() as i32
    } else {
        (Value::text_len(&text) * enc_used.unit()) as i32
    };
    a[0] = Value::Text(text.into());
    Ok(Value::Integer(n))
}

/// Whether a code unit of the stream (one byte, or two for UTF-16) is the ASCII character `c`.
fn is_unit(u: &[u8], c: u8) -> bool {
    match u {
        [b] => *b == c,
        [b, 0] => *b == c,
        _ => false,
    }
}

/// `Read` into an Integer (4 bytes, little endian: corpus:"Test InOutStream"
/// InOutStream_Write_Integer_ReadInteger) or a Byte (one byte: the HexOf helper of
/// corpus:"Probe Streams Contracts" reads a stream byte by byte). Other types are not pinned.
fn in_read(c: &mut dyn Ctx, mut r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // A type of fixed width other than a Char, on a plain stream: the end check and the read below under one borrow.
    if let [v] = &mut *a
        && !matches!(v, Value::Char(_))
        && let Ok(width) = crate::stream_read_typed::width_of(v)
        && let Some(read) = read_fixed(r.as_deref_mut(), width)
    {
        return match read? {
            None => {
                *v = crate::stream_read_typed::default_after_end(v);
                Ok(Value::Integer(0))
            }
            Some(bytes) => {
                *v = crate::stream_read_typed::decode(v, &bytes[..width])?;
                Ok(Value::Integer(width as i32))
            }
        };
    }
    // A Byte or Char of the PDF placeholder answers inside its pinned prefix (`placeholder_output::pdf_read`).
    if a.len() == 1
        && let Some(answer) =
            crate::placeholder_output::pdf_in(r.as_deref(), a, crate::placeholder_output::PdfRead::Byte)
    {
        return answer;
    }
    // A BigInteger length into a Text reads as the same Integer length, on a stream created without an encoding
    // (corpus:"STR Uncreated Use Test"/InStreamRead_TextWithBigIntegerLength, corpus:"STR Uncreated Use Test"/TryReadWithLength, corpus:"STR Uncreated Use Test"/InStreamRead_TextWithBigIntegerLength: 3, 0 and
    // 10 on a six-byte stream). A Code, a negative length and another encoding are not measured and stay refused below.
    if let (2, Value::Text(_), Some(Value::BigInteger(n))) = (a.len(), &a[0], a.get(1))
        && let Ok(n) = i32::try_from(*n)
        && n >= 0
        && with_in(r.as_deref_mut(), |s| Ok(s.enc == Encoding::default()))?
    {
        a[1] = Value::Integer(n);
    }
    // A whole text read of rendered report content gives its mark (ADR-040 amendment 2026-11-12, A2; `rendered_text`).
    if a.len() == 1
        && matches!(a[0], Value::Text(_))
        && let Some(read) = crate::rendered_text::read_in(r.as_deref(), c.ret_used(), "InStream.Read")
    {
        a[0] = Value::Text(read?.into());
        return Ok(Value::Null);
    }
    // Read(Text) of a stream that holds none raises (corpus:"STR Uncreated Use Test"/UncreatedInStream_EveryMethod `in_read`).
    if a.len() == 1 && matches!(a[0], Value::Text(_) | Value::Code(_)) {
        crate::stream_cleared::refuse_uncreated(r.as_deref(), "Read")?;
    }
    // `Read(Text, Length)`: per encoding in `stream_read_len` (UTF-8 and the single-byte encodings); UTF-16 is not pinned beyond
    // corpus:"W7 Stream Read"/ReadTextWithLength_Utf16_WhatIsConsumed ReadTextWithLength_Utf16_WhatIsConsumed and stays refused.
    if let (2, Value::Text(_) | Value::Code(_), Some(Value::Integer(n))) = (a.len(), &a[0], a.get(1)) {
        let n = *n;
        let used = c.ret_used();
        // A stream whose owner went out of scope reads nothing: 0, and the text is empty
        // (corpus:"LT Y62 Gone InStream"/GoneStream_ReadAndPosition `step2` `0|[]`).
        if used && with_in(r.as_deref_mut(), |s| Ok(s.owner_gone && s.rest().is_empty()))? {
            a[0] = Value::Text(String::new().into());
            return Ok(Value::Integer(0));
        }
        let (text, count) = with_in(r, |s| {
            crate::stream_call_stack::refuse_position(s, "Read")?;
            let got = match s.enc {
                Encoding::Utf8 => crate::stream_read_len::utf8(s, n)?,
                Encoding::Windows | Encoding::MsDos => crate::stream_read_len::single_byte(s, n)?,
                Encoding::Utf16 => crate::stream_read_len::utf16(s, Some(n))?,
            };
            Ok((got.text, got.count))
        })?;
        if used && crate::stream_call_stack::holds_mark(&text) {
            crate::stream_call_stack::refuse_count("InStream.Read")?;
        }
        a[0] = Value::Text(text.into());
        return Ok(if used {
            Value::Integer(count as i32)
        } else {
            Value::Null
        });
    }
    if a.len() > 1 {
        let Some(Value::Integer(n)) = a.get(1) else {
            return unsupported("InStream.Read with a length that is not an Integer (not pinned)");
        };
        let n = *n;
        if n < 0 {
            return unsupported("InStream.Read with a negative length (not pinned)");
        }
        let enc = with_in(r.as_deref_mut(), |s| Ok(s.enc))?;
        let Some(width) = fixed_stream_width(&a[0], enc) else {
            return unsupported("InStream.Read with a length (not pinned)");
        };
        // The length of the type reads as without one (corpus:"LT Q Stream Len Int"/Integer_WriteReadLength_1
        // `w4_rd`, :BigInteger_WriteReadLength_1 `w8_rd`, corpus:"LT Q Stream Len Oth" `w12_rd`, `w16_rd`, `w1_rd`, `w4_rd`).
        if usize::try_from(n).ok() == Some(width) {
            return in_read(c, r, &mut a[..1]);
        }
        // Any other length raises before the stream is read, also on an empty stream; the position stays
        // (corpus:"LT Q Stream Len Int"/Integer_WriteReadLength_3 `r2_r`, `r2_rval` 0/No/1; :Integer_WriteReadLength_2 `w1_r`).
        // The variable held its default value in every pinned case.
        if !is_default_fixed(&a[0]) {
            return unsupported("InStream.Read with a wrong length into a variable that holds a value (not pinned)");
        }
        return Err(invalid_stream_length(n, width));
    }
    // A Text or Code: the inverse of `Write(Text)` (:OutStream_Write_BinaryFormsOfEachType pins the
    // characters and a zero byte). It takes the characters up to the zero byte, or to the end of the
    // stream when there is none (corpus:"Probe Json Stream Bytes"/InStreamRead_Text_OnWriteTextContent_NoTerminator,
    // no error). The result is the number of bytes taken, the zero byte included
    // (:InStreamRead_Text_AfterWriteTextAndAfterWriteText_NonAscii returns 6 for 'hello' and for 'wörld',
    // :InStreamRead_Text_ReturnValueIsLength returns 7 for 'abcdef'). A Code variable is filled by
    // the caller's assignment, which truncates to its length (:InStreamRead_Text_ReturnValueIsLength).
    if matches!(a[0], Value::Text(_) | Value::Code(_)) {
        let used = c.ret_used();
        let (taken, count) = with_in(r, |s| {
            crate::stream_call_stack::refuse_position(s, "Read")?;
            if s.enc == Encoding::Utf16 {
                let got = crate::stream_read_len::utf16(s, None)?;
                return Ok((got.text, got.count));
            }
            // A UTF-8 byte order mark at the start of a stream created as UTF-8 is skipped (streams/
            // corpus:"LT DD Stream Leads"/Item68_Utf8Bom#'read utf8' Item68_Utf8Bom `read utf8` 3 [97,98,99]). The count leaves the mark out when no zero byte
            // follows (corpus:"LT TF Stream Read Matrix"/Matrix_Utf16Bom Matrix_Utf8Bom `u8 len -1` `2 [97]`); with one it is not pinned.
            if s.pos == 0 && s.enc == Encoding::Utf8 && s.with_data(|d| d.starts_with(&[0xEF, 0xBB, 0xBF])) {
                if used && s.with_data(|d| d[3..].contains(&0)) {
                    return unsupported(
                        "the result of InStream.Read into a Text over a UTF-8 byte order mark (not pinned)",
                    );
                }
                s.pos = 3;
            }
            let unit = s.enc.unit();
            let rest = s.rest();
            // At the end of the stream the Text is emptied, no error. The result is 0 on a stream of the default encoding
            // (corpus:"LT PnC InStream Read Text"/Read_Text_EmptyAndMixed, `pastEnd`) and 1 on a UTF-8 one (misc/lt-probes-needed-5/
            // PnE04Streams.al:89 and :113, `atEnd`).
            if rest.is_empty() {
                return Ok((String::new(), usize::from(s.enc == Encoding::Utf8)));
            }
            let end = rest.chunks_exact(unit).position(|u| u.iter().all(|b| *b == 0));
            // On a UTF-8 stream a text with no zero byte after it counts one more than its bytes as well: `hello` is 6
            // (corpus:"LT PnE Stream Read"/ReadText_Utf8_NoTerminator, ReadText_Utf8_NoTerminator). On a single-byte stream the count is the bytes taken
            // (corpus:"LT TF Stream Read Matrix"/Matrix_Abc#'def len -1' Matrix_Abc `def len -1` `3`, corpus:"LT TF Stream Read Matrix"/Matrix_Abc, corpus:"LT TF Stream Read Matrix"/Matrix_Utf16Odd#'def len -1' `rest 1 [98]`).
            let utf8_unterminated = end.is_none() && s.enc == Encoding::Utf8;
            // Bytes that are not UTF-8 read as with an unbounded Length (`stream_read_len::utf8`): a lead byte alone at the
            // end is dropped, FF raises (corpus:"LT TF Stream Read Matrix"/Matrix_EacuteLatin1#'u8 len -1' Matrix_EacuteLatin1 `u8 len -1` `1 []`, corpus:"LT TF Stream Read Matrix"/Matrix_TruncatedUtf8#'u8 len -1'
            // Matrix_TruncatedUtf8 `2 [97]`, corpus:"LT TF Stream Read Matrix"/Matrix_ByteFF Matrix_ByteFF and corpus:"LT TF Stream Read Matrix"/Matrix_Utf16Bom Matrix_Utf16Bom InvalidStreamData).
            if s.enc == Encoding::Utf8 && std::str::from_utf8(&rest[..end.unwrap_or(rest.len())]).is_err() {
                let got = crate::stream_read_len::utf8(s, i32::MAX)?;
                return Ok((got.text, got.count));
            }
            let (body_len, consumed) = match end {
                Some(e) => (e * unit, (e + 1) * unit),
                None => (rest.len(), rest.len()),
            };
            let counted = consumed + usize::from(utf8_unterminated);
            let body = &rest[..body_len];
            // Non-ASCII characters read as their characters on a UTF-8 stream, with and without a zero byte after them, the
            // count in bytes as for ASCII (corpus:"LT PnE Stream Read"/ReadText_Utf8_NonAscii ReadText_Utf8_NonAscii `7|wörld`; the
            // same file's TO_ReadText_NonAscii_NoTerminator `7|wörld` with no terminator,
            // `5|äö` then `5|€A`). A UTF-16 stream reads in `stream_read_len::utf16`.
            // A call stack text reads back whole on every encoding (corpus:"LT WD Call Stack Write Text"/RoundTrip `read equal`).
            // Every MS-DOS byte from 128 up reads as `decode` gives it, as for ReadText: the 128 bytes in
            // corpus:"LT Y18 Res Encodings" HighBytesMsDos `msdos read`, and F0 9F 98 80 through a Blob
            // stream of the default and the MS-DOS encoding (corpus:"LT P175 Stream Raw" P175_Raw_Emoji_Read
            // `utf8 none`, `utf8 msdos`, `trunc none`).
            s.pos += consumed;
            Ok((s.enc.decode(body), counted))
        })?;
        if used && crate::stream_call_stack::holds_mark(&taken) {
            crate::stream_call_stack::refuse_count("InStream.Read")?;
        }
        a[0] = match a[0] {
            Value::Code(_) => Value::Code(taken.into()),
            _ => Value::Text(taken.into()),
        };
        return Ok(Value::Integer(count as i32));
    }
    let width = crate::stream_read_typed::width_of(&a[0])?;
    // At the end of a stream that holds data nothing is read: the result is 0 and the variable takes its default value
    // (corpus:"LT P102 Read Typed": every `pastend_*`). A stream without any data keeps the error below.
    let at_end = with_in(r.as_deref_mut(), |s| {
        // An empty stream is at its end like any other (corpus:"LT P89 Stream Numbers":
        // Integer_RoundTrip_PastEnd `read_empty`, with the second read raising: corpus:"PR File Upload Probe"/ReadFromUnfilledStream).
        let at = s.pos >= s.len();
        // The first read at the end answers 0; one after another read already hit the end raises.
        let first = at && !s.hit_end;
        if at {
            s.hit_end = true;
        }
        Ok(first)
    })?;
    if at_end {
        a[0] = crate::stream_read_typed::default_after_end(&a[0]);
        return Ok(Value::Integer(0));
    }
    // A Char: the default and MS-DOS encodings read one byte through the Byte to Char table, Windows reads it as it is, and UTF-8 and
    // UTF-16 read two bytes as one little-endian code unit, one byte left being read as 1 with the Char 0 (xmlports/shapes-properties/
    // corpus:"LT AY Width Tests" ReadChar_*).
    if let Value::Char(_) = a[0] {
        let (ch, count) = with_in(r, |s| {
            let pos = s.pos;
            let unit = matches!(s.enc, Encoding::Utf8 | Encoding::Utf16);
            let got = s.with_data(|d| {
                d.get(pos..d.len().min(pos + if unit { 2 } else { 1 }))
                    .map(<[u8]>::to_vec)
            });
            let got = got.unwrap_or_default();
            // Nothing left after an earlier read hit the end: the stream data error of every other type (corpus:"LT StT Streams"/ReadPastEnd ReadPastEnd).
            if got.is_empty() {
                return Err(crate::stream_read_len::invalid_data());
            }
            s.pos += got.len();
            let ch = match (s.enc, got.as_slice()) {
                (Encoding::Utf8 | Encoding::Utf16, [lo, hi]) => u16::from_le_bytes([*lo, *hi]),
                (Encoding::Utf8 | Encoding::Utf16, _) => 0,
                (Encoding::Windows, [b]) => u16::from(*b),
                (_, [b]) => crate::conv::byte_char::byte_to_char(*b),
                _ => 0,
            };
            Ok((ch, got.len()))
        })?;
        a[0] = Value::Char(ch);
        return Ok(Value::Integer(count as i32));
    }
    // Every width above is at most 16 bytes: the read copies into a fixed buffer, with no allocation per call.
    let read = with_in(r, |s| {
        let pos = s.pos;
        // Fewer bytes than the type needs, also none at all: the stream data error (corpus:"PA Stream Contracts":
        // Read_IntoTypes, a BigInteger or a Decimal read from 4 bytes; corpus:"PR File Upload Probe"/ReadFromUnfilledStream, a Byte).
        let got = s
            .with_data(|d| {
                d.get(pos..pos + width).map(|b| {
                    let mut buf = [0u8; 16];
                    buf[..width].copy_from_slice(b);
                    buf
                })
            })
            .ok_or_else(crate::stream_read_len::invalid_data)?;
        s.pos += width;
        Ok(got)
    })?;
    a[0] = crate::stream_read_typed::decode(&a[0], &read[..width])?;
    Ok(Value::Integer(width as i32))
}

pub(crate) fn out_buf(r: Option<&mut Value>) -> Result<(BlobRef, Encoding), Signal> {
    match r {
        Some(Value::Library(_, h)) => match &*h.borrow() {
            LibraryValue::OutStream(b, e, ..) => Ok((b.clone(), *e)),
            _ => unsupported("use of an OutStream that was never created"),
        },
        other => unsupported(format!("OutStream method on {}", other.describe())),
    }
}

/// Writes serialised JSON (or other text a builtin produces) to an `OutStream` argument at its
/// write position. The bytes are UTF-8 whatever the encoding of the stream: UTF-8, UTF-16, Windows and
/// MS-DOS streams all receive the same bytes, and non-ASCII characters take their UTF-8 form
/// (corpus:"Probe Json Stream Bytes"/WriteTo_OutStream_Utf16_AsciiAndNonAscii, corpus:"Probe Json Stream Bytes"/WriteTo_OutStream_Windows_AsciiAndNonAscii,
/// :WriteTo_OutStream_MsDos_AsciiAndNonAscii).
pub(crate) fn write_serialised_text(stream: &mut Value, text: &str) -> Result<(), Signal> {
    let (b, _) = out_buf(Some(stream))?;
    // The stream does not move: a second `WriteTo` on the same stream writes over the first one's bytes, and the
    // blob is not emptied (corpus:"LT PnC Json Streams"/WriteTo_DefaultStream_And_Appending,
    // `[1,2]1}`). Pinned only for a stream nothing was written to; after other writes it is refused.
    if b.borrow().write_pos != 0 {
        return unsupported(
            "JSON WriteTo(OutStream) on a stream that was written to (the place it writes at is not pinned)",
        );
    }
    crate::stream_self_copy::carry(&b, crate::stream_self_copy::After::Start, || {
        write_bytes(&b, text.as_bytes());
        b.borrow_mut().write_pos = 0;
        Ok(())
    })
}

/// `BigText.Write(OutStream)`: the text in the stream's encoding, appended at the stream's position like `WriteText`, so a stream
/// written to before takes the text after it and a later `WriteText` or `Write` goes after it
/// (corpus:"LT BTW Tests"/Write_AfterWriteText_SameStream, WriteText_AfterBigTextWrite_SameStream;
/// corpus:"LT StT BigText"/WriteToStreamAndRead, corpus:"LT StT BigText"/WriteReadLargeText). Pinned bytes: ASCII; for a default or MS-DOS stream
/// `84 B1 3F` for a-umlaut, euro sign and the Cyrillic zhe, for Windows `E4 80 3F`, for UTF-8 and UTF-16 the plain encoding of
/// the same three (BigTextWriteEdges.al:Write_NonAscii_*). A character beyond those and the characters the other stream writes
/// pin (`Encoding::encode_pinned`) is refused.
/// Writes the bytes of `text` to `b`: a text that holds rendered content marks the buffer (ADR-040 amendment 2026-11-12, P7 and
/// A4; `rendered_text::mark_written`).
fn write_text_bytes(b: &BlobRef, bytes: &[u8], text: &str) {
    let appended = write_bytes_at(b, bytes);
    if crate::rendered_text::holds(text) {
        crate::rendered_text::mark_written(&mut b.borrow_mut(), crate::rendered_text::written_mark(text), appended);
    }
}

pub(crate) fn write_bigtext(stream: &mut Value, text: &str) -> Result<(), Signal> {
    let (b, enc) = out_buf(Some(stream))?;
    // The characters `OutStream.Write(Text)` pins are written the same way, best fit included: é, ß, “, Ω, 中, a surrogate pair
    // and a no-break space on a default, MS-DOS, Windows and UTF-16 stream (corpus:"LT AU Edge Tests"/OtherChars, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_DefaultStream, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_WindowsStream, corpus:"LT AU Edge Tests"/BigText_Write_OtherChars_MSDosAndUtf16Stream,
    // BigText_Write_OtherChars_*).
    let text = write_best_fit(enc, text);
    if !enc.write_text_pinned(&text) {
        return unsupported("BigText.Write of a character whose bytes in this encoding are not pinned");
    }
    write_text_bytes(&b, &enc.encode(&text), &text);
    Ok(())
}

/// Like [`write_raw_bytes`], for a write that does not move the stream: it starts at the beginning, and the stream is back there
/// after it. Refused when something else was written to the stream first.
pub fn write_raw_bytes_rewinding(stream: &mut Value, bytes: &[u8]) -> Result<(), Signal> {
    let (b, _) = out_buf(Some(stream))?;
    if b.borrow().write_pos != 0 {
        return unsupported(
            "WriteTo(OutStream) on a stream that was written to (the place it writes at is not pinned)",
        );
    }
    write_bytes(&b, bytes);
    b.borrow_mut().write_pos = 0;
    Ok(())
}

/// As [`write_raw_bytes_rewinding`], for a kind whose bytes are pinned only for a stream nothing was written to yet
/// (an attribute or a document type: whether a second write goes over the first or after it is not pinned).
pub fn write_raw_bytes_fresh(stream: &mut Value, bytes: &[u8]) -> Result<(), Signal> {
    let (b, _) = out_buf(Some(stream))?;
    if !b.borrow().bytes.is_empty() {
        return unsupported(
            "WriteTo(OutStream) of an attribute or document type into a stream that holds bytes (not pinned)",
        );
    }
    write_raw_bytes_rewinding(stream, bytes)
}

/// Writes bytes to an `OutStream` argument whatever its encoding (the caller pins the bytes).
pub fn write_raw_bytes(stream: &mut Value, bytes: &[u8]) -> Result<(), Signal> {
    let (b, _) = out_buf(Some(stream))?;
    write_bytes(&b, bytes);
    Ok(())
}

/// Takes what remains of an `InStream` argument as text, for a parser that reads bytes (JSON
/// `ReadFrom`). The bytes are read as UTF-8 whatever the encoding of the stream, and a UTF-8 byte
/// order mark is skipped (corpus:"Probe Json Stream Bytes"/ReadFrom_InStream_WithBomAndWithout, on a
/// default, Windows-encoded stream). That is the inverse of [`write_serialised_text`]; bytes that are not
/// UTF-8 are refused. The stream does not move.
pub(crate) fn read_serialised_text(stream: &mut Value) -> Result<String, Signal> {
    with_in(Some(stream), |st| {
        let bytes = st.rest();
        let text = String::from_utf8(bytes)
            .map_err(|_| Signal::Unsupported("reading bytes that are not UTF-8 from an InStream as text".into()))?;
        // UTF-16 bytes read as UTF-8 hold NUL characters: what BC makes of them is not pinned.
        if text.contains('\0') {
            return Err(Signal::Unsupported(
                "reading bytes with NUL characters (UTF-16 text?) from an InStream as UTF-8 (not pinned)".into(),
            ));
        }
        // The stream does not move: `EOS` stays false after the read (corpus:"LT PnC Json Streams"/ReadFrom_RestOfStream,
        // `eosAfter` = No), as for `XmlDocument.ReadFrom`.
        Ok(text.strip_prefix('\u{FEFF}').map(str::to_owned).unwrap_or(text))
    })
}

/// The bytes of an `InStream` from its position on; the stream does not move (`ReadFromYaml`, corpus PR 1549
/// JsonYamlFinalStreams.al:118 `whole-pos`, `whole-second-pos`).
pub(crate) fn in_stream_rest(stream: &mut Value) -> Result<Vec<u8>, Signal> {
    with_in(Some(stream), |st| Ok(st.rest()))
}

/// The read position of an `InStream` argument, 0 at its start.
pub(crate) fn in_stream_pos(stream: &mut Value) -> Result<usize, Signal> {
    with_in(Some(stream), |st| Ok(st.pos))
}

/// The encoding of an `InStream` argument (`ReadFromYaml` reads only the default and the UTF-8 ones).
pub(crate) fn in_stream_encoding(stream: &mut Value) -> Result<Encoding, Signal> {
    with_in(Some(stream), |st| Ok(st.enc))
}

/// The number of characters `WriteText(Text, Length)` writes, `None` for all of them. On a UTF-8 and a UTF-16 stream the length
/// changes nothing: the whole text is written for 3, 6, 10, 1, 0, -1 and 2147483647 (streams/P130WriteText.al:54-110,
/// P130_WriteText_WithLength_Utf8 and _NonAscii; :112-160 P130_WriteText_Sequences; :162-185 a Code argument). On a Windows and
/// an MS-DOS stream it cuts the text to that many characters: `äöü€` with 3 writes `äöü` (:94-95, :102-103); a length equal to
/// that of the text writes it (al-language-onprem-dotnet/dotnet/blob-stream-position/Y51BlobStreamPosition.al:245-247,
/// `writetext_len1`). A length beyond the text, below 1, or of another type, on those streams, is not pinned.
fn write_text_length(enc: Encoding, a: &[Value]) -> Result<Option<usize>, Signal> {
    let Some(len) = a.get(1) else {
        return Ok(None);
    };
    let Value::Integer(n) = len else {
        return unsupported(format!(
            "OutStream.WriteText with a length of {} (not pinned)",
            len.describe()
        ));
    };
    if matches!(enc, Encoding::Utf8 | Encoding::Utf16) {
        return Ok(None);
    }
    let chars = a.first().and_then(crate::native::text_of).map(|t| t.chars().count());
    match (usize::try_from(*n), chars) {
        (Ok(n), Some(chars)) if n >= 1 && n <= chars => Ok(Some(n)),
        _ => unsupported(
            "OutStream.WriteText with a length beyond the text or below 1 on a Windows or MS-DOS stream (not pinned)",
        ),
    }
}

/// `WriteText(Text)` writes the text in the stream's encoding and no terminator; `WriteText()` writes
/// CR LF (:OutStream_WriteText_WithoutArgument_WritesCarriageReturnLineFeed).
fn out_write_text(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // Only `WriteText(Text)` of a stream never created is measured (`stream_cleared::uncreated_result`).
    if crate::stream_cleared::never_created(r.as_deref())
        && a.len() == 1
        && matches!(a[0], Value::Text(_) | Value::Code(_))
    {
        return crate::stream_cleared::uncreated_result(c.ret_used(), "OutStream", Value::Integer(0));
    }
    let (b, enc) = out_buf(r)?;
    let cut = write_text_length(enc, a)?;
    let text = match a.first() {
        None => "\r\n".to_string(),
        Some(v) => match crate::native::text_of_carrying_call_stack(v) {
            // Half of a surrogate pair is written as U+FFFD on a UTF-8 and a UTF-16 stream (ADR-068; corpus:"LT StT Encodings"/LoneSurrogate
            // LoneSurrogate: 'a' + D83D + 'b' is 5 bytes in UTF-8 and 6 in UTF-16, and reads back as `a,U+FFFD,b`). Other
            // encodings are not pinned.
            Some(t) if t.has_lone() => {
                if !matches!(enc, Encoding::Utf8 | Encoding::Utf16) {
                    return unsupported(
                        "OutStream.WriteText of half of a surrogate pair on a stream that is neither UTF-8 nor UTF-16 (not pinned)",
                    );
                }
                t.audited_str().to_string()
            }
            Some(t) => t.to_string(),
            None => return unsupported("OutStream.WriteText of a value that is not text"),
        },
    };
    // A call stack text is written on every encoding (corpus:"LT WD Call Stack Write Text"/RoundTrip, WD_*_Collected_WriteText); the
    // stream holds StrLen bytes of it (corpus:"LT WD Call Stack Write Text"/RoundTrip), and StrLen of its untracked frames is not known (`stream_call_stack`).
    if crate::stream_call_stack::holds_mark(&text) && c.ret_used() {
        crate::stream_call_stack::refuse_count("OutStream.WriteText")?;
    }
    let text = match cut {
        // The characters of a call stack text's untracked frames are not known.
        Some(_) if crate::stream_call_stack::holds_mark(&text) => {
            return unsupported("OutStream.WriteText of a call stack text with a length (not pinned)");
        }
        Some(n) => text.chars().take(n).collect(),
        None => text,
    };
    let bytes = if enc == Encoding::MsDos && text.contains('\u{A7}') {
        // `OutStream.WriteText` writes `§` to an MS-DOS stream as the code page's 0x15 (corpus PR 1549
        // JsonYamlFinalStreams.al:95 `sect-m-*`, read back by ReadFromYaml as U+0015). Only this writer is measured.
        crate::assumptions::assume(crate::assumptions::Assumption::ReadFromYamlFinalShapes);
        text.split('\u{A7}')
            .map(|part| enc.encode(part))
            .collect::<Vec<_>>()
            .join(&0x15)
    } else {
        enc.encode(&text)
    };
    if a.len() == 1 {
        // `WriteText(Text)` carries the position the Blob's streams share (`stream_self_copy`, OutWritten_ThenCopy).
        crate::stream_self_copy::carry(&b, crate::stream_self_copy::After::Written, || {
            write_text_bytes(&b, &bytes, &text);
            Ok(())
        })?;
        b.borrow_mut().line_breaks.note_text_write(enc);
    } else {
        write_text_bytes(&b, &bytes, &text);
    }
    Ok(Value::Integer(bytes.len() as i32))
}

/// A Date as 4 bytes little endian: 0 for `0D`, else twice the day number (`0001-01-01` is day 1)
/// plus 731, plus 1 for a closing date. Fits every measured value: 1753-01-01, 1900-01-01, 2000-01-01,
/// 2024-03-05, 9999-12-31 and the closing date of 2024-12-31 (corpus:"Probe Streams Binary"/Write_Date_IsTheDayNumberAsFourBytes, corpus:"Probe Streams Binary"/Write_Decimal_IsTwelveBytes_ExponentThenPackedDigits).
fn date_bytes(day: i32, closing: bool) -> Result<Vec<u8>, Signal> {
    let n = match (day, closing) {
        (0, false) => 0,
        (0, true) => return unsupported("OutStream.Write of the closing date of no date (not pinned)"),
        (d, c) => 2 * d + 731 + i32::from(c),
    };
    Ok(n.to_le_bytes().to_vec())
}

/// A Decimal as 12 bytes (the file header of corpus:"Probe Streams Binary", corpus:"Probe Streams Binary"/Write_Decimal_IsTwelveBytes_ExponentThenPackedDigits, corpus:"Probe Streams Binary"/Write_Decimal_ReadsBackUnchanged): byte 0 holds
/// the sign (0x80) and the decimal exponent of the first digit plus 0x40 (1 is 0x40, 100 is 0x42, 0.01
/// is 0x3E); bytes 1 to 9 hold 18 digits as packed BCD, the first digit in the high nibble of byte 9, the
/// digits after the last significant one are zero; bytes 10 and 11 are zero. Zero is twelve zero bytes.
fn decimal_bytes(d: &rust_decimal::Decimal) -> Result<Vec<u8>, Signal> {
    let mut out = vec![0u8; 12];
    if d.is_zero() {
        return Ok(out);
    }
    let digits = d.mantissa().unsigned_abs().to_string();
    let exponent = digits.len() as i32 - 1 - d.scale() as i32;
    let digits = digits.trim_end_matches('0');
    // Digits after the 18th are dropped (corpus:"LT PnA Stream DecBytes"/Write_Decimal_Tiny, `thirds-28-places`:
    // 28 threes write 18). Whether a dropped digit of 5 or more rounds up is not pinned: refused.
    let digits = if digits.len() > 18 {
        if digits.as_bytes()[18] >= b'5' {
            return unsupported(
                "OutStream.Write of a Decimal with more than 18 digits whose 19th digit is 5 or more (rounding not pinned)",
            );
        }
        digits[..18].trim_end_matches('0')
    } else {
        digits
    };
    out[0] = (0x40 + exponent) as u8 | if d.is_sign_negative() { 0x80 } else { 0 };
    for (i, c) in digits.bytes().enumerate() {
        let v = c - b'0';
        let at = 9 - i / 2;
        out[at] |= if i % 2 == 0 { v << 4 } else { v };
    }
    Ok(out)
}

/// `Write(Value)`: Integer and Boolean take 4 bytes, BigInteger 8, a Time 4 (its value, which is the
/// millisecond of the day plus one), a Text its characters and a zero byte
/// (:OutStream_Write_BinaryFormsOfEachType, all little endian), a Date 4 and a Decimal 12 (see
/// [`date_bytes`], [`decimal_bytes`]).
fn out_write(c: &mut dyn Ctx, mut r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    // Only `Write(Integer)` of a stream never created is measured (`stream_cleared::uncreated_result`).
    if crate::stream_cleared::never_created(r.as_deref()) && a.len() == 1 && matches!(a[0], Value::Integer(_)) {
        return crate::stream_cleared::uncreated_result(c.ret_used(), "OutStream", Value::Integer(0));
    }
    let (b, enc) = out_buf(r.as_deref_mut())?;
    // A Record or a RecordId cannot be written to a stream of a Blob or a Temp Blob, with a length or without one: the error
    // is raised and nothing is written (corpus:"LT P102 Write Record"/P102_RecordId, corpus:"LT P102 Write Record"/P102_Record, streams/instream-outstream/
    // corpus:"LT Q Stream Len Oth"/Record_RecordId_WriteLength, corpus:"LT AJ Misc"/OutStream_Write_RecordId_And_Label, corpus:"LT AJ Misc"/OutStream_Write_BigText_Record_JsonObject).
    let record_kind = match &a[0] {
        Value::Record(rec) => Some(rec.try_borrow().map(|r| r.temporary).unwrap_or(true)),
        v if crate::value::record_id_no_table(v).is_some() => {
            return unsupported("OutStream.Write of a RecordId of a table number no table has (not pinned)");
        }
        Value::Library(_, h) => matches!(&*h.borrow(), LibraryValue::RecordId { .. }).then_some(false),
        _ => None,
    };
    if let Some(temporary) = record_kind {
        if temporary || b.borrow().file {
            return unsupported("OutStream.Write of a temporary Record or to a File stream (not pinned)");
        }
        return Err(Signal::Error(Box::new(crate::native::AlError {
            message: "ALStream.ALWrite, invalid stream mode: Stream".into(),
            code: "InvalidStreamMode".into(),
            ..Default::default()
        })));
    }
    // `Write(Text, Length)` writes the first Length characters (all of a shorter text) and the zero byte
    // (corpus:"PA Stream Contracts"/WriteText_NonAscii_Char_Byte_Length, `write_text_len3`, `write_text_len5_over`).
    if a.len() == 2
        && let Value::Integer(n) = a[1]
        && let Some(width) = fixed_stream_width(&a[0], enc)
    {
        // The length of the type writes as without one (corpus:"LT Q Stream Len Int"/Integer_WriteReadLength_1
        // `w4_wret`, :BigInteger_WriteReadLength_1 `w8_wret`, corpus:"LT Q Stream Len Oth" `w12_wret`, `w16_wret`, `w1_wret`, `w4_wret`).
        if usize::try_from(n).ok() == Some(width) {
            return out_write(c, r, &mut a[..1]);
        }
        if n < 0 {
            return unsupported("OutStream.Write with a negative length of a fixed-size value (not pinned)");
        }
        // Any other length raises and writes nothing (corpus:"LT Q Stream Len Int"/Integer_WriteReadLength_2 `w1_w`, `w1_bytes` 0:).
        // Only the used result is pinned.
        if !c.ret_used() {
            return unsupported("OutStream.Write with a wrong length, result unused (not pinned)");
        }
        return Err(invalid_stream_length(n, width));
    }
    if a.len() == 2 {
        let (Some(t), Value::Integer(n)) = (crate::native::text_of(&a[0]), &a[1]) else {
            return unsupported(
                "OutStream.Write with a length of something else than a Text and an Integer (not pinned)",
            );
        };
        // A negative length writes the whole text (corpus:"LT P102 Write TextLike"/P102_Text `lenneg_ret`).
        // A Code ignores the length and writes the whole text (:P102_Code `len2_ret` is 5).
        let take = if *n < 0 || matches!(a[0], Value::Code(_)) {
            usize::MAX
        } else {
            usize::try_from(*n).unwrap_or(0)
        };
        let cut: String = t.chars().take(take).collect();
        // Non-ASCII characters are written as the text without a length writes them (corpus:"LT Q Stream Len Oth"
        // Text_WriteLength_NonAscii, corpus PR 1248: `¶` is 14, `é` 82, `€` B1, then the terminator; al-runner issue 7387).
        let cut = if cut.is_ascii() {
            cut
        } else {
            let fit = write_best_fit(enc, &cut);
            if !enc.write_text_pinned(&fit) {
                return unsupported("OutStream.Write(Text, Length) of non-ASCII characters (not pinned)");
            }
            fit.to_string()
        };
        let mut v = enc.encode(&cut);
        v.extend(std::iter::repeat_n(0, enc.unit()));
        write_bytes(&b, &v);
        return Ok(Value::Integer(v.len() as i32));
    }
    if a.len() != 1 {
        return unsupported("OutStream.Write with more arguments (not pinned)");
    }
    let bytes: Vec<u8> = match &a[0] {
        // A Char is one byte in the stream's encoding (corpus:"PA Stream Contracts"/WriteText_NonAscii_Char_Byte_Length:
        // 65 is 41, 228 is 84 on a default stream); a Char of the Byte to Char table above 255 is its byte on an MS-DOS
        // stream (`msdos_table_byte`).
        Value::Char(c)
            if (*c < 256
                || (enc == Encoding::MsDos && char::from_u32(u32::from(*c)).and_then(msdos_table_byte).is_some()))
                && char::from_u32(u32::from(*c)).is_some_and(|ch| enc.encode_pinned(&ch.to_string())) =>
        {
            enc.encode(&char::from_u32(u32::from(*c)).expect("checked").to_string())
        }
        // Another Char is the byte the text of that one character writes (corpus:"LT Q Stream Len Oth" Char_WriteReadLength_High_1, _2,
        // corpus PR 1248: 182 is 14, 128 is 3F, 255 is 98, 256 is 41, 8364 is B1; al-runner issue 7387).
        Value::Char(c)
            if char::from_u32(u32::from(*c))
                .is_some_and(|ch| enc.write_text_pinned(&write_best_fit(enc, &ch.to_string()))) =>
        {
            enc.encode(&write_best_fit(
                enc,
                &char::from_u32(u32::from(*c)).expect("checked").to_string(),
            ))
        }
        // A Guid is written as .NET writes it: the first three groups little endian
        // (corpus:"PA Stream Contracts"/WriteBooleanGuidBigIntegerOthers).
        Value::Guid(g) => {
            let mut v = g.to_vec();
            v[0..4].reverse();
            v[4..6].reverse();
            v[6..8].reverse();
            v
        }
        // One byte: the probe's blob writer builds the streams BigText.Read decodes from `Write(Byte)` alone
        // (corpus:"PE BigText Probe"/Blob, whose results fix the bytes on BC 27.5).
        Value::Byte(b) => vec![*b],
        Value::Integer(n) => n.to_le_bytes().to_vec(),
        // An Option is its ordinal in 4 bytes (corpus:"LT Q Stream Len Oth"/Option_WriteReadLength_1 `nb_bytes`
        // 4:01000000 for the second member).
        Value::Option(n, _) => n.to_le_bytes().to_vec(),
        Value::Boolean(v) => i32::from(*v).to_le_bytes().to_vec(),
        Value::BigInteger(n) => n.to_le_bytes().to_vec(),
        Value::Time(t) => i32::try_from(*t)
            .map_err(|_| Signal::Unsupported("OutStream.Write of a Time outside 32 bits".into()))?
            .to_le_bytes()
            .to_vec(),
        Value::Date(d, closing) => date_bytes(*d, *closing)?,
        Value::Decimal(d) => decimal_bytes(d)?,
        // Non-ASCII characters are pinned only for a Windows stream, as one cp1252 byte each
        // (corpus:"Probe Json Stream Bytes"/InStreamRead_Text_AfterWriteTextAndAfterWriteText_NonAscii:
        // 'wörld' is 77 F6 72 6C 64 00).
        // The text ends at its first NUL character (corpus:"LT P89 Stream Text"/Text_BytesWritten `nul_char`).
        // Cyrillic and Japanese text on every encoding: `Encoding::write_text_pinned`.
        // A call stack text is written on every encoding (corpus:"LT WD Call Stack Write Text"/RoundTrip, WD_*_Collected_Write).
        Value::Text(t) | Value::Code(t)
            if enc.write_text_pinned(
                &write_best_fit(enc, t.split('\0').next().unwrap_or_default())
                    .replace(crate::native::CALL_STACK_MARK, ""),
            ) =>
        {
            if crate::stream_call_stack::holds_mark(t.as_str()) && c.ret_used() {
                crate::stream_call_stack::refuse_count("OutStream.Write")?;
            }
            let mut v = enc.encode(&write_best_fit(enc, t.split('\0').next().unwrap_or_default()));
            v.extend(std::iter::repeat_n(0, enc.unit()));
            v
        }
        other => {
            return unsupported(format!(
                "OutStream.Write of {} (its binary form is not pinned)",
                other.describe()
            ));
        }
    };
    if enc == Encoding::Utf16 && !matches!(a[0], Value::Text(_) | Value::Code(_)) {
        b.borrow_mut().utf16_binary = true;
    }
    match &a[0] {
        Value::Text(t) | Value::Code(t) => write_text_bytes(&b, &bytes, t.as_str()),
        _ => write_bytes(&b, &bytes),
    }
    Ok(Value::Integer(bytes.len() as i32))
}

/// The bytes `Write(Value)` and `Read(Value)` take for a type whose length form is pinned
/// (corpus:"LT Q Stream Len Int" and corpus:"LT Q Stream Len Oth": Integer, Boolean and Option 4, BigInteger 8,
/// Byte 1, Decimal 12, Guid 16, and Char 1 on a stream of the default encoding).
fn fixed_stream_width(v: &Value, enc: Encoding) -> Option<usize> {
    match v {
        Value::Integer(_) | Value::Boolean(_) | Value::Option(..) => Some(4),
        Value::BigInteger(_) => Some(8),
        Value::Byte(_) => Some(1),
        Value::Char(_) if enc == Encoding::MsDos => Some(1),
        Value::Decimal(_) => Some(12),
        Value::Guid(_) => Some(16),
        _ => None,
    }
}

fn is_default_fixed(v: &Value) -> bool {
    match v {
        Value::Integer(n) => *n == 0,
        Value::Option(n, _) => *n == 0,
        Value::Boolean(b) => !b,
        Value::BigInteger(n) => *n == 0,
        Value::Byte(n) => *n == 0,
        Value::Char(n) => *n == 0,
        Value::Decimal(d) => d.is_zero(),
        Value::Guid(g) => g.iter().all(|b| *b == 0),
        _ => false,
    }
}

/// "An invalid length 1 was specified in stream function. 4 was expected." (InvalidStreamLength,
/// corpus:"LT Q Stream Len Int"/Integer_WriteReadLength_2 `w1_w`).
fn invalid_stream_length(given: i32, width: usize) -> Signal {
    Signal::Error(Box::new(crate::native::AlError {
        message: format!("An invalid length {given} was specified in stream function. {width} was expected."),
        code: "InvalidStreamLength".into(),
        ..Default::default()
    }))
}

/// What the Blob holds from the shared position `p` (`stream_self_copy`), with the write position moved to its end: a same-Blob
/// copy reads that and writes it after the end.
fn held_from(out: &BlobRef, p: usize) -> Vec<u8> {
    let mut buf = out.borrow_mut();
    buf.write_pos = buf.visible().len();
    buf.visible()[p..].to_vec()
}

/// `CopyStream(OutStream, InStream [, BytesToRead])`: copies what remains of the source.
fn copy_stream(ctx: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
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
        (true, true) => return crate::stream_cleared::copy_both_uncreated(ctx.ret_used()),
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
        let (out, _) = out_buf(Some(&mut a[0]))?;
        mark_carried(&out, mark);
        return Ok(Value::Boolean(true));
    }
    // A placeholder report output is copied byte for byte and the copy carries its mark (ADR-040 amendment 2026-11-11).
    if let Some(mark) = crate::placeholder_output::of_in(&a[1]) {
        let (out, _) = out_buf(Some(&mut a[0]))?;
        let bytes = match &mut *in_state(Some(&mut a[1]))? {
            LibraryValue::InStream(s) => s.drain_placeholder(),
            _ => unreachable!("of_in found an InStream"),
        };
        let appended = write_bytes_at(&out, &bytes);
        // Another mark the target holds refuses more than this one and stays.
        let mut buf = out.borrow_mut();
        if crate::rendered_text::is_written(&mark) {
            // A copy of a text with rendered content is that text only when it was appended (`rendered_text::mark_written`).
            crate::rendered_text::mark_written(&mut buf, mark, appended);
        } else if buf.render_pending.is_none() {
            buf.render_pending = Some(mark);
        }
        return Ok(Value::Boolean(true));
    }
    let (out, _) = out_buf(Some(&mut a[0]))?;
    let (start, bytes) = with_in(Some(&mut a[1]), |s| {
        let start = crate::stream_self_copy::shared_start(&out, s);
        let rest = s.drain();
        let bytes = match start {
            // One Blob's streams share one position (`stream_self_copy`): the copy reads from it and writes after what it read,
            // which leaves the shared position at the end (OutCreated_CopyTwice: a second copy adds nothing).
            Some(p) => held_from(&out, p),
            None => rest,
        };
        Ok((start, bytes))
    })?;
    match start {
        Some(_) => {
            crate::stream_self_copy::carry(&out, crate::stream_self_copy::After::Written, || {
                write_bytes(&out, &bytes);
                Ok(())
            })?;
            // The copy-from InStream stands at the end of the Blob it grew (InStreamAfter_FullCopy_*: EOS Yes, Position one
            // past the 12 bytes, no text, nothing to copy elsewhere).
            let end = out.borrow().visible().len();
            if let LibraryValue::InStream(s) = &mut *in_state(Some(&mut a[1]))? {
                s.pos = end;
            }
        }
        None => write_bytes(&out, &bytes),
    }
    Ok(Value::Boolean(true))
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
    let (out, _) = out_buf(Some(&mut a[0]))?;
    let bytes = with_in(Some(&mut a[1]), |s| {
        // One Blob's streams share one position (`stream_self_copy`): the copy reads from it and writes after what it read.
        let shared = if n > 0 {
            crate::stream_self_copy::shared_start(&out, s)
        } else {
            None
        };
        let from = shared.unwrap_or(s.pos);
        let left = s.len().saturating_sub(from);
        // A shared start answers for an empty Blob too (a stored row read without CalcFields, StoredRowGet_CopyCount3_Error: the
        // error below), so the empty-stream answers of main apply only without one.
        if shared.is_none() && s.is_empty() && n > 0 {
            if !used {
                return unsupported("CopyStream with a byte count from an empty stream, result unused (not pinned)");
            }
            return Ok(None);
        }
        if let Some(p) = shared.filter(|_| n > left) {
            // The copy writes what the Blob holds from the shared position after its end, then errors with that count
            // (`stream_self_copy`, CopyCount40_MoreThanHeld: 40 of 33 bytes from 0, the Blob then holds 66;
            // OutWritten_CopyCount40_MoreThanHeld: from 1, 32 expected, the Blob then holds 65).
            let held = held_from(&out, p);
            if !held.is_empty() {
                write_bytes(&out, &held);
            }
            return Err(invalid_stream_length(given, held.len()));
        }
        if s.is_empty() || n > left {
            return unsupported("CopyStream with a byte count beyond what the stream holds (not pinned)");
        }
        let taken = match shared {
            Some(p) => {
                let mut buf = out.borrow_mut();
                buf.write_pos = p + n;
                // The copy-from InStream stands at the end of the Blob afterwards when the copy wrote up to it (DC and DM
                // holders, 'abcdef' and a count of 3: Position 7, EOS Yes, no text; InStreamAfter_CopyCount3_*). Where it
                // stands after a copy that ends inside the Blob is not measured: it moves on by the count as on main.
                let len = buf.visible().len();
                s.pos = if p + 2 * n == len { len } else { s.pos + n };
                buf.visible()[p..p + n].to_vec()
            }
            None => {
                let taken = s.rest()[..n].to_vec();
                s.pos += n;
                taken
            }
        };
        Ok(Some(taken))
    })?;
    match bytes {
        Some(b) => {
            if !b.is_empty() {
                write_bytes(&out, &b);
            }
            Ok(Value::Boolean(true))
        }
        None => Ok(Value::Boolean(false)),
    }
}

// ------------------------------------------------------- arrays and strings

fn array_of(v: &Value) -> Result<Rc<RefCell<Vec<Value>>>, Signal> {
    match v {
        Value::Array(a) => Ok(a.clone()),
        other => unsupported(format!("{} used as an array", other.describe())),
    }
}

/// `CompressArray(StringArray)`: empty strings are removed, the rest shifts left, and the tail is
/// blank; returns the number of non-empty strings (corpus:"Test Array Stream Contracts").
fn compress_array(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let arr = array_of(&a[0])?;
    let mut arr = arr.borrow_mut();
    let blank = |v: &Value| matches!(v, Value::Text(s) | Value::Code(s) if s.is_empty());
    let mut kept: Vec<Value> = arr.iter().filter(|v| !blank(v)).cloned().collect();
    let n = kept.len();
    for v in arr.iter().skip(n) {
        if !matches!(v, Value::Text(_) | Value::Code(_)) {
            return unsupported("CompressArray of an array that is not text");
        }
    }
    while kept.len() < arr.len() {
        kept.push(match &arr[kept.len()] {
            Value::Code(_) => Value::Code(String::new().into()),
            _ => Value::Text(String::new().into()),
        });
    }
    *arr = kept;
    Ok(Value::Integer(n as i32))
}

/// `CopyArray(NewArray, Array, Position [, Length])` (1-based Position).
fn copy_array(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let (dst, src) = (array_of(&a[0])?, array_of(&a[1])?);
    let Value::Integer(pos) = a[2] else {
        return unsupported("CopyArray position that is not an Integer");
    };
    let src = src.borrow();
    let mut dst = dst.borrow_mut();
    // The length parameter is the Length given, else what is left of the source from Position on. When it is not the length of
    // the destination, the copy raises (corpus:"LT SyT Arrays"/CopyArray_Forms `af30`, `af37`, `af44`, `into smaller`,
    // `from 6`, `from 0`, `count 6`, `count -1`, `from 5 count 2`; CopyArray_Texts). Position 0 and 6 of 5 are pinned, others outside are not.
    let length = match a.get(3) {
        Some(Value::Integer(n)) => i64::from(*n),
        None if (0..=src.len() as i64 + 1).contains(&i64::from(pos)) => src.len() as i64 + 1 - i64::from(pos),
        None => return unsupported("CopyArray from a position outside the source (not pinned)"),
        Some(other) => return unsupported(format!("CopyArray length {}", other.describe())),
    };
    if length != dst.len() as i64 {
        return raise(
            format!(
                "CopyArray: The length parameter {length} does not match the length of the destination array {}.",
                dst.len()
            ),
            "ArrayLengthMismatch",
        );
    }
    let len = dst.len();
    let Ok(pos) = usize::try_from(pos - 1) else {
        return unsupported("CopyArray position below 1 with a length that fits (not pinned)");
    };
    if pos + len > src.len() {
        return unsupported("CopyArray range outside the source (not pinned)");
    }
    for i in 0..len {
        dst[i] = src[pos + i].clone();
    }
    Ok(Value::Null)
}

// --------------------------------------------------------------- dispatch

pub fn native_for(sig: &Signature) -> Option<NativeFn> {
    let params: Vec<&str> = sig.params.iter().map(|p| p.ty.as_str()).collect();
    let f: NativeFn = match (sig.receiver.as_str(), sig.name.as_str(), params.as_slice()) {
        ("Blob", "CreateOutStream", ["OutStream", ..]) => blob_create_out,
        ("Blob", "CreateInStream", ["InStream", ..]) => blob_create_in,
        ("Blob", "HasValue", []) => blob_has_value,
        ("Blob", "Length", []) => blob_length,
        ("Blob", "Import", ["Text"]) => blob_import,
        ("InStream", "EOS", []) => in_eos,
        ("InStream", "ResetPosition", []) => in_reset,
        ("InStream", "Length", []) => in_length,
        ("InStream", "Position", _) => in_position,
        ("InStream", "ReadText", _) => in_read_text,
        ("InStream", "Read", _) => in_read,
        ("OutStream", "WriteText", _) => out_write_text,
        ("OutStream", "Write", _) => out_write,
        ("System", "CopyStream", _) => copy_stream,
        ("System", "CompressArray", _) => compress_array,
        ("System", "CopyArray", _) => copy_array,
        _ => return None,
    };
    Some(f)
}

/// Builtin `id` runs `in_read` or `out_write` (the `InStream.Read` and `OutStream.Write` arms of [`native_for`]): a native
/// that changes the stream behind its receiver and never puts another value in the receiver itself.
pub fn keeps_receiver(id: crate::builtin_id::BuiltinId) -> bool {
    let receiver = id.name().split_once('.').map_or("", |(r, _)| r);
    matches!((receiver, id.method()), ("InStream", "Read") | ("OutStream", "Write"))
}

#[cfg(test)]
#[path = "stream_read_fixed_tests.rs"]
mod read_fixed_tests;

#[cfg(test)]
#[path = "stream_blob_cell_tests.rs"]
mod blob_cell_tests;

//! The mark of a placeholder report output (ADR-040 amendments of 2026-11-08, 2026-11-11 and 2026-11-12).
//!
//! A rendering save of a report writes a small valid file of the asked kind (a PDF, a .docx, a .xlsx or an html page) in
//! place of BC's rendering. The buffer, and a file it is written to, carry this mark (`BlobBuf::render_pending`, the
//! session's pending files). Unlike the other marks of section 4 the bytes are there, and three things are not a look at
//! the content, because they answer as on BC whatever BC rendered:
//!
//! - presence and size: `Blob.HasValue`, `File.Exists` (F2, S2: it exists), and `Blob.Length`, `InStream.Length` and `File.Len` as a size
//!   known only to be greater than 0 (F5; [`Value::PlaceholderSize`], below);
//! - a stream on it: `Blob.CreateInStream`, `File.Open` and `File.CreateInStream` (only a read from the stream looks);
//! - a byte copy: `CopyStream` into another blob or a file, a record copy and a stored Blob (the mark goes along).
//!
//! Every read of the bytes is refused with [`refusal`]: `Read`, `ReadText`, `EOS`, hashes, Base64,
//! `XmlDocument.ReadFrom`, Excel Buffer, Data Compression. A test that reads the content tests the renderer, which this
//! runtime does not have; it is reported as not run, never as a wrong answer.
//!
//! One exception, for the PDF only (owner decision 2026-11-12): a read that stays inside the bytes the corpus pins at the start of
//! BC's PDF answers ([`pdf_read`], [`PDF_PREFIX`]).
//!
//! the mark of a placeholder report output (ADR-040 amendment 2026-11-11): presence and byte copies
//! answer, every read of the content is refused; the size is `Value::PlaceholderSize`, an
//! unknown number (`unknown_number`); a record field may hold it, with the number type of its slot, and
//! `size_read` refuses a platform read of such a field (amendment 2026-11-12b; the store refuses a
//! filter or sort on it in al-data `MemStore::unknown_read`); a comparison `size_order` refused that
//! a caller turned into an answer (a page's row compare) is refused at the next builtin call or the
//! end of the procedure (`UNANSWERED`). A file of such bytes that the reading session holds no mark
//! for gets `outside_mark` when it is opened (al-vm `outside_output_mark`). Entry points: `mark`, `outside_mark`, `is_outside`, `is_placeholder`, `refusal`, `size`,
//! `size_order`, `size_read`, `size_guard`, `refuse_unanswered`, `stream_length`.

use std::cmp::Ordering;
use std::sync::Arc;

use crate::native::Signal;
use crate::value::Value;

/// The start of every placeholder mark.
const PREFIX: &str = "a placeholder ";

/// The mark of the placeholder `format` (Pdf, Word, Excel, Html) a save of `report` wrote.
pub fn mark(format: &str, report: &str) -> Arc<str> {
    format!("{PREFIX}{format} of report {report}").into()
}

/// The mark of a file that holds the placeholder `kind` (a format name, or al-vm `ctx::MARKED_KIND`) and that the session
/// reading it holds no mark for: an earlier session or another process wrote it (al-vm `Session::outside_output_mark`). It
/// names no report and no render, so no read of the content answers but the PDF's pinned start ([`pdf_read`]).
pub fn outside_mark(kind: &str) -> Arc<str> {
    format!("{PREFIX}{kind}{OUTSIDE}").into()
}

/// The end of an [`outside_mark`].
const OUTSIDE: &str = " written outside this session";

/// Whether `mark` is an [`outside_mark`].
pub fn is_outside(mark: &str) -> bool {
    mark.starts_with(PREFIX) && mark.ends_with(OUTSIDE)
}

/// Whether a mark is a placeholder output's.
pub fn is_placeholder(mark: &str) -> bool {
    mark.starts_with(PREFIX)
}

/// The placeholder mark of a buffer, if it holds a placeholder output.
pub fn of(buf: &crate::stream::BlobBuf) -> Option<&Arc<str>> {
    buf.render_pending.as_ref().filter(|m| is_placeholder(m))
}

/// `InStream.Length` of a stream on the content a report save wrote (assumption `report-output-stream-length`, corpus PR 2600,
/// RPTStreamLength.Codeunit.al): [`stream_size`]. Asked of the buffer the stream reads now
/// (`in_state` follows a replaced Blob where `instream-live-view` measures it), and only while that buffer holds what the save
/// wrote ([`crate::stream::BlobBuf::saved_mark`]: not a `CopyStream` target, not a file's content), only for a stream made on that content
/// ([`crate::stream_live_view::View::made_on`]) that no write reached since (`created_edits`; also a write through the save's
/// own `OutStream`) and that did not move to another buffer, while the buffer shows bytes (an unloaded Blob shows none)
/// and is still its field's (BC's stream of a replaced Blob reads the new content, InStreamBeforeBlobWrite.al:511; the runner
/// does not follow from a placeholder). `None` otherwise: the general path answers, which refuses every placeholder.
pub(crate) fn stream_length(r: Option<&mut Value>) -> Result<Option<Value>, Signal> {
    let mut g = crate::stream::in_state(r)?;
    let crate::value::LibraryValue::InStream(s) = &mut *g else {
        return Ok(None);
    };
    let Some(blob) = s.live_blob().cloned() else {
        return Ok(None);
    };
    let mark = {
        let mut buf = blob.borrow_mut();
        let asked = buf.saved_mark().filter(|mark| {
            s.view.made_on(mark)
                && s.created_edits == buf.content_edits
                && !s.view.moved()
                && !buf.visible().is_empty()
                && s.view.still_holds(&blob)
        });
        let Some(mark) = asked.cloned() else {
            return Ok(None);
        };
        crate::stream::count_buffer_use(&mut buf)?;
        mark
    };
    s.uses += 1;
    crate::stream::refuse_use(s, true, false, true)?;
    crate::assumptions::assume(crate::assumptions::Assumption::ReportOutputStreamLength);
    Ok(Some(stream_size(&mark)))
}

/// The placeholder mark of the buffer an InStream value reads, if it reads one.
pub fn of_in(v: &crate::value::Value) -> Option<Arc<str>> {
    let crate::value::Value::Library(_, h) = v else {
        return None;
    };
    match &*h.borrow() {
        crate::value::LibraryValue::InStream(s) => s.render_pending().filter(|m| is_placeholder(m)),
        _ => None,
    }
}

/// The refusal of a read of a placeholder output's content.
pub fn refusal(mark: &str) -> Signal {
    let pinned = match pinned_start(mark) {
        Some(start) => format!(
            ", and that a PDF starts with the bytes '{}'",
            String::from_utf8_lossy(start)
        ),
        None => String::new(),
    };
    let mark = crate::rendered_text::shown(mark);
    Signal::unsupported(format!(
        "a read of the content of {mark} (the runtime writes a placeholder, not BC's rendering: only that the output \
         exists and is not empty{pinned} matches BC; a test that reads the content tests the layout renderer)"
    ))
}

/// The bytes the corpus pins at the start of BC's PDF: the five-byte signature `%PDF-`. ReadText(Text, 5) of a Windows stream
/// gives '%PDF-' (corpus:"LT AM Report Output Tests"/Head, corpus:"LT AM Rdlc Output Tests"/Head,
/// corpus:"LT AM OP File Facts"/Head), four Byte reads, each after EOS answered No, give
/// 37,80,68,70 (corpus:"LT CJ Helper"/Head through corpus:"LT CJ Word Sections Tests"/One SectionBreaks_WordMergeDataItem_Pdf `Pdf head`).
/// The bytes after it (the version: '%PDF-1.3' in corpus:"LT REV More Forms"/REV_Execute_WithRecordRef_SubstituteArgsAndEvents, the placeholder's
/// '1.4') are not BC's and stay refused.
pub const PDF_PREFIX: &[u8] = b"%PDF-";

/// The Html placeholder's bytes: a minimal valid html page (corpus:"LT AM Report Output Tests"/WordLayout_SaveAsHtml `kind` markup: it
/// starts with `<`). A whole text read of a buffer that holds exactly these bytes gives the rendered content's mark
/// (`rendered_text::read_whole`).
pub const HTML: &[u8] =
    b"<!DOCTYPE html>\n<html><head><meta charset=\"utf-8\"><title></title></head><body></body></html>\n";

/// The placeholder kind of the PDF a run hands to the subscribers of OnDocumentPrintReady and OnDocumentDownload: its own
/// evidence, not that of a SaveAs, and a copy of the bytes keeps it.
pub const EVENT_PDF_KIND: &str = "Pdf for print or download";

/// The placeholder kind of the PDF a served run hands to the subscribers of OnDocumentReady. On top of what the PDF of a
/// SaveAs answers, two reads of the UTF-8 stream of the event were measured: `ReadText` of the first five characters, and
/// EOS after the fifth (corpus-pr3144:"Test Report Run Cells"/DocumentReady_Rdlc_Run, assumption `report-run-without-output`).
pub const READY_PDF_KIND: &str = "Pdf for document ready";

/// Whether a mark is the PDF placeholder's.
pub fn is_pdf(mark: &str) -> bool {
    mark.strip_prefix(PREFIX).is_some_and(|m| m.starts_with("Pdf "))
}

fn is_kind(mark: &str, kind: &str) -> bool {
    mark.strip_prefix(PREFIX).is_some_and(|m| m.starts_with(kind))
}

/// The bytes measured at the start of the PDF `mark` stands for; `None` for any other output. Of an [`EVENT_PDF_KIND`] only
/// Byte reads of the first four and EOS around them were measured, on the stream and on a copy (corpus-pr3144:"Test Report Event Order"/DocumentStream_Rdlc_WholePdf,
/// corpus-pr3144:"Test Report Event Order"/DocumentStream_Word_PrintReadyAndDownload; assumption `report-run-without-output`).
fn pinned_start(mark: &str) -> Option<&'static [u8]> {
    is_pdf(mark).then(|| {
        if is_kind(mark, EVENT_PDF_KIND) {
            &PDF_PREFIX[..4]
        } else {
            PDF_PREFIX
        }
    })
}

/// Whether `mark` is the mark of a placeholder Html.
pub fn is_html(mark: &str) -> bool {
    mark.strip_prefix(PREFIX).is_some_and(|m| m.starts_with("Html "))
}

/// A read of a stream that [`pdf_read`] can answer inside [`PDF_PREFIX`].
#[derive(Debug, Clone, Copy)]
pub enum PdfRead {
    /// `EOS`: No while the next byte is inside the prefix.
    Eos,
    /// `Read` into a Byte: one byte, whatever the encoding.
    Byte,
    /// `Read` into a Char on a single-byte encoding: one byte (the prefix is ASCII, so every single-byte encoding reads it as
    /// itself).
    Char,
    /// `ReadText(Text, Length)` on a single-byte encoding: Length bytes, one character each.
    Text(usize),
}

/// What [`pdf_read`] answers.
#[derive(Debug)]
pub enum PdfAnswer {
    Eos(bool),
    Byte(u8),
    Text(Vec<u8>),
}

/// The answer of `read` on an InStream value that reads the PDF placeholder, or its refusal; `None` for any other stream. It
/// answers only when the buffer starts with [`PDF_PREFIX`] (a copy taken part way, or bytes AL wrote over it, do not) and the
/// read ends inside it; a UTF-8 or UTF-16 stream may decode ahead of what it returns and is refused, but for the one read
/// [`READY_PDF_KIND`] has. The position moves as the read would move it.
pub fn pdf_read(v: &Value, read: PdfRead) -> Option<Result<PdfAnswer, Signal>> {
    let Value::Library(_, h) = v else {
        return None;
    };
    let mut g = h.borrow_mut();
    let crate::value::LibraryValue::InStream(s) = &mut *g else {
        return None;
    };
    // Most streams hold no mark: they are answered before the buffer handle is cloned (every Read of a byte passes here).
    if !of(&s.live_blob()?.borrow()).is_some_and(|m| is_pdf(m)) {
        return None;
    }
    let blob = s.live_blob()?.clone();
    let buf = blob.borrow();
    let mark = of(&buf).filter(|m| is_pdf(m))?.clone();
    let single_byte = matches!(s.enc, crate::stream::Encoding::Windows | crate::stream::Encoding::MsDos);
    let (start, end) = match read {
        PdfRead::Eos | PdfRead::Byte | PdfRead::Char => (s.pos.get(), s.pos.get() + 1),
        PdfRead::Text(n) => (s.pos.get(), s.pos.get().saturating_add(n)),
    };
    let text = matches!(read, PdfRead::Text(_) | PdfRead::Char);
    // EOS answers at the byte after the last one that was read, too.
    let ready = is_kind(&mark, READY_PDF_KIND);
    let last = match read {
        // A copy cut off after the prefix is at its end there.
        PdfRead::Eos if ready && buf.bytes.len() > PDF_PREFIX.len() => PDF_PREFIX.len() + 1,
        PdfRead::Eos => PDF_PREFIX.len(),
        _ => pinned_start(&mark)?.len(),
    };
    let utf8 = matches!(s.enc, crate::stream::Encoding::Utf8);
    let whole_prefix = ready && utf8 && matches!(read, PdfRead::Text(_)) && (start, end) == (0, PDF_PREFIX.len());
    let unmeasured_text = text && !whole_prefix && (!single_byte || is_kind(&mark, EVENT_PDF_KIND));
    if !buf.bytes.starts_with(PDF_PREFIX) || end > last || unmeasured_text {
        return Some(Err(refusal(&mark)));
    }
    Some(Ok(match read {
        PdfRead::Eos => PdfAnswer::Eos(false),
        PdfRead::Byte | PdfRead::Char => {
            s.pos.set(end);
            PdfAnswer::Byte(PDF_PREFIX[start])
        }
        PdfRead::Text(_) => {
            s.pos.set(end);
            PdfAnswer::Text(PDF_PREFIX[start..end].to_vec())
        }
    }))
}

/// The byte size of the placeholder `mark` (`Blob.Length`, `File.Len`): BC's rendering is not empty (reports/layouts-saveas/
/// corpus:"LT AM Report Output Tests"/Probe and corpus:"LT CI Report Run Leads"/TrySaveAsId `TempBlob.Length() > 0` is Yes), and nothing else about its size
/// is pinned. The placeholder's own byte count would be a wrong answer: `Length > 1000` is true on BC (ADR-040 amendment
/// 2026-11-12, A4). So the size is carried on as unknown (ADR-040, accepted 2026-12-24): passed, returned, held, calculated with
/// and formatted (`unknown_number`), and refused with [`size_refusal`] wherever a test or a trigger would see it.
pub fn size(mark: &Arc<str>) -> Value {
    size_as(mark, crate::value::SqlType::Integer, 1, false)
}

/// The size of a stream on the placeholder `mark` (`InStream.Length`, a BigInteger): the length of the whole content the stream
/// reads, wherever the stream stands (corpus:"YFN Yaml Streams"/ReadFromYaml_InStream_State `whole-length`), so the same
/// lower end as [`size`]. It is not carried on as unknown: only a comparison answers (`unknown_number::only_compared`). Which
/// streams get it: [`stream_length`] (assumption `report-output-stream-length`).
pub fn stream_size(mark: &Arc<str>) -> Value {
    size_as(mark, crate::value::SqlType::BigInteger, 1, true)
}

/// What the unknown stored size of a Blob names as its source.
const STORED_BLOB: &str = "a stored Blob read without CalcFields";

/// The stored size of a Blob where the host decides it (`stored_size::of`): unknown like [`size`], and at least `low`.
pub(crate) fn stored_size_at_least(low: i32) -> Value {
    size_as(&STORED_BLOB.into(), crate::value::SqlType::Integer, low, false)
}

fn size_as(mark: &Arc<str>, ty: crate::value::SqlType, low: i32, only_compared: bool) -> Value {
    SIZE_MADE.store(true, std::sync::atomic::Ordering::Relaxed);
    crate::unknown_number::size(mark, ty, low, only_compared)
}

/// Set by [`size`] and never cleared: whether a placeholder's size may exist in this process. A size can be held in a
/// SingleInstance global or a Variant beyond the session that made it, so the flag is not per session. It only spares the VM
/// the scan of [`size_guard`] on every builtin call until the first size is made; it decides no answer.
static SIZE_MADE: std::sync::atomic::AtomicBool = std::sync::atomic::AtomicBool::new(false);

/// Whether [`size_guard`] can find a size (see [`SIZE_MADE`]).
#[inline]
pub fn sizes_made() -> bool {
    SIZE_MADE.load(std::sync::atomic::Ordering::Relaxed)
}

std::thread_local! {
    /// The mark of a size [`size_order`] could not order (a comparison with anything but 0), until [`size_guard`] or
    /// [`refuse_unanswered`] takes it. A caller that turns that refusal into an answer made the answer up: a page counts a
    /// value it cannot compare with xRec or the stored row as changed (al-vm `pages/draft.rs`, `same_values`). So the next
    /// builtin call, or the end of the running procedure, refuses in its place.
    static UNANSWERED: std::cell::RefCell<Vec<Arc<str>>> = const { std::cell::RefCell::new(Vec::new()) };
}

/// The use a refused comparison names.
const UNDECIDED: &str = "a comparison that the known range does not decide";

/// The refusal of the comparison [`UNANSWERED`] holds, taken.
fn take_unanswered() -> Option<Signal> {
    let m = UNANSWERED.with(|u| u.borrow_mut().drain(..).next())?;
    Some(size_refusal(&m, UNDECIDED))
}

/// `outcome` of a procedure that just ended, or the refusal of a comparison of a size made while it ran and turned into an
/// answer by its caller ([`UNANSWERED`]). A refusal the procedure already ended with stays.
pub fn refuse_unanswered(outcome: Result<(), Signal>) -> Result<(), Signal> {
    if !sizes_made() {
        return outcome;
    }
    match take_unanswered() {
        Some(refusal) if !matches!(outcome, Err(Signal::Unsupported(_))) => Err(refusal),
        _ => outcome,
    }
}

/// The builtin that takes a size as a value of its text, not as its template ([`size_text`]).
pub const STR_SUBST_NO: &str = "Text.StrSubstNo#1";

/// The builtins that take a size text ([`size_text`]) as an argument: telemetry, which nothing reads back (the one use the
/// reporter's code makes of it, System Application's EmailDispatcher.LogAttachments).
fn takes_size_text(name: &str) -> bool {
    name.starts_with("Session.LogMessage#")
}

/// Whether `v` is a text made by [`size_text`] (none is until a size is made, [`sizes_made`]).
#[inline]
pub fn is_size_text(v: &Value) -> bool {
    if !sizes_made() {
        return false;
    }
    match v {
        Value::Text(t) | Value::Code(t) => t.has_marker() && holds_size_text(t.as_str()),
        _ => false,
    }
}

/// Whether `text` holds a size text ([`size_text`]).
#[inline]
fn holds_size_text(text: &str) -> bool {
    text.contains(crate::native::SIZE_TEXT_MARK)
}

/// Refuses `what`, a place a test can see `text` at, when it holds a size text ([`size_text`]).
pub fn size_text_seen(text: &str, what: &str) -> Result<(), Signal> {
    if sizes_made() && holds_size_text(text) {
        return Err(size_text_refusal(what));
    }
    Ok(())
}

/// Whether either side is a size text ([`size_text`]): no evidence measures a comparison or a join of it.
#[inline]
pub fn size_text_either(l: &Value, r: &Value) -> bool {
    is_size_text(l) || is_size_text(r)
}

/// Refuses `what` (an operator) when either side is a size text.
pub fn size_text_pair(what: &str, l: &Value, r: &Value) -> Result<(), Signal> {
    if size_text_either(l, r) {
        return Err(size_text_refusal(what));
    }
    Ok(())
}

/// The refusal of a use of a size text ([`size_text`]) other than the ones it is made for.
pub fn size_text_refusal(what: &str) -> Signal {
    Signal::unsupported(format!(
        "{what} of a text made of a byte size this runtime does not know (the byte size of a placeholder report output, or the stored \
         size of a Blob in the 27 and 28 series: its digits are not BC's, so the text only goes to an unbounded Text and to \
         Session.LogMessage)"
    ))
}

/// A size text ([`size_text`]) goes only into an unbounded Text: BC raises the length error of a `Text[n]` when the known part
/// alone is longer, and the digits are not known, so neither "raises" nor "fits" is. Called by `ops::convert`.
pub fn size_text_convert(v: &Value, t: &crate::value::RtType) -> Result<(), Signal> {
    if is_size_text(v) && !matches!(t, crate::value::RtType::Text(None)) {
        return Err(size_text_refusal(
            "a conversion to a Text of a declared length, a Code or another type",
        ));
    }
    Ok(())
}

/// The text `Format` and `StrSubstNo` give for a size: a marked text ([`crate::native::SIZE_TEXT_MARK`], the digits are no one's
/// to read). It goes into an unbounded Text and to `Session.LogMessage`, and a `+` join of it is such a text again. Every use
/// that would see it refuses ([`size_guard`], `ops::convert`, al-vm `write_as_general`, `ops::compare`): a comparison, a
/// `Message`, `Error` or `Confirm` value, a record field and a `Text[n]`.
/// BC's `Format` of an Integer raises no error (corpus:"LT ScT Fmt Integer"/Integer_Extremes) and the size is greater than 0
/// (see [`size`]), so the text is not empty. A `#n` field of the template would count the digits against a width and is refused.
pub fn size_text(mark: &str, template: &str) -> Result<Value, Signal> {
    let field = template
        .as_bytes()
        .windows(2)
        .any(|w| w[0] == b'#' && w[1].is_ascii_digit());
    if field {
        return Err(size_refusal(mark, "a #n field of StrSubstNo with a value"));
    }
    Ok(Value::Text(crate::native::SIZE_TEXT_MARK.to_string().into()))
}

/// Refuses a builtin or a .NET member (`name`, a builtin id name or `DotNet Type.Member`) given a placeholder's size as its
/// receiver or an argument. The callee would compare the size with its own code and not through [`size_order`] (a record
/// filter counts a value it cannot compare as not passing, a List or Dictionary as not equal) or read its number, so the
/// answer would be made up. The one allowed use: `Variant.Is*` on a Variant that holds it, which asks only the type of the slot
/// that held it (`Value::is_kind`); Library Assert's `AreEqual`/`AreNotEqual` ask it.
pub fn size_guard(
    ctx: &mut dyn crate::native::Ctx,
    name: &str,
    recv: Option<&Value>,
    args: &[Value],
) -> Result<Option<Value>, Signal> {
    if let Some(refusal) = take_unanswered() {
        return Err(refusal);
    }
    // A Variant's number into a Text or Code raises TypeConversion whatever its size (`conv::raises_unread`).
    if name == "Variant.Into#1" && crate::conv::raises_unread(args) {
        return Ok(None);
    }
    if let Some(answer) = crate::unknown_number::builtin(ctx, name, args) {
        return Ok(Some(answer));
    }
    let held = |v: Option<&Value>| match v {
        Some(Value::PlaceholderSize(n)) => Some(n.mark.clone()),
        _ => None,
    };
    let allowed_from = if name == STR_SUBST_NO { 1 } else { args.len() };
    let refused = args
        .iter()
        .enumerate()
        .find_map(|(i, v)| held(Some(v)).filter(|_| i < allowed_from));
    if let Some(m) = refused {
        return Err(size_refusal(&m, &format!("{name} given the value")));
    }
    let takes_text = match name {
        STR_SUBST_NO => !args.first().is_some_and(is_size_text),
        _ => takes_size_text(name),
    };
    if !takes_text && args.iter().chain(recv).any(is_size_text) {
        return Err(size_text_refusal(&format!("{name} given the value")));
    }
    match held(recv) {
        Some(m) if !name.starts_with("Variant.Is") => Err(size_refusal(&m, &format!("{name} on the value"))),
        _ => Ok(None),
    }
}

/// The refusal of a use of a placeholder's size that BC's "not empty" does not decide.
pub fn size_refusal(mark: &str, what: &str) -> Signal {
    Signal::unsupported(size_refusal_text(mark, what))
}

/// The text of [`size_refusal`].
pub fn size_refusal_text(mark: &str, what: &str) -> String {
    if mark == STORED_BLOB {
        return format!(
            "{what} of the byte size of {mark} (the stored size is not pinned: in the 27 and 28 series it can differ between Windows \
             and Linux, so only a comparison that \"at least 7\" decides answers)"
        );
    }
    let mark = crate::rendered_text::shown(mark);
    format!(
        "{what} of the byte size of {mark} (BC's rendering is only known not to be empty: only a comparison that this decides \
         answers)"
    )
}

/// Refuses a platform read of a record field's value `v` (`what`) when the field holds a placeholder's size: a FlowField or
/// `CalcSums` over it, `Validate` of it, a page control that shows it (ADR-040 amendment 2026-11-12b, point 4). The store
/// refuses a filter or a sort on such a field itself (al-data `MemStore::unknown_read`), and `format` refuses `Format`.
pub fn size_read(v: &Value, what: &str) -> Result<(), Signal> {
    match v {
        Value::PlaceholderSize(n) => Err(size_refusal(&n.mark, what)),
        v if is_size_text(v) => Err(size_text_refusal(what)),
        _ => Ok(()),
    }
}

/// The order of `l` and `r` where either is a placeholder's size or computed from one, refused when it has no certain answer
/// (`unknown_number::order`).
pub fn size_order(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    if let Some(certain) = crate::unknown_number::order(l, r) {
        return Ok(certain);
    }
    let mark = crate::unknown_number::undecided(l, r).expect("size_order is called with a placeholder size");
    let refusal = size_refusal(&mark, UNDECIDED);
    UNANSWERED.with(|u| {
        let mut u = u.borrow_mut();
        // Two marks are enough to know that one came before the latest.
        if u.len() < 2 {
            u.push(mark);
        }
    });
    Err(refusal)
}

/// Forgets the comparison that just failed: its caller found that no answer is needed (al-vm `exec/open_branch.rs`).
/// `noted`: [`size_order`] refused it, so it put a mark into [`UNANSWERED`]. False, and nothing forgotten, when the slot holds an
/// earlier comparison that was turned into an answer: that one still has to be refused, so the caller refuses.
pub fn answer_not_needed(noted: bool) -> bool {
    UNANSWERED.with(|u| {
        let mut u = u.borrow_mut();
        let only_this = u.len() == usize::from(noted);
        if only_this {
            u.clear();
        }
        only_this
    })
}

/// `InStream.EOS`, `Read` into a Byte or a Char, and `ReadText(Text, Length)` (`length`) of the PDF placeholder, as AL values:
/// the result and the variable `a[0]` takes. `None` for any other read or stream; the caller's path refuses a placeholder's.
pub fn pdf_in(r: Option<&Value>, a: &mut [Value], what: PdfRead) -> Option<Result<Value, Signal>> {
    let read = match (what, a.first()) {
        (PdfRead::Byte, Some(Value::Byte(_))) => PdfRead::Byte,
        (PdfRead::Byte, Some(Value::Char(_))) => PdfRead::Char,
        (PdfRead::Byte, _) => return None,
        (other, _) => other,
    };
    Some(pdf_read(r?, read)?.map(|answer| match answer {
        PdfAnswer::Eos(at_end) => Value::Boolean(at_end),
        PdfAnswer::Byte(b) => {
            a[0] = match read {
                PdfRead::Char => Value::Char(u16::from(b)),
                _ => Value::Byte(b),
            };
            Value::Integer(1)
        }
        PdfAnswer::Text(bytes) => {
            let n = bytes.len() as i32;
            a[0] = Value::Text(String::from_utf8_lossy(&bytes).into_owned().into());
            Value::Integer(n)
        }
    }))
}

impl crate::stream::InState {
    /// The bytes of a placeholder report output from the read position on, for a byte copy that does not look at them
    /// (`placeholder_output`; [`crate::stream::InState::rest`] counts as a read of the content). Empty for any other stream.
    pub(crate) fn placeholder_rest(&self) -> Vec<u8> {
        let crate::stream::Source::Live(b) = &self.source else {
            return Vec::new();
        };
        let buf = b.borrow();
        if of(&buf).is_none() {
            return Vec::new();
        }
        buf.bytes[self.pos.get().min(buf.bytes.len())..].to_vec()
    }

    /// [`crate::stream::InState::placeholder_rest`], and moves past what it took.
    pub fn drain_placeholder(&mut self) -> Vec<u8> {
        let rest = self.placeholder_rest();
        self.pos.advance(rest.len());
        rest
    }
}

#[cfg(test)]
mod unanswered_tests {
    use super::*;

    // An open branch forgets only its own comparison: one that a caller turned into an answer before it still refuses the run
    // (bot review of pull request 11453, MED 1). No corpus case reaches the slot.
    #[test]
    fn an_earlier_unanswered_comparison_is_not_forgotten_with_a_later_one() {
        let size = size(&Arc::from("a placeholder Html"));
        let ask = || assert!(size_order(&size, &Value::Integer(1000)).is_err());
        ask();
        assert!(answer_not_needed(true));
        assert!(refuse_unanswered(Ok(())).is_ok());
        ask();
        assert!(!answer_not_needed(false), "a comparison of texts forgets no number's");
        ask();
        assert!(!answer_not_needed(true));
        assert!(refuse_unanswered(Ok(())).is_err());
    }
}

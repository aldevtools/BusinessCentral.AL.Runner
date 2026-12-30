//! The files a report's `OnPreRendering` payload embeds into the PDF it saves: the one owner of the attachment list.
//!
//! [`read`] turns the payload into the list, right after the last `OnPreRendering` and before `OnPostReport`, or into the error
//! Business Central raises there. The list lives on the dataset of its own save (`Dataset::attachments`), so a save nested in
//! `OnPostReport` and a failed save leave nothing behind. [`Attachments::append_to`] writes it into the placeholder PDF as an
//! incremental update: every copy of the bytes keeps it. Business Central's own `PdfAttachmentManager` reads it back
//! ([`manager_argument`]); every other read of the placeholder stays refused (ADR-040).
//!
//! A placeholder without the update is a PDF whose attachments are not known: its read keeps main's refusal.
//!
//! What is served is assumption `report-pdf-attachments`; each rule names its test of corpus-pr3107:"PAT Pdf Attachment Tests".

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::collation;
use al_builtins::native::{Ctx, Signal, raise};
use al_builtins::placeholder_output as po;
use al_builtins::value::{LibraryValue, Value};

use super::pre_rendering::{Kind, RELATIONSHIPS, kind, members};
use crate::Session;
use crate::report_placeholder::{Format, SaveOutput, placeholder_pdf};
use crate::report_save::{self, Selection, Target};

const MANAGER: &str = "Microsoft.BusinessCentral.DocumentProcessor.PdfAttachmentManager";

/// The error code of a save the server refuses while it embeds the files.
const SAVE_CODE: &str = "ReportSaveAs";

/// The invoice names of an electronic invoice and the conformance level each one writes
/// (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_PrimaryXrechnung_WritesTheXrechnungLevel).
const INVOICES: [(&str, &str); 2] = [("factur-x.xml", "EXTENDED"), ("xrechnung.xml", "XRECHNUNG")];

/// The `/AFRelationship` of each relationship value: the server swaps the first two
/// (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_FiveRelationships_AreWrittenToTheFileSpecifications).
const AF_RELATIONSHIPS: [&str; 5] = ["Source", "Data", "Alternative", "Supplement", "Unspecified"];

/// The `version` that `PDF Document`.ToJson writes.
const VERSION: &str = "1.0";

const PDF_A: i64 = 1;
const EINVOICE: i64 = 2;
const UNKNOWN_FORMAT: i64 = 9;

#[cfg(test)]
mod tests;

#[derive(Clone, Debug, PartialEq, Eq)]
struct File {
    name: String,
    description: String,
    mimetype: Option<String>,
    relationship: &'static str,
    content: Vec<u8>,
}

/// The attachments of one saved PDF, in the order `GetAttachmentNames` lists them.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub(crate) struct Attachments {
    files: Vec<File>,
    /// The invoice of a save as electronic invoice: an index into [`INVOICES`].
    invoice: Option<usize>,
}

/// What a payload means for the saved PDF.
#[derive(Debug, PartialEq, Eq)]
pub(super) enum Reading {
    Known(Attachments),
    /// The save raises this text with [`SAVE_CODE`]; nothing is written.
    Refused(String),
    /// No test measured it.
    Unmeasured,
}

/// What the file system holds at the path of an attachment.
#[derive(Clone, Debug, PartialEq, Eq)]
enum OnDisk {
    Content(Vec<u8>),
    NoFolder,
    NoFile,
}

/// Raises what the save of a refused payload raises.
pub(super) fn refuse<T>(text: String) -> Result<T, Signal> {
    assume(Assumption::ReportPdfAttachments);
    raise(text, SAVE_CODE)
}

/// Whether `e` is an error of [`refuse`].
pub(super) fn is_refusal(e: &al_builtins::native::AlError) -> bool {
    e.code == SAVE_CODE
}

/// Whether the save `output` stands for is one the tests measured: a Pdf to a stream of a report whose default layout is RDLC,
/// with no layout selection. Any other save keeps main's result.
pub(super) fn measured(output: &SaveOutput) -> bool {
    let SaveOutput::Rendered(plan) = output else {
        return false;
    };
    let f = plan.facts();
    f.format == Format::Pdf
        && f.target == Target::Stream
        && f.kind == report_save::Kind::Rdlc
        && f.selection == Selection::None
        && !plan.names_layout()
        && !f.custom
        && !f.processing_only
}

/// Reads the payload's attachments and the files they name.
pub(super) fn read(session: &mut Session, payload: &Value) -> Reading {
    let Some(members) = members(payload) else {
        return Reading::Unmeasured;
    };
    let members: Vec<(String, Kind)> = members.iter().map(|(n, v)| (n.clone(), kind(v))).collect();
    // A file whose content the runner does not know (another report's output) stops the reading, not the save.
    plan(&members, &mut |path| on_disk(session, path)).unwrap_or(Reading::Unmeasured)
}

fn on_disk(session: &mut Session, path: &str) -> Result<OnDisk, Signal> {
    if let Some(content) = session.fs_read(path)? {
        return Ok(OnDisk::Content(content));
    }
    let folder = path.rsplit_once(['\\', '/']).map_or("", |(folder, _)| folder);
    Ok(if folder.is_empty() || session.fs_dir_exists(folder) {
        OnDisk::NoFile
    } else {
        OnDisk::NoFolder
    })
}

fn plan(
    members: &[(String, Kind)],
    on_disk: &mut dyn FnMut(&str) -> Result<OnDisk, Signal>,
) -> Result<Reading, Signal> {
    let mut items: Option<&[Kind]> = (members.is_empty()).then_some(&[]);
    let mut format = None;
    let mut primary = None;
    for (name, value) in members {
        match (name.as_str(), value) {
            ("saveformat", Kind::Integer(i)) => format = Some(*i),
            ("saveformat", Kind::Text(t)) if t.parse::<i32>().is_ok() => format = t.parse().ok(),
            ("primaryDocument", Kind::Text(t)) => primary = Some(t.as_str()),
            ("attachments", Kind::Array(a)) => items = Some(a),
            // What `PDF Document`.ToJson writes for a document with no other files and no passwords.
            ("version", Kind::Text(t)) if t == VERSION => {}
            ("additionalDocuments", Kind::Array(a)) if a.is_empty() => {}
            ("protection", Kind::Object(m)) if is_no_protection(m) => {}
            _ => return Ok(Reading::Unmeasured),
        }
    }
    let Some(items) = items else {
        return Ok(Reading::Unmeasured);
    };
    let measured = match (format, primary) {
        (None, None) | (Some(EINVOICE), None) => true,
        (Some(PDF_A | UNKNOWN_FORMAT), None) => !items.is_empty(),
        (Some(EINVOICE), Some(_)) => !items.is_empty(),
        // corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_OtherPrimaryWithoutSaveFormat_IsAccepted
        (None, Some(p)) => {
            matches!(items, [Kind::Object(m)] if matches!(member(m, "name"), Some(Kind::Text(n)) if n == p))
        }
        _ => false,
    };
    if !measured {
        return Ok(Reading::Unmeasured);
    }
    let mut errors: Vec<String> = Vec::new();
    let mut files: Vec<File> = Vec::new();
    for item in items {
        match file(item, on_disk)? {
            Item::File(f) => {
                // Names that differ in case are different names
                // (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_NamesDifferingInCase_AreBothKept).
                if files.iter().any(|other| other.name == f.name) {
                    errors.push(format!(
                        "Embedded documents must use unique names. Document {} already exist in the collection",
                        f.name
                    ));
                }
                files.push(f);
            }
            Item::Refused(text) => errors.push(text),
            Item::Unmeasured => return Ok(Reading::Unmeasured),
        }
    }
    let mut invoice = None;
    if format == Some(EINVOICE) && !items.is_empty() {
        match invoice_of(&files, primary) {
            Ok(Some(i)) => invoice = Some(i),
            Ok(None) => return Ok(Reading::Unmeasured),
            Err(text) => errors.push(text.to_string()),
        }
    }
    errors.dedup();
    // Which of two errors comes first was not measured.
    match errors.as_slice() {
        [] => {}
        [one] => return Ok(Reading::Refused(one.clone())),
        _ => return Ok(Reading::Unmeasured),
    }
    Ok(match by_name(files) {
        Some(files) => Reading::Known(Attachments { files, invoice }),
        None => Reading::Unmeasured,
    })
}

/// Whether `protection` holds its two passwords, both empty.
fn is_no_protection(passwords: &[(String, Kind)]) -> bool {
    let empty = |name| matches!(member(passwords, name), Some(Kind::Text(t)) if t.is_empty());
    passwords.len() == 2 && empty("user") && empty("admin")
}

enum Item {
    File(File),
    Refused(String),
    Unmeasured,
}

fn member<'a>(item: &'a [(String, Kind)], name: &str) -> Option<&'a Kind> {
    item.iter().find(|(n, _)| n == name).map(|(_, v)| v)
}

/// One attachment. A `description` or `relationship` that is missing is written as an empty text and as the first value
/// (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_NoDescription_WritesAnEmptyOne,
/// corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_NoRelationshipInPayload_WritesSource).
fn file(item: &Kind, on_disk: &mut dyn FnMut(&str) -> Result<OnDisk, Signal>) -> Result<Item, Signal> {
    let Kind::Object(m) = item else {
        return Ok(Item::Unmeasured);
    };
    let text = |name| match member(m, name) {
        None => Some(None),
        Some(Kind::Text(t)) => Some(Some(t.clone())),
        Some(_) => None,
    };
    let (Some(name), Some(description), Some(mimetype), Some(path)) =
        (text("name"), text("description"), text("mimetype"), text("filename"))
    else {
        return Ok(Item::Unmeasured);
    };
    let Some(relationship) = relationship(member(m, "relationship")) else {
        return Ok(Item::Unmeasured);
    };
    // Measured: no description (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_NoDescription_WritesAnEmptyOne), not
    // an empty text. An empty mimetype is measured: a type that is not an invoice's
    // (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_EmptyMimeType_IsNotAnInvoice,
    // corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_PrimaryDocumentWithEmptyMimeType_IsRefused).
    if description.as_deref() == Some("") {
        return Ok(Item::Unmeasured);
    }
    let refused = |text: &str| Ok(Item::Refused(text.to_string()));
    let (name, path) = match (name, path) {
        (Some(name), Some(path)) => (name, path),
        (None, Some(_)) => return refused("Object reference not set to an instance of an object."),
        (Some(_), None) => return refused("Value cannot be null. (Parameter 'path')"),
        (None, None) => return Ok(Item::Unmeasured),
    };
    if path.is_empty() {
        return refused("The value cannot be an empty string. (Parameter 'path')");
    }
    let content = match on_disk(&path)? {
        OnDisk::Content(c) if !c.is_empty() => c,
        OnDisk::NoFolder => return refused(&format!("Could not find a part of the path '{path}'.")),
        OnDisk::Content(_) | OnDisk::NoFile => return Ok(Item::Unmeasured),
    };
    // corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_EmptyName_IsNamedAfterTheTemporaryFile
    let name = if name.is_empty() {
        path.rsplit(['\\', '/']).next().unwrap_or_default().to_string()
    } else {
        name
    };
    Ok(Item::File(File {
        name,
        description: description.unwrap_or_default(),
        mimetype,
        relationship,
        content,
    }))
}

/// The `/AFRelationship` of a payload's relationship: a number (one outside the five is Unspecified) or a name. `None`: a list
/// of names, which no test measured.
fn relationship(value: Option<&Kind>) -> Option<&'static str> {
    let of = |i: i64| {
        usize::try_from(i)
            .ok()
            .and_then(|i| AF_RELATIONSHIPS.get(i))
            .unwrap_or(&"Unspecified")
    };
    match value {
        None => Some(AF_RELATIONSHIPS[0]),
        Some(Kind::Integer(i)) => Some(of(*i)),
        Some(Kind::Text(t)) => match t.parse::<i32>() {
            Ok(i) => Some(of(i64::from(i))),
            Err(_) => RELATIONSHIPS
                .iter()
                .position(|n| t.eq_ignore_ascii_case(n))
                .map(|i| AF_RELATIONSHIPS[i]),
        },
        _ => None,
    }
}

/// The invoice of an electronic invoice, or the text of the save's error; `Ok(None)` when no test measured it.
fn invoice_of(files: &[File], primary: Option<&str>) -> Result<Option<usize>, &'static str> {
    let mut found = files
        .iter()
        .filter_map(|f| INVOICES.iter().position(|(name, _)| f.name == *name).map(|i| (i, f)));
    let (Some((i, invoice)), None) = (found.next(), found.next()) else {
        return Err(
            "An electronic invoice requires exactly one invoice attachment named 'factur-x.xml' or 'xrechnung.xml'. The \
             primary document must match this attachment.",
        );
    };
    if primary.is_some_and(|p| p != invoice.name) {
        return Err(
            "An electronic invoice requires exactly one invoice attachment named 'factur-x.xml' or 'xrechnung.xml'. The \
             primary document must match this attachment.",
        );
    }
    match invoice.mimetype.as_deref() {
        Some("text/xml" | "application/xml") => Ok(Some(i)),
        // The same type in another letter case, and none at all, were not measured for an invoice.
        None => Ok(None),
        Some(m) if m.eq_ignore_ascii_case("text/xml") || m.eq_ignore_ascii_case("application/xml") => Ok(None),
        Some(_) => Err("The invoice attachment must use the MIME type 'text/xml' or 'application/xml'."),
    }
}

/// The files in the order the server lists them, whatever the order they were added in
/// (corpus-pr3107:"PAT Pdf Attachment Tests"/PdfDocument_GetAttachmentNames_ManyFiles_AreOrderedByName,
/// corpus-pr3107:"PAT Pdf Attachment Tests"/PdfDocument_GetAttachmentNames_NonAsciiNames_AreOrderedByLetter). `None`: two names
/// whose order is not known.
fn by_name(mut files: Vec<File>) -> Option<Vec<File>> {
    for (i, a) in files.iter().enumerate() {
        for b in &files[i + 1..] {
            if !collation::compare(&a.name, &b.name).is_ok_and(|o| o.is_ne()) {
                return None;
            }
        }
    }
    // The order of text, not of keys, which puts `_` behind `-` and `.`
    // (corpus-pr3107:"PAT Pdf Attachment Tests"/PdfDocument_GetAttachmentNames_ManyFiles_AreOrderedByName).
    files.sort_by(|a, b| collation::compare(&a.name, &b.name).expect("every pair was compared above"));
    Some(files)
}

/// A PDF text string: UTF-16 with a byte order mark, in hexadecimal.
fn pdf_text(text: &str) -> String {
    let digits: String = text.encode_utf16().map(|unit| format!("{unit:04X}")).collect();
    format!("<FEFF{digits}>")
}

/// A PDF name object.
fn pdf_name(text: &str) -> String {
    let mut out = String::from("/");
    for b in text.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'.' | b'_' | b'+') {
            out.push(char::from(b));
        } else {
            out.push_str(&format!("#{b:02X}"));
        }
    }
    out
}

/// The XMP packet that names the invoice of an electronic invoice.
fn invoice_metadata((name, level): (&str, &str)) -> String {
    format!(
        "<?xpacket begin=\"\u{feff}\" id=\"W5M0MpCehiHzreSzNTczkc9d\"?>\n<x:xmpmeta xmlns:x=\"adobe:ns:meta/\">\
         <rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\"><rdf:Description rdf:about=\"\" \
         xmlns:fx=\"urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#\"><fx:DocumentType>INVOICE</fx:DocumentType>\
         <fx:DocumentFileName>{name}</fx:DocumentFileName><fx:Version>1.0</fx:Version>\
         <fx:ConformanceLevel>{level}</fx:ConformanceLevel></rdf:Description></rdf:RDF></x:xmpmeta>\n<?xpacket end=\"w\"?>"
    )
}

/// The first line of an update: the length of the whole PDF, so that joined, cut or partly overwritten PDFs are not
/// [`is_ours`].
fn length_line(length: usize) -> String {
    format!("%{length:010}\n")
}

/// The bytes a save writes over a buffer that holds `old`: `plain` with the files of `list`. A write leaves the old bytes behind
/// its end. Over an earlier PDF with known attachments Business Central reads the files of the new one, and the buffer keeps its
/// length (corpus-pr3107:"PAT Pdf Attachment Tests"/Report_SaveAsPdf_OverALongerBlob_KeepsTheEarlierBytesAfterTheNewFile): the
/// new PDF is filled up to that length, so none of the old one stays behind it. The attachments of a save over any other
/// content are not known; one more byte then breaks the [`length_line`] of an old update that would stay behind `plain`.
pub(crate) fn saved_bytes(list: Option<&Attachments>, mut plain: Vec<u8>, old: &[u8]) -> Vec<u8> {
    match list {
        Some(list) if old.is_empty() || is_ours(old) => list.filled(plain, old.len()),
        _ => {
            if old.len() > plain.len() && plain == placeholder_pdf() {
                plain.push(b'\n');
            }
            plain
        }
    }
}

impl Attachments {
    /// [`Attachments::append_to`], filled up to `length` bytes when it is shorter.
    fn filled(&self, plain: Vec<u8>, length: usize) -> Vec<u8> {
        let pdf = self.append_to(plain.clone());
        match length.checked_sub(pdf.len()) {
            None | Some(0) => pdf,
            Some(missing) => self.update(plain, missing),
        }
    }

    /// The placeholder PDF with these files, as an incremental update behind its unchanged bytes. The entries only a read of the
    /// PDF's own bytes would show (the PDF/A ones, the catalog's `/AF`) are left out: that read is refused.
    fn append_to(&self, pdf: Vec<u8>) -> Vec<u8> {
        self.update(pdf, 0)
    }

    /// [`Attachments::append_to`] with `filler` more bytes.
    fn update(&self, mut pdf: Vec<u8>, filler: usize) -> Vec<u8> {
        const FIRST_FREE: usize = 4;
        let previous = xref_of(&pdf);
        let start = pdf.len();
        pdf.extend_from_slice(length_line(0).as_bytes());
        // A comment line; white space alone would need no `%`, but one byte is all there may be.
        if filler > 0 {
            pdf.extend((1..filler).map(|i| if i == 1 { b'%' } else { b' ' }));
            pdf.push(b'\n');
        }
        let mut offsets: Vec<(usize, usize)> = Vec::new();
        let mut object = |pdf: &mut Vec<u8>, number: usize, head: &str, stream: Option<&[u8]>| {
            offsets.push((number, pdf.len()));
            pdf.extend_from_slice(format!("{number} 0 obj\n{head}\n").as_bytes());
            if let Some(bytes) = stream {
                pdf.extend_from_slice(b"stream\n");
                pdf.extend_from_slice(bytes);
                pdf.extend_from_slice(b"\nendstream\n");
            }
            pdf.extend_from_slice(b"endobj\n");
        };
        let mut next = FIRST_FREE;
        let mut names = String::new();
        for f in &self.files {
            let subtype = f
                .mimetype
                .as_deref()
                .map(|m| format!(" /Subtype {}", pdf_name(m)))
                .unwrap_or_default();
            let size = f.content.len();
            object(
                &mut pdf,
                next,
                &format!("<< /Type /EmbeddedFile{subtype} /Params << /Size {size} >> /Length {size} >>"),
                Some(&f.content),
            );
            let name = pdf_text(&f.name);
            object(
                &mut pdf,
                next + 1,
                &format!(
                    "<< /Type /Filespec /F {name} /UF {name} /Desc {} /EF << /F {next} 0 R >> /AFRelationship /{} >>",
                    pdf_text(&f.description),
                    f.relationship
                ),
                None,
            );
            names.push_str(&format!("{name} {} 0 R ", next + 1));
            next += 2;
        }
        let mut catalog = String::from("<< /Type /Catalog /Pages 2 0 R");
        if !self.files.is_empty() {
            object(&mut pdf, next, &format!("<< /Names [ {names}] >>"), None);
            catalog.push_str(&format!(" /Names << /EmbeddedFiles {next} 0 R >>"));
            next += 1;
        }
        if let Some(i) = self.invoice {
            let xmp = invoice_metadata(INVOICES[i]);
            let head = format!("<< /Type /Metadata /Subtype /XML /Length {} >>", xmp.len());
            object(&mut pdf, next, &head, Some(xmp.as_bytes()));
            catalog.push_str(&format!(" /Metadata {next} 0 R"));
            next += 1;
        }
        catalog.push_str(" >>");
        object(&mut pdf, 1, &catalog, None);
        let xref = pdf.len();
        pdf.extend_from_slice(b"xref\n");
        for (number, at) in offsets {
            pdf.extend_from_slice(format!("{number} 1\n{at:010} 00000 n \n").as_bytes());
        }
        pdf.extend_from_slice(
            // Ten digits: a filler moves the table and must not change the length of this line.
            format!("trailer\n<< /Size {next} /Root 1 0 R /Prev {previous} >>\nstartxref\n{xref:010}\n%%EOF\n")
                .as_bytes(),
        );
        let line = length_line(pdf.len());
        pdf[start..start + line.len()].copy_from_slice(line.as_bytes());
        pdf
    }
}

/// The offset of the last cross-reference table: the number on the line before the closing `%%EOF`.
fn xref_of(pdf: &[u8]) -> String {
    let text = String::from_utf8_lossy(pdf);
    let line = text
        .lines()
        .rev()
        .nth(1)
        .expect("a placeholder PDF ends with its xref offset");
    line.to_string()
}

/// The mark on a [`MANAGER`] built on [`manager_bytes`]: the object's other errors were measured on a report's PDF only.
struct OnReportPdf;

pub(crate) fn mark_manager(manager: &Value) {
    if let Value::DotNet(object) = manager {
        *object.native.borrow_mut() = Some(Box::new(OnReportPdf));
    }
}

pub(crate) fn is_report_manager(receiver: &Value) -> bool {
    matches!(receiver, Value::DotNet(object) if object.native.borrow().as_ref().is_some_and(|n| n.is::<OnReportPdf>()))
}

/// For the construction of [`MANAGER`] on an InStream at the start of a placeholder PDF whose attachments are known: that PDF's
/// bytes, for .NET alone. `None`: the argument goes as it is.
pub(crate) fn manager_bytes(clr_type: &str, constructs: bool, arguments: &[Value]) -> Option<Vec<u8>> {
    let [Value::Library(_, handle)] = arguments else {
        return None;
    };
    if !constructs || clr_type != MANAGER {
        return None;
    }
    let bytes = match &*handle.borrow() {
        LibraryValue::InStream(s) if s.pos.get() == 0 => {
            let blob = s.live_blob()?.borrow();
            po::of(&blob).filter(|mark| po::is_pdf(mark))?;
            is_ours(&blob.bytes).then(|| blob.bytes.to_vec())?
        }
        _ => return None,
    };
    assume(Assumption::ReportPdfAttachments);
    Some(bytes)
}

/// Whether `pdf` is the placeholder with one whole update of [`Attachments::append_to`] behind it: the table its last lines name
/// starts an `xref` that points back at the placeholder's own.
fn is_ours(pdf: &[u8]) -> bool {
    let plain = placeholder_pdf();
    let Some(update) = pdf.strip_prefix(plain.as_slice()) else {
        return false;
    };
    let Some(xref) = update
        .ends_with(b"\n%%EOF\n")
        .then(|| xref_of(pdf).parse::<usize>().ok())
        .flatten()
    else {
        return false;
    };
    let previous = format!(
        "/Root 1 0 R /Prev {} >>\nstartxref\n{xref:010}\n%%EOF\n",
        xref_of(&plain)
    );
    update.starts_with(length_line(pdf.len()).as_bytes())
        && xref >= plain.len()
        && pdf.get(xref..).is_some_and(|t| t.starts_with(b"xref\n"))
        && update.ends_with(previous.as_bytes())
}

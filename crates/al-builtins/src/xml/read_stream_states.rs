//! What `XmlDocument.ReadFrom(InStream, ..)` does with the streams the pinned corpus measured beyond main's reads (pinned
//! tests/al-language/xml/xml/XmlReadFromStreamStates.al, XmlReadFromUntouchedInStream.al and
//! XmlReadFromStreamEncodings.al, the same values on BC 27.5, 28.5 and 29.0): an InStream that was never opened, the statement
//! form with XmlReadOptions of a read that fails, and bytes without a byte order mark that are no UTF-8 text.

use super::*;

/// `ReadFrom` of an InStream that was never opened, no CreateInStream (XmlReadFromUntouchedInStream.al:44-120) or assigned
/// from one that was not (:122-137, XmlReadFromStreamStates.al:562 `AssignedFromNeverOpened_Forms`): the value forms answer
/// false with the NotInitialized error as the last error, the statement forms raise it (also under `asserterror`,
/// XmlReadFromStreamStates.al `NeverOpened_AssertError`), and the document keeps what it held (`NeverOpened_PrefilledDoc`).
/// `None` for every other value: a cleared stream (`LibraryValue::ClearedStream`) is not measured and keeps main's result.
pub(super) fn never_opened(c: &mut dyn Ctx, stream: &Value) -> Option<NResult> {
    let Value::Library(_, h) = stream else {
        return None;
    };
    if !matches!(&*h.borrow(), LibraryValue::Empty) {
        return None;
    }
    Some(match uninitialized("InStream") {
        Signal::Error(e) if c.ret_used() => {
            c.set_last_error(*e);
            Ok(Value::Boolean(false))
        }
        e => Err(e),
    })
}

/// The failures the statement form of `ReadFrom(InStream, XmlReadOptions, Doc)` was measured to raise, as the form without
/// options does, each by the `rest` of the stream it read and the parser's `message`: nothing left, 'Root element is
/// missing.' (XmlReadFromStreamStates.al:276 `OpenedEmpty_Statements`, :330 `BlobNoValue_Statements`, :368
/// `ReadToEnd_Statements`), and `r>a</r>`, the stream read one byte into `<r>a</r>`, 'Data at the root level is invalid.
/// Line 1, position 1.' (:428 `PartlyReadIntoXml_Statements`). Every other failure keeps main's refusal.
pub(super) fn options_statement_raises(rest: &str, message: &str) -> bool {
    const MEASURED: [(&str, &str); 2] = [
        ("", "Root element is missing."),
        ("r>a</r>", "Data at the root level is invalid. Line 1, position 1."),
    ];
    MEASURED.contains(&(rest, message))
}

/// The declaration XmlReadFromStreamEncodings.al `NoBom_Latin1Declaration` wrote before ISO-8859-1 bytes.
const LATIN1_DECLARATION: &[u8] = b"<?xml version=\"1.0\" encoding=\"iso-8859-1\"?>";

/// The one declaration the probe XmlReadFromStreamBeforeE9.al:110 put before the byte E9.
const MEASURED_DECLARATION: &str = "<?xml version=\"1.0\"?>";

/// Whether `message` is one the probe measured (XmlReadFromStreamBeforeE9.al:125-181): data at the root level, several roots, an
/// undeclared entity, or a start tag that does not match its end tag (:160 `mismatched close`).
fn measured_syntax(message: &str) -> bool {
    const PREFIXES: [&str; 3] = [
        "Data at the root level is invalid.",
        "There are multiple root elements.",
        "Reference to undeclared entity",
    ];
    PREFIXES.iter().any(|m| message.starts_with(m))
        || message.starts_with("The '")
            && message.contains("' start tag on line ")
            && message.contains(" does not match the end tag of '")
}

/// What `ReadFrom` makes of bytes without a byte order mark that are no UTF-8 text, or `None` for main's answer:
/// - `Ok(text)`: the bytes start with exactly [`LATIN1_DECLARATION`] and read as ISO-8859-1 (XmlReadFromStreamEncodings.al
///   `NoBom_Latin1Declaration`, root text `a` U+00E9), or the E9 as the last byte is not read (`before_e9`);
/// - `Err(answer)`: ASCII text around one byte E9 (`before_e9`), the value form: false and the parser's text in GetLastErrorText.
///
/// The statement forms are not measured.
pub(super) fn non_utf8(c: &mut dyn Ctx, bytes: &[u8]) -> Option<Result<String, NResult>> {
    let bad = std::str::from_utf8(bytes).err()?;
    if bytes.starts_with(LATIN1_DECLARATION) {
        return Some(Ok(bytes.iter().map(|&b| char::from(b)).collect()));
    }
    let at = bad.valid_up_to();
    // One byte E9, which `from_utf8` rejects as one bad byte or as an unfinished sequence at the end, ASCII before it and after
    // it, the value form: the cells of XmlReadFromStreamBeforeE9.al.
    let one_byte = matches!((bad.error_len(), bytes.len() - at), (Some(1), _) | (None, 1));
    if (bytes[at], one_byte, c.ret_used()) != (0xE9, true, true) || !bytes[at + 1..].is_ascii() {
        return None;
    }
    let (before, after) = (std::str::from_utf8(&bytes[..at]).ok()?, &bytes[at + 1..]);
    // The probe's cells hold ASCII before the byte (positions are counted in bytes) and one declaration, `<?xml version="1.0"?>`
    // (XmlReadFromStreamBeforeE9.al:110 `declaration then text`); any other declaration or `<?xml` is not measured.
    let declared = before.match_indices("<?xml").map(|(i, _)| i).collect::<Vec<_>>();
    if !before.is_ascii() || !(declared.is_empty() || declared == [0] && before.starts_with(MEASURED_DECLARATION)) {
        return None;
    }
    before_e9(c, before, after.is_empty())
}

/// What `ReadFrom` makes of the ASCII `before` the single byte E9, with `last` set when nothing follows it, as the probe
/// XmlReadFromStreamBeforeE9.al measured it on 27.5, 28.5 and 29.0 (value forms, with and without XmlReadOptions): the parser
/// decodes up to the byte and parses that text first.
/// - The E9 as the last byte is an unfinished sequence: the stream reads as `before` alone (`E9_AfterParsableText` `after root`,
///   `text in root, no close`; `E9_RootLevel_BrokenBefore_A` `text only`; `E9_InsideRoot_BrokenBefore_A` `two roots`).
/// - Anything after the E9: a syntax error that `before` holds is the answer, reported at its own place (`E9_InsideRoot_*`
///   `mismatched close`, `bad entity`; `E9_RootLevel_BrokenBefore_A` `text then tag`); else the parser meets the byte,
///   'Invalid character in the given encoding.' at its line and position, whatever markup it stands in: after text or a complete
///   document, or inside a tag, attribute value, comment, CDATA section, processing instruction or entity, or with nothing
///   before it (`E9_AfterParsableText`, `E9_InMarkup_ParsableBefore_A` and `_B`, `E9_RootLevel_BrokenBefore_A` `e9 first`
///   and `lt then e9`, `_B`, `E9_InsideRoot_*` `lf before e9`, `crlf before e9`, `unclosed start`).
///
/// `None`: a failure that is none of those, whose text is not pinned there.
fn before_e9(c: &mut dyn Ctx, before: &str, last: bool) -> Option<Result<String, NResult>> {
    let failed = |c: &mut dyn Ctx, message: &str, line: usize, pos: usize| {
        c.set_last_error(xml_data_failure(message, line, pos));
        Some(Err(Ok(Value::Boolean(false))))
    };
    let end_of = |text: &str| {
        (
            text.matches('\n').count() + 1,
            text.len() - text.rfind('\n').map_or(0, |n| n + 1) + 1,
        )
    };
    // The text the parser has before the byte: `before` without the markup it stands in when that markup is not closed.
    let head = match before.rfind('<') {
        Some(at) if !last && !before[at..].contains('>') => &before[..at],
        _ => before,
    };
    let (line, pos) = end_of(head);
    match super::parse::parse_document_detail(head, false, false) {
        Ok(Ok(_)) if last => Some(Ok(before.to_string())),
        Ok(Ok(_)) if !last => failed_at_byte(c, before),
        Ok(Err(Some(f)))
            if measured_syntax(&f.message) && ((f.line, f.pos) < (line, pos) || last) =>
        {
            failed(c, &f.message, f.line, f.pos)
        }
        Ok(Err(Some(f))) if last => {
            let open = "Unexpected end of file has occurred. The following elements are not closed:";
            f.message
                .starts_with(open)
                .then(|| failed(c, &f.message, f.line, f.pos))?
        }
        // The parser ran out of input: no root yet, or its failure is at the end of the text.
        Ok(Err(Some(f))) if f.message.starts_with("Root element is missing.") || (f.line, f.pos) == (line, pos) => {
            failed_at_byte(c, before)
        }
        _ => None,
    }
}

/// The failure of the parser meeting the byte E9 right after `before`.
fn failed_at_byte(c: &mut dyn Ctx, before: &str) -> Option<Result<String, NResult>> {
    let line = before.matches('\n').count() + 1;
    let pos = before.len() - before.rfind('\n').map_or(0, |n| n + 1) + 1;
    c.set_last_error(xml_data_failure(
        &format!("Invalid character in the given encoding. Line {line}, position {pos}."),
        line,
        pos,
    ));
    Some(Err(Ok(Value::Boolean(false))))
}

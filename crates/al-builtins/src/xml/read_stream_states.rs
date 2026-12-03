//! What `XmlDocument.ReadFrom(InStream, ..)` does with the streams corpus PR 1867 measured beyond main's reads (assumed
//! `xml-stream-states`, tests/al-language/xml/xml/XmlReadFromStreamStates.al, XmlReadFromUntouchedInStream.al and
//! XmlReadFromStreamEncodings.al, the same values on BC 27.5, 28.5 and 29.0): an InStream that was never opened, the statement
//! form with XmlReadOptions of a read that fails, and bytes without a byte order mark that are no UTF-8 text.

use super::*;
use crate::assumptions::{Assumption, assume};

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
    assume(Assumption::XmlStreamStates);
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

/// What `ReadFrom` makes of bytes without a byte order mark that are no UTF-8 text, as corpus PR 1867 measured them through
/// every InStream encoding (XmlReadFromStreamEncodings.al), or `None` for main's answer:
/// - `Ok(text)`: the bytes start with exactly [`LATIN1_DECLARATION`] and read as ISO-8859-1 (`NoBom_Latin1Declaration`, root
///   text `a` U+00E9);
/// - `Err(answer)`: no declaration and a byte E9 after one start tag without attributes and text ([`measured_lead`]), the
///   value form: false, and 'Invalid character in the given encoding. Line 1, position N.' (Xml:Xml) in GetLastErrorText, N
///   the byte's place on the line (`NoBom_NoDeclaration_Latin1Byte`, `<r>a` then E9: position 5); exactly the bytes `x` E9
///   or `x<r>` E9 `</r>`: 'Data at the root level is invalid. Line 1, position 1.', the syntax error first
///   (XmlReadFromStreamBeforeE9.al:125 `text then tag`, :127 `text only`), value forms only;
/// - `Ok(text)` too: a root of [`measured_lead`] closed by its end tag, then the E9 as the last byte, which is not read
///   (XmlReadFromStreamBeforeE9.al:81 `after root`: root `r` with text `a`), value forms only.
///
/// The statement forms are not measured.
pub(super) fn non_utf8(c: &mut dyn Ctx, bytes: &[u8]) -> Option<Result<String, NResult>> {
    let bad = std::str::from_utf8(bytes).err()?;
    if bytes.starts_with(LATIN1_DECLARATION) {
        assume(Assumption::XmlStreamStates);
        return Some(Ok(bytes.iter().map(|&b| char::from(b)).collect()));
    }
    let before = &bytes[..bad.valid_up_to()];
    // E9 then ASCII is one bad byte; E9 as the last byte is an unfinished sequence.
    let one_byte = matches!(
        (bad.error_len(), bytes.len() - bad.valid_up_to()),
        (Some(1), _) | (None, 1)
    );
    let e9 = (bytes[bad.valid_up_to()], one_byte, c.ret_used()) == (0xE9, true, true);
    if (e9, bad.valid_up_to() + 1, closed_root(before)) == (true, bytes.len(), true) {
        assume(Assumption::XmlStreamStates);
        return Some(Ok(String::from_utf8_lossy(before).into_owned()));
    }
    // Exactly the measured bytes: `x` E9 with E9 last (:127), `x<r>` E9 `</r>` (:125).
    if c.ret_used() && [&b"x\xE9"[..], b"x<r>\xE9</r>"].contains(&bytes) {
        assume(Assumption::XmlStreamStates);
        c.set_last_error(xml_data_failure(
            "Data at the root level is invalid. Line 1, position 1.",
            1,
            1,
        ));
        return Some(Err(Ok(Value::Boolean(false))));
    }
    let measured = (
        measured_lead(before),
        bytes[bad.valid_up_to()],
        bad.error_len(),
        c.ret_used(),
    ) == (true, 0xE9, Some(1), true);
    if !measured {
        return None;
    }
    assume(Assumption::XmlStreamStates);
    let pos = before.len() + 1;
    c.set_last_error(xml_data_failure(
        &format!("Invalid character in the given encoding. Line 1, position {pos}."),
        1,
        pos,
    ));
    Some(Err(Ok(Value::Boolean(false))))
}

/// Whether `before` is a root of [`measured_lead`] closed by the end tag of its name (`<r>a</r>`).
fn closed_root(before: &[u8]) -> bool {
    let Some(name) = before.strip_prefix(b"<").and_then(|r| r.split(|&b| b == b'>').next()) else {
        return false;
    };
    let end_tag = [b"</", name, b">"].concat();
    before.strip_suffix(end_tag.as_slice()).is_some_and(measured_lead)
}

/// Whether the bytes before the E9 byte have the shape of `<r>a` in `NoBom_NoDeclaration_Latin1Byte`: one start tag of an
/// ASCII name without attributes, then ASCII letters and digits. .NET parses those bytes before it meets the byte, so a
/// prefix that does not parse fails with its own error first: not measured.
fn measured_lead(before: &[u8]) -> bool {
    let Some(rest) = before.strip_prefix(b"<") else {
        return false;
    };
    let Some(close) = rest.iter().position(|&b| b == b'>') else {
        return false;
    };
    let (name, text) = (&rest[..close], &rest[close + 1..]);
    let name_ok = name.first().is_some_and(u8::is_ascii_alphabetic) && name.iter().all(u8::is_ascii_alphanumeric);
    let text_ok = text.first().is_some_and(u8::is_ascii_alphanumeric) && text.iter().all(u8::is_ascii_alphanumeric);
    name_ok && text_ok
}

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
/// options does: an empty stream, a Blob with no value and a stream read to its end (XmlReadFromStreamStates.al
/// `OpenedEmpty_Statements`, `BlobNoValue_Statements`, `ReadToEnd_Statements`), and a stream read one byte into `<r>a</r>`
/// (`PartlyReadIntoXml_Statements`). Every other failure keeps main's refusal.
pub(super) fn options_statement_raises(message: &str) -> bool {
    const MEASURED: [&str; 2] = [
        "Root element is missing.",
        "Data at the root level is invalid. Line 1, position 1.",
    ];
    MEASURED.contains(&message)
}

/// The declaration XmlReadFromStreamEncodings.al `NoBom_Latin1Declaration` wrote before ISO-8859-1 bytes.
const LATIN1_DECLARATION: &[u8] = b"<?xml version=\"1.0\" encoding=\"iso-8859-1\"?>";

/// What `ReadFrom` makes of bytes without a byte order mark that are no UTF-8 text, as corpus PR 1867 measured them through
/// every InStream encoding (XmlReadFromStreamEncodings.al), or `None` for main's answer:
/// - `Ok(text)`: the bytes start with exactly [`LATIN1_DECLARATION`] and read as ISO-8859-1 (`NoBom_Latin1Declaration`, root
///   text `a` U+00E9);
/// - `Err(answer)`: no declaration and a byte E9 after ASCII text on line 1, the value form: false, and 'Invalid character in
///   the given encoding. Line 1, position N.' (Xml:Xml) in GetLastErrorText, N the byte's place on the line
///   (`NoBom_NoDeclaration_Latin1Byte`, `<r>a` then E9: position 5). The statement form is not measured.
pub(super) fn non_utf8(c: &mut dyn Ctx, bytes: &[u8]) -> Option<Result<String, NResult>> {
    let bad = std::str::from_utf8(bytes).err()?;
    if bytes.starts_with(LATIN1_DECLARATION) {
        assume(Assumption::XmlStreamStates);
        return Some(Ok(bytes.iter().map(|&b| char::from(b)).collect()));
    }
    let before = &bytes[..bad.valid_up_to()];
    let measured = (
        before.starts_with(b"<?xml"),
        before.iter().all(|b| b.is_ascii() && *b != b'\n'),
        bytes[bad.valid_up_to()],
        bad.error_len(),
        c.ret_used(),
    ) == (false, true, 0xE9, Some(1), true);
    if !measured {
        return None;
    }
    assume(Assumption::XmlStreamStates);
    let pos = before.len() + 1;
    c.set_last_error(crate::native::AlError {
        message: format!(
            "The following exception was encountered when processing XML data: 'Invalid character in the given encoding. Line 1, position {pos}.' at line 1 and position {pos}."
        ),
        code: "Xml:Xml".into(),
        call_stack: String::new(),
        ..Default::default()
    });
    Some(Err(Ok(Value::Boolean(false))))
}

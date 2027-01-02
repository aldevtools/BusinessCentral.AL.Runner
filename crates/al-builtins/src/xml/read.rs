//! `XmlDocument.ReadFrom` natives.

use super::declaration::Source;
use super::parse::parse_read_from;
use super::*;
use crate::assumptions::{Assumption, assume};

pub(super) fn read_from_text(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let used = c.ret_used();
    let text = arg_text(a, 0)?;
    if let Some((message, pos, longer_name)) = character_after_a_name(&text, used) {
        emptied::mark_output(&a[1]);
        let message = format!("{message} Line 1, position {pos}.");
        if used {
            c.set_last_error(xml_data_failure(&message, 1, pos));
            if longer_name {
                // The entry assumes the error text and not the Boolean, so the test is flagged when it reads the error.
                c.mark_last_error(Assumption::XmlReadNameChars);
            }
            return Ok(Value::Boolean(false));
        }
        if longer_name {
            assume(Assumption::XmlReadNameChars);
        }
        return Err(xml_data_error(&message, 1, pos));
    }
    let read = read_text_into(c, r, a, 1, Statement::Raises, true, Source::Text)?;
    if let (Value::Boolean(true), Value::Library(_, doc)) = (&read, &a[1]) {
        format_node::mark_read_bare(doc);
    }
    Ok(read)
}

/// What .NET says of `text`, the position in line 1, and whether a name or the letters after the character are longer than one letter,
/// when it is one of the measured documents with a character XML does not allow right after a name: one empty element of ASCII
/// letters, nothing around it.
///
/// - `<a`, U+0001 or U+FFFE, `/>`, and `<a b`, U+0001, `="1"/>`, the result unused (corpus:"LT Xml ReadFrom Errors"/Text_Names);
/// - `<a`, U+0001, `b/>`, the result used or not (corpus:"Xml Invalid Chars Read"/ReadFrom_RawChar1_OtherPlaces).
///
/// These tests hold names of one letter only, so the error of a longer name is assumed (`xml-read-name-chars`). Every other document, and every
/// other form of `ReadFrom`, goes to the parser.
fn character_after_a_name(text: &str, used: bool) -> Option<(String, usize, bool)> {
    let name = |s: &str| {
        let letters = s.bytes().all(|b| b.is_ascii_alphabetic()) && !s.is_empty();
        letters && !s.to_ascii_lowercase().starts_with("xml")
    };
    let tag = text.strip_prefix('<')?.strip_suffix("/>")?;
    let at = tag.find(['\u{1}', '\u{FFFE}'])?;
    let c = tag[at..].chars().next()?;
    let (before, after) = (&tag[..at], &tag[at + c.len_utf8()..]);
    let (element, attribute) = before.split_once(' ').map_or((before, None), |(e, a)| (e, Some(a)));
    let measured = match (attribute, c, after) {
        (None, _, "") => !used,
        (None, '\u{1}', rest) => name(rest),
        (Some(attribute), '\u{1}', "=\"1\"") => !used && name(attribute),
        _ => false,
    };
    if !measured || !name(element) {
        return None;
    }
    let message = match attribute {
        None => create_names::not_in_a_name(c, u32::from(c)),
        Some(_) => format!("'{c}' is an unexpected token. The expected token is '='."),
    };
    let after_name = if attribute.is_none() { after.len() } else { 0 };
    let longer_name = element.len() > 1 || attribute.is_some_and(|a| a.len() > 1) || after_name > 1;
    // The character stands after `<` and what is before it, all of it ASCII.
    Some((message, at + 2, longer_name))
}

/// `XmlDocument.ReadFrom(Text, XmlReadOptions, var XmlDocument)`: the document reads as the form without options
/// does, whether the options are the default or `PreserveWhitespace` is true or false, for white space inside the
/// text, around the root and between tags (corpus:"W4 Xml Options Tests": W4 Xml Options Tests.ReadFrom_*, BC 27.5 and 29.0).
pub(super) fn read_from_text_options(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    read_text_into(c, r, a, 2, Statement::Raises, true, Source::Text)
}

/// Which statement forms of a read that fails raise.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum Statement {
    /// Every failure whose text is known.
    Raises,
    /// Only a character XML does not allow (`ReadFrom(InStream, XmlReadOptions, Doc)`); every other failure is refused.
    InvalidCharOnly,
}

/// `XmlReadOptions.PreserveWhitespace(Value)`: the probes see no difference in what is read, so the setting changes
/// nothing there; the variable remembers it for the getter (corpus:"LT XmT Doc ReadWrite"/ReadFrom_Whitespace_Options).
pub(super) fn read_options_preserve_whitespace(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> NResult {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("PreserveWhitespace on something that is not an XmlReadOptions");
    };
    let Some(Value::Boolean(on)) = a.first() else {
        return unsupported("PreserveWhitespace with something that is not a Boolean");
    };
    *cell.borrow_mut() = LibraryValue::XmlReadOptions {
        preserve_whitespace: *on,
    };
    Ok(Value::Null)
}

/// `XmlReadOptions.PreserveWhitespace()` and `XmlWriteOptions.PreserveWhitespace()`: No until set.
pub(super) fn options_preserve_whitespace_get(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> NResult {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("PreserveWhitespace on something that is not an options value");
    };
    Ok(Value::Boolean(match &*cell.borrow() {
        LibraryValue::XmlReadOptions { preserve_whitespace }
        | LibraryValue::XmlWriteOptions {
            preserve_whitespace, ..
        } => *preserve_whitespace,
        _ => false,
    }))
}

pub(super) fn read_text_into(
    c: &mut dyn Ctx,
    _: Option<&mut Value>,
    a: &mut [Value],
    out: usize,
    statement: Statement,
    raw_chars: bool,
    source: Source,
) -> NResult {
    emptied::mark_output(&a[out]);
    let text = arg_text(a, 0)?;
    let parsed = parse_read_from(&text, raw_chars, source)?;
    // A declaration refusal is flagged where it changes the answer. Where the parse without the check fails too, a
    // Boolean form answers false as before and only the error text is new: flagged when it is read.
    let assumed = matches!(&parsed, Err(Some(f)) if f.assumed);
    if assumed && (!c.ret_used() || !matches!(parse_document_detail(&text, true, raw_chars), Ok(Err(_)))) {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlReadDeclaration);
    }
    match parsed {
        Ok(doc) => {
            a[out] = tagged("XmlDocument", doc);
            Ok(Value::Boolean(true))
        }
        Err(f) if c.ret_used() => {
            // The text stays in GetLastErrorText (corpus:"LT XmT Doc ReadWrite"/ReadFrom_Invalid, ReadFrom_Invalid).
            if let Some(f) = f {
                c.set_last_error(xml_data_failure(&f.message, f.line, f.pos));
            }
            if assumed {
                c.mark_last_error(crate::assumptions::Assumption::XmlReadDeclaration);
            }
            Ok(Value::Boolean(false))
        }
        Err(Some(Failure {
            message,
            line,
            pos,
            dom: true,
            invalid_char,
            declaration,
            walk_fault,
            ..
        })) if statement == Statement::Raises
            || invalid_char
            || declaration
            || walk_fault
            || super::read_stream_states::options_statement_raises(&text, &message) =>
        {
            // A declaration that does not read raises in every statement form (assumed `xml-read-declaration`).
            if (declaration || walk_fault) && statement == Statement::InvalidCharOnly {
                crate::assumptions::assume(crate::assumptions::Assumption::XmlReadDeclaration);
            }
            Err(xml_data_error(&message, line, pos))
        }
        Err(_) if statement == Statement::InvalidCharOnly => unsupported(
            "XmlDocument.ReadFrom(InStream, XmlReadOptions) of a document that does not parse, statement form (not pinned)",
        ),
        Err(_) => unsupported(
            "XmlDocument.ReadFrom of invalid XML, result unused (the error text is pinned only for a mismatched end tag)",
        ),
    }
}

/// `XmlDocument.ReadFrom(InStream, var XmlDocument)`: reads the stream to its end and parses it as
/// the text form does (corpus:"Test Report Dataset HelpLink"/RenderDataset reads what `Report.SaveAs`
/// wrote, a UTF-8 document with a byte order mark). The encoding is the byte order mark's, else UTF-8;
/// a UTF-16 document and bytes that are not UTF-8 are refused (not pinned).
pub(super) fn read_from_stream(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    emptied::mark_output(&a[1]);
    let (text, raw_chars, source) = match stream_text(c, &a[0]) {
        Ok(read) => read,
        Err(answer) => return answer,
    };
    let mut args = [Value::Text(text.into()), a[1].clone()];
    let result = read_text_into(c, None, &mut args, 1, Statement::Raises, raw_chars, source)?;
    a[1] = args[1].clone();
    Ok(result)
}

/// The text `ReadFrom(InStream, ..)` parses, whether the stream is the one corpus PR 1856 read characters XML does not allow
/// from ([`measured_raw_chars_stream`]) and what kind of bytes it held, or its answer when the stream holds none.
fn stream_text(c: &mut dyn Ctx, stream: &Value) -> Result<(String, bool, Source), NResult> {
    if let Some(answer) = super::read_stream_states::never_opened(c, stream) {
        return Err(answer);
    }
    // The stream is read from its position without moving it: `EOS` stays false afterwards (corpus:"PA Xml Contracts":
    // ReadFrom_Stream_Encodings, `ok=Yes eos=No`).
    let (bytes, enc, pos) = match stream {
        Value::Library(_, h) => match &mut *h.borrow_mut() {
            LibraryValue::InStream(s) => {
                crate::stream_live_view::follow_for_read(s).map_err(Err)?;
                crate::stream_borrowed::read_to_end(s);
                (s.rest(), s.enc, s.pos.get())
            }
            _ => return Err(unsupported("XmlDocument.ReadFrom of something that is not an InStream")),
        },
        other => return Err(unsupported(format!("XmlDocument.ReadFrom of {}", other.describe()))),
    };
    // A byte order mark names the encoding; without one, UTF-8, else UTF-16 little endian when the second byte is zero
    // (a text written with TextEncoding::UTF16). Bytes that are neither read as no document.
    let bom16 = bytes.starts_with(&[0xFF, 0xFE]) || bytes.starts_with(&[0xFE, 0xFF]);
    let bare16 = bytes.len() >= 2 && bytes.len() % 2 == 0 && bytes[0] != 0 && bytes[1] == 0;
    let decoded: Option<String> = if bom16 {
        let le = bytes[0] == 0xFF;
        let units: Vec<u16> = bytes[2..]
            .chunks_exact(2)
            .map(|p| {
                if le {
                    u16::from_le_bytes([p[0], p[1]])
                } else {
                    u16::from_be_bytes([p[0], p[1]])
                }
            })
            .collect();
        String::from_utf16(&units).ok()
    } else if bare16 {
        let units: Vec<u16> = bytes
            .chunks_exact(2)
            .map(|p| u16::from_le_bytes([p[0], p[1]]))
            .collect();
        String::from_utf16(&units).ok()
    } else {
        match bytes.strip_prefix(&[0xEF, 0xBB, 0xBF]) {
            Some(body) => std::str::from_utf8(body).ok().map(str::to_string),
            None => match super::read_stream_states::non_utf8(c, &bytes) {
                Some(Ok(text)) => Some(text),
                Some(Err(answer)) => return Err(answer),
                None => std::str::from_utf8(&bytes).ok().map(str::to_string),
            },
        }
    };
    if let Some(text) = &decoded {
        let utf16 = bytes.len() >= 2 && (bytes[0] == 0xFF || bytes[0] == 0xFE || bytes[1] == 0);
        if utf16 {
            if let Some(r) = utf16_declared_encoding(c, text, bytes.starts_with(&[0xFF, 0xFE])) {
                return Err(r);
            }
        }
    }
    let utf8_bom = bytes.starts_with(&[0xEF, 0xBB, 0xBF]);
    let raw_chars = decoded
        .as_deref()
        .is_some_and(|t| measured_raw_chars_stream((bom16, bare16, utf8_bom, t.starts_with("<?xml"), enc, pos)));
    let source = Source::Bytes { utf16: bom16 || bare16 };
    decoded.map(|text| (text, raw_chars, source)).ok_or_else(|| {
        if c.ret_used() {
            Ok(Value::Boolean(false))
        } else {
            unsupported(
                "XmlDocument.ReadFrom of a stream whose bytes are no UTF-8 or UTF-16 text, result unused (error text not pinned)",
            )
        }
    })
}

/// Whether `ReadFrom(InStream, ..)` reads a character XML does not allow as corpus PR 1856 measured (assumed
/// `xml-read-invalid-chars`, XmlReadFromErrors.al:117-:170 `TryStream*`: `CreateOutStream(OutS, TextEncoding::UTF8)`,
/// `WriteText`, `CreateInStream(InS, TextEncoding::UTF8)`, then the read). The facts, in order: a UTF-16 byte order mark, UTF-16
/// bytes without one, a UTF-8 byte order mark, an XML declaration at the start, the InStream's encoding, its position. Every other
/// stream reads as on main.
fn measured_raw_chars_stream(facts: (bool, bool, bool, bool, crate::stream::Encoding, usize)) -> bool {
    facts == (false, false, false, false, crate::stream::Encoding::Utf8, 0)
}

/// `XmlDocument.ReadFrom(InStream, XmlReadOptions, var XmlDocument)` (al-runner issue 6049): reads as the stream form
/// without options does. PreserveWhitespace true is pinned (corpus:"LT XmT Doc ReadWrite"/ReadFrom_InStream_Options ReadFrom_InStream_Options);
/// PreserveWhitespace false and a document that does not parse (false, the text in GetLastErrorText) are pinned by
/// corpus:"LT XmT Doc ReadWrite" ReadFrom_InStream_Options_WhitespaceNodes and ReadFrom_InStream_Options_Invalid. The
/// statement form of a read that fails is not pinned and is refused.
pub(super) fn read_from_stream_options(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> NResult {
    emptied::mark_output(&a[2]);
    // Both PreserveWhitespace values read as the stream form does.
    match a.get(1) {
        Some(Value::Library(..)) => {}
        other => return unsupported(format!("XmlDocument.ReadFrom with options of {}", other.describe())),
    }
    // A never-opened stream raises in the statement form too (`never_opened`), before the refusal below.
    if let Some(answer) = super::read_stream_states::never_opened(c, &a[0]) {
        return answer;
    }
    let (text, raw_chars, source) = match stream_text(c, &a[0]) {
        Ok(read) => read,
        Err(Err(e @ Signal::Unsupported(_))) => return Err(e),
        Err(Err(_)) => {
            return unsupported(
                "XmlDocument.ReadFrom(InStream, XmlReadOptions) of a document that does not parse, statement form (not pinned)",
            );
        }
        Err(answer) => return answer,
    };
    // A character XML does not allow raises in the statement form too (assumed `xml-read-invalid-chars`, corpus PR 1856,
    // XmlReadFromErrors.al:341 Stream_Options_Form).
    let mut args = [Value::Text(text.into()), a[2].clone()];
    let result = read_text_into(c, None, &mut args, 1, Statement::InvalidCharOnly, raw_chars, source)?;
    a[2] = args[1].clone();
    Ok(result)
}

/// The encoding a declaration names in a UTF-16 document. `None`: no declaration, no encoding or UTF-16; the document
/// reads as UTF-16 (corpus:"LT AY Xml ReadFrom Stream"/ReadFrom_le_bom_decl16 ReadFrom_le_bom_decl16). With a UTF-16 LE byte order
/// mark and exactly `<?xml version="1.0" encoding="utf-8"?>` followed by `<`, BC switches to UTF-8 after the declaration
/// and meets the zero byte of `<` (corpus:"LT AY Xml ReadFrom Stream"/ReadFrom_le_bom_decl8 ReadFrom_le_bom_decl8, statement form in a
/// TryFunction).
///
/// BC reports the faults of a declaration in the order of the text, so one its walk meets no later than the value of a
/// named encoding is read as from any other source (assumed `xml-read-declaration`). Every other shape is refused: no byte
/// order mark, big endian, other text after the declaration, another declaration or encoding, the form whose result is
/// used.
pub(super) fn utf16_declared_encoding(c: &mut dyn Ctx, text: &str, le_bom: bool) -> Option<NResult> {
    let rest = text.strip_prefix("<?xml")?;
    let end = rest.find("?>")?;
    let decl = &rest[..end];
    let enc_at = decl.find("encoding")?;
    let after = decl[enc_at + "encoding".len()..]
        .trim_start()
        .strip_prefix('=')?
        .trim_start();
    let quote = after.chars().next()?;
    let value = after[1..].split(quote).next().unwrap_or("");
    if value.eq_ignore_ascii_case("utf-16") {
        return None;
    }
    // A declaration has a blank after `<?xml`; a processing instruction such as `<?xml-stylesheet` does not.
    let walk = || parse_read_from(text, false, Source::Bytes { utf16: true });
    if rest.starts_with([' ', '\t', '\r', '\n']) && matches!(walk(), Ok(Err(Some(f))) if f.walk_fault) {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlReadDeclaration);
        return None;
    }
    const DECL8: &str = "<?xml version=\"1.0\" encoding=\"utf-8\"?>";
    if le_bom && !c.ret_used() && text.starts_with(DECL8) && text[DECL8.len()..].starts_with('<') {
        // `<` is at position 39 of line 1, its zero byte at 40.
        let pos = DECL8.chars().count() + 2;
        return Some(Err(xml_data_error(
            &format!("Name cannot begin with the '.' character, hexadecimal value 0x00. Line 1, position {pos}."),
            1,
            pos,
        )));
    }
    Some(unsupported(format!(
        "XmlDocument.ReadFrom of UTF-16 bytes whose declaration names the encoding `{value}` (only a UTF-16 LE byte order mark with exactly a utf-8 declaration followed by `<`, statement form, is pinned)"
    )))
}

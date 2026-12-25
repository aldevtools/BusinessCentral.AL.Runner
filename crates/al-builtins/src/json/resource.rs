//! `NavApp.GetResourceAsJson`: the object a resource's text holds, or the one error BC raises for every other text.
//!
//! The object is read as `ReadFrom(Text)` reads it; the error is not ReadFrom's, which names the kind of a text that is
//! JSON but no object (corpus PR 2300, session-system/NavAppResourceJsonEquivalence.al, 88 cells; al-runner issue 10870).
//! Entry points: `read`, `error_is_pinned`.

use super::{ObjectRead, parse_read_from, read_object};
use crate::native::{Signal, unsupported};
use crate::value::Value;

/// The object `text` holds; `None` when the call raises InvalidJsonData. A text whose first character after blanks is no
/// `{` holds none: an array, a scalar, text that is no JSON, and an object behind a byte order mark or a comment
/// (`j02` to `j04`, `j06`, `k13`).
pub(crate) fn read(text: &str) -> Result<Option<Value>, Signal> {
    if !text.trim_start_matches([' ', '\t', '\r', '\n']).starts_with('{') {
        return Ok(None);
    }
    match parse_read_from(text, Some("object"))? {
        Some(object) => Ok(Some(Value::Library("JsonObject".into(), object))),
        // `j19`, a UTF-16 file read as UTF-8, is an object whose names hold the zero bytes; the reader does not read them.
        None if text.contains('\0') => unsupported("GetResourceAsJson of a text with a zero byte outside a string"),
        None => Ok(None),
    }
}

/// Whether the pinned corpus measures the error for `text`: ASCII text that is no JSON at all
/// (corpus:"W5 NavApp Resource Tests"/GetResourceAsJson_NotJson).
pub(crate) fn error_is_pinned(text: &str) -> bool {
    text.is_ascii() && matches!(read_object(text), Ok(ObjectRead::NotJson))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_text_that_starts_no_object_raises() {
        for text in [
            "[1] x",
            "1 x",
            "// c\n{\"x\":1}",
            "\u{feff} {\"x\":1}",
            "\u{feff}[1,2]",
            "\"abc\"",
            "true",
            "null",
            "  \n",
            "\u{fffd}\u{fffd}{\0\"\0",
            "/* c */ 42",
            "/* c */ {\"x\":1}",
            "\u{feff}/* c */ {\"x\":1}",
        ] {
            assert!(matches!(read(text), Ok(None)), "{text}");
        }
    }

    #[test]
    fn a_zero_byte_between_tokens_is_refused_not_raised() {
        assert!(matches!(read("{\0\"\0x\0\"\0:\01\0}\0"), Err(Signal::Unsupported(_))));
    }
}

//! `NavApp.GetResourceAsJson`: the object a resource's text holds, or the one error BC raises for every other text.
//!
//! The object is read as `ReadFrom(Text)` reads it (corpus PR 2797, "Resource Json Tests"/GetResourceAsJson_*); the error is not
//! ReadFrom's, which names the kind of a text that is JSON but no object (corpus PR 2300, session-system/NavAppResourceJsonEquivalence.al,
//! 88 cells; al-runner issue 10870). Entry points: `read`, `error_is_pinned`.

use super::{ObjectRead, parse_read_from, read_object};
use crate::native::Signal;
use crate::value::Value;

/// The object `text` holds; `None` when the call raises InvalidJsonData. A text whose first character after white space and
/// zero bytes is no `{` holds none: an array, a scalar, text that is no JSON, and an object behind a byte order mark or a
/// comment (`j02` to `j04`, `j06`, `k13`, `w-vertical-tab-array`, `z-before-array`).
pub(crate) fn read(text: &str) -> Result<Option<Value>, Signal> {
    if !text
        .trim_start_matches(|c: char| c.is_whitespace() || c == '\0')
        .starts_with('{')
    {
        return Ok(None);
    }
    Ok(parse_read_from(text, Some("object"))?.map(|object| Value::Library("JsonObject".into(), object)))
}

/// Whether the pinned corpus measures the error for `text`: printable ASCII and the four blanks that are no JSON at all
/// (corpus:"W5 NavApp Resource Tests"/GetResourceAsJson_NotJson). The pinned corpus:"LT NRS Resource Tests"/GetResourceAsJson_Values_TestSession
/// also measures an array, a number and an object behind a byte order mark; its test carries the mark of the objects it reads.
pub(crate) fn error_is_pinned(text: &str) -> bool {
    text.bytes().all(|b| matches!(b, b'\t' | b'\n' | b'\r' | b' '..=b'~'))
        && matches!(read_object(text), Ok(ObjectRead::NotJson))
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
    fn a_zero_byte_in_a_key_is_refused_not_raised() {
        assert!(matches!(
            read("{\0\"\0x\0\"\0:\u{0}1\0}\0"),
            Err(Signal::Unsupported(_))
        ));
    }

    #[test]
    fn the_error_is_pinned_for_plain_text_that_is_no_json() {
        assert!(error_is_pinned("Hello from packaged resource"));
        for text in [
            "[\u{0}1\0]\0",
            "abc\0",
            "\u{b}{\"x\":1",
            "\u{c}abc",
            "\u{e4}: 1",
            "[1]",
            "42",
        ] {
            assert!(!error_is_pinned(text), "{text:?}");
        }
    }
}

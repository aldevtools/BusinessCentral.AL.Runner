//! The texts of `NavApp.GetResourceAsJson` that are measured beyond what `read_object` answers: a root object that repeats
//! its first member, and three kinds of text that are JSON but no JSON object for BC.
//!
//! corpus:"LT NRS Resource Tests"/GetResourceAsJson_Values_TestSession measures one file of each kind, without a blank before
//! or after the root. These rules hold for the resource read alone: `ReadFrom` has its own (`tolerant.rs`). Every other
//! text keeps the answer or the refusal of `read_object`. Entry points: `without_repeated_first_member`, `is_no_object`.

use super::{ObjectRead, read_object};
use serde::de::IgnoredAny;

/// `text` without its first member, when the member after it has the same key: BC keeps the later value. Measured by
/// `json(nrs/dup.json)`: `{"k":1,"k":2,"b":0,"a":0}` gives `{"k":2,"b":0,"a":0}`. The two members stand next to each other
/// there, so the file does not say which place a key keeps when others stand between: `None` for that, for a repeat after
/// another member or in a nested object, and for values that are not both digits within an Integer.
pub(crate) fn without_repeated_first_member(text: &str) -> Option<String> {
    let members = text.strip_prefix('{')?;
    let (key, first_value) = members.strip_prefix('"')?.split_once("\":")?;
    let later = after_integer(first_value)?.strip_prefix(',')?;
    let second_value = later.strip_prefix('"')?.strip_prefix(key)?.strip_prefix("\":")?;
    let measured = !key.contains(['"', '\\'])
        && after_integer(second_value)?.starts_with([',', '}'])
        && text.is_ascii()
        && is_strict_json(text, '{', '}');
    measured.then(|| format!("{{{later}"))
}

/// Whether BC raises InvalidJsonData for a resource of these `bytes` although they hold JSON. Bytes that are no UTF-8 are
/// not measured. `encoding_given`: the call names a text encoding
/// (UTF8 for the byte order mark; `encoding_arg` refuses the others there).
/// - `json(nrs/arr.json)`, `[1,2,{"a":1}]`: an array with elements. The error is about the root, so the elements do not count.
/// - `json(nrs/scalar.json)`, `42`: digits within an Integer.
/// - `json(nrs/bom.json)` and `json(nrs/bom.json,utf8)`: a byte order mark, then an object with a character outside ASCII.
///   Whether the mark alone is enough is not measured.
pub(crate) fn is_no_object(bytes: &[u8], encoding_given: bool) -> bool {
    let Ok(text) = std::str::from_utf8(bytes) else {
        return false;
    };
    if let Some(object) = text.strip_prefix('\u{feff}') {
        return !object.is_ascii()
            && is_strict_json(object, '{', '}')
            && matches!(read_object(object), Ok(ObjectRead::Object(_)));
    }
    let array = || {
        text.is_ascii()
            && is_strict_json(text, '[', ']')
            && serde_json::from_str::<Vec<IgnoredAny>>(text).is_ok_and(|elements| !elements.is_empty())
    };
    let integer = || after_integer(text) == Some("") && (text == "0" || !text.starts_with('0'));
    !encoding_given && (array() || integer())
}

/// What follows the digits `text` starts with, when they are a number within an Integer.
fn after_integer(text: &str) -> Option<&str> {
    let end = text.find(|c: char| !c.is_ascii_digit()).unwrap_or(text.len());
    text[..end].parse::<i32>().ok()?;
    Some(&text[end..])
}

/// Whether `text` is one JSON document by the strict grammar, from `open` to `close` with nothing around it.
fn is_strict_json(text: &str, open: char, close: char) -> bool {
    text.starts_with(open) && text.ends_with(close) && serde_json::from_str::<IgnoredAny>(text).is_ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_measured_repeat_drops_the_first_member() {
        for (text, left) in [
            (r#"{"k":1,"k":2,"b":0,"a":0}"#, r#"{"k":2,"b":0,"a":0}"#),
            (r#"{"k":1,"k":2}"#, r#"{"k":2}"#),
        ] {
            assert_eq!(without_repeated_first_member(text).as_deref(), Some(left), "{text}");
        }
        for text in [
            r#"{"k":1,"b":0,"k":2}"#,
            r#"{"b":0,"k":1,"k":2}"#,
            r#"{"o":{"k":1,"k":2}}"#,
            r#"{"k":1,"K":2}"#,
            r#"{"k":1,"kk":2}"#,
            r#"{"k":-1,"k":2}"#,
            r#"{"k":1,"k":-2}"#,
            r#"{"k":1,"k":2.5}"#,
            r#"{"k":1,"k":2e1}"#,
            r#"{"k":1,"k":2147483648}"#,
            r#"{"k":01,"k":2}"#,
            r#"{"k":1,"k":"2"}"#,
            r#"{"k":1,"\u006b":2}"#,
            r#"{"\u006b":1,"\u006b":2}"#,
            r#"{k:1,k:2}"#,
            r#"{'k':1,'k':2}"#,
            r#"{"k":1, "k":2}"#,
            r#"{"k":1,/*c*/"k":2}"#,
            r#"{"k":1,"k":2,}"#,
            r#"{"k":1,"k":2,"b":/*c*/0}"#,
            r#"{"k":1,"k":2,"b":"ä"}"#,
            r#"{"k":1,"k":2} "#,
            r#" {"k":1,"k":2}"#,
            r#"{"k":1,"k":2} {}"#,
            r#"{"k":1,"k":2"#,
            "",
        ] {
            assert_eq!(without_repeated_first_member(text), None, "{text}");
        }
    }

    #[test]
    fn only_the_measured_kinds_are_no_object() {
        for text in [r#"[1,2,{"a":1}]"#, "42", "\u{feff}{\"x\":\"ä\"}"] {
            assert!(is_no_object(text.as_bytes(), false), "{text}");
        }
        assert!(is_no_object("\u{feff}{\"x\":\"ä\"}".as_bytes(), true));
        for text in [
            "[]",
            "[ ]",
            "[1,]",
            "[1] x",
            "[1]\n",
            " [1]",
            "[1/*c*/]",
            "['a']",
            "[\"ä\"]",
            "42\n",
            " 42",
            "-42",
            "+42",
            "4.2",
            "4e2",
            "042",
            "2147483648",
            "2024-01-01",
            "true",
            "null",
            "\"x\"",
            "{}",
            "",
            "\u{feff}{\"x\":\"y\"}",
            "\u{feff}[\"ä\"]",
            "\u{feff}42",
            "\u{feff}\"ä\"",
            "\u{feff}{\"x\":\"ä\"}\n",
            "\u{feff}{\"x\":\"ä\",}",
            "\u{feff}{\"x\":\"ä\",\"x\":1}",
            "\u{feff}",
            "ä",
        ] {
            assert!(!is_no_object(text.as_bytes(), false), "{text}");
        }
        assert!(!is_no_object(b"\xEF\xBB\xBF{\"x\":\"\xE4\"}", false));
        for text in ["[1]", "42"] {
            assert!(!is_no_object(text.as_bytes(), true), "{text}");
        }
    }
}

//! `ReadFrom(InStream)` of bytes that are UTF-16 little endian ASCII without a byte order mark, read as UTF-8: every
//! second character is NUL. BC skips a NUL between tokens, keeps it in a string, ends a number after its first digit and
//! finds a literal, a sign or an escape broken by it. Only the measured token shapes are read; every other one refuses (`STREAM_NUL`).
//!
//! Pin: corpus PR 2680, `JsonReadFromUtf16NoBom.al` ("LT JsU ReadFrom Utf16NoBom").

use super::parse::{PResult, ParseError, ReadInto, STREAM_NUL};
use super::{Handle, JsonNode, Scalar, adopt_children, new_handle};
use crate::assumptions::{Assumption, assume};
use crate::native::{Signal, unsupported};
use crate::value::Value;

/// The document inside `text` when every second character is a NUL and every other one is ASCII: the one shape of a text
/// with NUL characters this reader takes.
pub(super) fn document(text: &str) -> Option<Vec<u8>> {
    let b = text.as_bytes();
    let interleaved = !b.is_empty()
        && b.len().is_multiple_of(2)
        && b.chunks(2).all(|c| c[0] != 0 && c[0].is_ascii() && c[1] == 0);
    interleaved.then(|| b.iter().step_by(2).copied().collect())
}

/// `doc` as `ReadFrom(InStream)` of `into` reads it; `Ok(None)`: not a valid JSON token. The second value is `true` when
/// only blanks follow the first value.
pub(super) fn read(doc: &[u8], into: ReadInto) -> Result<Option<(Handle, bool)>, Signal> {
    let mut r = Reader { s: doc, i: 0, depth: 0 };
    r.ws();
    let first = r.s.get(r.i).copied();
    // Each type was measured on documents of its own kind only; a JsonToken on all of them.
    let measured_kind = match into {
        ReadInto::Object => first == Some(b'{'),
        ReadInto::Array => first == Some(b'['),
        ReadInto::Value => !matches!(first, Some(b'{' | b'[') | None),
        ReadInto::Token => true,
    };
    if !measured_kind {
        return unsupported(STREAM_NUL);
    }
    let root = match r.value() {
        Ok(h) => h,
        Err(ParseError::Invalid) => {
            assume(Assumption::JsonStreamUtf16NoBom);
            return Ok(None);
        }
        Err(ParseError::Unsupported(what)) => return unsupported(what),
    };
    r.ws();
    let whole = r.i == r.s.len();
    // Text after the value is ignored: measured after a number, and after an object a JsonToken read.
    let number = first.is_some_and(|c| c.is_ascii_digit());
    if !whole && !(number || into == ReadInto::Token && first == Some(b'{')) {
        return unsupported(STREAM_NUL);
    }
    assume(Assumption::JsonStreamUtf16NoBom);
    Ok(Some((root, whole)))
}

/// A string as BC holds it: a NUL in front of the first character and after each one.
fn with_nuls(raw: &[u8]) -> String {
    let mut s = String::from('\0');
    for b in raw {
        s.push(char::from(*b));
        s.push('\0');
    }
    s
}

struct Reader<'a> {
    s: &'a [u8],
    i: usize,
    depth: usize,
}

impl Reader<'_> {
    fn ws(&mut self) {
        while matches!(self.s.get(self.i), Some(b' ' | b'\n' | b'\r' | b'\t')) {
            self.i += 1;
        }
    }

    fn eat(&mut self, c: u8) -> bool {
        self.ws();
        let found = self.s.get(self.i) == Some(&c);
        self.i += usize::from(found);
        found
    }

    fn unmeasured<T>() -> PResult<T> {
        Err(ParseError::Unsupported(STREAM_NUL))
    }

    fn value(&mut self) -> PResult<Handle> {
        self.ws();
        self.depth += 1;
        if self.depth > 256 {
            return Self::unmeasured();
        }
        let rest = &self.s[self.i..];
        let h = match rest.first() {
            Some(b'{') => self.object()?,
            Some(b'[') => self.array()?,
            Some(b'"') => {
                let t = self.string()?;
                new_handle(JsonNode::Scalar(Scalar::Val(Value::Text(t.into()))))
            }
            Some(b'0'..=b'9') => self.number()?,
            Some(b'-') => return Err(ParseError::Invalid),
            _ if [&b"true"[..], b"false", b"null"].iter().any(|w| rest.starts_with(w)) => {
                return Err(ParseError::Invalid);
            }
            _ => return Self::unmeasured(),
        };
        self.depth -= 1;
        Ok(h)
    }

    fn number(&mut self) -> PResult<Handle> {
        // A NUL ends a number after its first digit: what follows is ignored at the root and not valid inside a container.
        let digit = self.s[self.i];
        self.i += 1;
        let more = matches!(self.s.get(self.i), Some(b'0'..=b'9' | b'.' | b'e' | b'E'));
        if more && self.depth > 1 {
            return Err(ParseError::Invalid);
        }
        Ok(new_handle(JsonNode::Scalar(Scalar::Val(Value::BigInteger(i64::from(digit - b'0'))))))
    }

    fn string(&mut self) -> PResult<String> {
        self.i += 1;
        let from = self.i;
        loop {
            match self.s.get(self.i) {
                Some(b'"') => break,
                Some(b'\\') => return Err(ParseError::Invalid),
                Some(b' '..=b'~') => self.i += 1,
                _ => return Self::unmeasured(),
            }
        }
        self.i += 1;
        Ok(with_nuls(&self.s[from..self.i - 1]))
    }

    fn object(&mut self) -> PResult<Handle> {
        self.i += 1;
        let mut kids: Vec<(String, Handle)> = Vec::new();
        if !self.eat(b'}') {
            loop {
                self.ws();
                if self.s.get(self.i) != Some(&b'"') {
                    return Self::unmeasured();
                }
                let k = self.string()?;
                if !self.eat(b':') || kids.iter().any(|(e, _)| *e == k) {
                    return Self::unmeasured();
                }
                kids.push((k, self.value()?));
                if self.eat(b',') {
                    continue;
                }
                if self.eat(b'}') {
                    break;
                }
                return Self::unmeasured();
            }
        }
        let h = new_handle(JsonNode::Object(kids));
        adopt_children(&h);
        Ok(h)
    }

    fn array(&mut self) -> PResult<Handle> {
        self.i += 1;
        let mut kids = Vec::new();
        if !self.eat(b']') {
            loop {
                kids.push(self.value()?);
                if self.eat(b',') {
                    continue;
                }
                if self.eat(b']') {
                    break;
                }
                return Self::unmeasured();
            }
        }
        let h = new_handle(JsonNode::Array(kids));
        adopt_children(&h);
        Ok(h)
    }
}

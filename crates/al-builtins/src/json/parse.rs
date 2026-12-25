//! Reading JSON text: the parser behind `ReadFrom(Text)`, `ReadFrom(InStream)`, `Evaluate` and the runtime's own reads.
//!
//! What a reader takes beyond strict JSON (comments, trailing commas, unquoted keys, raw control characters) is measured per
//! reader and per type (`Reader`, `ReadInto`); every other shape refuses. Entry points: `parse`, `parse_read_from`, `parse_at`.

use super::read_string::{RAW_CONTROL, StringAt};
use super::tolerant::Tolerated;
use super::{Handle, JsonNode, Scalar, adopt_children, error, new_handle, with_node};
use crate::assumptions::{Assumption, assume};
use crate::native::{Signal, unsupported};
use crate::value::Value;
use rust_decimal::Decimal;

pub(super) struct Parser<'a> {
    pub(super) s: &'a [u8],
    pub(super) i: usize,
    pub(super) depth: usize,
    /// Set when the text holds a `//` comment: whether the reader takes it is not pinned.
    pub(super) line_comment: bool,
    /// Set when a form feed stands where the reader has not been measured to take it as a blank.
    pub(super) form_feed: bool,
    /// The open arrays that are no member value (the root, an element of another array): what a string deeper in the text
    /// may hold was measured without them (`keeps_raw_control`).
    pub(super) arrays_outside_members: usize,
    /// The zero bytes a stream's strings kept where a clean corpus case pins them (`keeps_raw_control`).
    pub(super) zeros_pinned: usize,
    /// A stream that holds a zero byte: `blank`, `keeps_raw_control` and `tolerated` read it (`Assumption::JsonStreamZeroByte`).
    pub(super) zero_stream: bool,
    /// Set when the parser took a form that only such a stream allows (`took_zero_form`); `parse_at` reads it.
    pub(super) zero_form: bool,
    /// Set when a string kept a character that was measured only in a text that is one JSON document from end to end.
    pub(super) whole_document_only: bool,
    /// Who reads the text: what a string may hold raw and where a form feed is a blank were measured per reader.
    pub(super) reader: Reader,
    /// The type whose `ReadFrom` reads the text (`None`: no `ReadFrom`); the raw control characters were measured per type.
    pub(super) into: Option<ReadInto>,
}

/// The type whose `ReadFrom` reads a JSON text.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum ReadInto {
    Object,
    Token,
    Array,
    Value,
}

impl ReadInto {
    /// From the `want` of `read_from`: the JsonToken reads any kind (`None`).
    pub(super) fn of(want: Option<&str>) -> Self {
        match want {
            Some("object") => Self::Object,
            Some("array") => Self::Array,
            Some("value") => Self::Value,
            _ => Self::Token,
        }
    }
}

/// Who reads a JSON text. Only `ReadFrom` of JsonObject, JsonToken, JsonArray and JsonValue was measured with raw control
/// characters (`Parser::keeps_raw_control`); every other reader refuses them.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Reader {
    /// `ReadFrom` with a Text argument.
    ReadFromText,
    /// `ReadFrom` with an InStream argument.
    ReadFromStream,
    /// `Evaluate`, the runtime's own reads.
    Other,
}

pub(super) type PResult<T> = Result<T, ParseError>;

#[derive(Debug)]
pub(super) enum ParseError {
    /// Not valid JSON: ReadFrom reports failure.
    Invalid,
    /// Valid JSON the model does not represent (duplicate keys, huge nesting).
    Unsupported(&'static str),
}

impl Parser<'_> {
    /// Whether `b` separates tokens. A zero byte does so in a stream only (`parse_at`): it ends a number and breaks a
    /// word, a sign or an escape it stands inside, because none of those readers takes it.
    fn blank(&self, b: u8) -> bool {
        matches!(b, b' ' | b'\t' | b'\n' | b'\r') || b == 0 && self.zero_stream
    }
    /// Notes a form that is read here only because the stream holds a zero byte: `tolerated` grants a shape to such a
    /// stream apart from what it grants a Text, and `keeps_raw_control` has its own arm for one.
    pub(super) fn took_zero_form(&mut self) {
        self.zero_form |= self.zero_stream;
    }
    /// Blanks and `/* */` comments (corpus:"LT JsT ReadFrom"/ObjectReadFromErrors `comment`).
    pub(super) fn ws(&mut self) {
        loop {
            while self.i < self.s.len() && self.blank(self.s[self.i]) {
                self.i += 1;
            }
            // A form feed is measured right after the colon of a member only (`colon_form_feed`); anywhere else it is not.
            if self.s.get(self.i) == Some(&0x0c) {
                self.form_feed = true;
            }
            if self.s[self.i..].starts_with(b"/*") {
                match self.s[self.i + 2..].windows(2).position(|w| w == b"*/") {
                    Some(end) => {
                        self.i += 2 + end + 2;
                        continue;
                    }
                    None => return,
                }
            }
            if self.s[self.i..].starts_with(b"//") {
                self.line_comment = true;
            }
            return;
        }
    }
    /// A form feed right after the colon of a member is a blank in `ReadFrom(Text)` (json/JsonReadFrom.al:553 `tok_12_between`:
    /// `{"a":<12>"v"}` reads; character 1 there is not JSON: :552). Elsewhere, and for other readers, it is not measured.
    pub(super) fn colon_form_feed(&mut self) {
        if self.reader == Reader::ReadFromText && self.s.get(self.i) == Some(&0x0c) {
            self.i += 1;
        }
    }
    pub(super) fn eat(&mut self, c: u8) -> bool {
        if self.s.get(self.i) == Some(&c) {
            self.i += 1;
            true
        } else {
            false
        }
    }
    pub(super) fn lit(&mut self, word: &str) -> bool {
        if self.s[self.i..].starts_with(word.as_bytes()) {
            self.i += word.len();
            true
        } else {
            false
        }
    }

    /// A value standing at `at`: the root, a member value or an array element (never `StringAt::Key`).
    pub(super) fn value(&mut self, at: StringAt) -> PResult<Handle> {
        self.ws();
        self.depth += 1;
        if self.depth > 256 {
            return Err(ParseError::Unsupported("JSON nested deeper than 256 levels"));
        }
        let h = match self.s.get(self.i) {
            Some(b'{') => self.object()?,
            Some(b'[') => {
                let outside = usize::from(at != StringAt::Member);
                self.arrays_outside_members += outside;
                let h = self.array()?;
                self.arrays_outside_members -= outside;
                h
            }
            Some(b'"' | b'\'') => {
                let t = self.string(at)?;
                new_handle(JsonNode::Scalar(Scalar::Val(Value::Text(t.into()))))
            }
            Some(b't') if self.lit("true") => new_handle(JsonNode::Scalar(Scalar::Val(Value::Boolean(true)))),
            Some(b'f') if self.lit("false") => new_handle(JsonNode::Scalar(Scalar::Val(Value::Boolean(false)))),
            Some(b'n') if self.lit("null") => new_handle(JsonNode::Scalar(Scalar::Null)),
            // BC reads `new Date(1)` from such a stream as a constructor, a kind this runtime has no value for.
            Some(b'n') if self.zero_stream && self.lit("new ") => {
                return Err(ParseError::Unsupported(
                    "a JSON constructor (`new Date(..)`) in a stream",
                ));
            }
            // `Infinity` and `-Infinity` where `tolerant.rs` measured them; elsewhere `-Infinity` is no number and
            // `Infinity` is refused, as before.
            Some(b'-')
                if self.s[self.i + 1..].starts_with(b"Infinity")
                    && self.tolerated(Tolerated::InfinityWord, Some(at)) =>
            {
                self.took_zero_form();
                self.i += 1 + "Infinity".len();
                new_handle(JsonNode::Scalar(Scalar::Infinite { negative: true }))
            }
            Some(b'-' | b'0'..=b'9') => self.number(at)?,
            Some(b'.') if self.tolerated(Tolerated::LeadingDot, Some(at)) => self.number(at)?,
            Some(b'u') if self.tolerated(Tolerated::UndefinedWord, Some(at)) && self.lit("undefined") => {
                self.took_zero_form();
                new_handle(JsonNode::Scalar(Scalar::Undefined))
            }
            // `NaN` reads as the text "NaN" (ReadFrom_Invalid `nan`).
            Some(b'N') if self.lit("NaN") => new_handle(JsonNode::Scalar(Scalar::Val(Value::Text("NaN".into())))),
            Some(b'I') if self.s[self.i..].starts_with(b"Infinity") => {
                if !self.tolerated(Tolerated::InfinityWord, Some(at)) {
                    return Err(ParseError::Unsupported("JSON Infinity (not pinned)"));
                }
                self.took_zero_form();
                self.i += "Infinity".len();
                new_handle(JsonNode::Scalar(Scalar::Infinite { negative: false }))
            }
            // A root that starts with a comma is `undefined`; the rest is text after it.
            Some(b',')
                if at == StringAt::Root && self.zero_stream && self.tolerated(Tolerated::EmptyElement, Some(at)) =>
            {
                self.took_zero_form();
                new_handle(JsonNode::Scalar(Scalar::Undefined))
            }
            _ => return Err(ParseError::Invalid),
        };
        self.depth -= 1;
        Ok(h)
    }

    pub(super) fn object(&mut self) -> PResult<Handle> {
        self.i += 1;
        let mut kids: Vec<(String, Handle)> = Vec::new();
        self.ws_at(Tolerated::CommentBeforeFirstKey);
        if !self.eat(b'}') {
            loop {
                self.ws();
                // A closing brace after a comma ends the object (`{"a":1,}`: corpus:"LT JsT ReadFrom"/ObjectReadFromErrors `trailing_comma`).
                if !kids.is_empty() && self.eat(b'}') {
                    break;
                }
                let k = match self.s.get(self.i) {
                    Some(b'"' | b'\'') => self.string(StringAt::Key)?,
                    // An unquoted key (`{a:1}`: `unquoted_key`); only plain names are taken.
                    Some(c) if c.is_ascii_alphabetic() || *c == b'_' => {
                        let from = self.i;
                        while self
                            .s
                            .get(self.i)
                            .is_some_and(|c| c.is_ascii_alphanumeric() || *c == b'_')
                        {
                            self.i += 1;
                        }
                        String::from_utf8_lossy(&self.s[from..self.i]).into_owned()
                    }
                    _ => return Err(ParseError::Invalid),
                };
                self.ws();
                if !self.eat(b':') {
                    return Err(ParseError::Invalid);
                }
                self.colon_form_feed();
                let v = self.value(StringAt::Member)?;
                if kids.iter().any(|(e, _)| *e == k) {
                    match kids.last_mut() {
                        Some((last, old)) if *last == k && self.tolerated(Tolerated::RepeatedLastKey, None) => *old = v,
                        _ => return Err(ParseError::Unsupported("duplicate keys in a JSON object")),
                    }
                } else {
                    kids.push((k, v));
                }
                self.ws_at(Tolerated::CommentAfterMember);
                if self.eat(b',') {
                    continue;
                }
                if self.eat(b'}') {
                    break;
                }
                return Err(ParseError::Invalid);
            }
        }
        let h = new_handle(JsonNode::Object(kids));
        adopt_children(&h);
        Ok(h)
    }

    pub(super) fn array(&mut self) -> PResult<Handle> {
        self.i += 1;
        let mut kids = Vec::new();
        self.ws();
        if !self.eat(b']') {
            loop {
                if self.s.get(self.i) == Some(&b',') && self.tolerated(Tolerated::EmptyElement, None) {
                    self.took_zero_form();
                    kids.push(new_handle(JsonNode::Scalar(Scalar::Undefined)));
                } else {
                    kids.push(self.value(StringAt::Element)?);
                }
                self.ws();
                if self.eat(b',') {
                    // `[1,]` is `[1]` (json/JsonReadFrom.al:ArrayReadFromErrors `trailing_comma`).
                    self.ws_at(Tolerated::CommentAfterComma);
                    if self.eat(b']') {
                        break;
                    }
                    if self.s.get(self.i) == Some(&b',') && !self.tolerated(Tolerated::EmptyElement, None) {
                        return Err(ParseError::Unsupported("an empty element in a JSON array (not pinned)"));
                    }
                    continue;
                }
                if self.eat(b']') {
                    break;
                }
                return Err(ParseError::Invalid);
            }
        }
        let h = new_handle(JsonNode::Array(kids));
        adopt_children(&h);
        Ok(h)
    }

    pub(super) fn number(&mut self, at: StringAt) -> PResult<Handle> {
        let start = self.i;
        self.eat(b'-');
        let int_start = self.i;
        while self.s.get(self.i).is_some_and(u8::is_ascii_digit) {
            self.i += 1;
        }
        let int_len = self.i - int_start;
        // `.5` stands only where `value` checked `Tolerated::LeadingDot`; a stream with a zero byte takes `-.5` too.
        let signed_dot = self.zero_stream && self.tolerated(Tolerated::LeadingDot, Some(at));
        if int_len == 0 && !((start == int_start || signed_dot) && self.s.get(self.i) == Some(&b'.')) {
            return Err(ParseError::Invalid);
        }
        if int_len == 0 {
            self.took_zero_form();
        }
        if start == int_start
            && int_len == 1
            && self.s[int_start] == b'0'
            && self.s.get(self.i) == Some(&b'x')
            && self.tolerated(Tolerated::HexNumber, Some(at))
        {
            let from = self.i + 1;
            let n = self.s[from..].iter().take_while(|b| b.is_ascii_hexdigit()).count();
            let digits = std::str::from_utf8(&self.s[from..from + n]).map_err(|_| ParseError::Invalid)?;
            let v = i64::from_str_radix(digits, 16)
                .map_err(|_| ParseError::Unsupported("a hexadecimal JSON number beyond a BigInteger (not pinned)"))?;
            self.i = from + n;
            self.took_zero_form();
            return Ok(new_handle(JsonNode::Scalar(Scalar::Val(Value::BigInteger(v)))));
        }
        // From a stream with a zero byte, `-0x10` is no number (corpus PR 2680, `JsonReadFromZeroByteShapes.al`).
        if self.zero_stream
            && start != int_start
            && &self.s[int_start..self.i] == b"0"
            && self.s.get(self.i) == Some(&b'x')
        {
            return Err(ParseError::Invalid);
        }
        // `007` reads as 7 (corpus:"LT P88 Value ReadFrom"/ReadFrom_Invalid `leading_zero`). In front of a fraction or an
        // exponent, a leading zero is read where `tolerant.rs` measured it; elsewhere it is refused.
        if int_len > 1 && self.s[int_start] == b'0' && matches!(self.s.get(self.i), Some(b'.' | b'e' | b'E')) {
            let negative = start != int_start;
            let fraction_only = self.s.get(self.i) == Some(&b'.') && {
                let after = self.s[self.i + 1..]
                    .iter()
                    .position(|b| !b.is_ascii_digit())
                    .map_or(self.s.len(), |n| self.i + 1 + n);
                after > self.i + 1 && !matches!(self.s.get(after), Some(b'e' | b'E'))
            };
            let small_e = self.s.get(self.i) == Some(&b'e');
            if negative && fraction_only && self.tolerated(Tolerated::NegativeLeadingZeroFraction, Some(at)) {
                // `-01.5` is read as -1.5 below.
            } else if !negative
                && (fraction_only || small_e)
                && self.tolerated(Tolerated::PositiveLeadingZeroFraction, Some(at))
            {
                return Err(ParseError::Invalid);
            } else {
                return Err(ParseError::Unsupported(
                    "a JSON number with leading zeros and a fraction or exponent (not pinned)",
                ));
            }
        }
        let mut is_int = true;
        if self.eat(b'.') {
            is_int = false;
            let f = self.i;
            while self.s.get(self.i).is_some_and(u8::is_ascii_digit) {
                self.i += 1;
            }
            let trailing_dot = self.i == f
                && int_len > 0
                && !matches!(self.s.get(self.i), Some(b'e' | b'E'))
                && self.tolerated(Tolerated::TrailingDot, Some(at));
            if self.i == f && !trailing_dot {
                return Err(ParseError::Invalid);
            }
            if trailing_dot {
                self.took_zero_form();
            }
        }
        if int_len == 0 && self.i == int_start + 1 {
            // A lone `.` is no number.
            return Err(ParseError::Invalid);
        }
        if matches!(self.s.get(self.i), Some(b'e' | b'E')) {
            is_int = false;
            self.i += 1;
            if matches!(self.s.get(self.i), Some(b'+' | b'-')) {
                self.i += 1;
            }
            let f = self.i;
            while self.s.get(self.i).is_some_and(u8::is_ascii_digit) {
                self.i += 1;
            }
            if self.i == f {
                return Err(ParseError::Invalid);
            }
        }
        let text = std::str::from_utf8(&self.s[start..self.i]).map_err(|_| ParseError::Invalid)?;
        let scalar = if is_int {
            match text.parse::<i64>() {
                Ok(n) => Scalar::Val(Value::BigInteger(n)),
                // An integer beyond a BigInteger keeps its digits when written back (corpus:"Probe Json Contracts":
                // JsonObject_ReadFrom_NumbersKeepTheirWrittenForm, 12345678901234567890; ExponentNumbers_ReadAndWrite, `f`),
                // while a Decimal set from AL is cut at 18 significant digits (WriteTo_NumberForms). A read as a Decimal
                // parses the digits.
                Err(_) => Scalar::Raw(text.to_string()),
            }
        } else {
            // A number with a fraction or an exponent is read as a double and written back the
            // way .NET writes a double: `1.0`, `100.0` for `1e2`, `0.1`
            // (corpus:"Probe Json Contracts"/JsonObject_ReadFrom_NumbersKeepTheirWrittenForm).
            let f: f64 = text.parse().map_err(|_| ParseError::Invalid)?;
            if f == f64::INFINITY && self.tolerated(Tolerated::NumberBeyondDouble, Some(at)) {
                return Ok(new_handle(JsonNode::Scalar(Scalar::Infinite { negative: false })));
            }
            if !f.is_finite() {
                return Err(ParseError::Unsupported("a JSON number outside the double range"));
            }
            // .NET writes a double in the exponent form `1E-05`, `1.5E+300` when its decimal exponent is below -4
            // or above 16, else in fixed notation with at least one decimal place; `-0.0` keeps its sign
            // (corpus:"PA Json Contracts"/ExponentNumbers_ReadAndWrite).
            let exp10 = if f == 0.0 { 0 } else { f.abs().log10().floor() as i32 };
            if f.is_sign_negative() && f == 0.0 {
                return Ok(new_handle(JsonNode::Scalar(Scalar::Raw("-0.0".into()))));
            }
            if f != 0.0 && !(-4..=16).contains(&exp10) {
                let sci = format!("{f:e}");
                let (mant, ex) = sci.split_once('e').expect("exponent form");
                let ex: i32 = ex.parse().expect("exponent");
                let written = format!("{mant}E{}{:02}", if ex < 0 { '-' } else { '+' }, ex.abs());
                return Ok(new_handle(JsonNode::Scalar(Scalar::Raw(written))));
            }
            let mut written = format!("{f}");
            if !written.contains('.') {
                written.push_str(".0");
            }
            let written = written
                .parse::<Decimal>()
                .map_err(|_| ParseError::Unsupported("number outside the Decimal range"))?;
            Scalar::Double(written)
        };
        Ok(new_handle(JsonNode::Scalar(scalar)))
    }
}

/// `text` as a reader other than `ReadFrom(Text)` reads it; `Ok(None)`: not valid JSON.
pub(super) fn parse(text: &str) -> Result<Option<Handle>, Signal> {
    parse_by(text, Reader::Other, None)
}

/// `text` as `ReadFrom(Text)` of the type `want` names (`read_from`) reads it; `Ok(None)`: not valid JSON.
pub(super) fn parse_read_from(text: &str, want: Option<&str>) -> Result<Option<Handle>, Signal> {
    parse_by(text, Reader::ReadFromText, Some(ReadInto::of(want)))
}

pub(super) fn parse_by(text: &str, reader: Reader, into: Option<ReadInto>) -> Result<Option<Handle>, Signal> {
    Ok(parse_at(text, reader, into)?.map(|(h, _)| h))
}

/// `parse_by`, with whether only blanks follow the first value (`true`) or more text (ignored by `parse_by`).
pub(super) fn parse_at(text: &str, reader: Reader, into: Option<ReadInto>) -> Result<Option<(Handle, bool)>, Signal> {
    let mut p = Parser {
        s: text.as_bytes(),
        i: 0,
        depth: 0,
        line_comment: false,
        form_feed: false,
        arrays_outside_members: 0,
        zeros_pinned: 0,
        zero_form: false,
        whole_document_only: false,
        zero_stream: reader == Reader::ReadFromStream && text.contains('\0'),
        reader,
        into,
    };
    const FORM_FEED: &str =
        "a form feed in JSON text other than right after the colon of a member in ReadFrom(Text) (not pinned)";
    let root = p.value(StringAt::Root);
    // Zero bytes in a stream (`OutStream.Write(Text)` writes one; UTF-16 bytes read as UTF-8 hold one per character):
    // Only one in a pinned string of a whole document is pinned, and only where nothing else was read because of it
    // (`zero_form`).
    let zeros = match reader {
        Reader::ReadFromStream => text.bytes().filter(|b| *b == 0).count(),
        Reader::ReadFromText | Reader::Other => 0,
    };
    match root {
        Ok(h) => {
            // A form feed after the value is text after it, which is ignored like any other (below).
            let form_feed = p.form_feed;
            p.ws_at(Tolerated::CommentAfterRoot);
            if p.line_comment {
                return unsupported("a // comment in JSON text (not pinned)");
            }
            if form_feed {
                return unsupported(FORM_FEED);
            }
            // Text after the first value is ignored (corpus:"PA Json Contracts"/ReadFrom_Invalid_Statement,
            // `trailing_garbage`: `{"a":1} trailing` raises nothing).
            let whole = p.i == p.s.len();
            if p.whole_document_only && !whole {
                return unsupported(RAW_CONTROL);
            }
            if zeros > 0 && (zeros != p.zeros_pinned || !whole || p.zero_form) {
                assume(Assumption::JsonStreamZeroByte);
            }
            Ok(Some((h, whole)))
        }
        Err(ParseError::Invalid) if p.line_comment => unsupported("a // comment in JSON text (not pinned)"),
        Err(ParseError::Invalid) if p.form_feed => unsupported(FORM_FEED),
        Err(ParseError::Invalid) if p.whole_document_only => unsupported(RAW_CONTROL),
        Err(ParseError::Invalid) => {
            if zeros > 0 {
                assume(Assumption::JsonStreamZeroByte);
            }
            Ok(None)
        }
        Err(ParseError::Unsupported(what)) => unsupported(what),
    }
}

/// A JsonObject value holding `text`, or `None` when the text is not a JSON object.
pub fn object_from_text(text: &str) -> Result<Option<Value>, Signal> {
    match read_object(text)? {
        ObjectRead::Object(v) => Ok(Some(v)),
        ObjectRead::OtherKind | ObjectRead::NotJson => Ok(None),
    }
}

/// What a text read as a JSON object holds.
pub(crate) enum ObjectRead {
    /// A JSON object, as a `JsonObject` value.
    Object(Value),
    /// Valid JSON of another kind (an array or a value).
    OtherKind,
    /// No JSON at all.
    NotJson,
}

pub(crate) fn read_object(text: &str) -> Result<ObjectRead, Signal> {
    let Some(h) = parse(text)? else {
        return Ok(ObjectRead::NotJson);
    };
    if with_node(&h, |n| matches!(n, JsonNode::Object(_))) {
        Ok(ObjectRead::Object(Value::Library("JsonObject".into(), h)))
    } else {
        Ok(ObjectRead::OtherKind)
    }
}

/// The error the statement form of `ReadFrom` raises for a text that is no JSON at all
/// (corpus:"Probe Json Contracts"/JsonObject_ReadFrom_InvalidJson_ReturnsFalse_AndStatementFormThrows).
pub(crate) fn invalid_json() -> Signal {
    error("The data does not represent a valid JSON token.", "InvalidJsonData")
}

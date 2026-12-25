//! The shapes outside strict JSON that `ReadFrom` takes: a `//` line comment, an empty array element, a repeated key, white
//! space and zero bytes between the tokens, a key without quotes, and the numbers and words JSON does not have.
//!
//! `Parser::pinned` holds the places the pinned corpus measures, by the reading type (`ReadInto`), the place (`StringAt`) and
//! the depth (1: inside the root object or array, 2: a value of the root container, 0: after the root). Everywhere else the
//! shapes of `Parser::measured` read alike for every type, from a Text and from an InStream, through the assumption
//! `json-read-from-alike`. `//` comments read only at the pinned places. The readers other than `ReadFrom` take none of this.
//! A stream that holds a zero byte takes only the shapes of `takes_from_zero_stream`, whatever the other two rules hold.
//! Entry points: `Tolerated`, `Parser::tolerated`, `Parser::ws_at`, `Parser::unquoted_key`, `Parser::number_of_other_base`.

use super::parse::{LEADING_ZERO, PResult, ParseError};
use super::read_string::StringAt;
use super::{Parser, ReadInto, Reader};
use crate::assumptions::{Assumption, assume};

/// A shape outside strict JSON.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Tolerated {
    /// A `//` comment right after the `{` of the object.
    CommentBeforeFirstKey,
    /// A `//` comment right after a member value.
    CommentAfterMember,
    /// A `//` comment right after the comma between two elements.
    CommentAfterComma,
    /// A `//` comment after the root value.
    CommentAfterRoot,
    /// A comma where an array element should stand: the element is undefined.
    EmptyElement,
    /// A key the object already holds as its last member: the later value replaces it.
    RepeatedLastKey,
    /// A key the object already holds as an earlier member: the later value stands in the first place.
    RepeatedEarlierKey,
    /// The word `Infinity` or `-Infinity` as a value.
    InfinityWord,
    /// A number with an exponent beyond a double (`1e400`): positive infinity.
    NumberBeyondDouble,
    /// The same with a sign (`-1e400`): negative infinity.
    NegativeNumberBeyondDouble,
    /// A negative number whose whole part has a leading zero, with a fraction and no exponent (`-01.5`).
    NegativeLeadingZeroFraction,
    /// The same with an exponent (`-01e2`, `-01.5e1`).
    NegativeLeadingZeroExponent,
    /// A positive number whose whole part has a leading zero, followed by a fraction or an exponent (`01.5`, `01e2`): not JSON.
    PositiveLeadingZeroFraction,
    /// The same with a point and no digit behind it, or a fraction and an exponent (`01.`).
    PositiveLeadingZeroPoint,
    /// A whole number with a leading zero that octal reads as another number, or not at all (`010` is 8, `08` is not JSON).
    OctalNumber,
    /// A number that starts with its decimal point (`.5`).
    LeadingDot,
    /// The same with a sign (`-.5`).
    NegativeLeadingDot,
    /// A number that ends with its decimal point (`5.`).
    TrailingDot,
    /// A decimal point right before the exponent (`5.e1`).
    TrailingDotExponent,
    /// A hexadecimal whole number (`0x10`).
    HexNumber,
    /// A hexadecimal number with a capital `X`, without a digit, or beyond a positive BigInteger.
    HexNumberOther,
    /// The word `undefined`.
    UndefinedWord,
    /// A white space character other than blank, tab and line end, or a zero byte of a Text, between two tokens.
    OtherWhiteSpace,
    /// A key without quotes that starts with a digit or holds a `$`.
    UnquotedKeyOther,
}

impl Parser<'_> {
    /// Whether `ReadFrom` takes `shape` at the place the parser stands, standing `at` (for a value). Ask only when the shape is
    /// there: a shape that no pinned test measures at this place marks the run, and so does one a zero byte stream takes.
    pub(super) fn tolerated(&mut self, shape: Tolerated, at: Option<StringAt>) -> bool {
        if self.zero_stream {
            let taken = takes_from_zero_stream(shape, at);
            self.zero_form |= taken;
            return taken;
        }
        self.pinned(shape, at) || self.measured(shape, at)
    }

    /// Whether corpus:"LT AY Json ReadFrom Tolerant" (ReadFrom_RepeatedKey_* to ReadFrom_NoObject_*, corpus PR 2797, not in the pin)
    /// measures `shape`: all types read it alike, from a Text and from an InStream, at every place but the comments.
    fn measured(&mut self, shape: Tolerated, at: Option<StringAt>) -> bool {
        use Tolerated::*;
        if !self.reads_alike()
            || matches!(
                shape,
                CommentBeforeFirstKey | CommentAfterMember | CommentAfterComma | CommentAfterRoot
            )
        {
            return false;
        }
        assume(Assumption::JsonReadFromAlike);
        // A value that is the whole text was measured without more text behind it.
        self.root_shape |= at == Some(StringAt::Root);
        true
    }

    /// Whether the texts of `measured` cover this read: `ReadFrom`, but not from a stream that holds a zero byte.
    fn reads_alike(&self) -> bool {
        self.reader != Reader::Other && !self.zero_stream
    }

    /// Whether the pinned corpus measures `shape` at the place the parser stands, at the current depth.
    /// corpus:"LT JsT ReadFrom" (ObjectDuplicateAndOrder `dup_keys` corpus:"LT JsT ReadFrom"/ObjectDuplicateAndOrder#'dup_keys', corpus:"LT JsT ReadFrom"/ObjectDuplicateAndOrder, NumberTextsRoundtrip `infinity` corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip#'infinity' and
    /// `too_big_exp` corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip#'too_big_exp', ArrayReadFrom `leading_comma` and `double_comma` corpus:"LT JsT ReadFrom"/ArrayReadFrom) and
    /// corpus:"LT AY Json ReadFrom Tolerant" (ReadFrom_LineComments_1/_2 corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_LineComments_1, ReadFrom_EmptyElementsAndSpecialNumbers_1/_2
    /// corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_1, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_2, ReadFrom_LeadingZerosWithFraction_1/_2 corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_LeadingZerosWithFraction_1, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_LeadingZerosWithFraction_2); corpus:"LT JsT ReadFrom" NumberTextsRoundtrip `dot_start`,
    /// `dot_end`, `hex` (corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip) and TokenReadFromScalars `undefined` (corpus:"LT JsT ReadFrom"/TokenReadFromScalars#'undefined').
    fn pinned(&self, shape: Tolerated, at: Option<StringAt>) -> bool {
        use ReadInto::{Array, Object, Token};
        use StringAt::{Element, Member, Root};
        use Tolerated::*;
        self.reader == Reader::ReadFromText
            && matches!(
                (shape, self.into, at, self.depth),
                // `{"a":1 // c<LF>}`, `{// c<LF>"a":1}`, `{"a":1} // c`, `{"a":1 // c }` (not JSON: the comment runs to the end).
                (CommentBeforeFirstKey | CommentAfterMember, Some(Object), None, 1)
                    | (CommentAfterRoot, Some(Object), None, 0)
                    // `[1, // c<LF>2]`.
                    | (CommentAfterComma, Some(Array), None, 1)
                    // `[,1]`, `[1,,2]`; `{"a":[1,,2]}`, `{"a":[,]}`.
                    | (EmptyElement, Some(Array), None, 1)
                    | (EmptyElement, Some(Object), None, 2)
                    // `{"a":1,"a":2}` reads as `{"a":2}`.
                    | (RepeatedLastKey, Some(Object), None, 1)
                    // `[Infinity]`, `[-Infinity]`, `{"a":Infinity}`, `{"a":-Infinity}`.
                    | (InfinityWord, Some(Array), Some(Element), 2)
                    | (InfinityWord, Some(Object), Some(Member), 2)
                    // `[1e400]`.
                    | (NumberBeyondDouble, Some(Array), Some(Element), 2)
                    // `[-01.5]` reads as -1.5.
                    | (NegativeLeadingZeroFraction, Some(Array), Some(Element), 2)
                    // `[01.5]`, `[00.5]`, `[01e2]`, `{"a":01.50}` are not JSON.
                    | (PositiveLeadingZeroFraction, Some(Array), Some(Element), 2)
                    | (PositiveLeadingZeroFraction, Some(Object), Some(Member), 2)
                    // `[.5]` is `[0.5]`, `[5.]` is `[5.0]`, `[0x10]` is `[16]`.
                    | (LeadingDot | TrailingDot | HexNumber, Some(Array), Some(Element), 2)
                    // JsonToken.ReadFrom('undefined') writes `undefined`.
                    | (UndefinedWord, Some(Token), Some(Root), 1)
            )
    }

    /// Blanks, then one `//` comment where `place` measured it: the comment runs to a line feed (taken with it) or to the
    /// end of the text. A comment anywhere else, a second one, or one that a carriage return ends keeps `line_comment`
    /// set, so the read refuses.
    pub(super) fn ws_at(&mut self, place: Tolerated) {
        let before = self.line_comment;
        self.ws();
        if !self.s[self.i..].starts_with(b"//") || !self.tolerated(place, None) {
            return;
        }
        let rest = &self.s[self.i..];
        match rest.iter().position(|&b| b == b'\n' || b == b'\r') {
            Some(n) if rest[n] == b'\n' => self.i += n + 1,
            None => self.i = self.s.len(),
            Some(_) => return,
        }
        self.line_comment = before;
        // A second comment right after the first was not measured: `ws` sets `line_comment` again.
        self.ws();
    }

    /// Takes one white space character that is no blank, tab or line end, or a zero byte of a Text. A zero byte of an
    /// InStream is `Parser::blank`'s.
    pub(super) fn skip_other_white_space(&mut self) -> bool {
        let Some(c) = self.next_char() else {
            return false;
        };
        let blank = c.is_whitespace() || (c == '\0' && self.reader == Reader::ReadFromText);
        if !blank || !self.tolerated(Tolerated::OtherWhiteSpace, None) {
            return false;
        }
        self.i += c.len_utf8();
        true
    }

    /// The character the parser stands on; `None` at the end of the text.
    fn next_char(&self) -> Option<char> {
        let rest = &self.s[self.i..];
        let len = match rest.first()? {
            0..=0x7f => 1,
            0xc0..=0xdf => 2,
            0xe0..=0xef => 3,
            _ => 4,
        };
        std::str::from_utf8(rest.get(..len)?).ok()?.chars().next()
    }

    /// A key without quotes (`{a:1}`: corpus:"LT JsT ReadFrom"/ObjectReadFromErrors `unquoted_key`): ASCII letters, digits, `_` and `$`. BC also
    /// takes the letters and digits of other scripts; which characters .NET counts as those is not settled here, so they refuse.
    pub(super) fn unquoted_key(&mut self) -> PResult<String> {
        let from = self.i;
        while let Some(c) = self.next_char() {
            let other = c == '$' || (self.i == from && c.is_ascii_digit());
            if other && !self.tolerated(Tolerated::UnquotedKeyOther, None) {
                break;
            }
            // `{a²:1}` and the other digits of Latin-1 are no digits to BC (`q-superscript`).
            let letter_or_digit = c.is_alphabetic() || (c.is_numeric() && c > '\u{ff}');
            if !c.is_ascii() && letter_or_digit && self.reads_alike() {
                return Err(ParseError::Unsupported(
                    "a JSON key without quotes that holds other letters or digits than ASCII (not pinned)",
                ));
            }
            if !other && !c.is_ascii_alphanumeric() && c != '_' {
                break;
            }
            self.i += c.len_utf8();
        }
        if self.i == from {
            return Err(ParseError::Invalid);
        }
        Ok(String::from_utf8_lossy(&self.s[from..self.i]).into_owned())
    }

    /// The value of a number without a sign that starts with a zero and is hexadecimal (`0x10`) or octal (`010`); `None` when it is a
    /// plain decimal number. The parser stands behind its first `int_len` digits, which start at `int_start`.
    pub(super) fn number_of_other_base(
        &mut self,
        int_start: usize,
        int_len: usize,
        at: StringAt,
    ) -> PResult<Option<i64>> {
        let next = self.s.get(self.i).copied();
        if int_len == 1 {
            return match next {
                Some(b'x' | b'X') => self.hex_number(at),
                _ => Ok(None),
            };
        }
        if matches!(next, Some(b'.' | b'e' | b'E')) {
            let shape = if next == Some(b'e') || self.fraction_only() {
                Tolerated::PositiveLeadingZeroFraction
            } else {
                Tolerated::PositiveLeadingZeroPoint
            };
            return Err(if self.tolerated(shape, Some(at)) {
                ParseError::Invalid
            } else {
                ParseError::Unsupported(LEADING_ZERO)
            });
        }
        // `007` reads as 7 (corpus:"LT P88 Value ReadFrom"/ReadFrom_Invalid `leading_zero`), which it is in octal too.
        let digits = String::from_utf8_lossy(&self.s[int_start..self.i]).into_owned();
        let octal = i64::from_str_radix(&digits, 8);
        if !self.reads_alike() || octal.as_ref().is_ok_and(|n| digits.parse() == Ok(*n)) {
            return Ok(None);
        }
        self.tolerated(Tolerated::OctalNumber, Some(at));
        match octal {
            Ok(n) => Ok(Some(n)),
            Err(_) if digits.contains(['8', '9']) => Err(ParseError::Invalid),
            Err(_) => Err(ParseError::Unsupported(
                "an octal JSON number beyond a BigInteger (not pinned)",
            )),
        }
    }

    /// The hexadecimal number whose `x` the parser stands on: up to 64 bits, the highest of them the sign.
    fn hex_number(&mut self, at: StringAt) -> PResult<Option<i64>> {
        let from = self.i + 1;
        let n = self.s[from..].iter().take_while(|b| b.is_ascii_hexdigit()).count();
        let digits = String::from_utf8_lossy(&self.s[from..from + n]).into_owned();
        let bits = u64::from_str_radix(&digits, 16);
        let plain = self.s[self.i] == b'x' && matches!(bits, Ok(v) if i64::try_from(v).is_ok());
        let shape = if plain {
            Tolerated::HexNumber
        } else {
            Tolerated::HexNumberOther
        };
        if !self.tolerated(shape, Some(at)) {
            // The cells of a stream with a zero byte hold `0x10` only.
            if self.zero_stream && self.s[self.i] == b'x' {
                return Err(ParseError::Unsupported(
                    "a hexadecimal JSON number beyond a BigInteger (not pinned)",
                ));
            }
            return Ok(None);
        }
        self.i = from + n;
        bits.map(|v| Some(v as i64)).map_err(|_| ParseError::Invalid)
    }

    /// Whether the decimal point the parser stands on starts a fraction with digits and no exponent behind it.
    pub(super) fn fraction_only(&self) -> bool {
        let Some(rest) = self.s[self.i..].strip_prefix(b".") else {
            return false;
        };
        let digits = rest.iter().take_while(|b| b.is_ascii_digit()).count();
        digits > 0 && !matches!(rest.get(digits), Some(b'e' | b'E'))
    }
}

/// The shapes a stream with a zero byte takes, at any depth (`Assumption::JsonStreamZeroByte`): BC reads the texts that
/// `OutStream.Write(Text)` wrote more widely than a Text (corpus PR 2680, `JsonReadFromUtf16NoBom.al`).
fn takes_from_zero_stream(shape: Tolerated, at: Option<StringAt>) -> bool {
    use Tolerated::*;
    match shape {
        // `.5`, `-.5`, `5.`, `0x10`, `-Infinity` and `undefined` as a member, an element and the root.
        LeadingDot | NegativeLeadingDot | TrailingDot | HexNumber | InfinityWord | UndefinedWord => at.is_some(),
        // `[,1]`, `{"a":[,1]}` and a root that starts with a comma (`,1` is `undefined`, which a JsonObject and a
        // JsonArray do not take).
        EmptyElement => true,
        _ => false,
    }
}

//! The shapes outside strict JSON that `ReadFrom(Text)` takes at the places the corpus measured: a `//` line comment, an
//! empty array element, a repeated key, `Infinity` and a number beyond a double, and a negative number with a leading zero.
//!
//! Each shape is one row of `Parser::tolerated`, by the reading type (`ReadInto`), the place (`StringAt`) and the depth
//! (1: inside the root object or array, 2: a value of the root container, 0: after the root). Every other place keeps
//! what the parser did before (it refuses, or reads the text as not JSON). Entry points: `Tolerated`, `Parser::ws_at`.

use super::read_string::StringAt;
use super::{Parser, ReadInto, Reader};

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
    /// The key of the object's first member after other members: the later value stands in the first place.
    RepeatedFirstKey,
    /// The word `Infinity` or `-Infinity` as a value.
    InfinityWord,
    /// A number with an exponent beyond a double (`1e400`): positive infinity.
    NumberBeyondDouble,
    /// A negative number whose whole part has a leading zero, with a fraction and no exponent (`-01.5`).
    NegativeLeadingZeroFraction,
    /// A positive number whose whole part has a leading zero, followed by a fraction or an exponent (`01.5`, `01e2`): not JSON.
    PositiveLeadingZeroFraction,
    /// A number that starts with its decimal point (`.5`).
    LeadingDot,
    /// A number that ends with its decimal point (`5.`).
    TrailingDot,
    /// A hexadecimal whole number (`0x10`).
    HexNumber,
    /// The word `undefined` as the whole text.
    UndefinedWord,
}

impl Parser<'_> {
    /// Whether `shape` was measured at the place the parser stands, standing `at` (for a value) at the current depth.
    /// corpus:"LT JsT ReadFrom" (ObjectDuplicateAndOrder `dup_keys` corpus:"LT JsT ReadFrom"/ObjectDuplicateAndOrder#'dup_keys', corpus:"LT JsT ReadFrom"/ObjectDuplicateAndOrder, NumberTextsRoundtrip `infinity` corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip#'infinity' and
    /// `too_big_exp` corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip#'too_big_exp', ArrayReadFrom `leading_comma` and `double_comma` corpus:"LT JsT ReadFrom"/ArrayReadFrom) and
    /// corpus:"LT AY Json ReadFrom Tolerant" (ReadFrom_LineComments_1/_2 corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_LineComments_1, ReadFrom_EmptyElementsAndSpecialNumbers_1/_2
    /// corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_1, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_EmptyElementsAndSpecialNumbers_2, ReadFrom_LeadingZerosWithFraction_1/_2 corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_LeadingZerosWithFraction_1, corpus:"LT AY Json ReadFrom Tolerant"/ReadFrom_LeadingZerosWithFraction_2); corpus:"LT JsT ReadFrom" NumberTextsRoundtrip `dot_start`,
    /// `dot_end`, `hex` (corpus:"LT JsT ReadFrom"/NumberTextsRoundtrip) and TokenReadFromScalars `undefined` (corpus:"LT JsT ReadFrom"/TokenReadFromScalars#'undefined').
    pub(super) fn tolerated(&self, shape: Tolerated, at: Option<StringAt>) -> bool {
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
                    // `{"a":1,"b":2,"a":3}` reads as `{"a":3,"b":2}` (assumption json-object-repeated-first-key).
                    | (RepeatedFirstKey, Some(Object), None, 1)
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
}

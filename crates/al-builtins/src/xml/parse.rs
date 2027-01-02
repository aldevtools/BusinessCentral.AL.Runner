//! Parsing XML text into a node tree.

use super::declaration::{Check, Fault, SYNTAX, Source};
use super::*;
use crate::xmlport::BreakKind;

// ------------------------------------------------------------ parsing

/// What the message of an undeclared prefix says after the prefix (`is_undeclared_prefix` reads it back).
pub(crate) const UNDECLARED_PREFIX: &str = "is an undeclared prefix.";

#[derive(Debug)]
pub(super) enum ParseError {
    Invalid,
    /// Not well-formed, with the text and position of the .NET exception BC reports
    /// (corpus:"Probe Xml Contracts"/XmlDocument_ReadFrom_Invalid_ReturnsFalse_AndStatementFormThrows).
    Failed {
        message: String,
        line: usize,
        pos: usize,
        /// Whether `XmlDocument.ReadFrom` is known to word its error with this message; an XmlPort
        /// import words its errors with the .NET messages in every case.
        dom: bool,
        /// The error is a character XML does not allow, met in the text itself.
        invalid_char: bool,
    },
    Unsupported(&'static str),
}

/// Whether XML 1.0 does not allow `c` in a document. U+0000 is no Text character (corpus PR 1856, Nul_Is_Not_Held_By_Text).
pub(super) fn is_invalid_xml_char(c: char) -> bool {
    matches!(c, '\u{1}'..='\u{8}' | '\u{B}' | '\u{C}' | '\u{E}'..='\u{1F}' | '\u{FFFE}' | '\u{FFFF}')
}

/// The message of .NET for a character XML does not allow met in the text itself: the character is quoted as it is, its code in
/// hexadecimal (assumed `xml-read-invalid-chars`, corpus PR 1856, XmlReadFromErrors.al:227-:448).
fn raw_invalid_char_message(c: char) -> String {
    format!(
        "'{c}', hexadecimal value 0x{:02X}, is an invalid character.",
        u32::from(c)
    )
}

/// The message of .NET for the character reference `shown` that XML does not allow (corpus:"LT XmT Entities Misc"/Entities_CharRefs).
fn invalid_char_message(shown: u32) -> String {
    let text = if shown == 0 {
        ".".to_string()
    } else if shown < 0x20 || (0xD800..=0xDFFF).contains(&shown) || shown > 0xFFFF || shown >= 0xFFFE {
        format!("\\u{shown:04X}")
    } else {
        char::from_u32(shown).map(String::from).unwrap_or_default()
    };
    format!("'{text}', hexadecimal value 0x{shown:02X}, is an invalid character.")
}

pub(super) struct Parser<'a> {
    s: &'a str,
    i: usize,
    /// The names of the open elements, outermost first.
    open: Vec<String>,
    /// In-scope namespace declarations, innermost last.
    scope: Vec<(String, String)>,
    depth: usize,
    /// Parsing for `XmlDocument.ReadFrom`, whose errors are worded differently from an XmlPort import's.
    dom: bool,
    /// Whether a character XML 1.0 does not allow, met in the text itself, raises: `XmlDocument.ReadFrom` of a text or of a
    /// UTF-8 stream (the forms corpus PR 1856 measured). Otherwise it is read as main read it.
    raw_chars: bool,
    /// The parse is `XmlDocument.ReadFrom`'s, from this source: its declaration is checked (`declaration.rs`).
    source: Option<Source>,
    /// The failure is in the XML declaration.
    declaration_failed: bool,
    /// The failure is one only `declaration.rs` or an early stop of the walk finds (assumed `xml-read-declaration`).
    declaration_assumed: bool,
    /// The walk over a declaration stopped at a fault BC was measured to give there (`read.rs`, UTF-16 streams).
    walk_fault: bool,
    /// Where the root element starts.
    root_at: usize,
    /// What stopped the parse, when it is one of the ways `parse_broken` tells apart.
    stop: Option<BreakKind>,
    /// The outermost open element `stop` left behind, with the content read so far, and how many elements were open.
    partial: Option<(Handle, usize)>,
}

pub(super) type PResult<T> = Result<T, ParseError>;

impl<'a> Parser<'a> {
    fn new(s: &'a str, dom: bool, raw_chars: bool) -> Parser<'a> {
        Parser {
            s,
            i: 0,
            open: Vec::new(),
            scope: Vec::new(),
            depth: 0,
            dom,
            raw_chars: dom && raw_chars,
            source: None,
            declaration_failed: false,
            declaration_assumed: false,
            walk_fault: false,
            root_at: 0,
            stop: None,
            partial: None,
        }
    }
    fn rest(&self) -> &str {
        &self.s[self.i..]
    }
    /// A well-formedness error of `XmlDocument.ReadFrom`, worded as .NET words it, at byte offset `at`
    /// (corpus:"PA Xml Contracts"/ReadFrom_Invalid_Statement).
    fn fail_at<T>(&self, what: &str, at: usize) -> PResult<T> {
        self.failure(what, at, false)
    }
    /// [`Self::fail_at`] for the character `c` XML does not allow, met in the text itself (assumed `xml-read-invalid-chars`).
    fn fail_invalid_char<T>(&self, c: char, at: usize) -> PResult<T> {
        crate::assumptions::assume(crate::assumptions::Assumption::XmlReadInvalidChars);
        self.failure(&raw_invalid_char_message(c), at, true)
    }
    fn failure<T>(&self, what: &str, at: usize, invalid_char: bool) -> PResult<T> {
        let (line, pos) = self.line_pos(at);
        Err(ParseError::Failed {
            message: format!("{what} Line {line}, position {pos}."),
            line,
            pos,
            dom: true,
            invalid_char,
        })
    }
    /// Line and position (both 1-based, in UTF-16 units) of byte offset `at`.
    fn line_pos(&self, at: usize) -> (usize, usize) {
        let mut before = std::borrow::Cow::Borrowed(&self.s[..at]);
        if self.source.is_some() && self.declaration_failed {
            before = super::declaration::as_lines(&before).into();
        }
        let line = before.matches('\n').count() + 1;
        let start = before.rfind('\n').map_or(0, |n| n + 1);
        let pos = before[start..].encode_utf16().count() + 1;
        (line, pos)
    }
    /// A character XML 1.0 does not allow in the body of a comment, CDATA or processing instruction that starts at byte offset
    /// `base` raises as one in text does, at its own place (assumed `xml-read-invalid-chars`, corpus PR 1856,
    /// XmlReadFromErrors.al:355, :368, :381 and the stream forms :394-:420).
    fn invalid_char_in(&self, body: &str, base: usize) -> PResult<()> {
        match body.char_indices().find(|(_, c)| is_invalid_xml_char(*c)) {
            Some((at, c)) if self.raw_chars => self.fail_invalid_char(c, base + at),
            _ => Ok(()),
        }
    }
    fn starts(&self, p: &str) -> bool {
        self.rest().starts_with(p)
    }
    fn peek(&self) -> Option<char> {
        self.rest().chars().next()
    }
    fn bump(&mut self, n: usize) {
        self.i += n;
    }
    fn skip_ws(&mut self) -> bool {
        let before = self.i;
        while self.peek().is_some_and(|c| matches!(c, ' ' | '\t' | '\n' | '\r')) {
            self.i += 1;
        }
        self.i > before
    }
    fn expect(&mut self, p: &str) -> PResult<()> {
        if self.starts(p) {
            self.bump(p.len());
            Ok(())
        } else {
            Err(ParseError::Invalid)
        }
    }

    fn name(&mut self) -> PResult<String> {
        let start = self.i;
        let mut first = true;
        while let Some(c) = self.peek() {
            let ok = if first {
                is_name_start(c) || c == ':'
            } else {
                is_name_char(c) || c == ':'
            };
            if !ok {
                break;
            }
            first = false;
            self.i += c.len_utf8();
        }
        if self.i == start {
            match self.peek() {
                // .NET names the character that cannot start a name and where it stands
                // (corpus:"LT XmT Doc ReadWrite"/ReadFrom_Invalid, badname and lt_in_text).
                Some(c) => self.fail_at(
                    &format!(
                        "Name cannot begin with the '{c}' character, hexadecimal value 0x{:02X}.",
                        u32::from(c)
                    ),
                    start,
                ),
                None => Err(ParseError::Invalid),
            }
        } else {
            Ok(self.s[start..self.i].to_string())
        }
    }

    /// Decodes entity references in `raw`; `attr` also normalises white space.
    /// The text of `raw` with its references replaced; `base` is the byte offset of `raw` in the document, for the
    /// position of an undeclared entity.
    fn decode(&self, raw: &str, attr: bool, base: usize) -> PResult<String> {
        let mut out = String::with_capacity(raw.len());
        let mut i = 0usize;
        while let Some(c) = raw[i..].chars().next() {
            let here = i;
            i += c.len_utf8();
            match c {
                '&' => i = self.reference(raw, i, base, &mut out)?,
                '<' if attr => return Err(ParseError::Invalid),
                // A character XML 1.0 does not allow in text or an attribute value raises at its own line and position
                // (assumed `xml-read-invalid-chars`, corpus PR 1856, XmlReadFromErrors.al:227, :243, :265).
                c if self.raw_chars && is_invalid_xml_char(c) => {
                    return self.fail_invalid_char(c, base + here);
                }
                '\r' => {
                    if raw[i..].starts_with('\n') {
                        i += 1;
                    }
                    out.push(if attr { ' ' } else { '\n' });
                }
                '\n' | '\t' if attr => out.push(' '),
                c => out.push(c),
            }
        }
        Ok(out)
    }

    /// The reference whose `&` precedes byte `i` of `raw`; returns the offset after its `;`. The error texts and places
    /// are .NET's (corpus:"LT XmT Entities Misc"/Entities_CharRefs).
    fn reference(&self, raw: &str, i: usize, base: usize, out: &mut String) -> PResult<usize> {
        let unexpected = |at: usize| match self.s[base + at..].chars().next() {
            Some(x) => self.fail_at(
                &format!("'{x}' is an unexpected token. The expected token is ';'."),
                base + at,
            ),
            None => Err(ParseError::Invalid),
        };
        if raw[i..].starts_with('#') {
            let hex = raw[i + 1..].starts_with('x');
            let d = i + 1 + usize::from(hex);
            let digits: String = raw[d..]
                .chars()
                .take_while(|x| if hex { x.is_ascii_hexdigit() } else { x.is_ascii_digit() })
                .collect();
            if digits.is_empty() {
                let kind = if hex { "hexadecimal" } else { "decimal" };
                return self.fail_at(
                    &format!("Invalid syntax for a {kind} numeric entity reference."),
                    base + d,
                );
            }
            let end = d + digits.len();
            if !raw[end..].starts_with(';') {
                return unexpected(end);
            }
            let v = u32::from_str_radix(&digits, if hex { 16 } else { 10 }).unwrap_or(u32::MAX);
            let valid = matches!(v, 0x9 | 0xA | 0xD | 0x20..=0xD7FF | 0xE000..=0xFFFD | 0x10000..=0x10FFFF);
            // An XmlPort import does not check characters (corpus:"LT XpT Encoding":
            // Encoding_ImportControlCharacterEntity: `&#1;` reads).
            if !valid && self.dom {
                // A value past the last code point is reported as the high surrogate .NET computes for it.
                let shown = if v > 0x10FFFF && v < 0x10000 + (0x10_0000 << 1) {
                    0xD800 + ((v - 0x10000) >> 10)
                } else {
                    v
                };
                return self.fail_at(&invalid_char_message(shown), base + d);
            }
            out.push(char::from_u32(v).unwrap_or('\u{fffd}'));
            return Ok(end + 1);
        }
        let name: String = raw[i..]
            .chars()
            .enumerate()
            .take_while(|(n, x)| if *n == 0 { is_name_start(*x) } else { is_name_char(*x) })
            .map(|(_, x)| x)
            .collect();
        if name.is_empty() {
            return self.fail_at("An error occurred while parsing EntityName.", base + i);
        }
        let end = i + name.len();
        if !raw[end..].starts_with(';') {
            return unexpected(end);
        }
        match name.as_str() {
            "lt" => out.push('<'),
            "gt" => out.push('>'),
            "amp" => out.push('&'),
            "quot" => out.push('"'),
            "apos" => out.push('\''),
            e => return self.fail_at(&format!("Reference to undeclared entity '{e}'."), base + i),
        }
        Ok(end + 1)
    }

    fn quoted(&mut self) -> PResult<String> {
        let q = self.peek().ok_or(ParseError::Invalid)?;
        if q != '"' && q != '\'' {
            // In a declaration of a UTF-16 stream BC quotes the whole word that stands there (`xml-read-declaration`).
            let rest = self.rest();
            let word = rest.find(|c| !is_name_char(c)).unwrap_or(rest.len());
            let token = match word {
                n if n > 0 && self.walk_fault => rest[..n].to_string(),
                _ => q.to_string(),
            };
            // Main quotes the one character, so a longer word is this rule's own answer, whatever reached it.
            self.declaration_assumed |= token != q.to_string();
            return self.fail_at(
                &format!("'{token}' is an unexpected token. The expected token is '\"' or '''."),
                self.i,
            );
        }
        self.bump(1);
        let end = self.rest().find(q).ok_or(ParseError::Invalid)?;
        let raw = self.s[self.i..self.i + end].to_string();
        let base = self.i;
        self.bump(end + 1);
        self.decode(&raw, true, base)
    }

    /// [`Self::fail_at`] for a declaration `ReadFrom` does not read. The caller flags it (`read.rs`).
    fn fail_declaration<T>(&mut self, what: &str, at: usize) -> PResult<T> {
        self.declaration_assumed = true;
        self.declaration_failed = true;
        self.walk_fault = true;
        self.fail_at(what, at)
    }

    /// The error of `name`'s quoted value, which starts here. Asked before the value is decoded, as a `&` or `<` in it
    /// is the declaration's own error.
    fn checked_value(&mut self, check: &mut Check, name: &str) -> PResult<()> {
        let s = self.s;
        let Some(quote @ ('"' | '\'')) = self.peek() else {
            // A value without its opening quote: `quoted` raises it. Measured as BC's whole text only for the UTF-16
            // stream, which main refused; another source keeps its own text.
            self.walk_fault |= check.on() && matches!(self.source, Some(Source::Bytes { utf16: true }));
            return Ok(());
        };
        let value_at = self.i + 1;
        let (raw, fault) = match s[value_at..].find(quote) {
            Some(len) => {
                let raw = &s[value_at..value_at + len];
                (raw, check.value(name, raw))
            }
            None if s[value_at..].contains("?>") => ("", check.unclosed()),
            None => return Ok(()),
        };
        match fault {
            None => Ok(()),
            Some(Fault::SyntaxAtQuote) => self.fail_declaration(SYNTAX, value_at - 1),
            Some(Fault::SyntaxAtValue) => self.fail_declaration(SYNTAX, value_at),
            Some(Fault::UnsupportedEncoding) => {
                self.fail_declaration(&format!("System does not support '{raw}' encoding."), value_at)
            }
        }
    }

    fn declaration(&mut self) -> PResult<Handle> {
        self.expect("<?xml")?;
        let mut check = self.source.map(Check::new);
        let (mut version, mut encoding, mut standalone) = (String::new(), String::new(), String::new());
        loop {
            let had_ws = self.skip_ws();
            if self.starts("?>") {
                if check.as_ref().is_some_and(|c| !c.complete()) {
                    return self.fail_declaration(SYNTAX, self.i);
                }
                self.bump(2);
                break;
            }
            let name_at = self.i;
            if !had_ws {
                if check.as_ref().is_some_and(Check::on) && self.peek().is_some_and(is_name_start) {
                    let n = self.name()?;
                    return self.fail_declaration(
                        &format!("'{n}' is an unexpected token. The expected token is '?>'."),
                        name_at,
                    );
                }
                return Err(ParseError::Invalid);
            }
            let n = self.name()?;
            if check.as_mut().is_some_and(|c| !c.name(&n)) {
                return self.fail_declaration(SYNTAX, name_at);
            }
            self.skip_ws();
            self.expect("=")?;
            self.skip_ws();
            if let Some(c) = &mut check {
                self.checked_value(c, &n)?;
            }
            let value_at = self.i + 1;
            let v = self.quoted()?;
            match n.as_str() {
                "version" => {
                    // corpus:"LT XmT Doc ReadWrite"/ReadFrom_Invalid_Leading (bad_version): the place is the value's first character.
                    // BC compares the first three characters first (`xml-read-declaration`): with `1.0` there, a name directly
                    // after the value is the fault it reports; any other start is the version's own fault.
                    let checked = check.as_ref().is_some_and(Check::on);
                    let starts_as_read = v.starts_with("1.0");
                    if v != "1.0" && !(checked && starts_as_read && self.peek().is_some_and(is_name_start)) {
                        if checked {
                            let pinned_place = self.line_pos(value_at);
                            self.declaration_failed = true;
                            // BC reads on after `1.0` and more characters, which nobody implemented.
                            self.walk_fault |= !starts_as_read;
                            // A lone CR counts as a line break only by `xml-read-declaration`.
                            self.declaration_assumed |= self.line_pos(value_at) != pinned_place;
                        }
                        return self.fail_at(&format!("Version number '{v}' is invalid."), value_at);
                    }
                    version = v;
                }
                "encoding" => encoding = v,
                "standalone" => standalone = v,
                _ => return Err(ParseError::Invalid),
            }
        }
        // Only version 1.0 reads (corpus:"PA Xml Contracts"/ReadFrom_Invalid_ResultUsed: 9.9 is refused).
        if version != "1.0" {
            return Err(ParseError::Invalid);
        }
        Ok(new_node(XData::Declaration {
            version,
            encoding,
            standalone,
            explicit: false,
        }))
    }

    fn comment(&mut self) -> PResult<Handle> {
        self.expect("<!--")?;
        let Some(end) = self.rest().find("-->") else {
            return self.fail_at(
                "Unexpected end of file while parsing Comment has occurred.",
                self.s.len(),
            );
        };
        let body = self.s[self.i..self.i + end].to_string();
        if let Some(n) = body.find("--") {
            // corpus:"LT XmT Entities Misc"/Comments_And_PI_Roundtrip (bad_comment): the place is the first of the two hyphens.
            return self.fail_at(
                "An XML comment cannot contain '--', and '-' cannot be the last character.",
                self.i + n,
            );
        }
        self.invalid_char_in(&body, self.i)?;
        self.bump(end + 3);
        Ok(new_node(XData::Comment(body.into())))
    }

    fn pi(&mut self) -> PResult<Handle> {
        self.expect("<?")?;
        let target_at = self.i;
        let target = self.name()?;
        if target == "xml" {
            // corpus:"LT XmT Doc ReadWrite"/ReadFrom_Invalid_Leading (leading_space_decl): the place is the target's.
            return self.fail_at(
                "Unexpected XML declaration. The XML declaration must be the first node in the document, and no whitespace characters are allowed to appear before it.",
                target_at,
            );
        }
        if target.eq_ignore_ascii_case("xml") {
            return Err(ParseError::Invalid);
        }
        let had_ws = self.skip_ws();
        let end = self.rest().find("?>").ok_or(ParseError::Invalid)?;
        let data = self.s[self.i..self.i + end].to_string();
        if !had_ws && !data.is_empty() {
            return Err(ParseError::Invalid);
        }
        self.invalid_char_in(&data, self.i)?;
        self.bump(end + 2);
        Ok(new_node(XData::Pi {
            target,
            data: data.into(),
        }))
    }

    fn resolve(&self, prefix: &str, is_attr: bool, at: usize) -> PResult<String> {
        let declared = |p: &str| self.scope.iter().rev().find(|(sp, _)| sp == p).map(|(_, u)| u.clone());
        match prefix {
            // An unprefixed attribute is in no namespace; an unprefixed element is in the default one.
            "" if is_attr => Ok(String::new()),
            "" => Ok(declared("").unwrap_or_default()),
            "xml" => Ok(XML_URI.to_string()),
            "xmlns" => Ok(XMLNS_URI.to_string()),
            p => match declared(p) {
                Some(u) => Ok(u),
                None => self.fail_at(&format!("'{p}' {UNDECLARED_PREFIX}"), at),
            },
        }
    }

    fn element(&mut self) -> PResult<Handle> {
        self.depth += 1;
        if self.depth > 200 {
            return Err(ParseError::Unsupported("XML nested deeper than 200 levels"));
        }
        self.expect("<")?;
        let name_at = self.i;
        let qn = self.name()?;
        self.open.push(qn.clone());
        let mut raw_attrs: Vec<(String, String, usize)> = Vec::new();
        let self_closed = loop {
            let had_ws = self.skip_ws();
            if self.starts("/>") {
                self.bump(2);
                break true;
            }
            if self.starts(">") {
                self.bump(1);
                break false;
            }
            if !had_ws {
                // The document ends right after a prefixed element name (`parse_broken` words it).
                let named = qn.split_once(':').is_some_and(|(p, l)| is_ncname(p) && is_ncname(l));
                if raw_attrs.is_empty() && named && self.peek().is_none() {
                    self.stop = Some(BreakKind::EndOfFileInName);
                }
                return Err(ParseError::Invalid);
            }
            let an_at = self.i;
            let an = self.name()?;
            self.skip_ws();
            self.expect("=")?;
            self.skip_ws();
            let av = self.quoted()?;
            if raw_attrs.iter().any(|(n, _, _)| *n == an) {
                return self.fail_at(&format!("'{an}' is a duplicate attribute name."), an_at);
            }
            raw_attrs.push((an, av, an_at));
        };
        // Namespace declarations first, so the element's own name sees them.
        let scope_mark = self.scope.len();
        for (n, v, _) in &raw_attrs {
            if n == "xmlns" {
                self.scope.push((String::new(), v.clone()));
            } else if let Some(p) = n.strip_prefix("xmlns:") {
                self.scope.push((p.to_string(), v.clone()));
            }
        }
        let split = |n: &str| match n.split_once(':') {
            Some((p, l)) => (p.to_string(), l.to_string()),
            None => (String::new(), n.to_string()),
        };
        let (prefix, local) = split(&qn);
        if local.contains(':') || !is_ncname(&local) || (!prefix.is_empty() && !is_ncname(&prefix)) {
            return Err(ParseError::Invalid);
        }
        let ns = self
            .resolve(&prefix, false, name_at)
            .inspect_err(|_| self.stop = Some(BreakKind::UndeclaredPrefix))?;
        let mut attrs = Vec::new();
        let mut seen: Vec<(String, String)> = Vec::new();
        for (n, v, n_at) in raw_attrs {
            let (ap, al, ans) = if n == "xmlns" {
                (String::new(), "xmlns".to_string(), XMLNS_URI.to_string())
            } else if let Some(p) = n.strip_prefix("xmlns:") {
                ("xmlns".to_string(), p.to_string(), XMLNS_URI.to_string())
            } else {
                let (p, l) = split(&n);
                if l.contains(':') || !is_ncname(&l) || (!p.is_empty() && !is_ncname(&p)) {
                    return Err(ParseError::Invalid);
                }
                let u = self.resolve(&p, true, n_at)?;
                (p, l, u)
            };
            if seen.contains(&(ans.clone(), al.clone())) {
                return Err(ParseError::Invalid);
            }
            seen.push((ans.clone(), al.clone()));
            attrs.push(new_node(XData::Attribute {
                prefix: ap,
                local: al,
                ns: ans,
                value: v.into(),
            }));
        }
        let mut children = Vec::new();
        if !self_closed {
            if let Err(e) = self.content(&qn, name_at, &mut children) {
                self.keep_partial(XData::Element {
                    prefix,
                    local,
                    ns,
                    attrs,
                    children,
                    end_tag: EndTag::No,
                });
                return Err(e);
            }
        }
        self.scope.truncate(scope_mark);
        self.open.pop();
        self.depth -= 1;
        let end_tag = if !self_closed && children.is_empty() {
            EndTag::Parsed
        } else {
            EndTag::No
        };
        Ok(new_node(XData::Element {
            prefix,
            local,
            ns,
            attrs,
            children,
            end_tag,
        }))
    }

    /// The content of the element `qn`, whose name stands at `name_at`, and its end tag; the nodes go into `children`.
    fn content(&mut self, qn: &str, name_at: usize, children: &mut Vec<Handle>) -> PResult<()> {
        loop {
            if self.starts("</") {
                self.bump(2);
                let close_at = self.i;
                let close = self.name()?;
                self.skip_ws();
                self.expect(">")?;
                if close != qn {
                    self.stop = Some(BreakKind::EndTag);
                    let (sl, sp) = self.line_pos(name_at);
                    let (line, pos) = self.line_pos(close_at);
                    return Err(ParseError::Failed {
                        message: format!(
                            "The '{qn}' start tag on line {sl} position {sp} does not match the end tag of '{close}'. Line {line}, position {pos}."
                        ),
                        line,
                        pos,
                        dom: true,
                        invalid_char: false,
                    });
                }
                return Ok(());
            } else if self.starts("<!--") {
                children.push(self.comment()?);
            } else if self.starts("<![CDATA[") {
                self.bump(9);
                let end = self.rest().find("]]>").ok_or(ParseError::Invalid)?;
                self.invalid_char_in(&self.s[self.i..self.i + end], self.i)?;
                let body = self.s[self.i..self.i + end].replace("\r\n", "\n").replace('\r', "\n");
                self.bump(end + 3);
                children.push(new_node(XData::CData(body.into())));
            } else if self.starts("<?") {
                children.push(self.pi()?);
            } else if self.starts("<!") {
                return Err(ParseError::Invalid);
            } else if self.starts("<") {
                children.push(self.element()?);
            } else if self.peek().is_none() && self.dom {
                // corpus:"PA Xml Contracts"/ReadFrom_Invalid_Statement (`<a>`): worded as an error at the root.
                return self.fail_at("Data at the root level is invalid.", self.root_at);
            } else if self.peek().is_none() {
                // Pinned for an XmlPort import (corpus:"Probe XmlPort Contracts":
                // XmlPortImport_MalformedXml_Throws).
                self.stop = Some(BreakKind::EndOfFile);
                let (line, pos) = self.line_pos(self.s.len());
                let names: Vec<&str> = self.open.iter().rev().map(String::as_str).collect();
                return Err(ParseError::Failed {
                    message: format!(
                        "Unexpected end of file has occurred. The following elements are not closed: {}. Line {line}, position {pos}.",
                        names.join(", ")
                    ),
                    line,
                    pos,
                    dom: false,
                    invalid_char: false,
                });
            } else {
                let end = self.rest().find('<').unwrap_or(self.rest().len());
                let raw = self.s[self.i..self.i + end].to_string();
                self.bump(end);
                if raw.contains("]]>") {
                    return Err(ParseError::Invalid);
                }
                // White space is kept, inside and outside the root
                // (corpus:"Probe Xml Contracts"/XmlDocument_ReadFrom_KeepsWhiteSpaceInsideAndOutsideTheRoot).
                let text = self.decode(&raw, false, self.i - end)?;
                children.push(new_node(XData::Text(text.into())));
            }
        }
    }

    /// Keeps the open element `node` that a failure in its content leaves behind, with the partial element below it as its last
    /// child, for `parse_broken`. Any failure other than a `stop` keeps nothing.
    fn keep_partial(&mut self, mut node: XData) {
        if self.stop.is_none() {
            return;
        }
        let below = self.partial.take();
        let open = below.as_ref().map_or(0, |(_, n)| *n) + 1;
        if let (XData::Element { children, .. }, Some((h, _))) = (&mut node, below) {
            children.push(h);
        }
        self.partial = Some((new_node(node), open));
    }

    /// `<!DOCTYPE name ... [ internal subset ] >`.
    fn skip_doctype(&mut self) -> PResult<()> {
        // `<!DOCTYPE name`, then white space and an external id, a `[` or a `>`: the errors are .NET's, with their places
        // (corpus:"LT P83 DocType Read"/Read_Malformed).
        let start = self.i;
        let after_keyword = start + "<!DOCTYPE".len();
        let mut at = after_keyword;
        let bytes = self.s.as_bytes();
        while at < bytes.len() && matches!(bytes[at], b' ' | b'\t' | b'\n' | b'\r') {
            at += 1;
        }
        if let Some(c) = self.s[at..].chars().next() {
            if !is_name_start(c) {
                return self.fail_at(
                    &format!(
                        "Name cannot begin with the '{c}' character, hexadecimal value 0x{:02X}.",
                        u32::from(c)
                    ),
                    at,
                );
            }
            let mut end = at;
            for (n, ch) in self.s[at..].char_indices() {
                if !(is_name_start(ch) || ch.is_alphanumeric() || matches!(ch, '-' | '.')) {
                    break;
                }
                end = at + n + ch.len_utf8();
            }
            let mut next = end;
            while next < bytes.len() && matches!(bytes[next], b' ' | b'\t' | b'\n' | b'\r') {
                next += 1;
            }
            let c = self.s[next..].chars().next();
            let named_external = self.s[next..].starts_with("SYSTEM") || self.s[next..].starts_with("PUBLIC");
            if !(matches!(c, Some('>' | '[')) || named_external) {
                return self.fail_at("Expecting external ID, '[' or '>'.", next);
            }
        }
        let mut depth = 0i32;
        let mut quote: Option<char> = None;
        let rest = self.rest().to_string();
        for (n, c) in rest.char_indices() {
            match (quote, c) {
                (Some(q), c) if c == q => quote = None,
                (Some(_), _) => {}
                (None, '"' | '\'') => quote = Some(c),
                (None, '[') => depth += 1,
                (None, ']') => depth -= 1,
                (None, '>') if depth <= 0 => {
                    self.bump(n + 1);
                    return Ok(());
                }
                _ => {}
            }
        }
        Err(ParseError::Invalid)
    }

    fn document(&mut self) -> PResult<Handle> {
        let mut decl = None;
        if self.starts("<?xml") && self.rest()[5..].starts_with([' ', '\t', '\r', '\n']) {
            decl = Some(self.declaration()?);
        }
        let mut children = Vec::new();
        let mut root_seen = false;
        loop {
            let ws_start = self.i;
            self.skip_ws();
            if self.i > ws_start {
                let ws = self.s[ws_start..self.i].replace("\r\n", "\n").replace('\r', "\n");
                children.push(new_node(XData::Text(ws.into())));
            }
            if self.peek().is_none() {
                break;
            }
            if self.starts("<!--") {
                children.push(self.comment()?);
            } else if self.starts("<?") {
                children.push(self.pi()?);
            } else if self.starts("<!")
                && self.rest()[2..].len() >= 7
                && self.rest()[2..9].eq_ignore_ascii_case("DOCTYPE")
                && !self.starts("<!DOCTYPE")
            {
                return self.fail_at(
                    &format!(
                        "'{}' is an unexpected token. The expected token is 'DOCTYPE'.",
                        &self.rest()[2..9]
                    ),
                    self.i + 2,
                );
            } else if self.starts("<!DOCTYPE") && root_seen {
                return self.fail_at("DTD must be defined before the document root element.", self.i);
            } else if self.starts("<!DOCTYPE") {
                // A document type is read and dropped: GetDocumentType answers false and WriteTo writes none
                // (corpus:"PA Xml Contracts"/DocumentType_ReadWithDoctype).
                self.skip_doctype()?;
            } else if self.starts("<") && !root_seen {
                match self.rest()[1..].chars().next() {
                    Some(c) if !is_name_start(c) => {
                        return self.fail_at(
                            &format!(
                                "Name cannot begin with the '{c}' character, hexadecimal value 0x{:02X}.",
                                u32::from(c)
                            ),
                            self.i + 1,
                        );
                    }
                    None => return self.fail_at("Data at the root level is invalid.", self.i),
                    Some(_) => {}
                }
                self.root_at = self.i;
                children.push(self.element()?);
                root_seen = true;
            } else if let Some(c) = self.peek().filter(|c| self.raw_chars && is_invalid_xml_char(*c)) {
                // A character XML 1.0 does not allow before or after the root element (assumed `xml-read-invalid-chars`, corpus
                // PR 1856, XmlReadFromErrors.al:433 `before root`, `after root`).
                return self.fail_invalid_char(c, self.i);
            } else if !self.starts("<") && root_seen && self.peek() == Some('\0') {
                // The zero byte `OutStream.Write(Text)` adds after the text, read back after the root element: .NET names the
                // character `.` (xml/DeXmlWriteLeads.al:85-89, positions 155 and 32).
                return self.fail_at("'.', hexadecimal value 0x00, is an invalid character.", self.i);
            } else if !self.starts("<") {
                return self.fail_at("Data at the root level is invalid.", self.i);
            } else {
                return self.fail_at("There are multiple root elements.", self.i + 1);
            }
        }
        if !root_seen {
            return Err(ParseError::Failed {
                message: "Root element is missing.".into(),
                line: 0,
                pos: 0,
                dom: true,
                invalid_char: false,
            });
        }
        Ok(new_node(XData::Document { decl, children }))
    }
}

/// A .NET XML exception: its message and the position it names.
pub(super) struct Failure {
    pub(super) message: String,
    pub(super) line: usize,
    pub(super) pos: usize,
    pub(super) dom: bool,
    /// The error is a character XML does not allow, met in the text itself.
    pub(super) invalid_char: bool,
    /// The error is in the XML declaration.
    pub(super) declaration: bool,
    /// And it is one `xml-read-declaration` assumes.
    pub(super) assumed: bool,
    /// The walk over the declaration stopped at a fault measured there.
    pub(super) walk_fault: bool,
}

/// `Ok(Err(detail))`: not well-formed XML; `detail` is BC's exception text with its position
/// where the runtime knows it.
pub(super) fn parse_document_detail(
    text: &str,
    dom: bool,
    raw_chars: bool,
) -> Result<Result<Handle, Option<Failure>>, Signal> {
    detail(Parser::new(text, dom, raw_chars))
}

/// [`parse_document_detail`] for `XmlDocument.ReadFrom`.
pub(super) fn parse_read_from(
    text: &str,
    raw_chars: bool,
    source: Source,
) -> Result<Result<Handle, Option<Failure>>, Signal> {
    let mut parser = Parser::new(text, true, raw_chars);
    parser.source = Some(source);
    detail(parser)
}

fn detail(mut parser: Parser) -> Result<Result<Handle, Option<Failure>>, Signal> {
    match parser.document() {
        Ok(d) => Ok(Ok(d)),
        Err(ParseError::Invalid) => Ok(Err(None)),
        Err(ParseError::Failed {
            message,
            line,
            pos,
            dom,
            invalid_char,
        }) => Ok(Err(Some(Failure {
            message,
            line,
            pos,
            dom,
            invalid_char,
            declaration: parser.declaration_failed,
            assumed: parser.declaration_assumed,
            walk_fault: parser.walk_fault,
        }))),
        Err(ParseError::Unsupported(w)) => unsupported(w),
    }
}

/// What the reader of an XmlPort import holds when a document stops being well-formed inside its root element.
pub(super) struct Broken {
    /// The root element with everything read before the failure.
    pub(super) root: Handle,
    /// How many elements were open, the root included: the innermost is the last child of the last child, and so on.
    pub(super) open: usize,
    pub(super) kind: BreakKind,
    /// The error text with its place.
    pub(super) message: String,
}

/// Reads `text` as an XmlPort import does and returns what was read before the document stopped being well-formed, `None` for a
/// well-formed document and for a failure that is no `BreakKind` or comes before the root's start tag is read.
pub(super) fn parse_broken(text: &str) -> Option<Broken> {
    let mut p = Parser::new(text, false, false);
    let failure = p.document().err()?;
    let kind = p.stop?;
    let message = match failure {
        ParseError::Failed { message, .. } => message,
        // corpus:"LT XpW Import"/Document_WrongChild_And_Incomplete `truncated in the second item`: the place is the end of the
        // document. Elsewhere the text is not pinned and the failure stays `Invalid`.
        ParseError::Invalid if kind == BreakKind::EndOfFileInName => {
            let (line, pos) = p.line_pos(text.len());
            format!("Unexpected end of file while parsing Name has occurred. Line {line}, position {pos}.")
        }
        _ => return None,
    };
    let (root, open) = p.partial.take()?;
    Some(Broken {
        root,
        open,
        kind,
        message,
    })
}

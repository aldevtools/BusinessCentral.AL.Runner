//! Whether `XmlDocument.ReadFrom` reads an XML declaration: which attributes stand where, and which values version,
//! encoding and standalone take. Assumed `xml-read-declaration`. An XmlPort import and the other readers do not ask.
//!
//! The attributes are `version`, then `encoding`, then `standalone`, only `version` required. `standalone` is exactly
//! `yes` or `no`. No value takes a line break or tab, and only `encoding` takes a reference. A quote that is never
//! closed is a fault at its value.
//! In a declaration that does not read, CR, CRLF and LF each end a line, a tab is one column.

/// Where the text of the document came from.
#[derive(Clone, Copy)]
pub(super) enum Source {
    Text,
    /// Decoded from the bytes of an InStream.
    Bytes {
        utf16: bool,
    },
}

/// What is wrong, and whether it is placed at the attribute's opening quote or at the first character of its value.
pub(super) enum Fault {
    SyntaxAtQuote,
    SyntaxAtValue,
    UnsupportedEncoding,
}

/// The walk over the attributes of one declaration.
pub(super) struct Check {
    source: Source,
    /// The attribute read last: 0 none, 1 `version`, 2 `encoding`, 3 `standalone`.
    last: u8,
    /// An encoding of an InStream that does not name the bytes: nobody measured what the rest of the declaration gives.
    off: bool,
}

pub(super) const SYNTAX: &str = "Syntax for an XML declaration is invalid.";

/// `before`, the text ahead of a fault in the declaration, with every line break written as LF.
pub(super) fn as_lines(before: &str) -> String {
    before.replace("\r\n", "\n").replace('\r', "\n")
}

impl Check {
    pub(super) fn new(source: Source) -> Check {
        Check {
            source,
            last: 0,
            off: false,
        }
    }

    /// Whether the attribute `name` may stand here: a repeated one, a late one and an unknown one may not.
    pub(super) fn name(&mut self, name: &str) -> bool {
        if self.off {
            return true;
        }
        let rank = match name {
            "version" => 1,
            "encoding" => 2,
            "standalone" => 3,
            _ => return false,
        };
        if rank <= self.last || (self.last == 0 && rank != 1) {
            return false;
        }
        self.last = rank;
        true
    }

    /// The fault of `name`'s value, `raw` as the text holds it. A version other than `1.0` written without a reference
    /// is the parser's own error.
    pub(super) fn value(&mut self, name: &str, raw: &str) -> Option<Fault> {
        if self.off {
            return None;
        }
        let reference = raw.contains(['&', '<']);
        let broken = raw.contains(['\r', '\n']);
        let tab = raw.contains('\t');
        match name {
            "version" | "standalone" if reference || broken || tab => Some(Fault::SyntaxAtValue),
            "standalone" if raw != "yes" && raw != "no" => Some(Fault::SyntaxAtQuote),
            "encoding" => self.encoding(raw),
            _ => None,
        }
    }

    /// The fault of a value whose closing quote is missing, in a declaration that still ends with `?>`.
    pub(super) fn unclosed(&self) -> Option<Fault> {
        self.on().then_some(Fault::SyntaxAtValue)
    }

    /// A Text takes any encoding name without a line break or tab. An InStream also refuses the empty one; another name
    /// that is not the bytes' own ends the check.
    fn encoding(&mut self, raw: &str) -> Option<Fault> {
        if raw.contains(['\r', '\n', '\t']) {
            return Some(Fault::SyntaxAtValue);
        }
        let Source::Bytes { utf16 } = self.source else {
            return None;
        };
        if raw.is_empty() {
            return Some(Fault::UnsupportedEncoding);
        }
        self.off = !raw.eq_ignore_ascii_case(if utf16 { "utf-16" } else { "utf-8" });
        None
    }

    /// Whether an attribute directly after a value is still the check's fault.
    pub(super) fn on(&self) -> bool {
        !self.off
    }

    /// Whether the declaration may end here: it needs its version.
    pub(super) fn complete(&self) -> bool {
        self.off || self.last != 0
    }
}

#[cfg(test)]
mod tests {
    use super::Source;
    use crate::xml::parse::parse_read_from;

    /// The whole word is not what main quotes, so the failure carries the assumption however it was reached.
    #[test]
    fn a_whole_word_at_a_missing_quote_is_assumed() {
        let text = "<?xml version=1.0?><r />";
        let Ok(Err(Some(failure))) = parse_read_from(text, false, Source::Bytes { utf16: true }) else {
            panic!("the declaration reads");
        };
        assert!(
            failure.message.starts_with("'1.0' is an unexpected token."),
            "{}",
            failure.message
        );
        assert!(failure.assumed);
    }
}

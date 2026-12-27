//! The tokens of a YAML text, cut the way a libyaml-style scanner cuts them. Every behavior here is measured by the cells
//! of corpus PR 1530 (`tests/al-language/json/JsonYamlRemaining.al`, codeunit 79892), named after the group each cell
//! belongs to, and by corpus PR 2884 (`tests/al-language/json/json/JsonYamlReaderRules.al`, codeunit 77482, `ReadFromYaml_` in
//! front of names like `Tab_BeforeNode`); an error is `YamlBadFormat` (`Fail::Bad`), a shape no cell measures is `Fail::Refuse`.

use super::Fail;

#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum Style {
    Plain,
    Single,
    Double,
    Block,
}

#[derive(Clone, PartialEq, Debug)]
pub(super) enum Tok {
    StreamStart,
    StreamEnd,
    Version(String),
    TagDirective(String, String),
    DocStart,
    DocEnd,
    BlockSeqStart,
    BlockMapStart,
    BlockEnd,
    FlowSeqStart,
    FlowSeqEnd,
    FlowMapStart,
    FlowMapEnd,
    BlockEntry,
    FlowEntry,
    Key,
    Value,
    Alias(String),
    Anchor(String),
    Tag(String, String),
    /// A scalar, and whether the next `:` came before the parser read it, with no flow form or `,` between: then a null
    /// word is a text (`NullWord_AsKey`).
    Scalar(String, Style, bool),
}

#[derive(Clone, Copy)]
struct SimpleKey {
    required: bool,
    tok: usize,
    line: usize,
    pos: usize,
}

/// [`Scanner::after`]: each stays set until the next plain scalar.
#[derive(Clone, Copy, Default)]
struct After {
    /// A quoted scalar in a flow form.
    quoted: bool,
    /// The start of a flow form.
    start: bool,
    /// The end of a flow form.
    end: bool,
    /// The line of the last quoted scalar in a flow form or end of a flow form.
    line: usize,
}

struct Scanner {
    s: Vec<char>,
    i: usize,
    col: usize,
    line: usize,
    toks: Vec<Tok>,
    indent: i64,
    indents: Vec<i64>,
    allowed: bool,
    /// The last plain or quoted scalar the parser has not read yet, until a flow form, a `,` or the `:` that marks it.
    last_scalar: Option<usize>,
    flow: usize,
    keys: Vec<Option<SimpleKey>>,
    /// The column where the last simple key of a block started, also after it was used or went stale.
    last_key_col: usize,
    yaml_directives: usize,
    /// The open flow forms, `[` or `{`, innermost last.
    flows: Vec<char>,
    /// What a flow form read last, which decides whether a `:` without a blank after it is a value (`flow_value`).
    after: After,
    /// Whether a rule of corpus PR 1549 decided the text.
    marked: bool,
    /// The U+0085, U+2028 and U+2029 read where corpus PR 1549 measured them.
    unicode_breaks: usize,
    /// `Scan::relaxed`.
    relaxed: bool,
    /// The position of a `?` that ended a plain scalar (`plain_scalar`).
    key_mark: Option<usize>,
    /// Whether the text starts with `...`.
    end_first: bool,
}

/// The tokens of a text, whether a rule of corpus PR 1549 decided them, and the U+0085, U+2028 and U+2029 read where
/// PR 1549 measured them (`unicode_break_in_quotes`, `comment`).
pub(super) struct Scan {
    pub(super) toks: Res<Vec<Tok>>,
    pub(super) marked: bool,
    pub(super) unicode_breaks: usize,
    /// Whether a plain scalar of a flow form holds a `?` or starts with a `:`: the YAML error before corpus PR 2884.
    pub(super) relaxed: bool,
}

/// The UTF-16 units an implicit key may span up to its `:` (corpus PR 1549 JsonYamlFinalStructure.al
/// `KeyLength_Plain`, `KeyLength_Forms`, `KeyLength_Layout`: 1024 read, 1025 is the YAML error, counted in UTF-16 units,
/// `emoji-key-512`, `emoji-key-513`).
const KEY_UNITS: usize = 1024;

type Res<T> = Result<T, Fail>;

/// All tokens of `text` (breaks are LF, CRLF or a lone CR).
pub(super) fn tokens(text: &[char]) -> Scan {
    let mut sc = Scanner {
        s: text.to_vec(),
        i: 0,
        col: 0,
        line: 0,
        toks: vec![Tok::StreamStart],
        indent: -1,
        indents: Vec::new(),
        allowed: true,
        flow: 0,
        keys: vec![None],
        last_key_col: 0,
        yaml_directives: 0,
        flows: Vec::new(),
        last_scalar: None,
        after: After::default(),
        marked: false,
        unicode_breaks: 0,
        relaxed: false,
        key_mark: None,
        end_first: false,
    };
    let toks = loop {
        if let Err(e) = sc.next_token() {
            break Err(e);
        }
        // The token after the `...` is known once no open simple key can put another one before it; a text broken before that
        // place is still the YAML error.
        if sc.end_first && sc.toks.len() > 1 && sc.toks[1] != Tok::StreamEnd && !sc.waits(1) {
            break Err(Fail::Refuse(
                "ReadFromYaml of a text that starts with `...` and goes on after it (Business Central ends with an internal error)",
            ));
        }
        if sc.toks.last() == Some(&Tok::StreamEnd) {
            break Ok(std::mem::take(&mut sc.toks));
        }
    };
    Scan {
        toks,
        marked: sc.marked,
        unicode_breaks: sc.unicode_breaks,
        relaxed: sc.relaxed,
    }
}

/// The failure `e` of the parser on the tokens `toks`. Observed on Business Central 28.5: `--- !!x]` LF `}` ends the test with an
/// ArgumentException (Global tags must be valid URIs) that no AL code catches, as `!!x]` and `!!x] a` do, so no answer is right
/// there. With the tag on the first key (`!!x] a: [`) or a local tag (`!x]: {`) it is the YAML error; so is every broken text
/// under such a tag that was not measured.
pub(super) fn uncatchable(toks: &[Tok], e: Fail) -> Fail {
    let document = |t: &[Tok]| matches!(t, [Tok::StreamStart | Tok::DocStart, Tok::Tag(handle, suffix), Tok::FlowMapEnd] if handle == "!!" && suffix.contains(['[', ']']));
    if e == Fail::Bad && toks.windows(3).any(document) {
        return Fail::Refuse(
            "ReadFromYaml of a document under a global tag with `[` or `]` (Business Central ends with an internal error)",
        );
    }
    e
}

/// The character a one-letter escape of a double-quoted text stands for (the cells `top[..]` and `list[..]`).
fn named_escape(c: char) -> Option<char> {
    Some(match c {
        '0' => '\0',
        'a' => '\u{7}',
        'b' => '\u{8}',
        't' | '\t' => '\t',
        'n' => '\n',
        'v' => '\u{b}',
        'f' => '\u{c}',
        'r' => '\r',
        'e' => '\u{1b}',
        ' ' => ' ',
        '"' => '"',
        '/' => '/',
        '\\' => '\\',
        'N' => '\u{85}',
        '_' => '\u{a0}',
        'L' => '\u{2028}',
        'P' => '\u{2029}',
        _ => return None,
    })
}

/// LF, CR, and the line breaks of `super::unicode_break`.
fn is_break(c: char) -> bool {
    c == '\n' || c == '\r' || super::unicode_break(c)
}

/// The UTF-16 units of `s`; only counted past `KEY_UNITS / 2` characters.
fn units(s: &[char]) -> usize {
    if s.len() <= KEY_UNITS / 2 {
        s.len()
    } else {
        s.iter().map(|c| c.len_utf16()).sum()
    }
}

fn is_blank(c: char) -> bool {
    c == ' ' || c == '\t'
}

pub(super) fn word(c: char) -> bool {
    c.is_ascii_alphanumeric() || c == '-' || c == '_'
}

/// The characters an anchor or alias name was measured with (corpus PR 1549 JsonYamlFinalStructure.al
/// `AnchorNames1_*`, `AnchorNames2_*`): letters, digits and the listed punctuation, U+00E4, U+00E9, U+00DF, U+4E2D and
/// U+1F600. A `:` at the end of a name (`*a: b`) and `,`, `[`, `]`, `{`, `}`, `` ` ``, `\` are not measured.
fn anchor_char(c: char) -> bool {
    word(c) || ".-/:#'\"%@!$*&=+~|>?^();<".contains(c) || matches!(c, 'ä' | 'é' | 'ß' | '中' | '\u{1F600}')
}

impl Tok {
    /// An anchor, a tag or an alias.
    pub(super) fn decorates(&self) -> bool {
        matches!(self, Tok::Anchor(_) | Tok::Tag(..) | Tok::Alias(_))
    }
}

impl Scanner {
    fn at(&self, k: usize) -> char {
        self.s.get(self.i + k).copied().unwrap_or('\0')
    }

    fn eof(&self) -> bool {
        self.i >= self.s.len()
    }

    fn blankz(&self, k: usize) -> bool {
        let c = self.at(k);
        is_blank(c) || is_break(c) || self.i + k >= self.s.len()
    }

    fn blanks(&mut self) {
        while is_blank(self.at(0)) {
            self.adv();
        }
    }

    fn breakz(&self) -> bool {
        is_break(self.at(0)) || self.eof()
    }

    fn adv(&mut self) -> char {
        let c = self.at(0);
        self.i += 1;
        self.col += 1;
        c
    }

    /// Skips one break and answers `\n`.
    fn read_break(&mut self) -> Option<char> {
        if self.at(0) == '\r' && self.at(1) == '\n' {
            self.i += 2;
        } else if is_break(self.at(0)) {
            self.i += 1;
        } else {
            return None;
        }
        self.col = 0;
        self.line += 1;
        Some('\n')
    }

    fn doc_indicator(&self, c: char) -> bool {
        self.col == 0 && self.at(0) == c && self.at(1) == c && self.at(2) == c && self.blankz(3)
    }

    /// Whether an open simple key could still insert a token before the token `i`.
    fn waits(&self, i: usize) -> bool {
        self.keys.iter().flatten().any(|k| k.tok <= i)
    }

    fn next_token(&mut self) -> Res<()> {
        // The parser waits while an open simple key could still insert a token before the scalar; else it read it already.
        self.last_scalar = self.last_scalar.filter(|&i| self.waits(i));
        self.skip_to_next_token()?;
        self.stale_keys()?;
        self.unroll(self.col as i64);
        if self.eof() {
            self.unroll(-1);
            self.remove_key()?;
            self.allowed = false;
            self.toks.push(Tok::StreamEnd);
            return Ok(());
        }
        let c = self.at(0);
        if self.col == 0 && c == '%' {
            return self.directive();
        }
        if self.doc_indicator('-') || self.doc_indicator('.') {
            self.unroll(-1);
            self.remove_key()?;
            self.allowed = false;
            let start = c == '-';
            self.i += 3;
            self.col += 3;
            let first = self.toks.len() == 1;
            self.toks.push(if start { Tok::DocStart } else { Tok::DocEnd });
            if !start {
                // Only a comment may follow `...` on its line (`DocumentEnd_LineRest`).
                self.blanks();
                if !self.breakz() && self.at(0) != '#' && !first {
                    return Err(Fail::Bad);
                }
                // `...` before any document: Business Central reads a text that holds nothing else, and ends every other one
                // with an exception no AL code catches (JsonYamlReaderRules.al, file header).
                if first {
                    self.toks.pop();
                    self.end_first = true;
                }
            }
            return Ok(());
        }
        match c {
            '[' | '{' => self.flow_start(c),
            ']' | '}' => self.flow_end(c),
            ',' => {
                self.remove_key()?;
                self.allowed = true;
                self.adv();
                // `Comment_WithoutBlank`, also for `]`, a double-quoted text and a block scalar header.
                if self.at(0) == '#' {
                    return Err(Fail::Bad);
                }
                self.last_scalar = None;
                self.toks.push(Tok::FlowEntry);
                Ok(())
            }
            '-' if self.blankz(1) => self.block_entry(),
            // `FlowDash_Alone`.
            '-' if self.flow > 0 && ",[]{}".contains(self.at(1)) => Err(Fail::Bad),
            '?' if self.blankz(1) || self.key_mark == Some(self.i) || self.unmeasured_start() => self.key(),
            ':' if (self.flow == 0 && self.blankz(1)) || self.flow_value() || self.unmeasured_start() => self.value(),
            '*' | '&' => self.anchor(c == '*'),
            '!' => self.tag(),
            '|' | '>' if self.flow == 0 => self.block_scalar(c == '>'),
            '\'' | '"' => self.flow_scalar(c),
            // A tab where a block node may start: white space only past the indentation of the open block
            // (`Tab_BeforeNode`).
            '\t' if self.indent >= self.col as i64 => Err(Fail::Bad),
            '\t' => {
                self.adv();
                Ok(())
            }
            _ => {
                // `FlowPlain_FirstCharacter`, `BlockPlain_FirstCharacter`.
                let starts = !(self.blankz(0) || "-?:,[]{}#&*!|>'\"%@`".contains(c))
                    || c == '-'
                    || ((c == '?' || c == ':') && !self.blankz(1))
                    || (self.allowed && self.flow > 0);
                if !starts {
                    return Err(Fail::Bad);
                }
                // A `:` that starts a plain scalar is dropped after a quoted text of a flow form or its end: `[1]: :c` reads `c`
                // (`FlowColon_WithoutBlank`, `BlockPlain_FirstCharacter`). In a block only on the line where the form ends:
                // `a: [1]` LF `b: :x` reads `:x`, and other later lines are not measured.
                let near = self.flow > 0 || self.after.line == self.line;
                if c == ':' && near && (self.after.quoted || (self.after.end && !self.after.start)) {
                    self.adv();
                }
                self.after = After::default();
                self.relaxed |= self.flow > 0 && c == ':' && self.toks.last() != Some(&Tok::Key);
                self.plain_scalar()
            }
        }
    }

    /// Whether a `?` or `:` with no blank after it stands in a flow form where no cell has it: neither first in a mapping
    /// (`{?a: 1}`, `{:a: 1}`) nor as a value (`{a: ?b}`, `{a: :b}`, `{"a"::b}`). It is the mark of a key or a value there, as before
    /// `FlowPlain_FirstCharacter`.
    fn unmeasured_start(&self) -> bool {
        let measured = match self.toks.last() {
            Some(Tok::FlowMapStart | Tok::Value) => true,
            Some(Tok::Scalar(..)) => self.after.quoted && self.at(0) == ':' && self.at(1) == ':',
            _ => false,
        };
        self.flow > 0 && !self.blankz(1) && !measured
    }

    /// Whether a `:` in a flow form ends a key: not where a node may start, and only before a blank or `,`, or right after a
    /// quoted scalar or a flow form (`FlowColon_WithoutBlank`, `FlowColon_EmptyKey`).
    fn flow_value(&self) -> bool {
        self.flow > 0
            && !self.allowed
            && !(self.after.quoted && self.at(1) == ':')
            && (self.blankz(1) || self.at(1) == ',' || self.after.quoted || self.after.start || self.after.end)
    }

    fn skip_to_next_token(&mut self) -> Res<()> {
        loop {
            let c = self.at(0);
            if c == ' ' || (c == '\t' && (self.flow > 0 || !self.allowed)) {
                self.adv();
            } else if c == '#' {
                self.comment();
            } else if is_break(c) {
                self.read_break();
                if self.flow == 0 {
                    self.allowed = true;
                }
            } else {
                return Ok(());
            }
        }
    }

    fn stale_keys(&mut self) -> Res<()> {
        let colon_next = self.at(0) == ':';
        for k in self.keys.iter_mut() {
            if let Some(sk) = *k {
                // In block context a key longer than `KEY_UNITS` goes stale: a required one is the YAML error, a `:`
                // after another one finds no key (`plain-1025`, `nested-1025`, `listitem-1025`, `two-keys-1025`,
                // `spaces-before-colon-1100`). A key in a flow mapping has no limit (`flow-1025`, `flow-3000`).
                let long = sk.line == self.line && self.flow == 0 && units(&self.s[sk.pos..self.i]) > KEY_UNITS;
                if long {
                    self.marked = true;
                    // The long keys measured before their `:` start with a letter, a non-ASCII character or a quote
                    // (`plain-*`, `single-*`, `double-*`, `emoji-key-*`, `auml-key-*`); a key that starts with any other
                    // character (a digit, `-`, a flow collection, an anchor, a tag, an alias) is not measured that
                    // long. A long flow mapping with no `:` after it reads (`flow-1025`).
                    let c = self.s[sk.pos];
                    let measured = c.is_ascii_alphabetic() || u32::from(c) > 0x7F || matches!(c, '\'' | '"');
                    if colon_next && !measured {
                        return Err(Fail::Refuse(
                            "ReadFromYaml of a key longer than 1024 UTF-16 units that starts with a character other than a letter, a non-ASCII character or a quote (not measured)",
                        ));
                    }
                }
                if sk.line < self.line || long {
                    if sk.required {
                        return Err(Fail::Bad);
                    }
                    *k = None;
                }
            }
        }
        Ok(())
    }

    fn save_key(&mut self) -> Res<()> {
        let required = self.flow == 0 && self.indent == self.col as i64;
        if self.allowed {
            self.remove_key()?;
            *self.keys.last_mut().expect("level") = Some(SimpleKey {
                required,
                tok: self.toks.len(),
                line: self.line,
                pos: self.i,
            });
            if self.flow == 0 {
                self.last_key_col = self.col;
            }
        }
        Ok(())
    }

    fn remove_key(&mut self) -> Res<()> {
        let k = self.keys.last_mut().expect("level");
        if let Some(sk) = *k {
            if sk.required {
                return Err(Fail::Bad);
            }
        }
        *k = None;
        Ok(())
    }

    fn roll(&mut self, col: usize, at: Option<usize>, t: Tok) {
        if self.flow > 0 || self.indent >= col as i64 {
            return;
        }
        self.indents.push(self.indent);
        self.indent = col as i64;
        match at {
            Some(n) => self.toks.insert(n, t),
            None => self.toks.push(t),
        }
    }

    fn unroll(&mut self, col: i64) {
        if self.flow > 0 {
            return;
        }
        while self.indent > col {
            self.toks.push(Tok::BlockEnd);
            self.indent = self.indents.pop().unwrap_or(-1);
        }
    }

    fn flow_start(&mut self, c: char) -> Res<()> {
        self.save_key()?;
        self.flow += 1;
        self.flows.push(c);
        self.keys.push(None);
        self.allowed = true;
        self.after.start = true;
        self.last_scalar = None;
        self.adv();
        self.toks
            .push(if c == '[' { Tok::FlowSeqStart } else { Tok::FlowMapStart });
        Ok(())
    }

    fn flow_end(&mut self, c: char) -> Res<()> {
        self.remove_key()?;
        if self.flow > 0 {
            self.flow -= 1;
            self.flows.pop();
            self.keys.pop();
        }
        self.allowed = false;
        self.after.end = true;
        self.after.line = self.line;
        self.last_scalar = None;
        self.adv();
        if c == ']' && self.at(0) == '#' {
            return Err(Fail::Bad);
        }
        self.toks.push(if c == ']' { Tok::FlowSeqEnd } else { Tok::FlowMapEnd });
        Ok(())
    }

    fn block_entry(&mut self) -> Res<()> {
        if self.flow == 0 {
            if !self.allowed {
                return Err(Fail::Bad);
            }
            self.roll(self.col, None, Tok::BlockSeqStart);
        }
        self.remove_key()?;
        self.allowed = true;
        self.adv();
        self.toks.push(Tok::BlockEntry);
        Ok(())
    }

    fn key(&mut self) -> Res<()> {
        if self.flow == 0 {
            if !self.allowed {
                return Err(Fail::Bad);
            }
            self.roll(self.col, None, Tok::BlockMapStart);
        }
        self.remove_key()?;
        self.allowed = self.flow == 0;
        self.adv();
        self.toks.push(Tok::Key);
        Ok(())
    }

    fn value(&mut self) -> Res<()> {
        if let Some(Tok::Scalar(_, _, key)) = self.last_scalar.take().and_then(|i| self.toks.get_mut(i)) {
            *key = true;
        }
        let sk = self.keys.last().copied().flatten();
        if let Some(sk) = sk {
            // A long key in a flow mapping reads (`flow-1025`); in a flow sequence (`[k..k: 1]`) it is not measured.
            let long = units(&self.s[sk.pos..self.i]) > KEY_UNITS;
            self.marked |= long;
            if self.flows.last() == Some(&'[') && long {
                return Err(Fail::Refuse(
                    "ReadFromYaml of a key longer than 1024 UTF-16 units in a flow sequence (not measured)",
                ));
            }
            self.toks.insert(sk.tok, Tok::Key);
            let col = self.i_col_of(sk);
            self.roll(col, Some(sk.tok), Tok::BlockMapStart);
            *self.keys.last_mut().expect("level") = None;
            self.allowed = false;
        } else {
            if self.flow == 0 {
                if !self.allowed {
                    return Err(Fail::Bad);
                }
                self.roll(self.col, None, Tok::BlockMapStart);
            }
            // A `:` at column 0 after a key that started there: the key is empty, and no other key may follow on the line
            // (`BlockColon_EmptyKey`).
            let empty_key = self.flow == 0 && self.col == 0 && self.last_key_col == 0;
            if empty_key {
                self.toks.push(Tok::Key);
            }
            self.allowed = self.flow == 0 && !empty_key;
        }
        self.adv();
        self.toks.push(Tok::Value);
        Ok(())
    }

    /// The column where the saved simple key started: its line is the current line.
    fn i_col_of(&self, sk: SimpleKey) -> usize {
        let line_start = self.i - self.col;
        sk.pos.saturating_sub(line_start)
    }

    fn anchor(&mut self, alias: bool) -> Res<()> {
        self.save_key()?;
        self.allowed = false;
        self.adv();
        // A name runs up to the next blank, line break or end, in a flow form also up to `,`, `]` or `}` (corpus PR 1549
        // JsonYamlFinalStructure.al `Aliases1_11`, `Aliases1_18`, `Aliases1_19`). An empty name is the YAML error
        // (`Aliases1_24`, `Aliases1_25`, `Aliases2_1`, `Aliases2_2`).
        let mut name = String::new();
        while !self.blankz(0) && !(self.flow > 0 && ",]}".contains(self.at(0))) {
            name.push(self.adv());
        }
        if name.is_empty() || !name.chars().all(word) {
            self.marked = true;
        }
        if name.is_empty() {
            return Err(Fail::Bad);
        }
        if !name.chars().all(anchor_char) || name.ends_with(':') {
            return Err(Fail::Refuse(
                "ReadFromYaml of an anchor or alias name with a character no probe measured",
            ));
        }
        self.toks.push(if alias { Tok::Alias(name) } else { Tok::Anchor(name) });
        Ok(())
    }

    fn uri_char(&self, c: char) -> bool {
        word(c) || ";/?:@&=+$.!~*'()%".contains(c) || (self.flow == 0 && ",[]".contains(c))
    }

    fn tag(&mut self) -> Res<()> {
        // Every tag is read by the rules of corpus PR 1549 (`super::tags`).
        self.marked = true;
        self.save_key()?;
        self.allowed = false;
        self.adv();
        let (handle, suffix);
        if self.at(0) == '<' {
            self.adv();
            let mut uri = String::new();
            while self.uri_char(self.at(0)) {
                uri.push(self.adv());
            }
            if self.at(0) != '>' {
                return Err(Fail::Refuse(
                    "ReadFromYaml of a verbatim tag with other characters (not measured)",
                ));
            }
            self.adv();
            handle = String::new();
            suffix = uri;
        } else {
            let mut h = String::from("!");
            let mut look = 0;
            while word(self.at(look)) {
                look += 1;
            }
            if look > 0 && self.at(look) == '!' {
                for _ in 0..=look {
                    h.push(self.adv());
                }
                let mut uri = String::new();
                while self.uri_char(self.at(0)) {
                    uri.push(self.adv());
                }
                handle = h;
                suffix = uri;
            } else {
                let mut uri = String::new();
                while self.uri_char(self.at(0)) {
                    uri.push(self.adv());
                }
                if uri.is_empty() {
                    handle = String::new();
                    suffix = "!".into();
                } else if let Some(rest) = uri.strip_prefix('!') {
                    handle = "!!".into();
                    suffix = rest.to_string();
                } else {
                    handle = "!".into();
                    suffix = uri;
                }
            }
        }
        let c = self.at(0);
        // A tag right before the end of a flow form is the YAML error (corpus PR 1549 JsonYamlFinalTags.al
        // `Position1_11`, `Position1_12`, `Position1_14`); before a `,` it is not measured.
        if self.flow > 0 && "]}".contains(c) {
            return Err(Fail::Bad);
        }
        if self.flow > 0 && c == ',' {
            return Err(Fail::Refuse(
                "ReadFromYaml of a tag right before `,` in a flow form (not measured)",
            ));
        }
        if !self.blankz(0) {
            return Err(Fail::Refuse(
                "ReadFromYaml of a tag with other characters than a URI (not measured)",
            ));
        }
        self.toks.push(Tok::Tag(handle, suffix));
        Ok(())
    }

    fn directive(&mut self) -> Res<()> {
        self.unroll(-1);
        self.remove_key()?;
        self.allowed = false;
        self.adv();
        let mut name = String::new();
        while word(self.at(0)) {
            name.push(self.adv());
        }
        // `Directive_Names`.
        if name.is_empty() || self.eof() || !self.blankz(0) {
            return Err(Fail::Bad);
        }
        let blanks = |s: &mut Scanner| {
            while is_blank(s.at(0)) {
                s.adv();
            }
        };
        // `%YAML` and `%TAG` are rules of corpus PR 1549.
        self.marked |= matches!(name.as_str(), "YAML" | "TAG");
        let tok = match name.as_str() {
            "YAML" => {
                blanks(self);
                let mut ver = String::new();
                while !self.blankz(0) {
                    ver.push(self.adv());
                }
                // Versions 1.0 to 1.3 read; a second directive, `2.0`, `1`, `1.10` and none are the YAML error
                // (corpus PR 1549 JsonYamlFinalStructure.al `Directives1_1`-`Directives1_11`, `Directives2_15`). Other
                // versions are not measured.
                self.yaml_directives += 1;
                if self.yaml_directives > 1 || matches!(ver.as_str(), "2.0" | "1" | "1.10" | "") {
                    return Err(Fail::Bad);
                }
                if !matches!(ver.as_str(), "1.0" | "1.1" | "1.2" | "1.3") {
                    return Err(Fail::Refuse("ReadFromYaml of a %YAML version no probe measured"));
                }
                Tok::Version(ver)
            }
            "TAG" => {
                blanks(self);
                let mut handle = String::new();
                while !self.blankz(0) {
                    handle.push(self.adv());
                }
                blanks(self);
                let mut prefix = String::new();
                while !self.blankz(0) {
                    prefix.push(self.adv());
                }
                Tok::TagDirective(handle, prefix)
            }
            _ => {
                while !self.breakz() {
                    self.adv();
                }
                return Ok(());
            }
        };
        while is_blank(self.at(0)) {
            self.adv();
        }
        if self.at(0) == '#' {
            while !self.breakz() {
                self.adv();
            }
        }
        if !self.breakz() {
            return Err(Fail::Bad);
        }
        self.toks.push(tok);
        Ok(())
    }

    /// The lines joined the way plain and quoted scalars fold them.
    fn fold(out: &mut String, lead: &mut String, trail: &mut String) {
        if lead.starts_with('\n') {
            if trail.is_empty() {
                out.push(' ');
            } else {
                out.push_str(trail);
            }
        } else {
            out.push_str(lead);
            out.push_str(trail);
        }
        lead.clear();
        trail.clear();
    }

    fn plain_scalar(&mut self) -> Res<()> {
        self.save_key()?;
        self.allowed = false;
        let required = self.keys.last().copied().flatten().is_some_and(|k| k.required);
        let indent = self.indent + 1;
        let (mut out, mut ws, mut lead, mut trail) = (String::new(), String::new(), String::new(), String::new());
        let mut leading = false;
        loop {
            if self.doc_indicator('-') || self.doc_indicator('.') || self.at(0) == '#' {
                break;
            }
            // A word that starts with `*` keeps its `: `, unless the scalar must be a key (`PlainValue_WithColon`).
            // Not after an anchor or a tag (not measured).
            let star = self.at(0) == '*' && !required && !self.toks.last().is_some_and(Tok::decorates);
            while !self.blankz(0) {
                let c = self.at(0);
                // `{a:,b: 1}`: measured in a mapping, right after the word.
                let joined = !leading && ws.is_empty() && self.flows.last() == Some(&'{');
                let ends_key = c == ':' && !star && (self.blankz(1) || (joined && self.at(1) == ','));
                if ends_key || (self.flow > 0 && ",[]{}".contains(c)) {
                    break;
                }
                if self.flow > 0 && c == '?' && !out.is_empty() {
                    // Not measured after an anchor, a tag or a blank: the `?` still ends the scalar there.
                    if leading || !ws.is_empty() || self.toks.last().is_some_and(Tok::decorates) {
                        self.key_mark = Some(self.i);
                        break;
                    }
                    self.relaxed = true;
                }
                if leading || !ws.is_empty() {
                    if leading {
                        Self::fold(&mut out, &mut lead, &mut trail);
                        leading = false;
                    } else {
                        out.push_str(&ws);
                        ws.clear();
                    }
                }
                // `FlowPlain_LineIndentation`.
                if self.flow > 0 && (self.col as i64) < indent {
                    return Err(Fail::Bad);
                }
                out.push(self.adv());
            }
            if !(is_blank(self.at(0)) || is_break(self.at(0))) {
                break;
            }
            while is_blank(self.at(0)) || is_break(self.at(0)) {
                if is_blank(self.at(0)) {
                    if leading && (self.col as i64) < indent && self.at(0) == '\t' {
                        return Err(Fail::Bad);
                    }
                    let c = self.adv();
                    if !leading {
                        ws.push(c);
                    }
                } else {
                    if self.flow > 0 && super::unicode_break(self.at(0)) {
                        self.unicode_break_in_flow(leading || !ws.is_empty())?;
                    }
                    self.read_break();
                    if leading {
                        trail.push('\n');
                    } else {
                        ws.clear();
                        lead = "\n".into();
                        leading = true;
                    }
                }
            }
            if self.flow == 0 && (self.col as i64) < indent {
                break;
            }
        }
        if leading {
            self.allowed = true;
        }
        self.last_scalar = Some(self.toks.len());
        self.toks.push(Tok::Scalar(out, Style::Plain, false));
        Ok(())
    }

    fn flow_scalar(&mut self, q: char) -> Res<()> {
        self.save_key()?;
        self.allowed = false;
        self.adv();
        let single = q == '\'';
        let (mut out, mut ws, mut lead, mut trail) = (String::new(), String::new(), String::new(), String::new());
        loop {
            if self.doc_indicator('-') || self.doc_indicator('.') || self.eof() {
                return Err(Fail::Bad);
            }
            let mut leading = false;
            while !self.blankz(0) || (single && super::unicode_break(self.at(0))) {
                let c = self.at(0);
                if single && c == '\'' && self.at(1) == '\'' {
                    out.push('\'');
                    self.adv();
                    self.adv();
                } else if c == q {
                    break;
                } else if single && super::unicode_break(c) {
                    self.unicode_break_in_quotes(&mut out)?;
                } else if !single && c == '\\' && is_break(self.at(1)) {
                    self.adv();
                    self.read_break();
                    leading = true;
                    break;
                } else if !single && c == '\\' {
                    self.escape(&mut out)?;
                } else {
                    out.push(self.adv());
                }
            }
            if self.at(0) == q {
                break;
            }
            while is_blank(self.at(0)) || is_break(self.at(0)) {
                if is_blank(self.at(0)) {
                    let c = self.adv();
                    if !leading {
                        ws.push(c);
                    }
                } else if leading {
                    self.read_break();
                    trail.push('\n');
                } else {
                    ws.clear();
                    self.read_break();
                    lead = "\n".into();
                    leading = true;
                }
            }
            if leading {
                // A line after the first of a double-quoted text must be indented past the open block (cell ml13,
                // `Quoted_LineIndentation`).
                if !single && self.indent >= self.col as i64 {
                    return Err(Fail::Bad);
                }
                Self::fold(&mut out, &mut lead, &mut trail);
            } else {
                out.push_str(&ws);
                ws.clear();
            }
        }
        self.adv();
        if !single && self.at(0) == '#' {
            return Err(Fail::Bad);
        }
        self.after.quoted = self.flow > 0;
        if self.after.quoted {
            self.after.line = self.line;
        }
        self.last_scalar = Some(self.toks.len());
        let style = if single { Style::Single } else { Style::Double };
        self.toks.push(Tok::Scalar(out, style, false));
        Ok(())
    }

    /// U+0085, U+2028 or U+2029 between two characters of a single-quoted text: U+0085 reads as a space, the others as
    /// themselves (corpus PR 1549 JsonYamlFinalChars.al:220, :224, :236, the `s` form). Another place is not measured.
    fn unicode_break_in_quotes(&mut self, out: &mut String) -> Res<()> {
        let prev = out.chars().last().filter(|&p| !is_blank(p));
        let next = self.at(1);
        if prev.is_none() || is_blank(next) || is_break(next) || next == '\'' {
            return Err(Fail::Refuse(
                "ReadFromYaml of U+0085, U+2028 or U+2029 at a place in single quotes no probe measured",
            ));
        }
        let c = self.adv();
        out.push(if c == '\u{85}' { ' ' } else { c });
        self.marked = true;
        self.unicode_breaks += 1;
        Ok(())
    }

    /// U+0085, U+2028 or U+2029 right after a character of a plain text in a flow form, before another one: the YAML
    /// error (corpus PR 1549 JsonYamlFinalChars.al:220, :224, :236, the `fs` and `fm` forms). After a blank or before a
    /// blank or a line break it is not measured.
    fn unicode_break_in_flow(&mut self, after_blank: bool) -> Res<()> {
        let next = self.at(1);
        if after_blank || is_blank(next) || is_break(next) || self.eof() {
            return Err(Fail::Refuse(
                "ReadFromYaml of U+0085, U+2028 or U+2029 at a place in a flow form no probe measured",
            ));
        }
        self.marked = true;
        Err(Fail::Bad)
    }

    /// A comment up to its line break. U+0085, U+2028 or U+2029 right before LF or CR ends it like a line break
    /// (corpus PR 1549 JsonYamlFinalChars.al:220, :224, :236, the `c` form).
    fn comment(&mut self) {
        while !self.breakz() {
            self.adv();
        }
        if super::unicode_break(self.at(0)) && matches!(self.at(1), '\n' | '\r') {
            self.marked = true;
            self.unicode_breaks += 1;
        }
    }

    /// The escapes of a double-quoted text: the cells `\b \t \/ \x41 \0 \e \N \_ \L \P \u`, `\a`, `\ ` and `\q`
    /// (an error) of group `DoubleQuotedEscape`.
    fn escape(&mut self, out: &mut String) -> Res<()> {
        self.adv();
        let c = self.adv();
        if let Some(e) = named_escape(c) {
            out.push(e);
            return Ok(());
        }
        let hex_len = match c {
            'x' => 2,
            'u' => 4,
            'U' => 8,
            _ => return Err(Fail::Bad),
        };
        let v = self.hex(hex_len)?;
        // `\uD83D\uDE00` is one character (JsonYamlUtf8.al `u-pair` of corpus PR 1515).
        if (0xD800..0xDC00).contains(&v) && self.at(0) == '\\' && self.at(1) == 'u' {
            self.adv();
            self.adv();
            let low = self.hex(4)?;
            if (0xDC00..0xE000).contains(&low) {
                let c = 0x10000 + ((v - 0xD800) << 10) + (low - 0xDC00);
                out.push(char::from_u32(c).ok_or(Fail::Bad)?);
                return Ok(());
            }
            self.marked = true;
            return Err(Fail::Refuse(
                "ReadFromYaml of a high surrogate escape before another \\u escape (not measured)",
            ));
        }
        // A lone surrogate (`\uD800`-`\uDFFF`, `\uD83Dx`, a low before a high one, `\U0000D800`) and a code above
        // U+10FFFF (`\U00110000`, `\U00200000`, `\U7FFFFFFF`, `\UFFFFFFFF`) are the YAML error (corpus PR 1549
        // JsonYamlFinalStructure.al `EscapeSurrogates1_1`-`EscapeSurrogates1_4`, `EscapeSurrogates1_6`-`EscapeSurrogates1_8`,
        // `EscapeSurrogates1_10`, `EscapeSurrogates1_12`, `EscapeSurrogates2_1`-`EscapeSurrogates2_3`).
        // The surrogate cells end the text after it (`"`), go on with `x` after a high one or put a low one before a high
        // one (`\uDE00\uD83D`); a surrogate before any other character or escape is not measured.
        let high = (0xD800..0xDC00).contains(&v);
        let low = (0xDC00..0xE000).contains(&v);
        let next = (self.at(0), self.at(1));
        let high_next = next == ('\\', 'u')
            && (2..6)
                .try_fold(0u32, |a, k| self.at(k).to_digit(16).map(|d| a * 16 + d))
                .is_some_and(|h| (0xD800..0xDC00).contains(&h));
        let measured_next = next.0 == '"' || (high && next.0 == 'x') || (low && high_next);
        if (high || low) && !measured_next {
            self.marked = true;
            return Err(Fail::Refuse(
                "ReadFromYaml of a lone surrogate escape before a character no probe measured",
            ));
        }
        let c = char::from_u32(v);
        self.marked |= c.is_none();
        out.push(c.ok_or(Fail::Bad)?);
        Ok(())
    }

    /// `n` hex digits; a short or bad one is the YAML error (`top[x]`, `top[u12]`).
    fn hex(&mut self, n: usize) -> Res<u32> {
        let mut v = 0u32;
        for _ in 0..n {
            let d = self.at(0).to_digit(16).ok_or(Fail::Bad)?;
            self.adv();
            v = v * 16 + d;
        }
        Ok(v)
    }

    fn block_scalar(&mut self, folded: bool) -> Res<()> {
        self.save_key()?;
        self.allowed = true;
        self.adv();
        let (mut chomp, mut inc) = (0i32, 0usize);
        let digit = |s: &mut Scanner, inc: &mut usize| -> Res<()> {
            if let Some(d) = s.at(0).to_digit(10) {
                if d == 0 {
                    return Err(Fail::Bad);
                }
                *inc = d as usize;
                s.adv();
            }
            Ok(())
        };
        if self.at(0) == '+' || self.at(0) == '-' {
            chomp = if self.adv() == '+' { 1 } else { -1 };
            digit(self, &mut inc)?;
        } else if self.at(0).is_ascii_digit() {
            digit(self, &mut inc)?;
            if self.at(0) == '+' || self.at(0) == '-' {
                chomp = if self.adv() == '+' { 1 } else { -1 };
            }
        }
        if self.at(0) == '#' {
            return Err(Fail::Bad);
        }
        while is_blank(self.at(0)) {
            self.adv();
        }
        if self.at(0) == '#' {
            while !self.breakz() {
                self.adv();
            }
        }
        if !self.breakz() {
            return Err(Fail::Bad);
        }
        self.read_break();
        let mut indent = if inc > 0 {
            (self.indent.max(0) as usize) + inc
        } else {
            0
        };
        if inc > 0 && self.indent < 0 {
            indent = inc;
        }
        let (mut out, mut lead, mut trail) = (String::new(), String::new(), String::new());
        self.block_breaks(&mut indent, &mut trail, Some(folded))?;
        let mut lead_blank = false;
        while self.col == indent && !self.eof() && !self.doc_indicator('.') {
            let trail_blank = is_blank(self.at(0));
            if folded && lead.starts_with('\n') && !lead_blank && !trail_blank {
                if trail.is_empty() {
                    out.push(' ');
                }
            } else {
                out.push_str(&lead);
            }
            lead.clear();
            out.push_str(&trail);
            trail.clear();
            lead_blank = is_blank(self.at(0));
            while !self.breakz() {
                out.push(self.adv());
            }
            if let Some(b) = self.read_break() {
                lead.push(b);
            }
            self.block_breaks(&mut indent, &mut trail, None)?;
        }
        if chomp != -1 {
            out.push_str(&lead);
        }
        if chomp == 1 {
            out.push_str(&trail);
        }
        self.toks.push(Tok::Scalar(out, Style::Block, false));
        Ok(())
    }

    /// The empty lines before a line of a block scalar, and its indentation where the header gave none. `first` is set before
    /// the first line of the text, to whether the scalar is folded.
    fn block_breaks(&mut self, indent: &mut usize, trail: &mut String, first: Option<bool>) -> Res<()> {
        let (mut max, mut first_empty) = (0, None);
        loop {
            while (*indent == 0 || self.col < *indent) && self.at(0) == ' ' {
                self.adv();
            }
            max = max.max(self.col);
            if !is_break(self.at(0)) {
                break;
            }
            if first.is_some() && first_empty.is_none() {
                first_empty = Some(self.col);
            }
            self.read_break();
            trail.push('\n');
        }
        match (first, first_empty) {
            // More spaces on an empty line above than the first line of the text has (`BlockScalar_FirstLineIndentation`).
            (Some(false), Some(empty)) if empty > 1 && *indent < empty - 1 => return Err(Fail::Bad),
            (Some(true), Some(_)) if max > self.col => return Err(Fail::Bad),
            _ => {}
        }
        // The text of a document that is a block scalar may start at column 0 (`BlockScalar_DocumentLevel`), but not after a
        // tag (not measured).
        if *indent == 0 && (self.col > 0 || self.indent > -1 || matches!(self.toks.last(), Some(Tok::Tag(..)))) {
            *indent = max.max((self.indent + 1).max(0) as usize).max(1);
        }
        Ok(())
    }
}

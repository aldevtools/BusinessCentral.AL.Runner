//! Every AL object a source text declares, with its procedures and triggers and their spans: what a corpus citation
//! names (`al-test-cli` `citation.rs`, ADR-065 amendment 2), and what test discovery reads (`discover.rs`). A shallow
//! text scan (the code of the text as the lexer reads it, no syntax tree). An object header is the whole of
//! `<kind> [<id>] <name>` followed by `{`, `implements` or `extends`, so code that says `Codeunit, 12` is none
//! (al-runner issue 11073). A codeunit has no braces of its own inside its body: everything after its header is its.
//! In another object a property or a member (`procedure`, `trigger`) is at brace depth 1 (a trigger of a field,
//! control or action is none). A member's span runs
//! from its lead-in (the attribute and comment lines right above it) to the line of its body's last `end`.
//! Entry points: `objects`, `cells`.

use super::{code_of, name_at, words};
use std::ops::Range;

/// The object kinds whose header is `<kind> <id> <name>`.
const WITH_ID: &[&str] = &[
    "codeunit",
    "table",
    "tableextension",
    "page",
    "pageextension",
    "report",
    "reportextension",
    "query",
    "xmlport",
    "enum",
    "enumextension",
    "permissionset",
    "permissionsetextension",
];
/// The object kinds whose header is `<kind> <name>`.
const WITHOUT_ID: &[&str] = &["interface", "controladdin", "profile", "entitlement"];
/// The observation calls whose first argument is a cell's name, as the corpus writes them (`Observer.Expect('cell', ..)`,
/// `O.Observe(..)`, `Obs.ObserveError(..)`, `Observer.Ignore(..)`).
const CELL_CALLS: &[&str] = &["Expect", "Observe", "ObserveError", "Ignore"];

/// Whether `kind` (lower case) is an object kind [`objects`] reads.
pub fn is_object_kind(kind: &str) -> bool {
    WITH_ID.contains(&kind) || WITHOUT_ID.contains(&kind)
}

/// One object of [`objects`].
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ObjectDecl {
    /// The kind in lower case (`codeunit`, `table`, ...).
    pub kind: String,
    /// `None` for the kinds without an id (`interface`, ...).
    pub id: Option<u32>,
    /// The name as written, without its quotes.
    pub name: String,
    /// A codeunit that says `Subtype = Test`.
    pub test_codeunit: bool,
    /// The values of the `TestType` and `RequiredTestIsolation` properties, as written.
    pub test_type: Option<String>,
    pub required_test_isolation: Option<String>,
    /// Its `procedure` and `trigger` declarations at depth 1, in order.
    pub members: Vec<MemberDecl>,
    /// From its kind word to its closing brace (included), in bytes of the source text.
    pub span: Range<usize>,
}

/// One `procedure` or `trigger` of an object.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemberDecl {
    /// The name as written, without its quotes.
    pub name: String,
    /// The byte where the name starts (its opening quote, for a quoted name).
    pub name_at: usize,
    /// A procedure after `[Test]` or `[TestDataSource(..)]` ([`is_test_attribute`]).
    pub test: bool,
    /// From the start of its first lead-in line (or of its keyword's line) to the end of the line of its body's last
    /// `end` (of its declaration line when it has no body), in bytes of the source text.
    pub span: Range<usize>,
}

/// The walk over one text: what it declares, members without their spans (`objects` adds them). `code` is `src` blanked,
/// `spans` its words. Also returns, per object, the word index of each member's keyword.
fn walk(src: &str, code: &str, spans: &[(usize, &str)], directives: &[usize]) -> (Vec<ObjectDecl>, Vec<Vec<usize>>) {
    let mut out: Vec<ObjectDecl> = Vec::new();
    // Per object, the word index of each member's keyword.
    let mut keywords: Vec<Vec<usize>> = Vec::new();
    let mut braces = Braces::new(src, code, directives);
    let mut test_attr = false;
    for (i, &(at, w)) in spans.iter().enumerate() {
        braces.advance(at, &mut out);
        let is = |k: &str| w.eq_ignore_ascii_case(k);
        if let Some(&kind) = WITH_ID.iter().chain(WITHOUT_ID).find(|k| is(k))
            && let Some((id, name)) = header(src, code, spans, i, kind)
        {
            out.push(ObjectDecl {
                kind: kind.to_string(),
                id,
                name: name.to_string(),
                test_codeunit: false,
                test_type: None,
                required_test_isolation: None,
                members: Vec::new(),
                span: at..at,
            });
            keywords.push(Vec::new());
            braces.top_level();
            test_attr = false;
            continue;
        }
        if is_test_attribute(w) {
            test_attr = true;
        }
        let Some(cur) = out.last_mut().filter(|o| o.kind == "codeunit" || braces.depth == 1) else {
            continue;
        };
        if sets_property(code, at, w) {
            let value = spans.get(i + 1).map(|n| n.1.to_string());
            if is("subtype") {
                cur.test_codeunit |= cur.kind == "codeunit" && value.is_some_and(|v| v.eq_ignore_ascii_case("test"));
            } else if is("testtype") {
                cur.test_type = cur.test_type.take().or(value);
            } else if is("requiredtestisolation") {
                cur.required_test_isolation = cur.required_test_isolation.take().or(value);
            }
        } else if (is("procedure") || is("trigger"))
            && let Some((name, name_at)) = name_after(src, code, at + w.len())
        {
            cur.members.push(MemberDecl {
                name: name.to_string(),
                name_at,
                test: test_attr && is("procedure"),
                span: at..at,
            });
            if let Some(k) = keywords.last_mut() {
                k.push(i);
            }
            test_attr = false;
        }
    }
    braces.advance(code.len(), &mut out);
    (out, keywords)
}

/// Every object `src` declares, without the spans of its members: what test discovery reads.
pub(super) fn declarations(src: &str) -> Vec<ObjectDecl> {
    let (code, directives) = code_of(src);
    walk(src, &code, &words(&code), &directives).0
}

/// Every object `src` declares, in order (comments and directives are no code).
pub fn objects(src: &str) -> Vec<ObjectDecl> {
    let (stripped, directives) = code_of(src);
    let code = stripped.as_str();
    let spans = words(code);
    let (mut out, keywords) = walk(src, code, &spans, &directives);
    let lines = Lines::new(src, code);
    let starts: Vec<usize> = out.iter().map(|o| o.span.start).collect();
    for (n, (o, keys)) in out.iter_mut().zip(keywords).enumerate() {
        // An object with no closing brace ends where the next one starts.
        if o.span.end == o.span.start {
            o.span.end = starts.get(n + 1).copied().unwrap_or(src.len());
        }
        let end = o.span.end;
        // A lead-in never reaches above the object's header line or into the member before.
        let mut floor = lines.line_of(o.span.start) + 1;
        for (k, &kw) in keys.iter().enumerate() {
            let limit = keys.get(k + 1).map_or(end, |&n| spans[n].0);
            let last = body_end(&spans, kw, limit);
            let first = lines.lead_in(lines.line_of(spans[kw].0), floor);
            o.members[k].span = lines.start(first)..lines.end_of_line(last);
            floor = lines.line_of(last) + 1;
        }
    }
    out
}

/// The id and the name of the object header that word `i` starts, for `kind`; `None` when the whole header is not
/// there: the id (for the kinds that have one), the name, then `{`, `implements` or `extends`, with only comments,
/// directives and white space between them.
fn header<'a>(
    src: &'a str,
    code: &str,
    spans: &[(usize, &str)],
    i: usize,
    kind: &str,
) -> Option<(Option<u32>, &'a str)> {
    let mut end = spans[i].0 + spans[i].1.len();
    let id = if WITH_ID.contains(&kind) {
        let &(at, w) = spans.get(i + 1)?;
        code[end..at].trim().is_empty().then_some(())?;
        end = at + w.len();
        Some(w.parse::<u32>().ok()?)
    } else {
        None
    };
    let (name, at) = name_after(src, code, end)?;
    let end = match code[at..].strip_prefix('"') {
        Some(quoted) => at + quoted.find('"')? + 2,
        None => at + name.len(),
    };
    let next = code[end..].trim_start();
    let word = next.split(|c: char| !c.is_alphabetic()).next().unwrap_or_default();
    let body = next.starts_with('{') || ["implements", "extends"].iter().any(|k| word.eq_ignore_ascii_case(k));
    body.then_some((id, name))
}

/// The name after byte `from` and where it starts, over the comments and directives in between.
fn name_after<'a>(src: &'a str, code: &str, from: usize) -> Option<(&'a str, usize)> {
    let at = code.len() - code.get(from..)?.trim_start().len();
    name_at(src, at).map(|name| (name, at))
}

/// Whether word `w` at byte `at` is the name of a property that is set there: `w = ..` where a declaration starts (after
/// `{`, `;` or `}`). `if Subtype = Test` in code and a parameter `Subtype` are none.
fn sets_property(code: &str, at: usize, w: &str) -> bool {
    code[at + w.len()..].trim_start().starts_with('=') && code[..at].trim_end().ends_with(['{', ';', '}'])
}

/// Whether bracket word `w` is `name` (lower case) once its spaces are dropped: `[ Test ]` is `[test]`.
fn attribute_is(w: &str, name: &str) -> bool {
    w.chars()
        .filter(|c| !matches!(c, ' ' | '\t'))
        .map(|c| c.to_ascii_lowercase())
        .eq(name.chars())
}

/// Whether bracket word `w` marks a test procedure: `[Test]`, or `[TestDataSource(..)]` on a data-driven procedure that
/// has no `[Test]` (al-runner issue 7180; corpus:"LT BI DD Only" and its file header).
fn is_test_attribute(w: &str) -> bool {
    attribute_is(w, "[test]") || attribute_is(w, "[testdatasource")
}

/// The brace depth of the code, counted forward. No preprocessor symbols are known here, so no directive is evaluated:
/// each branch of a `#if` starts at the depth of the `#if`, so braces written once per branch count once. A `#if`
/// without `#else` can still leave the depth wrong: an object header starts again at the top level, and neither a
/// header nor a codeunit's members read the depth.
struct Braces<'a> {
    src: &'a str,
    code: &'a str,
    directives: &'a [usize],
    /// The depth at each open `#if`.
    ifs: Vec<usize>,
    pos: usize,
    depth: usize,
}

impl<'a> Braces<'a> {
    fn new(src: &'a str, code: &'a str, directives: &'a [usize]) -> Braces<'a> {
        Braces {
            src,
            code,
            directives,
            ifs: Vec::new(),
            pos: 0,
            depth: 0,
        }
    }

    /// An object header is here: it and every `#if` around it are at the top level.
    fn top_level(&mut self) {
        self.depth = 0;
        self.ifs.fill(0);
    }

    /// Counts up to byte `to`. A brace that brings the depth back to 0 ends the last object of `out`.
    fn advance(&mut self, to: usize, out: &mut [ObjectDecl]) {
        while let [at, rest @ ..] = self.directives
            && *at < to
        {
            self.directives = rest;
            self.count(*at, out);
            let text = self.src[*at + 1..].trim_start();
            let word = text
                .split(|c: char| !c.is_ascii_alphabetic())
                .next()
                .unwrap_or_default();
            match word.to_ascii_lowercase().as_str() {
                "if" => self.ifs.push(self.depth),
                "elif" | "else" => self.depth = self.ifs.last().copied().unwrap_or(self.depth),
                "endif" => drop(self.ifs.pop()),
                _ => {}
            }
        }
        self.count(to, out);
    }

    fn count(&mut self, to: usize, out: &mut [ObjectDecl]) {
        for (k, c) in self.code.as_bytes()[self.pos..to].iter().enumerate() {
            match c {
                b'{' => self.depth += 1,
                b'}' => {
                    self.depth = self.depth.saturating_sub(1);
                    if self.depth == 0
                        && let Some(o) = out.last_mut()
                        && o.span.end == o.span.start
                    {
                        o.span.end = self.pos + k + 1;
                    }
                }
                _ => {}
            }
        }
        self.pos = to;
    }
}

/// The byte in the last word of the body of the member whose keyword is word `keyword`, before byte `limit`: the `end`
/// that closes its first `begin` (`begin` and `case` open, `end` closes), or the keyword itself when it has no body.
fn body_end(spans: &[(usize, &str)], keyword: usize, limit: usize) -> usize {
    let mut depth = 0usize;
    for &(at, w) in spans[keyword + 1..].iter().take_while(|(at, _)| *at < limit) {
        if w.eq_ignore_ascii_case("begin") || (depth > 0 && w.eq_ignore_ascii_case("case")) {
            depth += 1;
        } else if depth > 0 && w.eq_ignore_ascii_case("end") {
            depth -= 1;
            if depth == 0 {
                return at;
            }
        }
    }
    spans[keyword].0
}

/// The lines of a source text and its code ([`code_of`]).
struct Lines<'a> {
    src: &'a str,
    code: &'a str,
    /// The byte where each line starts.
    starts: Vec<usize>,
}

impl<'a> Lines<'a> {
    fn new(src: &'a str, code: &'a str) -> Lines<'a> {
        let starts = std::iter::once(0)
            .chain(src.match_indices('\n').map(|(i, _)| i + 1))
            .collect();
        Lines { src, code, starts }
    }

    /// The 0-based line of byte `at`.
    fn line_of(&self, at: usize) -> usize {
        self.starts.partition_point(|&s| s <= at) - 1
    }

    fn start(&self, line: usize) -> usize {
        self.starts[line]
    }

    /// The byte after the newline of the line of byte `at` (the end of the text on the last line).
    fn end_of_line(&self, at: usize) -> usize {
        self.starts.get(self.line_of(at) + 1).copied().unwrap_or(self.src.len())
    }

    /// The first line of the lead-in above line `keyword`: the attribute lines (`[Test]`) and comment lines right
    /// above it, not above line `floor`.
    fn lead_in(&self, keyword: usize, floor: usize) -> usize {
        let mut first = keyword;
        while first > floor {
            let (from, to) = (self.starts[first - 1], self.starts[first]);
            let code = self.code[from..to].trim();
            let text = self.src[from..to].trim();
            if code.starts_with('[') || (code.is_empty() && !text.is_empty()) {
                first -= 1;
            } else {
                break;
            }
        }
        first
    }
}

/// The cells of `src` inside `range`: the first argument of each observation call ([`CELL_CALLS`]) that is a string
/// literal, as written with its quotes (`'it''s'`). A call in a comment or a string is none.
pub fn cells(src: &str, range: Range<usize>) -> Vec<&str> {
    let (stripped, _) = code_of(src);
    let code = stripped.as_str();
    let end = range.end.min(code.len());
    let mut out: Vec<(usize, &str)> = Vec::new();
    for call in CELL_CALLS {
        let pattern = format!(".{call}(");
        for (k, _) in code[range.start..end].match_indices(pattern.as_str()) {
            let open = range.start + k + pattern.len();
            let arg = open + code[open..].len() - code[open..].trim_start_matches([' ', '\t']).len();
            if let Some(n) = literal_len(&src[arg..]) {
                out.push((arg, &src[arg..arg + n]));
            }
        }
    }
    out.sort();
    out.into_iter().map(|(_, l)| l).collect()
}

/// The length of the AL string literal at the start of `s` (`''` inside it is a quote), on one line.
pub fn literal_len(s: &str) -> Option<usize> {
    let b = s.as_bytes();
    (b.first() == Some(&b'\'')).then_some(())?;
    let mut i = 1;
    loop {
        match b.get(i)? {
            b'\n' => return None,
            b'\'' if b.get(i + 1) == Some(&b'\'') => i += 2,
            b'\'' => return Some(i + 1),
            _ => i += 1,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const SRC: &str = "// codeunit 1 \"In A Comment\"\ncodeunit 50100 \"LT Cites\"\n{\n    Subtype = Test;\n    var\n        I: Interface \"Not A Header\";\n\n    [Test]\n    procedure \"First Test\"()\n    begin\n        Observer.Expect('it''s', 'x'); // 'commented'\n    end;\n\n    local procedure Helper()\n    begin\n    end;\n}\n\ntable 50101 Plain\n{\n    fields { field(1; A; Integer) { trigger OnValidate() begin end; } }\n}\ninterface \"LT Face\"\n{\n    procedure Do();\n}\n";

    #[test]
    fn objects_are_read_at_depth_zero_with_their_members() {
        let o = objects(SRC);
        let heads: Vec<(&str, Option<u32>, &str, bool)> = o
            .iter()
            .map(|o| (o.kind.as_str(), o.id, o.name.as_str(), o.test_codeunit))
            .collect();
        assert_eq!(
            heads,
            vec![
                ("codeunit", Some(50100), "LT Cites", true),
                ("table", Some(50101), "Plain", false),
                ("interface", None, "LT Face", false),
            ]
        );
        let members: Vec<(&str, bool)> = o[0].members.iter().map(|m| (m.name.as_str(), m.test)).collect();
        assert_eq!(members, vec![("First Test", true), ("Helper", false)]);
        // A member's span runs from its lead-in (attributes, `local`) to the line of its body's `end;`.
        let test = &o[0].members[0];
        assert!(SRC[test.span.clone()].starts_with("    [Test]\n    procedure \"First Test\""));
        assert!(SRC[test.span.clone()].ends_with("    end;\n"));
        assert!(SRC[o[0].members[1].span.clone()].starts_with("    local procedure Helper()"));
        assert!(SRC[o[0].members[1].span.clone()].ends_with("    end;\n"));
        // An interface procedure has no body: its declaration line.
        assert_eq!(&SRC[o[2].members[0].span.clone()], "    procedure Do();\n");
        // An object's span runs from its kind word to its closing brace.
        assert!(SRC[o[0].span.clone()].starts_with("codeunit 50100") && SRC[o[0].span.clone()].ends_with("end;\n}"));
    }

    // Review r1 of PR 9432, M2: a trigger of a field, control or action is no member of its object.
    #[test]
    fn a_nested_trigger_is_no_member() {
        let src = "table 50101 Plain\n{\n    fields\n    {\n        field(1; A; Integer) { trigger OnValidate() begin end; }\n        field(2; B; Integer) { trigger OnValidate() begin end; }\n    }\n    trigger OnInsert()\n    begin\n    end;\n}\n";
        let names: Vec<String> = objects(src)[0].members.iter().map(|m| m.name.clone()).collect();
        assert_eq!(names, ["OnInsert"]);
    }

    // Review r1 of PR 9432, M3: the comment and attributes above a test belong to that test, not to the one before.
    #[test]
    fn the_lead_in_of_a_member_belongs_to_it() {
        let src = "codeunit 50100 \"LT Lead\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure A()\n    begin\n        if true then begin\n        end;\n        case 1 of\n            1: ;\n        end;\n    end;\n\n    // B's comment.\n    [Test]\n    [HandlerFunctions('ConfirmYes')]\n    procedure B()\n    begin\n        Observer.Expect('b cell', 1);\n    end;\n}\n";
        let o = &objects(src)[0];
        let (a, b) = (&src[o.members[0].span.clone()], &src[o.members[1].span.clone()]);
        assert!(a.ends_with("        end;\n    end;\n"), "{a:?}");
        assert!(
            b.starts_with("    // B's comment.\n    [Test]\n    [HandlerFunctions"),
            "{b:?}"
        );
        // L3: a cell is the first argument of an observation; the handler name is none, of either test.
        assert_eq!(cells(src, o.members[0].span.clone()), Vec::<&str>::new());
        assert_eq!(cells(src, o.members[1].span.clone()), vec!["'b cell'"]);
    }

    #[test]
    fn cells_are_the_first_arguments_of_observations() {
        let o = objects(SRC);
        assert_eq!(cells(SRC, o[0].members[0].span.clone()), vec!["'it''s'"]);
        let src = "O.Observe( 'a', X); Obs.ObserveError('b'); Observer.Ignore('c'); Assert.ExpectedError('d'); H.ObservePair('e', 1); O.Expect(Name, 'f');";
        assert_eq!(cells(src, 0..src.len()), vec!["'a'", "'b'", "'c'"]);
    }
}

//! How the compilers read an object body's members after its var section when they cannot read them as members
//! (al-runner issue 10466). AL 16.4 (BC 27) and AL 17.0 (BC 28) know no section after a var section: they read the
//! section's keyword as the name of the next variable and the rest of the body as more declarations. AL 18.0 (BC 29)
//! does the same for `fieldgroups` alone. Each section of each kind after `var` and after `protected var` (corpus PR
//! 1982 cases 4930-5013 and 5021-5046, and 4788, 4791, 4796, 4817, 4823 and 4882), measured with each compiler:
//!
//! - The section keyword, a name, starts a declaration. A name is an identifier or a quoted identifier but the words
//!   below; the other words of the compiler's keyword table read as names there too (corpus PR 1992 cases 4620-4623,
//!   each word as a property value right after a var section, which the compilers read in this same way; that step
//!   rests on assumption `property-after-section`, which [`super::member_order`]'s check names beside
//!   `section-order`). Followed by `;` it gives AL0104 `':' expected` and AL0107 at the `;` (`Id;` in 4987's
//!   `field(1; Id; Integer)`); followed by another token but a name, `,`, `:` and `}`, the three, AL0104 `':'
//!   expected`, AL0107 and AL0104 `';' expected`, at that token (the `{` after the keyword in 4931, the tokens of
//!   5019).
//! - After either the compiler skips tokens up to the next name, which starts the next declaration: every other kind of
//!   token (5020), and `area`, `end`, `extends`, `false`, `fieldgroups`, `key`, `of` and `true`, which are no names
//!   (5017; 4931: `area(Content)`). Right after the var section's own declarations `fieldgroups`, so spelled, gives
//!   AL0519 `'fieldgroups' is not valid value in this context.` instead (4992, 4993, 5002, 5003).
//! - `actions`, `begin`, `chartpart`, `cuegroup`, `fieldattribute`, `fieldelement`, `tableelement`, `textattribute` and
//!   `textelement` end the var section: AL0104 `'}' expected` and AL0198 at the word, and the object ends there (5018,
//!   one table each, on BC 29 too; `actions` right after the declarations, 4933, 4945; 5005's `textelement`).
//! - The first `}` the compiler meets ends the object; AL0198 is at the token after it (4931, 4989). In a request
//!   page's own var section it ends the request page, the `}` right after it the object, and AL0198 is at the token
//!   after that (5023-5026, 5031-5034, 5039-5042).
//!
//! What the cases do not reach is not served, and the caller keeps its own diagnostic: a name followed by `,`, `:`, `}`
//! or another name, right after the declarations a word that is no name but `fieldgroups`, a word that ends the var
//! section but `actions` and any other token, a second `var`, a `[`, a trigger, a procedure or an access modifier, a
//! character the compilers' lexer rejects (`|`, `&`, `?`, ...), a preprocessor directive, an object keyword up to the
//! object's own end, where the compiler would start a new object, a first `}` that leaves no token after the object's
//! end, another token than `}` after the `}` that ends a request page, and on BC 29 any section keyword but `actions`
//! and `fieldgroups`. Entry point: [`read`].

use super::IDENTIFIER_EXPECTED;
use super::member_order::{AL0198, is_object_keyword, is_section_keyword};
use al_syntax::{SyntaxKind, SyntaxToken};

/// The words that are no names: skipped, but `fieldgroups` right after the declarations gives AL0519.
const NOT_A_NAME: &[&str] = &["area", "end", "extends", "false", "fieldgroups", "key", "of", "true"];

/// The words that end the var section with AL0104 `'}' expected` and AL0198.
const ENDS_VAR: &[&str] = &[
    "actions",
    "begin",
    "chartpart",
    "cuegroup",
    "fieldattribute",
    "fieldelement",
    "tableelement",
    "textattribute",
    "textelement",
];

/// The words that start a routine or an access modifier: not served.
const ROUTINE: &[&str] = &["procedure", "trigger", "local", "internal", "protected", "event"];

/// One diagnostic of the reading.
pub(super) struct Diag {
    pub(super) at: usize,
    pub(super) code: &'static str,
    pub(super) message: String,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Class {
    Name,
    NotAName,
    EndsVar,
    CloseBrace,
    Semicolon,
    /// `,` and `:`: skipped, but not served after a name.
    Separator,
    /// Any other token the cases measure (5019, 5020).
    Other,
    /// Not served.
    Refused,
}

fn word_in(t: &SyntaxToken, words: &[&str]) -> bool {
    t.kind() == SyntaxKind::Ident && words.iter().any(|w| t.text().eq_ignore_ascii_case(w))
}

fn class(t: &SyntaxToken, sections_are_names: bool) -> Class {
    use SyntaxKind as K;
    let word = |w: &str| t.kind() == K::Ident && t.text().eq_ignore_ascii_case(w);
    match t.kind() {
        _ if is_object_keyword(t) || word_in(t, ROUTINE) || word("var") => Class::Refused,
        K::Ident if !sections_are_names && is_section_keyword(t.text()) && !word("actions") && !word("fieldgroups") => {
            Class::Refused
        }
        K::Ident if word_in(t, NOT_A_NAME) => Class::NotAName,
        K::Ident if word_in(t, ENDS_VAR) => Class::EndsVar,
        K::Ident | K::QuotedIdent => Class::Name,
        K::RBrace => Class::CloseBrace,
        K::Semicolon => Class::Semicolon,
        K::Comma | K::Colon => Class::Separator,
        K::LParen
        | K::RParen
        | K::LBrace
        | K::Eq
        | K::Dot
        | K::ColonColon
        | K::DotDot
        | K::Assign
        | K::PlusAssign
        | K::MinusAssign
        | K::StarAssign
        | K::SlashAssign
        | K::Plus
        | K::Minus
        | K::Star
        | K::Slash
        | K::Neq
        | K::Lt
        | K::Le
        | K::Gt
        | K::Ge
        | K::Integer
        | K::Decimal
        | K::StringLit
        | K::DateLit
        | K::TimeLit
        | K::DateTimeLit
        | K::BigIntLit => Class::Other,
        _ => Class::Refused,
    }
}

/// Where the reading stands.
#[derive(Clone, Copy, PartialEq, Eq)]
enum State {
    /// Right after the var section's own declarations.
    Start,
    /// After a declaration with an error, skipping to the next name.
    Skip,
    /// After a name.
    Name,
}

/// The diagnostics the compiler gives for `tokens[start..=end]` read as declarations right after a var section's own
/// declarations, where `tokens[end]` is the object's own closing brace, `depth` the number of sections the var section
/// lies in (one in a request page) and `sections_are_names` false on BC 29. `None` for a shape no case reaches.
pub(super) fn read(
    tokens: &[SyntaxToken],
    start: usize,
    end: usize,
    depth: usize,
    sections_are_names: bool,
) -> Option<Vec<Diag>> {
    let mut out = Vec::new();
    let mut state = State::Start;
    for i in start..=end {
        let t = &tokens[i];
        match (state, class(t, sections_are_names)) {
            (_, Class::Refused) => return None,
            (State::Skip, Class::CloseBrace) => return ends_at(tokens, i, end, depth, out),
            (State::Start | State::Skip, Class::Name) => state = State::Name,
            (State::Skip, Class::EndsVar) => return ends_var(tokens, i, end, out),
            (State::Start, Class::EndsVar) if t.text().eq_ignore_ascii_case("actions") => {
                return ends_var(tokens, i, end, out);
            }
            (State::Start, Class::NotAName) if t.text() == "fieldgroups" => {
                out.push(diag(t, "AL0519", "'fieldgroups' is not valid value in this context."));
                state = State::Skip;
            }
            (State::Start, _) => return None,
            (State::Skip, _) => {}
            (State::Name, Class::Semicolon) => {
                out.push(diag(t, "AL0104", "Syntax error, ':' expected"));
                out.push(diag(t, "AL0107", IDENTIFIER_EXPECTED));
                state = State::Skip;
            }
            (State::Name, Class::Other) => {
                out.push(diag(t, "AL0104", "Syntax error, ':' expected"));
                out.push(diag(t, "AL0107", IDENTIFIER_EXPECTED));
                out.push(diag(t, "AL0104", "Syntax error, ';' expected"));
                state = State::Skip;
            }
            (State::Name, _) => return None,
        }
    }
    None
}

fn diag(t: &SyntaxToken, code: &'static str, message: &str) -> Diag {
    Diag {
        at: t.text_range().start().into(),
        code,
        message: message.to_string(),
    }
}

/// The var section ends at the word `tokens[i]`: the pair there, and the compiler skips to the next object keyword,
/// so one up to `end` would start an object.
fn ends_var(tokens: &[SyntaxToken], i: usize, end: usize, mut out: Vec<Diag>) -> Option<Vec<Diag>> {
    if tokens[i + 1..end].iter().any(is_object_keyword) {
        return None;
    }
    out.push(diag(&tokens[i], "AL0104", "Syntax error, '}' expected"));
    out.push(diag(&tokens[i], "AL0198", AL0198));
    Some(out)
}

/// The `}` `tokens[i]` ends the body the var section lies in, and the `}` of each of the `depth` sections around that
/// body must follow it: AL0198 at the token after the last of them.
fn ends_at(tokens: &[SyntaxToken], i: usize, end: usize, depth: usize, mut out: Vec<Diag>) -> Option<Vec<Diag>> {
    let last = i + depth;
    if last >= end || tokens[i + 1..=last].iter().any(|t| t.kind() != SyntaxKind::RBrace) {
        return None;
    }
    out.push(diag(&tokens[after_object_end(tokens, last, end)?], "AL0198", AL0198));
    Some(out)
}

/// Where AL0198 goes when the `}` `tokens[close]` ends the object for the compiler: the token after it, or `None` when
/// that `}` is the object's own (`tokens[end]`) or an object keyword follows before the object's end, where the
/// compiler would start a new object. No case measures either.
pub(super) fn after_object_end(tokens: &[SyntaxToken], close: usize, end: usize) -> Option<usize> {
    (close < end && !tokens[close + 1..end].iter().any(is_object_keyword)).then_some(close + 1)
}

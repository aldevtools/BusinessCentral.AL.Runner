//! How the compilers read an object body's members after its var section when they cannot read them as members
//! (al-runner issue 10466). AL 16.4 (BC 27) and AL 17.0 (BC 28) know no section after a var section: they read the
//! section's keyword as the name of the next variable and the rest of the body as more declarations. AL 18.0 (BC 29)
//! does the same for `fieldgroups` alone. Each section of each kind after `var` and after `protected var` (corpus PR
//! 1982 cases 4930-5009, and 4788, 4791, 4796, 4817, 4823 and 4882), measured with each compiler:
//!
//! - A name, an identifier or a quoted identifier but the words below, starts a declaration. Followed by `;` it gives
//!   AL0104 `':' expected` and AL0107 at the `;` (`Id;` in 4983's `field(1; Id; Integer)`, each name of 5013);
//!   followed by another token, the three, AL0104 `':' expected`, AL0107 and AL0104 `';' expected`, at that token
//!   (the `{` after the section keyword in 4931, the `(` and `)` of `view(Big)` in 4935).
//! - After either the compiler skips tokens up to the next name, which starts the next declaration (4931: the `{`
//!   and `area` of `area(Content)`); `area`, `end`, `extends`, `false`, `fieldgroups`, `key`, `of` and `true` are no
//!   names and are skipped too (5013, 4985: `key(PK; Id)`). Right after the var section's own declarations, one of
//!   those words gives AL0519 `'<word>' is not valid value in this context.` instead (4988, 4989, 4998, 4999, 5013:
//!   `fieldgroups`).
//! - `actions`, `begin`, `chartpart`, `cuegroup`, `fieldattribute`, `fieldelement`, `tableelement`, `textattribute`
//!   and `textelement` end the var section: AL0104 `'}' expected` and AL0198 at the word, and the object ends there
//!   (5014, one table each, on BC 29 too; 4933, 4945, 4817's `textelement`, 4882's `actions`).
//! - The first `}` the compiler meets ends the object; AL0198 is at the token after it unless it is the object's own
//!   closing brace (4931, 4985).
//!
//! What the cases do not reach is not served, and the caller keeps its own diagnostic: a name followed by a comma, a
//! colon or another name, any other token right after the var section's own declarations, a second `var`, an attribute or a `[`,
//! a trigger, a procedure or an access modifier, a character the compilers' lexer rejects (`|`, `&`, `?`, ...), a
//! preprocessor directive, an object keyword anywhere up to the object's own end, where the compiler would start a
//! new object, and on BC 29 any section keyword there but `actions`. The served rules also held on 413 objects of the corpus with a
//! var section put before their first section, on AL 16.4 and AL 17.0 (the counts are in pull request 10435's
//! description). Entry point: [`read`].

use super::IDENTIFIER_EXPECTED;
use super::member_order::{AL0198, OBJECT_KEYWORDS};
use al_syntax::{SyntaxKind, SyntaxToken};

/// The words a declaration cannot start with that give AL0519 there (and are skipped silently in skipping).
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

/// The section keywords AL 18.0 reads as sections after a var section (it gives AL0926 there, 4930), but `actions`,
/// which ends the var section as on BC 27 and 28 (5014).
const SECTIONS: &[&str] = &[
    "layout",
    "views",
    "analysisviews",
    "dataset",
    "requestpage",
    "rendering",
    "labels",
    "fields",
    "keys",
    "schema",
    "elements",
];

/// One diagnostic: the byte offset, the code and the text.
pub(super) type Diag = (usize, &'static str, String);

#[derive(PartialEq, Eq)]
enum Class {
    Name,
    NotAName,
    EndsVar,
    Var,
    CloseBrace,
    Comma,
    Semicolon,
    Colon,
    /// Any other token the lexers agree on: skipped.
    Other,
    /// Not served.
    Refused,
}

fn word_in(t: &SyntaxToken, words: &[&str]) -> bool {
    words.iter().any(|w| t.text().eq_ignore_ascii_case(w))
}

fn class(t: &SyntaxToken, sections_are_names: bool) -> Class {
    use SyntaxKind as K;
    match t.kind() {
        K::QuotedIdent => Class::Name,
        K::Ident if word_in(t, OBJECT_KEYWORDS) || word_in(t, ROUTINE) => Class::Refused,
        K::Ident if !sections_are_names && word_in(t, SECTIONS) => Class::Refused,
        K::Ident if word_in(t, NOT_A_NAME) => Class::NotAName,
        K::Ident if word_in(t, ENDS_VAR) => Class::EndsVar,
        K::Ident if t.text().eq_ignore_ascii_case("var") => Class::Var,
        K::Ident => Class::Name,
        K::RBrace => Class::CloseBrace,
        K::Comma => Class::Comma,
        K::Semicolon => Class::Semicolon,
        K::Colon => Class::Colon,
        K::LParen
        | K::RParen
        | K::LBrace
        | K::ColonColon
        | K::Dot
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
        | K::Eq
        | K::Neq
        | K::Lt
        | K::Le
        | K::Gt
        | K::Ge
        | K::StringLit
        | K::Integer
        | K::Decimal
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

/// The diagnostics the compiler gives for `tokens[start..=end]` read as declarations from a declaration's start, where
/// `tokens[end]` is the object's own closing brace and `sections_are_names` is false on BC 29. `None` for a shape no
/// case reaches.
pub(super) fn read(tokens: &[SyntaxToken], start: usize, end: usize, sections_are_names: bool) -> Option<Vec<Diag>> {
    let mut out = Vec::new();
    let at = |t: &SyntaxToken| -> usize { t.text_range().start().into() };
    let mut state = State::Start;
    for i in start..=end {
        let t = &tokens[i];
        let c = class(t, sections_are_names);
        match (state, c) {
            (_, Class::Refused | Class::Var) => return None,
            (State::Start | State::Skip, Class::CloseBrace) => return ends_at(tokens, i, end, out),
            (State::Start | State::Skip, Class::Name) => state = State::Name,
            (State::Start | State::Skip, Class::EndsVar) => {
                // After the pair the compiler skips to the next object keyword: one up to `end` would start an object.
                if tokens[i + 1..end].iter().any(|t| word_in(t, OBJECT_KEYWORDS)) {
                    return None;
                }
                out.push((at(t), "AL0104", "Syntax error, '}' expected".into()));
                out.push((at(t), "AL0198", AL0198.into()));
                return Some(out);
            }
            (State::Start, Class::NotAName) => {
                out.push((
                    at(t),
                    "AL0519",
                    format!("'{}' is not valid value in this context.", t.text()),
                ));
                state = State::Skip;
            }
            (State::Start, _) => return None,
            (State::Skip, _) => {}
            (State::Name, Class::Semicolon) => {
                out.push((at(t), "AL0104", "Syntax error, ':' expected".into()));
                out.push((at(t), "AL0107", IDENTIFIER_EXPECTED.into()));
                state = State::Skip;
            }
            (State::Name, Class::Other) => {
                out.push((at(t), "AL0104", "Syntax error, ':' expected".into()));
                out.push((at(t), "AL0107", IDENTIFIER_EXPECTED.into()));
                out.push((at(t), "AL0104", "Syntax error, ';' expected".into()));
                state = State::Skip;
            }
            (State::Name, _) => return None,
        }
    }
    None
}

/// The object ends at the `}` `tokens[i]`: AL0198 at the token after it unless it is the object's own closing brace.
fn ends_at(tokens: &[SyntaxToken], i: usize, end: usize, mut out: Vec<Diag>) -> Option<Vec<Diag>> {
    if i < end {
        if tokens[i + 1..end].iter().any(|t| word_in(t, OBJECT_KEYWORDS)) {
            return None;
        }
        out.push((tokens[i + 1].text_range().start().into(), "AL0198", AL0198.into()));
    }
    Some(out)
}

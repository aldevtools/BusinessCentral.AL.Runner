//! A member of an option type, or of a table field's OptionMembers property, named unquoted by a word the AL compiler takes
//! as a keyword there (al-runner issue 8657). The AL compilers of the BC artifacts of every supported major and a BC
//! container give, at the word, the first diagnostic below; alc's recovery after it is not reproduced. A quoted member
//! compiles, and so do the other words.
//!
//! - An option type (`O: Option Zero,Key;`, in a variable, a global, a parameter or a return type, as any member): the
//!   words of [`PARAM_NAME_KEYWORDS`]. AL0105 (`'key' is a keyword`) for 21 of them; `begin`, `var` and `end` give a
//!   diagnostic of their own per place (`type_diagnostic`).
//! - The OptionMembers property of a table or table extension field (`OptionMembers = Zero,If;`): the seven words of
//!   [`OPTION_MEMBERS_KEYWORDS`], AL0105. `Key` and the rest of the 24 compile there.
//!
//! AL0105 for an option member named unquoted by one of the 24 parameter-name keywords in an option
//! type (`O: Option Zero,Key;`; `end`, `begin` and `var` take AL0104 or AL0519 by place,
//! `type_diagnostic`), or by one of seven words in a field's OptionMembers, at the word (al-runner
//! issue 8657, corpus must-not-compile 3560 to 3627). [`check`] skips files the parser did not accept; [`check_last_member`]
//! reads the one shape of them the corpus pins.

use super::{PARAM_NAME_KEYWORDS, push};
use crate::workspace::{Diagnostic, ObjKind, Workspace};
use al_syntax::{SyntaxKind, SyntaxNode, SyntaxToken, ast};

/// The words the AL compilers reject unquoted in the OptionMembers property; of 99 words measured, these seven give
/// AL0105 at the word, in a table and a table extension field, first or later in the list.
const OPTION_MEMBERS_KEYWORDS: [&str; 7] = [
    "if",
    "else",
    "true",
    "false",
    "pageextension",
    "profileextension",
    "tableextension",
];

/// The diagnostics for the option types `types` of object `oi` (its type references, from `declarations`) and the
/// OptionMembers properties of its fields, in source order.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, types: &[SyntaxNode], out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    for ty in types {
        let toks = significant(ty);
        let Some((first, members)) = toks.split_first() else {
            continue;
        };
        if !(first.kind() == SyntaxKind::Ident && first.text().eq_ignore_ascii_case("option")) {
            continue;
        }
        let place = match ty.parent().map(|p| p.kind()) {
            Some(SyntaxKind::ReturnSpec) => Place::Return,
            Some(SyntaxKind::Param) => Place::Parameter,
            Some(SyntaxKind::VarDecl) => Place::Variable,
            // An option inside another type (`array[2] of Option Zero,Key`): not measured, not judged.
            _ => continue,
        };
        for member in keyword_members(members, PARAM_NAME_KEYWORDS) {
            if let Some((at, code, message)) = type_diagnostic(&member, place) {
                push(out, ws, file, at, code, message);
            }
        }
    }
    if !matches!(ws.objects[oi].kind, ObjKind::Table | ObjKind::TableExtension) {
        return;
    }
    let properties = obj
        .syntax()
        .descendants()
        .filter_map(ast::Property::cast)
        .filter(|p| p.name().eq_ignore_ascii_case("optionmembers"));
    for property in properties {
        let in_field = property
            .syntax()
            .parent()
            .and_then(|b| b.parent())
            .and_then(ast::Section::cast)
            .is_some_and(|s| s.name().eq_ignore_ascii_case("field"));
        if !in_field {
            continue;
        }
        let Some(value) = property
            .syntax()
            .children()
            .find(|n| n.kind() == SyntaxKind::PropertyValue)
        else {
            continue;
        };
        for member in keyword_members(&significant(&value), &OPTION_MEMBERS_KEYWORDS) {
            let lower = member.word.text().to_ascii_lowercase();
            push(
                out,
                ws,
                file,
                member.word.text_range().start().into(),
                "AL0105",
                format!("Syntax error, identifier expected; '{lower}' is a keyword"),
            );
        }
    }
}

/// The one shape of a file the parser did not accept that the corpus pins: `begin` or `var`, unquoted, as the last member
/// of the option type of a local variable, after a comma (`O: Option Zero,Begin;`, must-not-compile 3562 and 3583). The
/// parser stops at the word (`parse_errors` holds its offset: the type ends at the comma and the parse error starts at
/// the next token) and the AL compilers give AL0104 `';' expected` there first. As the only member, and in a parameter, a
/// return type or a global, the last member is not measured and keeps main's answer.
pub(super) fn check_last_member(
    ws: &Workspace,
    oi: usize,
    types: &[SyntaxNode],
    parse_errors: &[usize],
    out: &mut Vec<Diagnostic>,
) {
    let file = ws.objects[oi].file;
    for ty in types {
        let in_local_var = ty.parent().is_some_and(|d| {
            d.kind() == SyntaxKind::VarDecl
                && d.ancestors()
                    .nth(2)
                    .is_some_and(|routine| ast::Routine::cast(routine).is_some())
        });
        let toks = significant(ty);
        let (Some(first), Some(last)) = (toks.first(), toks.last()) else {
            continue;
        };
        if !(in_local_var && first.kind() == SyntaxKind::Ident && first.text().eq_ignore_ascii_case("option")) {
            continue;
        }
        if last.kind() != SyntaxKind::Comma || toks.len() < 3 {
            continue;
        }
        let Some(word) = std::iter::successors(last.next_token(), |t| t.next_token()).find(|t| !t.kind().is_trivia())
        else {
            continue;
        };
        let at: usize = word.text_range().start().into();
        let is_word = word.kind() == SyntaxKind::Ident
            && (word.text().eq_ignore_ascii_case("begin") || word.text().eq_ignore_ascii_case("var"));
        if is_word && parse_errors.contains(&at) {
            push(out, ws, file, at, "AL0104", "Syntax error, ';' expected".to_string());
        }
    }
}

fn significant(n: &SyntaxNode) -> Vec<SyntaxToken> {
    n.descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
        .collect()
}

/// Where an option type is written; the AL compilers' first diagnostic for `begin`, `var` and `end` depends on it.
#[derive(Clone, Copy)]
enum Place {
    Variable,
    Parameter,
    Return,
}

/// One unquoted keyword member of a comma-separated list: whether it is the first member and the token after it.
struct Member {
    word: SyntaxToken,
    first: bool,
    next: Option<SyntaxToken>,
}

/// The first diagnostic the AL compilers give for `member` of an option type written at `place`, as (offset, code,
/// message), or `None` where this check does not judge it. Each cell is a must-not-compile case of corpus PR 1502
/// (al-runner issue 8657; the PR body lists them by place and position). `begin` and `var` as the last member stop this
/// parser already ([`check_last_member`]). The AL compiler fails with an internal error (AL0999 at the start of the file) for `var` as the first
/// member of a parameter's type and `end` as the first member of a parameter's or a return type's, which are not judged.
fn type_diagnostic(member: &Member, place: Place) -> Option<(usize, &'static str, String)> {
    let word = &member.word;
    let lower = word.text().to_ascii_lowercase();
    let at_word = word.text_range().start().into();
    let comma = member.next.as_ref().filter(|t| t.kind() == SyntaxKind::Comma);
    let at_comma = comma.map(|t| t.text_range().start().into());
    let expected = |what: &str| ("AL0104", format!("Syntax error, '{what}' expected"));
    let (at, (code, message)) = match (lower.as_str(), place) {
        ("begin" | "var", _) if comma.is_none() => return None,
        ("begin", Place::Parameter) => (at_word, expected(")")),
        ("begin", Place::Return) => (at_comma?, expected("end")),
        ("var", Place::Parameter) | ("end", Place::Parameter | Place::Return) if member.first => return None,
        ("var", Place::Return) => (
            at_comma?,
            ("AL0519", "',' is not valid value in this context.".to_string()),
        ),
        ("end", Place::Return) => (
            at_word,
            (
                "AL0519",
                format!("'{}' is not valid value in this context.", word.text()),
            ),
        ),
        ("begin" | "var" | "end", _) => (at_word, expected(";")),
        _ => (
            at_word,
            (
                "AL0105",
                format!("Syntax error, identifier expected; '{lower}' is a keyword"),
            ),
        ),
    };
    Some((at, code, message))
}

/// The members of a comma-separated list that are one unquoted word of `words`.
fn keyword_members(list: &[SyntaxToken], words: &[&str]) -> Vec<Member> {
    let comma = |t: &SyntaxToken| t.kind() == SyntaxKind::Comma;
    let mut out = Vec::new();
    for (i, one) in list.iter().enumerate() {
        let alone = (i == 0 || comma(&list[i - 1])) && list.get(i + 1).is_none_or(comma);
        if alone && one.kind() == SyntaxKind::Ident && words.contains(&one.text().to_ascii_lowercase().as_str()) {
            out.push(Member {
                word: one.clone(),
                first: i == 0,
                next: list.get(i + 1).cloned(),
            });
        }
    }
    out
}

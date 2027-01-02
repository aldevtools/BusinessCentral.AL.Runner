//! AL0107 for a section named, unquoted, by a word of [`PARAM_NAME_KEYWORDS`], the words the AL compiler rejects as a parameter
//! name: a table field `field(2; Area; Integer)` (al-runner issue 8630), and a page control, action, group, part or view, an enum
//! value, a report or query column or data item, a query filter, an xmlport element or attribute, a request page field, a table
//! key or field group, in the object or its extension where [`NAMED`] lists it (issue 8634). The AL compilers of the BC artifacts
//! of every supported major and a BC container give AL0107 (identifier expected) at the name first, for each of the 24 words in
//! each listed section; alc's recovery after it is not reproduced. A quoted name compiles, and so do the other words (`Local`,
//! `If`, `Exit`, `Keys`). Sections [`NAMED`] does not list (a page extension's repeater, cue group, label or view, a request page
//! group, a user control, an anchor such as `addafter(Key)`) are not judged.
//!
//! AL0107 for a section named, unquoted, by one of the keywords alc rejects as a parameter name, at
//! the name: a table or table extension field (`field(2; Integer)`, al-runner issue 8630) and the page, page
//! extension, enum, report, query, xmlport, key and field group sections its `NAMED` table lists
//! (`field(Key; Rec.Key)`, issue 8634). Corpus must-not-compile 3300-3323 (every word as a table field), 3327 (Key
//! as the second field of a table), 3324-3326 (a table extension field: Area, Key, Event; the other words are assumption `keyword-names-every-place`) and 3340-3408, 3700-3749 (every
//! word in every other section)

use super::{IDENTIFIER_EXPECTED, PARAM_NAME_KEYWORDS, push};
use crate::workspace::{Diagnostic, ObjKind, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::{SyntaxKind, SyntaxNode, SyntaxToken, ast};

/// The combinations of word and place that no pinned case holds. A compile refusal ends before any test runs, so it carries no
/// flagged-pass mark; the entry is named here so that deleting it at the pin names this check.
const _: Assumption = Assumption::KeywordNamesEveryPlace;

/// The sections whose name the corpus measures: the object kind, the section keyword and the place of the name among the
/// `;`-separated arguments.
const NAMED: &[(ObjKind, &str, usize)] = {
    use ObjKind::*;
    &[
        (Table, "field", 1),
        (TableExtension, "field", 1),
        (Table, "key", 0),
        (Table, "fieldgroup", 0),
        (TableExtension, "key", 0),
        (Page, "field", 0),
        (Page, "group", 0),
        (Page, "repeater", 0),
        (Page, "part", 0),
        (Page, "systempart", 0),
        (Page, "cuegroup", 0),
        (Page, "grid", 0),
        (Page, "fixed", 0),
        (Page, "label", 0),
        (Page, "action", 0),
        (Page, "actionref", 0),
        (Page, "separator", 0),
        (Page, "view", 0),
        (PageExtension, "field", 0),
        (PageExtension, "group", 0),
        (PageExtension, "part", 0),
        (PageExtension, "systempart", 0),
        (PageExtension, "grid", 0),
        (PageExtension, "fixed", 0),
        (PageExtension, "action", 0),
        (PageExtension, "actionref", 0),
        (PageExtension, "separator", 0),
        (Enum, "value", 1),
        (EnumExtension, "value", 1),
        (Report, "column", 0),
        (Report, "dataitem", 0),
        (Report, "field", 0),
        (ReportExtension, "column", 0),
        (ReportExtension, "dataitem", 0),
        (ReportExtension, "field", 0),
        (Query, "column", 0),
        (Query, "dataitem", 0),
        (Query, "filter", 0),
        (XmlPort, "fieldelement", 0),
        (XmlPort, "tableelement", 0),
        (XmlPort, "textelement", 0),
        (XmlPort, "fieldattribute", 0),
        (XmlPort, "textattribute", 0),
        (XmlPort, "field", 0),
    ]
};

/// AL0107 for each section of object `oi` that [`NAMED`] lists and that is named by such a word, in source order.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let o = &ws.objects[oi];
    for section in obj.syntax().descendants().filter_map(ast::Section::cast) {
        let keyword = section.name();
        let Some(&(.., at)) = NAMED
            .iter()
            .find(|(kind, kw, ..)| *kind == o.kind && keyword.eq_ignore_ascii_case(kw))
        else {
            continue;
        };
        if let Some(name) = keyword_name(section.syntax(), at) {
            push(
                out,
                ws,
                o.file,
                name.text_range().start().into(),
                "AL0107",
                IDENTIFIER_EXPECTED.to_string(),
            );
        }
    }
}

/// The name token of `section`, argument `at` of `(...; ...)`, when the argument is one unquoted word of
/// [`PARAM_NAME_KEYWORDS`].
fn keyword_name(section: &SyntaxNode, at: usize) -> Option<SyntaxToken> {
    let args = section.children().find(|n| n.kind() == SyntaxKind::SectionArgs)?;
    let mut toks = args
        .descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
        .skip(1);
    for _ in 0..at {
        toks.find(|t| t.kind() == SyntaxKind::Semicolon)?;
    }
    let name = toks.next()?;
    let ends = toks
        .next()
        .is_some_and(|t| matches!(t.kind(), SyntaxKind::Semicolon | SyntaxKind::RParen));
    let keyword =
        name.kind() == SyntaxKind::Ident && PARAM_NAME_KEYWORDS.contains(&name.text().to_ascii_lowercase().as_str());
    (ends && keyword).then_some(name)
}

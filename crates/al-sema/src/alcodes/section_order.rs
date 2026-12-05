//! AL0926 for a metadata section out of its place in an object body (al-runner issue 10370), and the three AL0104 of a
//! table whose body does not start with `fields`. The AL compiler 30.0 gives the same on every supported major (pinned
//! must-not-compile 1376, and 1500, whose `@expect` stops before the message's last sentence; corpus PR 1982 cases
//! 4200-4320, every pair of a kind's list in the wrong order and every section twice in 4257-4305):
//! - After the properties, an object's metadata sections come in the order of its kind's list ([`ORDER`]), each at most
//!   once, before any `var`, `protected var`, trigger or procedure. The metadata part ends at the first of those code
//!   members, or at the first listed section that is not later in the list than the one before it (4200 actions before
//!   layout, 4206 layout twice, 4208 sections after var). From there every listed section is AL0926 at its keyword, in
//!   order or not (4209 layout and actions after a trigger, 4213 actions, layout, views). The keyword is matched in any
//!   case and named lowercase (4218).
//! - A request page of a report, report extension or xmlport has its own list, `layout, actions`, checked on its own
//!   when the request page itself is in its place (4229-4232, 4235, 4238). A request page that is AL0926 has its inner
//!   order left unchecked (4306 after var, 4308 after rendering, 4309 twice, 4310 after a procedure).
//! - A table body whose first member after the properties is not `fields` gives `'fields' expected`, `'{' expected` and
//!   `'}' expected` at that member, the `[` of an attributed procedure (4247); the member then takes its own place in the
//!   order (4241 fieldgroups, 4242 and 4249 keys, 4243 var, 4244 trigger, 1376 procedure). A body with no member after the
//!   properties gives the first two at its `}` and the third at the token after it, or at the end of the file (4245
//!   empty, 4246 properties only, 4307 the next object's keyword). A table extension needs no `fields` (4251-4253).
//! - On the oldest supported major (runtime 16.1) an `analysisviews` section in its place is also AL0666 (4255, 4256,
//!   4311-4320). This check does not give it, and the AL0666 of features.rs has no row for it yet, so those cases are
//!   not checked.
//!
//! Sections a list does not name are left alone, and so are object kinds without a list. Like every check here, the
//! position is one of the parsed text, which is off after a report's dataset column (al-runner issue 8083).

use super::push;
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::{SyntaxKind, SyntaxNode, SyntaxToken, ast};

/// The section order of each object kind the probes measured, by the keyword alc names in the message. Not
/// `ObjKind`: it has no page customization, and the word must be the keyword.
const ORDER: &[(&str, &[&str])] = &[
    ("page", PAGE),
    ("pageextension", PAGE),
    ("pagecustomization", PAGE),
    ("report", REPORT),
    ("reportextension", REPORT),
    ("table", TABLE),
    ("tableextension", TABLE),
    ("xmlport", &["schema", "requestpage"]),
    ("query", &["elements"]),
];
const PAGE: &[&str] = &["layout", "actions", "views", "analysisviews"];
const REPORT: &[&str] = &["dataset", "requestpage", "rendering", "labels"];
const TABLE: &[&str] = &["fields", "keys", "fieldgroups"];
const REQUEST_PAGE: &[&str] = &["layout", "actions"];

/// AL0926 for each metadata section of object `oi` out of its place, and for a table the AL0104 of a missing `fields`.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    // Until corpus pull request 1982 is pinned. A compile refusal ends before any test runs, so it carries no
    // flagged-pass mark; naming the entry here makes its deletion at the pin lead to this check.
    let _rests_on = Assumption::SectionOrder;
    let file = ws.objects[oi].file;
    let kind = obj.kind();
    let Some(&(kind, list)) = ORDER.iter().find(|(k, _)| *k == kind) else {
        return;
    };
    let Some(body) = obj.syntax().children().find(|n| n.kind() == SyntaxKind::ObjectBody) else {
        return;
    };
    if kind == "table" {
        missing_fields(ws, file, &body, out);
    }
    body_order(ws, file, kind, list, &body, out);
}

/// AL0926 for the sections of `list` in `body` after its metadata part has ended, `kind` naming the object in the
/// message; the body of a request page section in its place is checked against [`REQUEST_PAGE`], and that of one out of
/// its place is not (4306, 4308-4310).
fn body_order(ws: &Workspace, file: usize, kind: &str, list: &[&str], body: &SyntaxNode, out: &mut Vec<Diagnostic>) {
    let mut last: Option<usize> = None;
    let mut ended = false;
    for member in body.children() {
        if is_code_member(&member) {
            ended = true;
            continue;
        }
        let Some(section) = ast::Section::cast(member.clone()) else {
            continue;
        };
        let name = section.name().to_ascii_lowercase();
        let Some(at) = list.iter().position(|s| *s == name) else {
            continue;
        };
        if !ended && last.is_none_or(|l| at > l) {
            last = Some(at);
            if name == "requestpage"
                && let Some(inner) = member.children().find(|n| n.kind() == SyntaxKind::ObjectBody)
            {
                body_order(ws, file, "requestpage", REQUEST_PAGE, &inner, out);
            }
        } else {
            ended = true;
            let message = format!(
                "The '{name}' section is not valid here. In a {kind} object, the expected section order is: {}. Metadata sections must appear before var declarations, triggers, and procedures.",
                list.join(", ")
            );
            push(out, ws, file, start_of(&member), "AL0926", message);
        }
    }
}

/// A `var` section, trigger or procedure: the members that end an object body's metadata part.
fn is_code_member(n: &SyntaxNode) -> bool {
    matches!(
        n.kind(),
        SyntaxKind::VarSection | SyntaxKind::Procedure | SyntaxKind::Trigger
    )
}

/// The three AL0104 of a table body whose first member after the properties is not `fields`: at that member, a listed
/// section, a `var` or a routine; or, with no member, the first two at the body's `}` and the third at the token after it.
fn missing_fields(ws: &Workspace, file: usize, body: &SyntaxNode, out: &mut Vec<Diagnostic>) {
    let (at, after) = match body.children().find(|n| n.kind() != SyntaxKind::Property) {
        Some(member) => {
            let section = ast::Section::cast(member.clone()).map(|s| s.name().to_ascii_lowercase());
            let replaces_fields = match section.as_deref() {
                Some("fields") => false,
                Some(name) => TABLE.contains(&name),
                None => is_code_member(&member),
            };
            if !replaces_fields {
                return;
            }
            (start_of(&member), start_of(&member))
        }
        None => {
            let Some(close) = body
                .children_with_tokens()
                .filter_map(|e| e.into_token())
                .find(|t| t.kind() == SyntaxKind::RBrace)
            else {
                return;
            };
            (close.text_range().start().into(), after_token(&close))
        }
    };
    for (offset, what) in [(at, "'fields'"), (at, "'{'"), (after, "'}'")] {
        push(
            out,
            ws,
            file,
            offset,
            "AL0104",
            format!("Syntax error, {what} expected"),
        );
    }
}

/// Where the first significant token of `n` starts.
fn start_of(n: &SyntaxNode) -> usize {
    ast::first_significant_green_token(n).map_or_else(|| n.text_range().start().into(), |t| t.start)
}

/// Where the first significant token after `t` starts, or the end of the file.
fn after_token(t: &SyntaxToken) -> usize {
    let mut next = t.next_token();
    while let Some(n) = next {
        if !n.kind().is_trivia() {
            return n.text_range().start().into();
        }
        next = n.next_token();
    }
    t.parent_ancestors()
        .last()
        .map_or_else(|| t.text_range().end().into(), |root| root.text_range().end().into())
}

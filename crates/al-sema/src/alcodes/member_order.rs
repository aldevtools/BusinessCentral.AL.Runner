//! The order of the members of an object body (al-runner issue 10375): AL0926 for a metadata section out of its place,
//! the three AL0104 of a table whose body does not start with `fields`, and the diagnostics of a property after a
//! member that is not a property. The AL compiler 30.0 gives the same on every supported major.
//!
//! Sections (pinned must-not-compile 1376, and 1500, whose `@expect` stops before the message's last sentence; corpus PR
//! 1982 cases 4200-4320, every pair of a kind's list in the wrong order and every section twice in 4257-4305):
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
//! Properties (corpus PR 1992 cases 4330-4420), in the object kinds of [`ORDER`] and [`OTHER_KINDS`], in the object's
//! body and in every body nested in it:
//! - A property after a section, trigger, procedure, control add-in event or enum value is AL0104 `'}' expected` and
//!   [`AL0198`] at its name (4330 after layout, 4342 a quoted name, 4363 after an attributed procedure, 4364 an enum
//!   value, 4367 a control add-in event, 4369-4380 nested bodies). alc then skips to the next object keyword, so it
//!   judges nothing more in the object: no later section, property or nested body (4337, 4343, 4344, 4411). The next
//!   object is judged as usual (4420, a second pair in a codeunit after it). Skipped text that holds an object
//!   keyword (`RunObject = page ...`) is not measured; this check gives the pair only.
//! - A property right after a var section, with only such properties between, is read as a variable declaration:
//!   AL0104 `':' expected`, AL0107 and AL0104 `';' expected` at its `=`, and the body goes on (4396 a text value, 4402
//!   two properties, 4405 protected var, 4406 an empty var, 4408 AL0926 after it, 4409 a pair after it, 4412-4419 the
//!   other kinds). Those three are the whole list for the values measured, text, boolean, integer, decimal and negative
//!   (4396-4401). Other values (a name, an option, a list) are not measured; this check gives the same three.
//! - The nested bodies measured are a page field, action and area, a table field and `fields`, a report data item and
//!   request page field, an xmlport table element, a query data item and an extension's `modify` (4369-4380). The
//!   other nested bodies (a cue group, a view, a report extension's `add`, ...) are judged the same way, unmeasured;
//!   a rejection there ends the run before any test, like a refusal.
//! - After an AL0926 in a body, no property in the rest of that body or in a body nested there is judged, a property
//!   right after var included (4381-4389, 4392, 4395); an AL0926 in a request page leaves the report's own members
//!   judged (4393, 4394). The table AL0104 of a missing `fields` leave them judged (4356).
//!
//! Sections a list does not name are left alone, and so are object kinds without a list or a measured property rule
//! (profile, permission set, entitlement, dotnet). Like every check here, the position is one of the parsed text, which
//! is off after a report's dataset column (al-runner issue 8083).

use super::{IDENTIFIER_EXPECTED, push};
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::{SyntaxKind, SyntaxNode, SyntaxToken, ast};
use std::ops::ControlFlow;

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
/// The object kinds without a section list whose property order the probes measured (4361-4368, 4412).
const OTHER_KINDS: &[&str] = &["codeunit", "enum", "enumextension", "interface", "controladdin"];

/// The text alc gives, with AL0104 `'}' expected`, at a property after a member that is not a property (4330).
pub(super) const AL0198: &str = "Expected one of the application object keywords (table, tableextension, page, pageextension, pagecustomization, profile, profileextension, codeunit, report, reportextension, xmlport, query, controladdin, dotnet, enum, enumextension, interface, permissionset, permissionsetextension, entitlement)";

/// The member-order diagnostics of object `oi`.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    // Until corpus pull requests 1982 and 1992 are pinned. A compile refusal ends before any test runs, so it carries
    // no flagged-pass mark; naming the entries here makes their deletion at the pin lead to this check.
    let _rests_on = [Assumption::SectionOrder, Assumption::PropertyAfterSection];
    let kind = obj.kind();
    let list = match ORDER.iter().find(|(k, _)| *k == kind) {
        Some(&(_, list)) => list,
        None if OTHER_KINDS.contains(&kind.as_str()) => &[],
        None => return,
    };
    let Some(body) = obj.body() else {
        return;
    };
    let walk = Walk {
        ws,
        file: ws.objects[oi].file,
    };
    if kind == "table" {
        walk.missing_fields(&body, out);
    }
    let _ = walk.members(&kind, list, &body, out);
}

/// One object's file, for the diagnostics of a walk over its bodies.
struct Walk<'a> {
    ws: &'a Workspace,
    file: usize,
}

impl Walk<'_> {
    /// Diagnostic `code` with `message` at byte `at` of the object's file.
    fn push(&self, at: usize, code: &'static str, message: String, out: &mut Vec<Diagnostic>) {
        push(out, self.ws, self.file, at, code, message);
    }

    /// The members of `body` in order: AL0926 for a section of `list` out of its place, `kind` naming the object or
    /// request page in the message, and the diagnostics of a late property. Nested bodies are walked in turn, a request
    /// page in its place against [`REQUEST_PAGE`] and every other one with no list. Breaks at a property that ends the
    /// object for alc.
    fn members(&self, kind: &str, list: &[&str], body: &SyntaxNode, out: &mut Vec<Diagnostic>) -> ControlFlow<()> {
        // `last`: the place in `list` of the last section in its place. `ended`: the metadata part has ended. `seen`: a
        // member other than a property came before. `after_var`: the last such member was a var section. `misplaced`:
        // an AL0926 was given in this body.
        let (mut last, mut ended, mut seen, mut after_var, mut misplaced) = (None, false, false, false, false);
        for member in body.children() {
            match member.kind() {
                SyntaxKind::Property if misplaced => {}
                SyntaxKind::Property if after_var => self.read_as_variable(&member, out),
                SyntaxKind::Property if seen => {
                    self.ends_object(&member, out);
                    return ControlFlow::Break(());
                }
                _ if is_code_member(&member) => {
                    (seen, ended, after_var) = (true, true, member.kind() == SyntaxKind::VarSection);
                }
                SyntaxKind::Section => {
                    (seen, after_var) = (true, false);
                    let Some(section) = ast::Section::cast(member.clone()) else {
                        continue;
                    };
                    let name = section.name().to_ascii_lowercase();
                    let at = list.iter().position(|s| *s == name);
                    if let Some(at) = at {
                        if ended || last.is_some_and(|l| at <= l) {
                            (ended, misplaced) = (true, true);
                            let message = format!(
                                "The '{name}' section is not valid here. In a {kind} object, the expected section order is: {}. Metadata sections must appear before var declarations, triggers, and procedures.",
                                list.join(", ")
                            );
                            self.push(start_of(&member), "AL0926", message, out);
                            continue;
                        }
                        last = Some(at);
                    }
                    if misplaced {
                        continue;
                    }
                    if let Some(inner) = section.body() {
                        let (inner_kind, inner_list) = match at {
                            Some(_) if name == "requestpage" => ("requestpage", REQUEST_PAGE),
                            _ => ("", &[][..]),
                        };
                        self.members(inner_kind, inner_list, &inner, out)?;
                    }
                }
                _ => {}
            }
        }
        ControlFlow::Continue(())
    }

    /// AL0104 `'}' expected` and AL0198 at the name of `property`, a property after a member that is not one.
    fn ends_object(&self, property: &SyntaxNode, out: &mut Vec<Diagnostic>) {
        let at = start_of(property);
        self.push(at, "AL0104", "Syntax error, '}' expected".into(), out);
        self.push(at, "AL0198", AL0198.into(), out);
    }

    /// The three diagnostics of `property` read as a variable declaration, at its `=`.
    fn read_as_variable(&self, property: &SyntaxNode, out: &mut Vec<Diagnostic>) {
        let Some(eq) = property
            .children_with_tokens()
            .filter_map(|e| e.into_token())
            .find(|t| t.kind() == SyntaxKind::Eq)
        else {
            return;
        };
        let at = eq.text_range().start().into();
        self.push(at, "AL0104", "Syntax error, ':' expected".into(), out);
        self.push(at, "AL0107", IDENTIFIER_EXPECTED.into(), out);
        self.push(at, "AL0104", "Syntax error, ';' expected".into(), out);
    }

    /// The three AL0104 of a table body whose first member after the properties is not `fields`: at that member, a
    /// listed section, a `var` or a routine; or, with no member, the first two at the body's `}` and the third at the
    /// token after it.
    fn missing_fields(&self, body: &SyntaxNode, out: &mut Vec<Diagnostic>) {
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
            self.push(offset, "AL0104", format!("Syntax error, {what} expected"), out);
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

/// Where the first significant token of `n` starts.
fn start_of(n: &SyntaxNode) -> usize {
    ast::first_significant_green_token(n).map_or_else(|| n.text_range().start().into(), |t| t.start)
}

/// Where the first significant token after `t` starts, or the end of the file.
fn after_token(t: &SyntaxToken) -> usize {
    match ast::next_significant_token(t) {
        Some(n) => n.text_range().start().into(),
        None => t
            .parent_ancestors()
            .last()
            .map_or_else(|| t.text_range().end().into(), |root| root.text_range().end().into()),
    }
}

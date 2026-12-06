//! The order of the members of an object body (al-runner issue 10375): AL0926 for a metadata section out of its place,
//! the three AL0104 of a table whose body does not start with `fields`, and the diagnostics of a property in a body
//! that takes no property or after a member that is not a property. The AL compiler 30.0 gives the same on every
//! supported major.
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
//! Properties (corpus PR 1992 cases 4330-4619), in the object kinds of [`ORDER`] and [`OTHER_KINDS`], in the object's
//! body and in the bodies nested in it. Each nested body follows the [`Grammar`] measured for its keyword in its
//! [`Context`]: the object kind, and whether it lies in the request page, in a view or in neither ([`BODIES`]):
//! - A `no_properties` body takes no property: a property anywhere in it is AL0104 `'}' expected` and [`AL0198`] at
//!   its name (the pair), first (4422 layout, 4430 actions, 4436 views, ...) or late (4421, 4429, 4435, ...).
//! - The object body and a `properties_first` body take properties before their other members: a property after a
//!   section, trigger, procedure, control add-in event or enum value is the pair (4330 after layout, 4342 a quoted
//!   name, 4363 after an attributed procedure, 4364 an enum value, 4367 a control add-in event, 4369-4380, 4421-4513
//!   and 4530-4595 the nested bodies, 4606-4616 a keyword under a second parent).
//! - After the pair alc skips to the next object keyword, so it judges nothing more in the object: no later section,
//!   property or nested body (4337, 4343, 4344, 4411). The next object is judged as usual (4420, a second pair in a
//!   codeunit after it). Skipped text that only holds strings, comments and names gives the pair only (4527, 4528,
//!   4529). Skipped text with a name that is an object keyword (`RunObject = page ...`, a `Codeunit` variable) gives
//!   more, which is not served, so the walk gives nothing more for the object.
//! - A property right after the object body's var section, with only such properties between, is read as a variable
//!   declaration, and the body goes on (4402 two properties, 4405 protected var, 4406 an empty var, 4408 AL0926 after
//!   it, 4409 a pair after it, 4412-4419 the other kinds). What it gives depends on its value ([`read_as_variable`]):
//!   a literal gives AL0104 `':' expected`, AL0107 and AL0104 `';' expected` at its `=` (4396-4401); names give the
//!   same three, then AL0104 `':' expected` and AL0107 at its `;` (4514-4517, 4520-4523, 4526, 4596-4603); a text
//!   with a `Comment` or `Locked` (true or false) gives the three at each `=` (4518, 4519, 4524, 4525, 4604, 4605).
//!   A name is any identifier but the words alc reads otherwise there in some position: [`PARAM_NAME_KEYWORDS`] and
//!   the access modifiers, and the object keywords, which no case measures. Every other keyword of the compiler's
//!   table reads as a name alone and first, in the middle and last in a list, the same on BC 27, 28 and 29 (4596 if,
//!   4597 this, 4598 downto, 4599 layout, 4600 public, 4601 integer, 4602 and 4603 in a list, 4617-4619 a type word
//!   alone, in the middle and first; the whole table, 134 words in 4 positions, in corpus PR 1992's evidence).
//! - After an AL0926 in a body, no property in the rest of that body or in a body nested there is judged, a property
//!   right after var included (4381-4389, 4392, 4395); an AL0926 in a request page leaves the report's own members
//!   judged (4393, 4394). The table AL0104 of a missing `fields` leave them judged (4356).
//!
//! Every other shape is not measured, and the walk gives nothing more for it and for the rest of its object, as before
//! this check: a property after a member in a body its context does not list (a key, a part, a column, an enum
//! value's body, a rendering's layout, a modify in a view's layout, a page customization view's layout, ...), a
//! property after a var section in a nested body, and any other value after the var section (a word alc reads
//! otherwise, a text with both a `Comment` and `Locked`, a permission set, a sorting, a date, a negative decimal, ...).
//! Sections a list does not name are left alone, and so are object kinds without a list or a measured property rule
//! (profile, permission set, entitlement, dotnet). Like every check here, the position is one of the parsed text,
//! which is off after a report's dataset column (al-runner issue 8083).

use super::{IDENTIFIER_EXPECTED, PARAM_NAME_KEYWORDS, push};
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

/// The part of an object a nested body lies in. A request page and a view each hold their own grammar: their
/// `layout` is another one than the object's.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Part {
    /// Outside any request page or view.
    Object,
    /// In the object's request page.
    RequestPage,
    /// In a view of a page, page extension or page customization.
    View,
}

/// Where a nested body lies: the object kind and the part of the object.
#[derive(Clone, Copy, PartialEq, Eq)]
struct Context<'k> {
    kind: &'k str,
    part: Part,
}

/// The nested bodies the probes measured in one context.
struct Bodies {
    context: Context<'static>,
    /// The keywords whose body takes no property, first or late.
    no_properties: &'static [&'static str],
    /// The keywords whose body takes properties before its other members.
    properties_first: &'static [&'static str],
}

/// Every measured context. Each keyword cites its cases: the property late, and for `no_properties` also first, in a
/// body of that keyword at any depth of the context. The parent is not part of the context: a body under a parent is a
/// chain of two measured steps, the parent's body and its own, which rule 3 of CLAUDE.md counts as measured; each keyword
/// measured under a second parent gives the same there (4512, 4513, 4606-4616). A keyword a context does not list is not
/// measured there.
const BODIES: &[Bodies] = &[
    Bodies {
        context: Context {
            kind: "page",
            part: Part::Object,
        },
        // layout 4421, 4422; actions 4429, 4430 (a cuegroup's: 4512, 4513); views 4435, 4436.
        no_properties: &["layout", "actions", "views"],
        // area 4371, 4431, 4434; group 4423, 4432; repeater 4424; cuegroup 4425; grid 4426; fixed 4427; usercontrol
        // 4428; field 4369, 4372; action 4370; fileuploadaction 4433; view 4437.
        properties_first: &[
            "area",
            "group",
            "repeater",
            "cuegroup",
            "grid",
            "fixed",
            "usercontrol",
            "field",
            "action",
            "fileuploadaction",
            "view",
        ],
    },
    Bodies {
        context: Context {
            kind: "pageextension",
            part: Part::Object,
        },
        // layout 4440, 4441; actions 4450, 4451 (a cuegroup's: 4615, 4616); views 4455, 4456; addafter 4442, 4443, 4452,
        // 4453, 4550, 4551; addbefore 4444, 4445, 4544, 4545, 4552, 4553; addfirst 4446, 4447, 4542, 4543, 4548, 4549;
        // addlast 4448, 4449, 4540, 4541, 4457, 4458.
        no_properties: &[
            "layout",
            "actions",
            "views",
            "addafter",
            "addbefore",
            "addfirst",
            "addlast",
        ],
        // modify 4379, 4454, 4556; field 4530-4533, 4535; group 4534, 4546; cuegroup 4614; action 4536-4539; view 4547.
        properties_first: &["modify", "field", "group", "cuegroup", "action", "view"],
    },
    Bodies {
        context: Context {
            kind: "pagecustomization",
            part: Part::Object,
        },
        // layout 4459, 4460; actions 4461, 4462; views 4557, 4558; addlast 4559, 4560 (a layout's: 4612; an actions':
        // 4613).
        no_properties: &["layout", "actions", "views", "addlast"],
        // view 4561.
        properties_first: &["view"],
    },
    Bodies {
        context: Context {
            kind: "page",
            part: Part::View,
        },
        // layout 4438, 4439.
        no_properties: &["layout"],
        properties_first: &[],
    },
    Bodies {
        context: Context {
            kind: "pageextension",
            part: Part::View,
        },
        // layout 4554, 4555.
        no_properties: &["layout"],
        properties_first: &[],
    },
    Bodies {
        context: Context {
            kind: "report",
            part: Part::Object,
        },
        // dataset 4463, 4464; rendering 4475, 4476.
        no_properties: &["dataset", "rendering"],
        // requestpage 4349; dataitem 4375, 4465, 4466.
        properties_first: &["requestpage", "dataitem"],
    },
    Bodies {
        context: Context {
            kind: "report",
            part: Part::RequestPage,
        },
        // layout 4467, 4468; actions 4471, 4472.
        no_properties: &["layout", "actions"],
        // area 4469, 4473; group 4470, 4595; field 4376; action 4474.
        properties_first: &["area", "group", "field", "action"],
    },
    Bodies {
        context: Context {
            kind: "reportextension",
            part: Part::Object,
        },
        // dataset 4477, 4478; rendering 4488, 4489; add 4479, 4480; addlast 4481, 4482; addfirst 4564, 4565; addafter
        // 4566, 4567; addbefore 4568, 4569.
        no_properties: &[
            "dataset",
            "rendering",
            "add",
            "addlast",
            "addfirst",
            "addafter",
            "addbefore",
        ],
        // requestpage 4352; modify 4483; dataitem 4562, 4563.
        properties_first: &["requestpage", "modify", "dataitem"],
    },
    Bodies {
        context: Context {
            kind: "reportextension",
            part: Part::RequestPage,
        },
        // layout 4484, 4485; actions 4579, 4580; addlast 4486, 4487, 4581, 4582; addafter 4572, 4573, 4584, 4585;
        // addfirst 4574, 4575, 4606, 4607; addbefore 4576, 4577, 4608, 4609.
        no_properties: &["layout", "actions", "addlast", "addafter", "addfirst", "addbefore"],
        // field 4570; group 4571, 4611; modify 4578, 4610; action 4583.
        properties_first: &["field", "group", "modify", "action"],
    },
    Bodies {
        context: Context {
            kind: "table",
            part: Part::Object,
        },
        // fields 4374, 4511; keys 4490, 4491; fieldgroups 4492, 4493.
        no_properties: &["fields", "keys", "fieldgroups"],
        // field 4373.
        properties_first: &["field"],
    },
    Bodies {
        context: Context {
            kind: "tableextension",
            part: Part::Object,
        },
        // fields 4494, 4495; keys 4497, 4498; fieldgroups 4499, 4500.
        no_properties: &["fields", "keys", "fieldgroups"],
        // field 4496; modify 4380.
        properties_first: &["field", "modify"],
    },
    Bodies {
        context: Context {
            kind: "xmlport",
            part: Part::Object,
        },
        // schema 4501, 4502.
        no_properties: &["schema"],
        // requestpage 4359, 4593; tableelement 4377; textelement 4503; fieldelement 4504; fieldattribute 4505;
        // textattribute 4510.
        properties_first: &[
            "requestpage",
            "tableelement",
            "textelement",
            "fieldelement",
            "fieldattribute",
            "textattribute",
        ],
    },
    Bodies {
        context: Context {
            kind: "xmlport",
            part: Part::RequestPage,
        },
        // layout 4506, 4507; actions 4589, 4590.
        no_properties: &["layout", "actions"],
        // area 4586, 4591; group 4587, 4594; field 4588; action 4592.
        properties_first: &["area", "group", "field", "action"],
    },
    Bodies {
        context: Context {
            kind: "query",
            part: Part::Object,
        },
        // elements 4508, 4509.
        no_properties: &["elements"],
        // dataitem 4378.
        properties_first: &["dataitem"],
    },
];

/// The access modifiers: alone or first in a list alc reads one as the start of a procedure, so the walk leaves them
/// unchecked in every position.
const MODIFIERS: &[&str] = &["internal", "local", "protected"];

/// Where a body takes properties, as measured for its keyword in its context ([`BODIES`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Grammar {
    /// No property at all.
    NoProperties,
    /// Properties before the other members: the object body and the `properties_first` keywords.
    PropertiesFirst,
    /// Not measured: a late property ends the walk with nothing given.
    Unmeasured,
}

/// The grammar of the body of section `keyword` in `context`.
fn grammar(context: Context, keyword: &str) -> Grammar {
    let bodies = BODIES.iter().find(|b| b.context == context);
    match bodies {
        Some(b) if b.no_properties.contains(&keyword) => Grammar::NoProperties,
        Some(b) if b.properties_first.contains(&keyword) => Grammar::PropertiesFirst,
        _ => Grammar::Unmeasured,
    }
}

/// Where a walk over a body's members stands.
#[derive(Clone, Copy, PartialEq, Eq)]
enum State {
    /// Only properties so far.
    Properties,
    /// The last member that is not a property was a var section.
    AfterVar,
    /// The last member that is not a property was a section, trigger or procedure.
    AfterMember,
    /// An AL0926 was given in this body: no property after it is judged.
    Misplaced,
}

/// A body the walk enters: `kind` names the object or the section keyword (and the AL0926 message), `list` is its
/// section order, `context` where it lies (its row in [`BODIES`]), and `top` marks the object body.
struct Body<'k> {
    kind: &'k str,
    list: &'static [&'static str],
    grammar: Grammar,
    context: Context<'k>,
    top: bool,
}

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
    let top = Body {
        kind: &kind,
        list,
        grammar: Grammar::PropertiesFirst,
        context: Context {
            kind: &kind,
            part: Part::Object,
        },
        top: true,
    };
    let _ = walk.members(&top, &body, out);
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

    /// The members of `body` in order: AL0926 for a section of its list out of its place, and the diagnostics of a
    /// property its grammar does not take there. Nested bodies are walked in turn, a request page in its place against
    /// [`REQUEST_PAGE`] and every other one with no list. Breaks at a property that ends the object for alc, and at a
    /// shape no case measures.
    fn members(&self, body: &Body, node: &SyntaxNode, out: &mut Vec<Diagnostic>) -> ControlFlow<()> {
        // `last`: the place in the list of the last section in its place, or past the list once the metadata part ended.
        let (mut last, mut state) = (None, State::Properties);
        for member in node.children() {
            match member.kind() {
                SyntaxKind::Property => match (state, body.grammar) {
                    (State::Misplaced, _) | (State::Properties, Grammar::PropertiesFirst | Grammar::Unmeasured) => {}
                    (_, Grammar::NoProperties) | (State::AfterMember, Grammar::PropertiesFirst) => {
                        self.ends_object(&member, out);
                        return ControlFlow::Break(());
                    }
                    (State::AfterVar, _) if body.top => self.read_as_variable(&member, out)?,
                    _ => return ControlFlow::Break(()),
                },
                _ if is_code_member(&member) => {
                    last = Some(body.list.len());
                    if state != State::Misplaced {
                        state = if member.kind() == SyntaxKind::VarSection {
                            State::AfterVar
                        } else {
                            State::AfterMember
                        };
                    }
                }
                SyntaxKind::Section => {
                    let Some(section) = ast::Section::cast(member.clone()) else {
                        continue;
                    };
                    let name = section.name().to_ascii_lowercase();
                    let at = body.list.iter().position(|s| *s == name);
                    if let Some(at) = at {
                        if last.is_some_and(|l| at <= l) {
                            (last, state) = (Some(body.list.len()), State::Misplaced);
                            let message = format!(
                                "The '{name}' section is not valid here. In a {} object, the expected section order is: {}. Metadata sections must appear before var declarations, triggers, and procedures.",
                                body.kind,
                                body.list.join(", ")
                            );
                            self.push(start_of(&member), "AL0926", message, out);
                            continue;
                        }
                        last = Some(at);
                    }
                    if state == State::Misplaced {
                        continue;
                    }
                    state = State::AfterMember;
                    if let Some(inner) = section.body() {
                        let nested = Body {
                            kind: &name,
                            list: if at.is_some() && name == "requestpage" {
                                REQUEST_PAGE
                            } else {
                                &[]
                            },
                            grammar: grammar(body.context, &name),
                            context: Context {
                                part: match name.as_str() {
                                    "requestpage" => Part::RequestPage,
                                    "view" => Part::View,
                                    _ => body.context.part,
                                },
                                ..body.context
                            },
                            top: false,
                        };
                        self.members(&nested, &inner, out)?;
                    }
                }
                _ => {}
            }
        }
        ControlFlow::Continue(())
    }

    /// AL0104 `'}' expected` and AL0198 at the name of `property`, a property its body does not take there, unless the
    /// text alc skips after it holds an object keyword, which no case serves.
    fn ends_object(&self, property: &SyntaxNode, out: &mut Vec<Diagnostic>) {
        if skips_an_object_keyword(property) {
            return;
        }
        let at = start_of(property);
        self.push(at, "AL0104", "Syntax error, '}' expected".into(), out);
        self.push(at, "AL0198", AL0198.into(), out);
    }

    /// The diagnostics of `property`, right after a var section, read as a variable declaration: the three at its `=`
    /// for a literal, then AL0104 `':' expected` and AL0107 at its `;` for names, or the three at each `=` for a text
    /// with a `Comment` or `Locked` (4396-4401, 4514-4526). Breaks with nothing given for any other value.
    fn read_as_variable(&self, property: &SyntaxNode, out: &mut Vec<Diagnostic>) -> ControlFlow<()> {
        let own = |kind| significant_tokens(property).find(|t| t.kind() == kind);
        let (Some(eq), Some(semicolon)) = (own(SyntaxKind::Eq), own(SyntaxKind::Semicolon)) else {
            return ControlFlow::Break(());
        };
        let value: Vec<SyntaxToken> = property
            .children()
            .find(|n| n.kind() == SyntaxKind::PropertyValue)
            .map(|v| significant_tokens(&v).collect())
            .unwrap_or_default();
        let three = |at: &SyntaxToken, out: &mut Vec<Diagnostic>| {
            let at = at.text_range().start().into();
            self.push(at, "AL0104", "Syntax error, ':' expected".into(), out);
            self.push(at, "AL0107", IDENTIFIER_EXPECTED.into(), out);
            self.push(at, "AL0104", "Syntax error, ';' expected".into(), out);
        };
        match read_value(&value) {
            Some(Value::Literal) => three(&eq, out),
            Some(Value::Names) => {
                three(&eq, out);
                let at = semicolon.text_range().start().into();
                self.push(at, "AL0104", "Syntax error, ':' expected".into(), out);
                self.push(at, "AL0107", IDENTIFIER_EXPECTED.into(), out);
            }
            Some(Value::TextWithAttribute(second)) => {
                three(&eq, out);
                three(&second, out);
            }
            None => return ControlFlow::Break(()),
        }
        ControlFlow::Continue(())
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
                let Some(close) = significant_tokens(body).find(|t| t.kind() == SyntaxKind::RBrace) else {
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

/// The value classes of a property right after a var section that the probes measured.
enum Value {
    /// A text, an integer, a decimal, a boolean or a negative integer (4396-4401).
    Literal,
    /// Names, one or a comma-separated list (4514-4517, 4520, 4521, 4596-4603, 4617-4619).
    Names,
    /// A text with a `Comment` or `Locked` (true or false), holding the second `=` (4518, 4519, 4604).
    TextWithAttribute(SyntaxToken),
}

/// The measured class of the value tokens `v`, or `None`.
fn read_value(v: &[SyntaxToken]) -> Option<Value> {
    let word = |t: &SyntaxToken, w: &str| t.kind() == SyntaxKind::Ident && t.text().eq_ignore_ascii_case(w);
    let boolean = |t: &SyntaxToken| word(t, "true") || word(t, "false");
    let is = |t: &SyntaxToken, kind| t.kind() == kind;
    match v {
        [t] if boolean(t)
            || matches!(
                t.kind(),
                SyntaxKind::StringLit | SyntaxKind::Integer | SyntaxKind::Decimal
            ) =>
        {
            Some(Value::Literal)
        }
        [minus, n] if is(minus, SyntaxKind::Minus) && is(n, SyntaxKind::Integer) => Some(Value::Literal),
        [text, comma, attribute, eq, x]
            if is(text, SyntaxKind::StringLit)
                && is(comma, SyntaxKind::Comma)
                && is(eq, SyntaxKind::Eq)
                && ((word(attribute, "Comment") && is(x, SyntaxKind::StringLit))
                    || (word(attribute, "Locked") && boolean(x))) =>
        {
            Some(Value::TextWithAttribute(eq.clone()))
        }
        _ if v.len() % 2 == 1
            && v.iter().enumerate().all(|(i, t)| match i % 2 {
                0 => {
                    matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent)
                        && !MODIFIERS
                            .iter()
                            .chain(PARAM_NAME_KEYWORDS)
                            .copied()
                            .chain(object_keywords())
                            .any(|w| name_is(t, w))
                }
                _ => is(t, SyntaxKind::Comma),
            }) =>
        {
            Some(Value::Names)
        }
        _ => None,
    }
}

/// The object keywords, as AL0198 lists them.
fn object_keywords() -> impl Iterator<Item = &'static str> {
    let list = AL0198.split_once('(').and_then(|(_, rest)| rest.strip_suffix(')'));
    list.unwrap_or_default().split(", ")
}

/// Whether name token `t`, quotes stripped, is `word` in any case.
fn name_is(t: &SyntaxToken, word: &str) -> bool {
    t.text().trim_matches('"').eq_ignore_ascii_case(word)
}

/// Whether the text from `property` to the end of its object holds a name that is an object keyword: alc's skip to
/// the next object keyword then stops inside the object, which no case serves (4527-4529 hold none).
fn skips_an_object_keyword(property: &SyntaxNode) -> bool {
    let Some(object) = property.ancestors().find(|n| n.kind() == SyntaxKind::Object) else {
        return false;
    };
    let from = property.text_range().start();
    significant_tokens_deep(&object)
        .filter(|t| t.text_range().start() >= from)
        .filter(|t| matches!(t.kind(), SyntaxKind::Ident | SyntaxKind::QuotedIdent))
        .any(|t| object_keywords().any(|w| name_is(&t, w)))
}

/// The tokens of `n`'s own children that are not trivia.
fn significant_tokens(n: &SyntaxNode) -> impl Iterator<Item = SyntaxToken> {
    n.children_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
}

/// The tokens under `n`, at any depth, that are not trivia.
fn significant_tokens_deep(n: &SyntaxNode) -> impl Iterator<Item = SyntaxToken> {
    n.descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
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

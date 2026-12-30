//! A page method named like one of the page's own procedures: which of the two a site names (the checker) and which
//! of those sites the lowering runs, assumes or refuses. The one owner of that rule (al-runner issues 8452, 12339).
//! Entry points: `platform_beside_own` for every method but `Caption`; `caption_names_platform`, `caption_gate` and
//! `request_page_caption_refusal` for `Caption` (pages/lifecycle/CurrPageCaptionOwn*.al, cells at [`measured`]).

use al_builtins::assumptions::Assumption;
use al_syntax::ast;
use al_syntax::{SyntaxKind, SyntaxNode};

use crate::workspace::{ObjKind, Workspace};

// ---- Other methods ----
//
// A procedure named like a platform method does not hide it from `CurrPage` in the code of the page or of a page
// extension, whatever its access modifier, attributes, return value or the number of procedures of the name. In page
// code `Close`, `SetTableView`, `SetRecord` and `GetRecord` run the own procedure, whatever record the call passes, and
// `Activate` runs it where [`page_code_activate_names_platform`] says no. Bare calls run the procedure (bare
// `Update(false)` apart). So do page variables, apart from `SetSelectionFilter`
// ([`page_variable_selection`]). The cells are those of assumption own-procedure-beside-page-method; the page type never
// changed an answer.

/// The methods `CurrPage` runs beside an own procedure of the name, each with the fewest and most arguments the
/// platform method takes.
const PLATFORM_IN_ALL_CODE: [(&str, usize, usize); 6] = [
    ("saverecord", 0, 0),
    ("update", 0, 1),
    ("setselectionfilter", 1, 1),
    ("objectid", 0, 1),
    ("run", 0, 0),
    ("runmodal", 0, 0),
];

/// Those `CurrPage` runs so in page extension code only; page code runs the own procedure.
const PLATFORM_IN_EXTENSION_CODE: [(&str, usize, usize); 5] = [
    ("activate", 0, 1),
    ("close", 0, 0),
    ("settableview", 1, 1),
    ("setrecord", 1, 1),
    ("getrecord", 1, 1),
];

/// How a site beside an own procedure of the same name reaches the platform method.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum BesideOwn {
    /// `CurrPage.SaveRecord()` on a ListPart beside an internal procedure (corpus:"PAG CurrPageSaveRecor Tests"/SaveRecordPublishesAutoSplitKeyToBoundSubscriber, page
    /// corpus:page:"Probe Auto Split Lines", corpus:page:"Probe Auto Split Lines"/SaveRecord).
    Pinned,
    /// BC runs the platform method.
    Platform,
    /// `Update` with one argument beside an own `Update` of another type: the argument type picks between the two.
    Overload,
}

/// Whether `member` named in the code of `code_obj` (a page or page extension) beside own procedures of that name
/// reaches the platform method. `node` is the call, its callee, or a name read without parentheses; `currpage` whether
/// the receiver is `CurrPage` (else the name is bare). None keeps the procedure lookup.
pub(crate) fn platform_beside_own(
    ws: &Workspace,
    code_obj: usize,
    member: &str,
    node: &SyntaxNode,
    currpage: bool,
) -> Option<BesideOwn> {
    let pinned = currpage
        && call_args(node) == Some(0)
        && ws.objects[code_obj].kind == ObjKind::Page
        && member.eq_ignore_ascii_case("SaveRecord")
        && has_internal_save_record(ws, code_obj)
        && page_type(ws, code_obj).eq_ignore_ascii_case("ListPart");
    if pinned {
        return Some(BesideOwn::Pinned);
    }
    measured_beside_own(ws, code_obj, member, node, currpage)
}

/// The measured cells of [`platform_beside_own`].
fn measured_beside_own(
    ws: &Workspace,
    code_obj: usize,
    member: &str,
    node: &SyntaxNode,
    currpage: bool,
) -> Option<BesideOwn> {
    let args = call_args(node);
    let (page, extension) = match ws.objects[code_obj].kind {
        ObjKind::Page => (code_obj, false),
        ObjKind::PageExtension => (ws.extension_target(code_obj)?, true),
        _ => return None,
    };
    // Every bare call of a page asks: a name no cell measured skips the routine scan.
    let &(name, fewest, most) = PLATFORM_IN_ALL_CODE
        .iter()
        .chain(
            PLATFORM_IN_EXTENSION_CODE
                .iter()
                .filter(|(m, ..)| extension || *m == "activate"),
        )
        .find(|(m, ..)| member.eq_ignore_ascii_case(m))?;
    // The procedures of the name the code sees.
    let own: Vec<(usize, ast::Routine)> = std::iter::once(code_obj)
        .chain(extension.then_some(page))
        .flat_map(|o| {
            ws.object_ast(o)
                .routines()
                .filter(|r| !r.is_trigger() && r.name().eq_ignore_ascii_case(member))
                .filter(|r| o == code_obj || !r.is_local())
                .map(move |r| (o, r))
                .collect::<Vec<_>>()
        })
        .collect();
    // Where no own procedure takes a count the platform method takes, the platform forms are already candidates
    // (`Checker`'s member lookup): main's answer, no mark. No own procedure at all is the same case.
    let takes = |least: usize, most: usize| own.iter().any(|(_, r)| (least..=most).contains(&r.params().count()));
    if !takes(fewest, most) {
        return None;
    }
    let one_param: Vec<&(usize, ast::Routine)> = own.iter().filter(|(_, r)| r.params().count() == 1).collect();
    let param_type = |r: &ast::Routine| {
        r.params()
            .next()
            .and_then(|p| p.type_ref())
            .map(|t| t.text().to_string())
    };
    let all_boolean = one_param.iter().all(|(_, r)| {
        r.params().all(|p| !p.is_var()) && param_type(r).is_some_and(|t| t.eq_ignore_ascii_case("Boolean"))
    });
    // `Update()` and `Activate()` beside own procedures of the name that all take one Boolean (corpus PR 3022).
    if args.unwrap_or(0) == 0 && !takes(0, 0) {
        let measured = currpage && args == Some(0) && matches!(name, "update" | "activate") && all_boolean;
        return measured.then_some(BesideOwn::Platform);
    }
    if name == "activate" {
        let platform = extension || page_code_activate_names_platform(args.unwrap_or(0), takes(0, 0));
        return (currpage && all_boolean && platform).then_some(BesideOwn::Platform);
    }
    if name == "update" && args == Some(1) {
        if !currpage {
            // Bare `Update(false)`: one own `local` `Update()` of the page, nothing else of the name.
            let [(_, r)] = &own[..] else {
                return None;
            };
            let plain = r.params().next().is_none()
                && r.return_type().is_none()
                && r.return_name().is_none()
                && r.attributes().next().is_none();
            return (!extension && r.is_local() && plain).then_some(BesideOwn::Platform);
        }
        // Only the platform method takes one argument, or every own one takes the Boolean it takes: the platform method.
        if all_boolean {
            return Some(BesideOwn::Platform);
        }
        // The argument's type picks between `Update(Boolean)` and an own `Update(Integer)` or `Update(Text)`.
        let typed = one_param.iter().all(|(o, r)| {
            r.return_type().is_none()
                && r.params().all(|p| !p.is_var())
                && param_type(r).is_some_and(|t| t.eq_ignore_ascii_case("Integer") || t.eq_ignore_ascii_case("Text"))
                && if extension {
                    *o == code_obj && r.is_local()
                } else {
                    !(r.is_protected() || r.is_internal())
                }
        });
        return typed.then_some(BesideOwn::Overload);
    }
    let platform_form = match args {
        Some(n) => n == fewest,
        // Without parentheses: the argumentless methods a cell writes that way.
        None => fewest == 0,
    };
    // Measured with own parameters of record type only: `var` or by value, the page's table or another, temporary or not.
    let records = fewest == 0
        || one_param
            .iter()
            .all(|(_, r)| param_type(r).is_some_and(|t| t.to_ascii_lowercase().starts_with("record ")));
    (currpage && platform_form && records).then_some(BesideOwn::Platform)
}

/// Whether `CurrPage.Activate` with `args` arguments in page code runs the platform method; `parameterless` says that an
/// own `Activate()` exists, and every other own one takes a Boolean. An own procedure runs where its parameters match the
/// call, but beside an own `Activate()` the call `Activate(true)` is the platform method, also when an own
/// `Activate(Boolean)` exists.
fn page_code_activate_names_platform(args: usize, parameterless: bool) -> bool {
    (args == 1) == parameterless
}

/// Whether `P.member(R)` on a page variable picks between the page's own procedures and the platform method by the type of
/// the argument: `SetSelectionFilter` only, the one method measured through a variable.
pub(crate) fn page_variable_selection(member: &str, node: &SyntaxNode) -> bool {
    member.eq_ignore_ascii_case("SetSelectionFilter") && call_args(node) == Some(1)
}

/// Whether code of `code_obj` can reach a procedure object `declared_in` declares: a `local` one only its own object's.
pub(crate) fn reachable(code_obj: usize, declared_in: usize, local: bool) -> bool {
    declared_in == code_obj || !local
}

/// Whether page `page` or one of its extensions declares a `SetSelectionFilter` with one parameter.
pub(crate) fn declares_selection(ws: &Workspace, page: usize) -> bool {
    selections(ws, page).next().is_some()
}

/// Whether code of `code_obj` can reach one of them, so that the argument type picks ([`page_variable_selection`]).
pub(crate) fn reaches_selection(ws: &Workspace, page: usize, code_obj: usize) -> bool {
    selections(ws, page).any(|(o, local)| reachable(code_obj, o, local))
}

/// The declaring object and `local`-ness of each one-parameter `SetSelectionFilter` of `page` and its extensions.
fn selections(ws: &Workspace, page: usize) -> impl Iterator<Item = (usize, bool)> {
    std::iter::once(page)
        .chain(ws.extensions_of(page).iter().copied())
        .flat_map(move |o| {
            ws.object_ast(o)
                .routines()
                .filter(|r| {
                    !r.is_trigger() && r.name().eq_ignore_ascii_case("SetSelectionFilter") && r.params().count() == 1
                })
                .map(move |r| (o, r.is_local()))
                .collect::<Vec<_>>()
        })
}

// ---- Caption ----
//
// BC 27, 28 and 29 (corpus PR 1456, pinned: pages/lifecycle/CurrPageCaptionOwn*.al): beside page procedures named
// Caption, every `CurrPage.Caption` form is the platform method; a bare or page-variable call with one argument is the
// platform setter; a call without arguments names the own parameterless procedure the code sees, and the platform getter
// where it sees none. Compile facts: must-not-compile 3210-3215 of that PR.

/// How a site names `Caption`.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum CaptionReceiver {
    CurrPage,
    /// A variable of the page type (`P.Caption`).
    PageVariable,
    /// `Caption` without a receiver in the page's or a page extension's code.
    Bare,
}

/// A procedure named Caption of a page or of one of its page extensions.
pub(crate) struct OwnCaption {
    /// The page or page extension that declares it.
    pub declared_in: usize,
    routine: ast::Routine,
}

impl OwnCaption {
    fn parameterless(&self) -> bool {
        self.routine.params().next().is_none()
    }
}

/// The procedures named Caption of page `page` and of its page extensions.
pub(crate) fn own_captions(ws: &Workspace, page: usize) -> Vec<OwnCaption> {
    std::iter::once(page)
        .chain(ws.extensions_of(page).iter().copied())
        .flat_map(|o| {
            ws.object_ast(o)
                .routines()
                .filter(|r| !r.is_trigger() && r.name().eq_ignore_ascii_case("Caption"))
                .map(move |routine| OwnCaption {
                    declared_in: o,
                    routine,
                })
                .collect::<Vec<_>>()
        })
        .collect()
}

/// Whether a `Caption` site names the platform method `Page.Caption` rather than one of the page's procedures `own`
/// (not empty). `call_args` is the argument count of a call, None for a form without parentheses; `code_obj` the
/// object whose code holds the site. A form without parentheses, or a call with two or more arguments, of a bare name
/// or a page variable keeps the procedure lookup it had before (the lowering's gate refuses it unless it names a
/// parameterless own procedure).
pub(crate) fn caption_names_platform(
    ws: &Workspace,
    receiver: CaptionReceiver,
    call_args: Option<usize>,
    own: &[OwnCaption],
    code_obj: usize,
) -> bool {
    match (receiver, call_args) {
        (CaptionReceiver::CurrPage, _) => true,
        (_, None) => false,
        (_, Some(0)) => !own.iter().any(|o| o.parameterless() && sees(ws, receiver, code_obj, o)),
        (_, Some(1)) => true,
        (_, Some(_)) => false,
    }
}

/// Whether code of `code_obj` naming `Caption` through `receiver` sees procedure `o`: a bare name sees the procedures
/// of its own object and, in a page extension, of the extended page (corpus:"CPC Own Caption Ext Tests"/OwnInBaseCodeInExtension_AssignAndRead_Observed, corpus:"CPC Own Caption Ext Tests"/CodeInBaseOwnInExtension_AssignAndRead_Observed: the base
/// page's bare `Caption()` reads the platform caption beside a procedure only its extension declares).
fn sees(ws: &Workspace, receiver: CaptionReceiver, code_obj: usize, o: &OwnCaption) -> bool {
    match receiver {
        CaptionReceiver::Bare => o.declared_in == code_obj || ws.extension_target(code_obj) == Some(o.declared_in),
        _ => true,
    }
}

/// The lowering's gate for builtin `id` called from `code_obj`: the assumption it marks where a platform page method is
/// reached beside an own procedure of the name, or the refusal of the one form no cell measured.
pub(crate) fn beside_own_gate(
    ws: &Workspace,
    code_obj: usize,
    id: &str,
    currpage: bool,
    node: &SyntaxNode,
) -> Result<Option<Assumption>, String> {
    let Some(member) = id.strip_prefix("Page.").and_then(|m| m.split('#').next()) else {
        return Ok(None);
    };
    // Page code, `CurrPage.SaveRecord()` beside an own `internal` `SaveRecord`: pinned on a ListPart, measured on a
    // CardPart (assumption own-procedure-beside-page-method). No cell has another page type.
    if member.eq_ignore_ascii_case("SaveRecord")
        && currpage
        && call_args(node) == Some(0)
        && ws.objects[code_obj].kind == ObjKind::Page
        && has_internal_save_record(ws, code_obj)
        && !["ListPart", "CardPart"]
            .iter()
            .any(|t| page_type(ws, code_obj).eq_ignore_ascii_case(t))
    {
        return Err(
            "CurrPage.SaveRecord() on a page other than a ListPart that declares an internal SaveRecord \
             procedure (which one BC calls is pinned on a ListPart only)"
                .to_string(),
        );
    }
    Ok(match platform_beside_own(ws, code_obj, member, node, currpage) {
        None | Some(BesideOwn::Pinned) => None,
        Some(BesideOwn::Platform | BesideOwn::Overload) => Some(Assumption::OwnProcedureBesidePageMethod),
    })
}

/// Whether page `page` declares an `internal` parameterless `SaveRecord`.
fn has_internal_save_record(ws: &Workspace, page: usize) -> bool {
    ws.object_ast(page).routines().any(|r| {
        !r.is_trigger() && r.name().eq_ignore_ascii_case("SaveRecord") && r.is_internal() && r.params().next().is_none()
    })
}

/// The argument count of call `node`, or of the call whose callee `node` is; None for a form without parentheses.
pub(crate) fn call_args(node: &SyntaxNode) -> Option<usize> {
    Some(
        call_of(node)?
            .children()
            .find(|n| n.kind() == SyntaxKind::ArgList)
            .map_or(0, |a| a.children().count()),
    )
}

/// `node` itself where it is a call, else the call whose callee it is.
fn call_of(node: &SyntaxNode) -> Option<SyntaxNode> {
    match node.kind() {
        SyntaxKind::CallExpr => Some(node.clone()),
        _ => node
            .parent()
            .filter(|p| p.kind() == SyntaxKind::CallExpr && p.first_child().as_ref() == Some(node)),
    }
}

/// What the lowering does with a `Caption` site.
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum CaptionGate {
    /// The resolution main gave: no procedure named Caption, or a parameterless own procedure named by a bare name or
    /// a page variable without arguments (`Caption()`, `Caption`, `P.Caption()`, `P.Caption`), the forms BC calls it
    /// in (corpus:"CPC Own Public Tests"/OwnPublic_PageVariableCalls_Observed, corpus:"CPC Own Access Tests"/OwnInternal_PageVariableCall_Observed, corpus:"CPC Own Caption Ext Tests"/OwnInBaseCodeInExtension_AssignAndRead_Observed, corpus:"CPC Own Caption Ext Tests"/OwnAndCodeInExtension_AssignAndRead_Observed).
    Keep,
    /// A pinned form of the platform method beside the own procedure ([`measured`]): the checker's resolution runs.
    Platform,
    Refuse(String),
}

/// The lowering's gate for `Caption` named through `receiver` at `node` (the call, or the member or name read or
/// assigned) in the code of `code_obj`, on page `page`. `platform` is whether the checker named the platform method;
/// `proc` the procedure it named instead, as (declaring object, offset of its routine node).
pub(crate) fn caption_gate(
    ws: &Workspace,
    code_obj: usize,
    page: usize,
    receiver: CaptionReceiver,
    node: &SyntaxNode,
    platform: bool,
    proc: Option<(usize, usize)>,
) -> CaptionGate {
    let own = own_captions(ws, page);
    if own.is_empty() {
        return CaptionGate::Keep;
    }
    let unseen_proc = receiver == CaptionReceiver::Bare
        && proc.is_some_and(|(d, _)| {
            !own.iter()
                .any(|o| o.declared_in == d && sees(ws, receiver, code_obj, o))
        });
    if unseen_proc {
        return CaptionGate::Refuse(refusal(node));
    }
    if !(receiver == CaptionReceiver::CurrPage || platform) {
        return if names_parameterless_own_without_argument(&own, proc, node) {
            CaptionGate::Keep
        } else {
            CaptionGate::Refuse(refusal(node))
        };
    }
    if measured(ws, code_obj, page, receiver, node, &own) {
        CaptionGate::Platform
    } else {
        CaptionGate::Refuse(refusal(node))
    }
}

/// Whether `proc` is a parameterless procedure of `own` and the site at `node` passes no argument: a call without
/// arguments, or a name read without parentheses that is not the target of an assignment (which alc reads as a call
/// with one argument, corpus:"Probe Property Assign Forms"/Y29_HttpClient_AssignForms).
fn names_parameterless_own_without_argument(
    own: &[OwnCaption],
    proc: Option<(usize, usize)>,
    node: &SyntaxNode,
) -> bool {
    let Some((object, offset)) = proc else { return false };
    let parameterless_own = own.iter().any(|o| {
        o.declared_in == object && usize::from(o.routine.syntax().text_range().start()) == offset && o.parameterless()
    });
    let assign_target = node
        .parent()
        .is_some_and(|p| p.kind() == SyntaxKind::AssignStmt && p.first_child().as_ref() == Some(node));
    let no_argument = match call_args(node) {
        Some(n) => n == 0,
        None => !assign_target,
    };
    parameterless_own && no_argument
}

fn refusal(node: &SyntaxNode) -> String {
    format!(
        "`{}` beside a page procedure named Caption, in a form BC was not measured on (the pinned forms are on Card \
         and List pages, one procedure of a measured signature, the triggers the probe used)",
        node.text().to_string().trim()
    )
}

/// The signatures of the own procedure the probe measured (corpus:page:"CPC Own Public Text"/Caption, corpus:page:"CPC Own Integer"/Caption,
/// corpus:page:"CPC Own Local Text"/Caption, corpus:page:"CPC Own Protected Text"/Caption, corpus:page:"CPC Own Internal Text"/Caption, corpus:page:"CPC Own No Return"/Caption, corpus:page:"CPC Own Local No Return"/Caption, corpus:page:"CPC Own Text Parameter"/Caption).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum OwnShape {
    PublicText,
    LocalText,
    ProtectedText,
    InternalText,
    PublicInteger,
    PublicNoReturn,
    LocalNoReturn,
    TextParameter,
}

fn own_shape(r: &ast::Routine) -> Option<OwnShape> {
    if r.name() != "Caption" || r.attributes().next().is_some() || r.return_name().is_some() {
        return None;
    }
    let access = (r.is_local(), r.is_protected(), r.is_internal());
    let params: Vec<ast::Param> = r.params().collect();
    let ret = r.return_type().map(|t| t.text());
    let text_param =
        params.len() == 1 && !params[0].is_var() && params[0].type_ref().is_some_and(|t| t.text() == "Text");
    match (access, params.is_empty(), ret.as_deref()) {
        ((false, false, false), true, Some("Text")) => Some(OwnShape::PublicText),
        ((true, false, false), true, Some("Text")) => Some(OwnShape::LocalText),
        ((false, true, false), true, Some("Text")) => Some(OwnShape::ProtectedText),
        ((false, false, true), true, Some("Text")) => Some(OwnShape::InternalText),
        ((false, false, false), true, Some("Integer")) => Some(OwnShape::PublicInteger),
        ((false, false, false), true, None) => Some(OwnShape::PublicNoReturn),
        ((true, false, false), true, None) => Some(OwnShape::LocalNoReturn),
        ((false, false, false), false, None) if text_param => Some(OwnShape::TextParameter),
        _ => None,
    }
}

/// How the site uses the member.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Use {
    /// A value read: `CurrPage.Caption` or `Caption()` in an expression.
    Read {
        parens: bool,
    },
    /// The target of a plain `:=`.
    Assign,
    /// A call statement with one argument.
    SetCall,
    Other,
}

fn site_use(node: &SyntaxNode) -> Use {
    let parent = node.parent();
    let parent_kind = parent.as_ref().map(|p| p.kind());
    match node.kind() {
        SyntaxKind::CallExpr => match (call_args(node), parent_kind) {
            (Some(0), Some(k)) if k != SyntaxKind::ExprStmt => Use::Read { parens: true },
            (Some(1), Some(SyntaxKind::ExprStmt)) => Use::SetCall,
            _ => Use::Other,
        },
        SyntaxKind::MemberExpr | SyntaxKind::NameRef => match parent {
            Some(p) if p.kind() == SyntaxKind::AssignStmt && p.first_child().as_ref() == Some(node) => {
                let plain = p.children_with_tokens().any(|t| t.kind() == SyntaxKind::Assign);
                if plain { Use::Assign } else { Use::Other }
            }
            Some(p) if p.kind() == SyntaxKind::ExprStmt || p.kind() == SyntaxKind::CallExpr => Use::Other,
            Some(_) => Use::Read { parens: false },
            None => Use::Other,
        },
        _ => Use::Other,
    }
}

/// Whether the receiver and member at `node` are spelled as the probe wrote them: `CurrPage`, `Caption`, unquoted.
fn spelled_as_measured(node: &SyntaxNode, receiver: CaptionReceiver) -> bool {
    let callee = match node.kind() {
        SyntaxKind::CallExpr => node.first_child(),
        _ => Some(node.clone()),
    };
    let Some(callee) = callee else { return false };
    let text = |n: &SyntaxNode| n.text().to_string().trim().to_string();
    match callee.kind() {
        SyntaxKind::NameRef => text(&callee) == "Caption",
        SyntaxKind::MemberExpr => {
            let mut kids = callee.children();
            let (Some(recv), Some(member)) = (kids.next(), kids.next()) else {
                return false;
            };
            text(&member) == "Caption" && (receiver != CaptionReceiver::CurrPage || text(&recv) == "CurrPage")
        }
        _ => false,
    }
}

/// The name of the trigger whose code holds `node`.
fn trigger_of(node: &SyntaxNode) -> Option<String> {
    let r = node.ancestors().find_map(ast::Routine::cast)?;
    r.is_trigger().then(|| r.name())
}

/// Whether `node` is in a `[Test]` procedure of a codeunit with `Subtype = Test`.
fn in_test_method(ws: &Workspace, code_obj: usize, node: &SyntaxNode) -> bool {
    ws.objects[code_obj].kind == ObjKind::Codeunit
        && ws
            .object_ast(code_obj)
            .properties()
            .any(|p| p.name() == "Subtype" && p.value_text().trim() == "Test")
        && node
            .ancestors()
            .find_map(ast::Routine::cast)
            .is_some_and(|r| !r.is_trigger() && r.attributes().any(|a| a.name() == "Test"))
}

fn page_type(ws: &Workspace, page: usize) -> String {
    ws.object_ast(page)
        .properties()
        .find(|p| p.name().eq_ignore_ascii_case("PageType"))
        .map(|p| p.value_text().trim().to_string())
        .unwrap_or_default()
}

/// The pinned cells (pages/lifecycle/CurrPageCaptionOwn*.al, the same on every supported major). Card pages, code in the page and the procedure in the page: the
/// reads in OnOpenPage (both forms) and OnAction (without parentheses), `:=` in OnOpenPage, `CurrPage.Caption('X')` and
/// the bare `Caption('X')` in OnAction, for every measured signature (corpus:"CPC Own Public Tests"/OwnPublicText_AssignAndRead_Observed, corpus:"CPC Own Public Tests"/OwnInteger_AssignAndRead_Observed,
/// corpus:"CPC Own Access Tests"/OwnLocalText_AssignAndRead_Observed, corpus:"CPC Own Access Tests"/OwnProtectedText_AssignAndRead_Observed, corpus:"CPC Own Access Tests"/OwnInternalText_AssignAndRead_Observed, corpus:"CPC Own Signature Tests"/OwnNoReturn_AssignAndRead_Observed, corpus:"CPC Own Signature Tests"/OwnLocalNoReturn_AssignAndRead_Observed, corpus:"CPC Own Signature Tests"/OwnTextParameter_AssignAndRead_Observed). A public `Caption(): Text`
/// split between the page and an extension: the reads and `:=` in OnOpenPage, and the base page's bare `Caption()`
/// in OnOpenPage beside the extension's procedure (corpus:"CPC Own Caption Ext Tests"/OwnInBaseCodeInExtension_AssignAndRead_Observed, corpus:"CPC Own Caption Ext Tests"/CodeInBaseOwnInExtension_AssignAndRead_Observed, corpus:"CPC Own Caption Ext Tests"/OwnAndCodeInExtension_AssignAndRead_Observed). A List page with a
/// public `Caption(): Text`: the reads in OnOpenPage, `:=` in OnAfterGetCurrRecord (CurrPageCaptionOwnList.al:74).
/// A page variable in a test method: `P.Caption('X')` beside a public `Caption(): Text` or `Caption(Text)`,
/// `P.Caption()` beside `Caption(Text)` (corpus:"CPC Own Public Tests"/OwnPublic_PageVariableCalls_Observed, corpus:"CPC Own Signature Tests"/OwnSignature_PageVariableCalls_Observed).
fn measured(
    ws: &Workspace,
    code_obj: usize,
    page: usize,
    receiver: CaptionReceiver,
    node: &SyntaxNode,
    own: &[OwnCaption],
) -> bool {
    use CaptionReceiver::*;
    let [one] = own else { return false };
    let Some(shape) = own_shape(&one.routine) else {
        return false;
    };
    if !spelled_as_measured(node, receiver) {
        return false;
    }
    let page_type = page_type(ws, page);
    let own_in_page = one.declared_in == page;
    let code_kind = ws.objects[code_obj].kind;
    let code_in_page = code_obj == page;
    let code_in_extension = code_kind == ObjKind::PageExtension && ws.extension_target(code_obj) == Some(page);
    let site = site_use(node);
    let trigger = trigger_of(node);
    let t = trigger.as_deref();
    let public_text = shape == OwnShape::PublicText;
    match (receiver, page_type.as_str()) {
        (CurrPage, "Card") if own_in_page && code_in_page => matches!(
            (site, t),
            (Use::Read { .. } | Use::Assign, Some("OnOpenPage"))
                | (Use::Read { parens: false } | Use::SetCall, Some("OnAction"))
        ),
        (CurrPage, "Card") => {
            public_text
                && (code_in_page || (code_in_extension && (own_in_page || one.declared_in == code_obj)))
                && matches!((site, t), (Use::Read { .. } | Use::Assign, Some("OnOpenPage")))
        }
        (CurrPage, "List") => {
            public_text
                && own_in_page
                && code_in_page
                && matches!(
                    (site, t),
                    (Use::Read { .. }, Some("OnOpenPage")) | (Use::Assign, Some("OnAfterGetCurrRecord"))
                )
        }
        (Bare, "Card") if own_in_page && code_in_page => matches!((site, t), (Use::SetCall, Some("OnAction"))),
        (Bare, "Card") => {
            public_text && code_in_page && matches!((site, t), (Use::Read { parens: true }, Some("OnOpenPage")))
        }
        (PageVariable, "Card") => {
            own_in_page
                && in_test_method(ws, code_obj, node)
                && match site {
                    Use::SetCall => matches!(shape, OwnShape::PublicText | OwnShape::TextParameter),
                    Use::Read { parens: true } => shape == OwnShape::TextParameter,
                    _ => false,
                }
        }
        _ => false,
    }
}

/// A report request page whose report (or report extension) declares a procedure named Caption: `CurrPage.Caption`
/// and a bare `Caption(..)` with arguments there were not measured, so the lowering refuses them.
pub(crate) fn request_page_caption_refusal(
    ws: &Workspace,
    code_obj: usize,
    node: &SyntaxNode,
    currpage: bool,
) -> Result<(), String> {
    let report_code = matches!(ws.objects[code_obj].kind, ObjKind::Report | ObjKind::ReportExtension);
    if !(report_code && crate::check::in_request_page(node)) {
        return Ok(());
    }
    let bare_with_args = !currpage && call_args(node).is_some_and(|n| n > 0);
    if !(currpage || bare_with_args) {
        return Ok(());
    }
    let declares = std::iter::once(code_obj).chain(ws.extension_target(code_obj)).any(|o| {
        ws.object_ast(o)
            .syntax()
            .descendants()
            .filter_map(ast::Routine::cast)
            .any(|r| !r.is_trigger() && r.name().eq_ignore_ascii_case("Caption"))
    });
    if declares { Err(refusal(node)) } else { Ok(()) }
}

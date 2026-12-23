//! Triggers on the request pages of reportextensions that change the run, in the shapes the corpus pins for one app
//! (`admitted`, al-runner issue 6924). Every other shape keeps the refusal of `ext_request_page::reasons`.
//!
//! The pins: reports/extensions/Y64LocalProcNames.al:194-249 (one extension: request page OnOpenPage, `modify(MyField)`
//! OnAfterValidate, request page local procedures; order at :475) and reports/extensions/W3RpExtRequestPage.al:95-200 (two
//! extensions: OnOpenPage and OnClosePage reading the extension's own variable and a base variable; order and values at
//! :250 after OK and :271 after Cancel). What runs between the page and the run is measured only through controls and reads:
//! a trigger body of the report's or an extension's request page, or a procedure it calls (a codeunit procedure too), that
//! writes a variable other than the log of the pins, raises, or calls anything but the pinned kinds keeps the refusal, and so do a call on
//! a report variable and an error raised while the page is open (al-vm `pages/request_ext_triggers.rs`, marked by
//! `ir::Report::request_page_ext_triggers`). The log the pins append to is the private `G += text` log (`text_append`) or the
//! `Add` of the corpus's shared trace (`shared_trace_add`, corpus PR 2278), whose table write the VM refuses.
//! Entry point: `admitted`.

use crate::workspace::{ObjKind, Resolution, Workspace};
use al_syntax::ast;
use al_syntax::{SyntaxKind, SyntaxNode};
use std::cell::RefCell;
use std::collections::{HashMap, HashSet};

/// Whether the triggers on the request pages of report `oi` (`base`, its `requestpage` section `request_section`) and of its
/// request page extensions `exts` are a pinned shape and at least one of the run-changing extensions `changing` has one. Each
/// fact is required by equality:
/// - the request page extensions are the run-changing ones (corpus:reportextension:"LT Y64 LP Report 2 Ext", corpus:reportextension:"W3 RpExt Ext1", corpus:reportextension:"W3 RpExt Ext2": each
///   declares OnPreReport), all of the report's own app;
/// - the report's request page states no SaveValues and declares no variable; its triggers are OnOpenPage, OnClosePage and
///   OnValidate of a field (corpus:report:"LT Y64 LP Report 2"; corpus:report:"W3 RpExt Base"), and their bodies are of the
///   pinned kinds (`Body`; the procedures they call are the report's own: Y64LocalProcNames.al:159, :190-195);
/// - each extension's request page declares no variable; its triggers are OnOpenPage and OnClosePage of the page
///   (corpus:reportextension:"LT Y64 LP Report 2 Ext"; corpus:reportextension:"W3 RpExt Ext1", corpus:reportextension:"W3 RpExt Ext2") and OnAfterValidate in a `modify` of a field of
///   the report's request page (corpus:reportextension:"LT Y64 LP Report 2 Ext"); the bodies are of the pinned kinds (`pinned_body`).
///
/// `unpinned`: `ext_request_page::pinned_request_page` did not take the report. `Some` when admitted.
pub(crate) fn admitted(
    ws: &Workspace,
    (oi, base, request_section): (usize, &ast::Object, Option<&ast::Section>),
    (exts, changing): (&[(usize, ast::Object)], &[usize]),
    unpinned: bool,
) -> Option<Admitted> {
    let rp = request_section.filter(|_| unpinned)?;
    let mut ids: Vec<usize> = exts.iter().map(|(e, _)| *e).collect();
    let mut runs: Vec<usize> = changing.to_vec();
    ids.sort_unstable();
    runs.sort_unstable();
    if ids.is_empty() || ids != runs || !exts.iter().all(|(e, _)| ws.objects[*e].app == ws.objects[oi].app) {
        return None;
    }
    if super::ext_request_page::save_values(Some(rp)) || rp.var_decls().next().is_some() {
        return None;
    }
    let base_triggers = base_triggers(rp)?;
    let base_globals: HashSet<String> = base
        .var_decls()
        .flat_map(|v| v.names())
        .map(|n| n.to_lowercase())
        .collect();
    let traces = RefCell::new(Vec::new());
    let cx = Body {
        ws,
        e: oi,
        owner: base,
        procs: rp
            .triggers()
            .filter(|r| !r.is_trigger())
            .chain(base.routines())
            .collect(),
        globals: &base_globals,
        traces: &traces,
    };
    let mut seen = HashSet::new();
    if !base_triggers.iter().all(|t| cx.routine(t, &mut seen)) {
        return None;
    }
    let base_fields = field_names(rp);
    let globals: HashSet<String> = base
        .var_decls()
        .chain(exts.iter().flat_map(|(_, x)| x.var_decls().collect::<Vec<_>>()))
        .flat_map(|v| v.names())
        .map(|n| n.to_lowercase())
        .collect();
    let mut any = false;
    for (e, ext) in exts {
        for page in ext.sections().filter(|s| s.name().eq_ignore_ascii_case("requestpage")) {
            let triggers = extension_triggers(&page, &base_fields)?;
            let cx = Body {
                ws,
                e: *e,
                owner: ext,
                procs: page.triggers().filter(|r| !r.is_trigger()).collect(),
                globals: &globals,
                traces: &traces,
            };
            let mut seen = HashSet::new();
            if page.var_decls().next().is_some() || !triggers.iter().all(|t| cx.routine(t, &mut seen)) {
                return None;
            }
            any |= !triggers.is_empty();
        }
    }
    any.then(|| Admitted {
        trace_tables: traces.into_inner(),
        assumes: Vec::from_iter(order_assumption(ws, exts)),
    })
}

/// What `admitted` found: the tables (object indices, `ir::Report::request_page_trace_tables`) that the `Add` of the shared trace
/// writes (`shared_trace_add`), and the unprobed assumptions the triggers rest on (`order_assumption`).
pub(crate) struct Admitted {
    pub(crate) trace_tables: Vec<u32>,
    pub(crate) assumes: Vec<al_builtins::assumptions::Assumption>,
}

/// The triggers of the report's request page `rp` when each is OnOpenPage or OnClosePage of the page or OnValidate of a field;
/// `None` for any other.
fn base_triggers(rp: &ast::Section) -> Option<Vec<ast::Routine>> {
    fn fields(s: &ast::Section, out: &mut Vec<ast::Routine>) -> Option<()> {
        for t in s.triggers().filter(|r| r.is_trigger()) {
            (s.name().eq_ignore_ascii_case("field") && t.name().eq_ignore_ascii_case("OnValidate")).then_some(())?;
            out.push(t);
        }
        s.sections().try_for_each(|c| fields(&c, out))
    }
    let mut out: Vec<ast::Routine> = Vec::new();
    for t in rp.triggers().filter(|r| r.is_trigger()) {
        open_or_close(&t).then_some(())?;
        out.push(t);
    }
    rp.sections().try_for_each(|s| fields(&s, &mut out))?;
    Some(out)
}

/// Trigger `t` is OnOpenPage or OnClosePage of a page.
fn open_or_close(t: &ast::Routine) -> bool {
    t.name().eq_ignore_ascii_case("OnOpenPage") || t.name().eq_ignore_ascii_case("OnClosePage")
}

/// The names (lower case) of the field controls of the report's request page `rp`.
fn field_names(rp: &ast::Section) -> HashSet<String> {
    fn walk(s: &ast::Section, out: &mut HashSet<String>) {
        if s.name().eq_ignore_ascii_case("field") {
            if let Some(n) = s.args().first() {
                out.insert(n.to_lowercase());
            }
        }
        s.sections().for_each(|c| walk(&c, out));
    }
    let mut out = HashSet::new();
    rp.sections().for_each(|s| walk(&s, &mut out));
    out
}

/// The triggers of an extension's request page `page` when each is OnOpenPage or OnClosePage of the page, or OnBeforeValidate or
/// OnAfterValidate of a `modify` in its `layout` whose target is a field of the report's request page (`base_fields`); `None` for any other.
fn extension_triggers(page: &ast::Section, base_fields: &HashSet<String>) -> Option<Vec<ast::Routine>> {
    let mut out: Vec<ast::Routine> = Vec::new();
    for t in page.triggers().filter(|r| r.is_trigger()) {
        if !open_or_close(&t) {
            return None;
        }
        out.push(t);
    }
    fn none_below(s: &ast::Section) -> bool {
        s.triggers().all(|r| !r.is_trigger()) && s.sections().all(|c| none_below(&c))
    }
    for s in page.sections() {
        if !s.name().eq_ignore_ascii_case("layout") {
            none_below(&s).then_some(())?;
            continue;
        }
        s.triggers().all(|r| !r.is_trigger()).then_some(())?;
        for m in s.sections() {
            let modify_of_base = m.name().eq_ignore_ascii_case("modify")
                && m.args()
                    .first()
                    .is_some_and(|n| base_fields.contains(&n.to_lowercase()));
            if !modify_of_base {
                none_below(&m).then_some(())?;
                continue;
            }
            m.sections().all(|c| none_below(&c)).then_some(())?;
            for t in m.triggers().filter(|r| r.is_trigger()) {
                // OnBeforeValidate: `order_assumption`.
                (t.name().eq_ignore_ascii_case("OnAfterValidate") || t.name().eq_ignore_ascii_case("OnBeforeValidate"))
                    .then_some(())?;
                out.push(t);
            }
        }
    }
    Some(out)
}

/// Assumption `ext-request-trigger-order` when the order of the admitted triggers of the request page extensions `exts`
/// rests on it, `None` when the corpus pins it. Pinned: one extension with no OnBeforeValidate (corpus:reportextension:"LT Y64 LP Report 2 Ext", order at corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals),
/// and two extensions in one file, declared in object id order, with no OnBeforeValidate or OnAfterValidate
/// (W3RpExtRequestPage.al:95-200, order at :250 and :271). Every other count, file and declaration order, and an
/// OnBeforeValidate, run under the assumption.
pub(crate) fn order_assumption(
    ws: &Workspace,
    exts: &[(usize, ast::Object)],
) -> Option<al_builtins::assumptions::Assumption> {
    fn below(s: &ast::Section, name: &str) -> bool {
        s.triggers()
            .any(|t| t.is_trigger() && t.name().eq_ignore_ascii_case(name))
            || s.sections().any(|c| below(&c, name))
    }
    let validates = |x: &ast::Object, name: &str| {
        x.sections()
            .filter(|s| s.name().eq_ignore_ascii_case("requestpage"))
            .any(|p| p.sections().any(|c| below(&c, name)))
    };
    let assumed = match exts {
        [(_, x)] => validates(x, "OnBeforeValidate"),
        [(a, x), (b, y)] => {
            let (oa, ob) = (&ws.objects[*a], &ws.objects[*b]);
            let pinned = oa.file == ob.file
                && (oa.id < ob.id) == (oa.offset < ob.offset)
                && [x, y]
                    .iter()
                    .all(|o| !validates(o, "OnBeforeValidate") && !validates(o, "OnAfterValidate"));
            !pinned
        }
        _ => true,
    };
    assumed.then_some(al_builtins::assumptions::Assumption::ExtRequestTriggerOrder)
}

/// What a trigger of the request page of the report or of an extension (`owner`, object `e`) may run: the kinds of
/// corpus:report:"LT Y64 LP Report 2", corpus:reportextension:"LT Y64 LP Report 2 Ext" and corpus:report:"W3 RpExt Base", corpus:reportextension:"W3 RpExt Ext1". Each statement calls a procedure of
/// `procs`, or the log append (`log_append`) of a SingleInstance codeunit variable (a global of `owner` or a local of the
/// routine); the arguments are text literals, by-value parameters, `+` of those, and `Format` of a parameter or of a variable
/// of `globals`. No statement writes a variable but the codeunit's log, so the page hands the run only what its controls set.
struct Body<'a> {
    ws: &'a Workspace,
    e: usize,
    owner: &'a ast::Object,
    procs: Vec<ast::Routine>,
    globals: &'a HashSet<String>,
    /// The tables the shared trace `Add` calls seen write (`shared_trace_add`).
    traces: &'a RefCell<Vec<u32>>,
}

impl Body<'_> {
    /// Routine `r` has no attribute and only by-value parameters, its locals are SingleInstance codeunit variables, and each
    /// statement of its body is a pinned call; `seen` holds the request page procedures already checked.
    fn routine(&self, r: &ast::Routine, seen: &mut HashSet<String>) -> bool {
        if r.attributes().next().is_some() || r.params().any(|p| p.is_var()) {
            return false;
        }
        let mut locals: HashMap<String, usize> = HashMap::new();
        for v in r.local_var_decls() {
            let Some(cu) = v.type_ref().and_then(|t| self.single_instance(&t)) else {
                return false;
            };
            locals.extend(v.names().iter().map(|n| (n.to_lowercase(), cu)));
        }
        let params: HashSet<String> = r.params().map(|p| p.name().to_lowercase()).collect();
        let Some(body) = r.body() else {
            return false;
        };
        body.children().all(|stmt| {
            let call: Vec<SyntaxNode> = stmt.children().collect();
            stmt.kind() == SyntaxKind::ExprStmt
                && matches!(call.as_slice(), [c] if self.call(c, &params, &locals, seen))
        })
    }

    /// `n` is a call of a procedure of `procs` (checked in turn), of the log append of a SingleInstance codeunit variable, or
    /// of `Format` with one pinned argument.
    fn call(
        &self,
        n: &SyntaxNode,
        params: &HashSet<String>,
        locals: &HashMap<String, usize>,
        seen: &mut HashSet<String>,
    ) -> bool {
        let parts: Vec<SyntaxNode> = n.children().collect();
        let [callee, args] = parts.as_slice() else {
            return false;
        };
        if n.kind() != SyntaxKind::CallExpr || args.kind() != SyntaxKind::ArgList {
            return false;
        }
        let args: Vec<SyntaxNode> = args.children().collect();
        match callee.kind() {
            SyntaxKind::NameRef => {
                let name = name_of(callee);
                if name == "format" {
                    return matches!(args.as_slice(), [a] if self.expr(a, params, locals, true, seen));
                }
                let mut named = self.procs.iter().filter(|p| p.name().eq_ignore_ascii_case(&name));
                let (Some(proc), None) = (named.next(), named.next()) else {
                    return false;
                };
                let arity = proc.params().count() == args.len();
                arity
                    && args.iter().all(|a| self.expr(a, params, locals, false, seen))
                    && (!seen.insert(name) || self.routine(proc, seen))
            }
            SyntaxKind::MemberExpr => {
                let parts: Vec<SyntaxNode> = callee.children().collect();
                let [receiver, member] = parts.as_slice() else {
                    return false;
                };
                let names = [receiver, member].map(|n| (n.kind() == SyntaxKind::NameRef).then(|| name_of(n)));
                let [Some(receiver), Some(member)] = names else {
                    return false;
                };
                let codeunit = locals.get(&receiver).copied().or_else(|| {
                    (!params.contains(&receiver))
                        .then(|| self.codeunit_global(&receiver))
                        .flatten()
                });
                codeunit.is_some_and(|cu| log_append(self.ws, cu, &member, args.len(), self.traces))
                    && args.iter().all(|a| self.expr(a, params, locals, false, seen))
            }
            _ => false,
        }
    }

    /// `n` is a text literal, a parameter, `+` of pinned operands, a pinned call, or (`in_format`: the argument of `Format`)
    /// a variable of the report or the extension.
    fn expr(
        &self,
        n: &SyntaxNode,
        params: &HashSet<String>,
        locals: &HashMap<String, usize>,
        in_format: bool,
        seen: &mut HashSet<String>,
    ) -> bool {
        match n.kind() {
            SyntaxKind::Literal => text_literal(n),
            SyntaxKind::NameRef => {
                let name = name_of(n);
                params.contains(&name) || (in_format && !locals.contains_key(&name) && self.globals.contains(&name))
            }
            SyntaxKind::BinExpr => plus_only(n) && n.children().all(|c| self.expr(&c, params, locals, false, seen)),
            SyntaxKind::CallExpr => self.call(n, params, locals, seen),
            _ => false,
        }
    }

    /// The codeunit of global variable `name` of `owner` when its type is a SingleInstance codeunit.
    fn codeunit_global(&self, name: &str) -> Option<usize> {
        global(self.owner, name)
            .and_then(|v| v.type_ref())
            .and_then(|t| self.single_instance(&t))
    }

    /// The codeunit `ty` names when it states `SingleInstance = true`.
    fn single_instance(&self, ty: &ast::TypeRef) -> Option<usize> {
        super::ext_request_page::single_instance_codeunit(self.ws, self.e, ty)
    }
}

/// Procedure `name` of codeunit `cu`, called with `arity` arguments, is a log append the corpus pins: `text_append`, or
/// `shared_trace_add`, whose table goes into `traces`.
fn log_append(ws: &Workspace, cu: usize, name: &str, arity: usize, traces: &RefCell<Vec<u32>>) -> bool {
    if text_append(ws, cu, name, arity) {
        return true;
    }
    shared_trace_add(ws, cu, name, arity).is_some_and(|table| {
        traces.borrow_mut().push(table);
        true
    })
}

/// The tokens of `n` (trivia left out), lower case, joined by one space.
fn token_text(n: &SyntaxNode) -> String {
    n.descendants_with_tokens()
        .filter_map(|t| t.into_token())
        .filter(|t| !t.kind().is_trivia())
        .map(|t| t.text().to_lowercase())
        .collect::<Vec<_>>()
        .join(" ")
}

/// The table (object index) that procedure `name` of codeunit `cu`, called with `arity` arguments, writes when it is the `Add` of
/// the shared trace "SH Trace" (corpus a75932351e tests/al-language-support/_fixtures/SHTrace.Codeunit.al:10 (`SingleInstance`), :13 and :15 (`Lines`, `AlsoToTable`), :48-58 (`Add`), the log of the request page
/// tests of corpus:"RXO Order Probe", corpus:"W3 RpExt Probe" and corpus:"LT Y64 LP Tests" since corpus PR 2278): the one procedure
/// of that name, called with one argument, whose tokens equal those of the fixture's, in a codeunit whose globals `Lines` and
/// `AlsoToTable` are those of the fixture. The tests run it with `AlsoToTable` false (each calls `Reset` first, none calls
/// `WriteTable`); the `Insert` of the other state is not measured, so the VM refuses a write to the table while the page is
/// open (al-vm `pages/request_ext_triggers.rs`).
fn shared_trace_add(ws: &Workspace, cu: usize, name: &str, arity: usize) -> Option<u32> {
    const ADD: &str = "procedure add ( line : text ) var entry : record \"sh trace entry\" ; begin lines . add ( line ) ; \
         if alsototable then begin entry . line := copystr ( line , 1 , maxstrlen ( entry . line ) ) ; entry . insert ( ) ; end ; end ;";
    let codeunit = ws.object_ast(cu);
    let global_is = |g: &str, decl: &str| global(&codeunit, g).is_some_and(|v| token_text(v.syntax()) == decl);
    let mut named = codeunit.routines().filter(|r| r.name().eq_ignore_ascii_case(name));
    let (Some(p), None) = (named.next(), named.next()) else {
        return None;
    };
    let entry = p.local_var_decls().next()?.type_ref()?;
    (arity == 1
        && token_text(p.syntax()) == ADD
        && global_is("Lines", "lines : list of [ text ] ;")
        && global_is("AlsoToTable", "alsototable : boolean ;"))
    .then_some(())?;
    match ws.resolve_ref(ws.objects[cu].file, ObjKind::Table, &entry.object_name_parts()) {
        Resolution::Found(t) => u32::try_from(t).ok(),
        _ => None,
    }
}

/// Procedure `name` of codeunit `cu`, called with `arity` arguments, is the log append of corpus:"W3 RpExt Log"/Add and
/// corpus:"LT Y64 LP Log"/Add, corpus:"LT Y64 LP Log"/Take: the one procedure of that name, with the default access, no attribute, no return value, no
/// local variable, `arity` by-value `Text` parameters, and a body of statements `G += ` a text literal, a parameter or `+`
/// of those, where `G` is a `Text` global of the codeunit.
fn text_append(ws: &Workspace, cu: usize, name: &str, arity: usize) -> bool {
    let codeunit = ws.object_ast(cu);
    let mut named = codeunit.routines().filter(|r| r.name().eq_ignore_ascii_case(name));
    let (Some(p), None) = (named.next(), named.next()) else {
        return false;
    };
    let text = |t: Option<ast::TypeRef>| {
        t.is_some_and(|t| t.type_name().eq_ignore_ascii_case("Text") && t.size_args().is_empty())
    };
    let default_access = !(p.is_local() || p.is_internal() || p.is_protected());
    let plain = p.attributes().next().is_none()
        && p.return_type().is_none()
        && p.return_name().is_none()
        && p.local_var_decls().next().is_none();
    let params: HashSet<String> = p.params().map(|q| q.name().to_lowercase()).collect();
    let by_value_text = p.params().count() == arity && p.params().all(|q| !q.is_var() && text(q.type_ref()));
    let log = |g: &SyntaxNode| {
        g.kind() == SyntaxKind::NameRef && global(&codeunit, &name_of(g)).is_some_and(|v| text(v.type_ref()))
    };
    let append = |stmt: SyntaxNode| {
        let parts: Vec<SyntaxNode> = stmt.children().collect();
        stmt.kind() == SyntaxKind::AssignStmt
            && ast::significant_green_tokens(&stmt).any(|t| t.kind == SyntaxKind::PlusAssign)
            && matches!(parts.as_slice(), [g, value] if log(g) && text_expr(value, &params))
    };
    let Some(body) = p.body() else {
        return false;
    };
    default_access && plain && by_value_text && body.children().next().is_some() && body.children().all(append)
}

/// The declaration of global variable `name` of `object`.
fn global(object: &ast::Object, name: &str) -> Option<ast::VarDecl> {
    object
        .var_decls()
        .find(|v| v.names().iter().any(|n| n.eq_ignore_ascii_case(name)))
}

/// `n` is a text literal, a name of `params`, or `+` of those.
fn text_expr(n: &SyntaxNode, params: &HashSet<String>) -> bool {
    match n.kind() {
        SyntaxKind::Literal => text_literal(n),
        SyntaxKind::NameRef => params.contains(&name_of(n)),
        SyntaxKind::BinExpr => plus_only(n) && n.children().all(|c| text_expr(&c, params)),
        _ => false,
    }
}

/// `n` is a text literal.
fn text_literal(n: &SyntaxNode) -> bool {
    ast::first_significant_green_token(n).is_some_and(|t| t.kind() == SyntaxKind::StringLit)
}

/// The operators of binary expression `n` are all `+`.
fn plus_only(n: &SyntaxNode) -> bool {
    n.children_with_tokens()
        .filter_map(|t| t.into_token())
        .filter(|t| !t.kind().is_trivia())
        .all(|t| t.text() == "+")
}

/// The name (lower case, unquoted) a `NameRef` node holds.
fn name_of(n: &SyntaxNode) -> String {
    ast::unquote_ident(n.text().to_string().trim()).to_lowercase()
}

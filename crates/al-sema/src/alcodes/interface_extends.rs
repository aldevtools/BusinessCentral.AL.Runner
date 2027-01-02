//! Compile errors of interface lists and implementations (al-runner issue 9865, corpus pull request 1786 (IxMultiExtends*.al)).
//!
//! An interface extends a list of interfaces (`interface "IBoth" extends "IFirst", "ISecond"`). alc 18 on the symbols of BC
//! 27, 28 and 29 (runtime 16.1, 17.1, 18.0; corpus probe of the assumption, must-not-compile cases of its corpus pull
//! request) rejects, for a list of one or more bases:
//! - AL0185 `Interface 'X' is missing`: a base no app declares, or a base that is not an interface (a codeunit);
//! - AL0587 `'X' is already listed in the interface list.`: a base named twice in one list;
//! - AL0852 `Interface 'A' cannot extend interface B since it causes a circular reference.`: a base that reaches the
//!   interface again, itself included (one diagnostic per interface of the cycle);
//! - AL0867 `The method 'M' is already declared in the interface 'B' ...`: the interface declares a procedure of the name and
//!   the parameter types of one any of its bases (also through a base of a base) declares;
//! - AL0868 `The method 'M' from this interface is already declared in the interface 'B' ... It will not be possible to
//!   invoke this method via this interface.`: two bases that are not one the base of the other declare a procedure of one
//!   name and one list of parameter types (the return type does not matter); one diagnostic per direct base that
//!   declares it itself; the same interface reached twice (a diamond) and the same name with other parameter types compile;
//! - AL0301 `A list must end with a member; not a separator ,.`: a comma after the last base.
//!
//! And for a codeunit that `implements` an interface:
//! - AL0582 `'C' does not implement the interface member 'I.M'.`: a procedure of the interface or of one it extends, without
//!   a body, that the codeunit does not declare as a plain procedure of the same shape. The member is named with the
//!   interface the codeunit lists. A procedure that is `local` or a `TryFunction` does not count (`Scope('Cloud')` does;
//!   `Scope('OnPrem')` is AL0922, case 1377; must-not-compile 0050, 0322, 0323, 1768, 3919 of the corpus; the multi-base cases are in the corpus pull
//!   request of the assumption). Two shapes differ for certain: another parameter count, `var` or `temporary`, one of
//!   the six measured scalar pairs of a parameter or of the return value, and, for an interface of a family with a list
//!   of bases, Text or Code of another length (case 3918; a missing length is a value of its own). Any other difference
//!   is no difference (not measured: it keeps compiling);
//! - AL0831 `The method 'M' is not supported as the implementation for the interface method because it is a try
//!   function.`: a try function for a member that returns Boolean (cases 1384, 1752, 3920); without a return value it is
//!   AL0582 (3919).
//!
//! Only interfaces and codeunits of the workspace apps are judged. Their bases and interfaces may be of a dependency app when
//! the family has a list of bases (AL0867, AL0868, AL0582 and AL0831: cases 3922 to 3924); with one base of a dependency and no
//! list the members are not compared (`judged`).

use super::{offset_of, push};
use crate::workspace::{Diagnostic, ObjKind, Resolution, Workspace};
use al_syntax::{SyntaxKind, ast};

/// The diagnostics of interface or codeunit `oi` (see the module).
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    match ws.objects[oi].kind {
        ObjKind::Interface => interface(ws, oi, obj, out),
        ObjKind::Codeunit => implementations(ws, oi, out),
        _ => {}
    }
}

/// Whether the members of the interfaces `closure`, reached from interface `i`, are compared: always when they are of the
/// workspace, and across a dependency app for a family with a list of bases (cases 3922 to 3924).
fn judged(ws: &Workspace, i: usize, closure: &[usize]) -> bool {
    ws.interface_multi_extends(i) || !closure.iter().any(|&k| ws.is_dependency(k))
}

/// A procedure as the interface rules compare it: its lower-case name and its parameters, each a `param_key` with a `var:`
/// prefix for a `var` parameter (case 3902: `var` and non-`var` are two signatures).
#[derive(Clone, PartialEq)]
struct Sig {
    name: String,
    declared_as: String,
    params: Vec<String>,
    /// A parameter is a page or an array of pages.
    takes_page: bool,
}

fn type_key(t: Option<ast::TypeRef>) -> String {
    t.map(|t| {
        t.syntax()
            .text()
            .to_string()
            .chars()
            .filter(|c| !c.is_whitespace())
            .collect::<String>()
            .to_lowercase()
    })
    .unwrap_or_default()
}

/// The parameter type `t`, written in `file`, as the compiler compares it: an object type by the object it names
/// (by name, by number, in any case: cases 3931, 3932, 3934), `List`, `Dictionary` and `array` by their element types, any
/// other type as its text (case 3930). An object that `file` does not see is known only inside its app.
fn param_key(ws: &Workspace, file: usize, t: &ast::TypeRef) -> String {
    let name = t.type_name().to_lowercase();
    let args = t.type_args();
    if !args.is_empty() {
        let args: Vec<String> = args.iter().map(|a| param_key(ws, file, a)).collect();
        let sizes: Vec<String> = t.size_args().iter().map(u32::to_string).collect();
        return format!("{name}[{}] of {}", sizes.join(", "), args.join(", "));
    }
    let kind = match name.as_str() {
        "record" => Some(ObjKind::Table),
        "enum" => Some(ObjKind::Enum),
        "testpage" => Some(ObjKind::Page),
        "testrequestpage" => Some(ObjKind::Report),
        _ => ObjKind::from_type_name(&name),
    };
    let text = type_key(Some(t.clone()));
    match kind.map(|k| ws.resolve_ref(file, k, &t.object_name_parts())) {
        Some(Resolution::Found(o)) => format!("{name} {o}{}", if t.is_temporary() { " temporary" } else { "" }),
        Some(_) => format!("{text} in app {}", ws.files[file].app),
        None => text,
    }
}

/// Whether procedures `a` and `b` have one name and one list of parameter types.
fn same_signature(a: &Sig, b: &Sig) -> bool {
    a.name == b.name && a.params == b.params
}

fn signatures(ws: &Workspace, i: usize) -> Vec<Sig> {
    let file = ws.objects[i].file;
    ast::routines_in(ws.object_ast(i).syntax())
        .into_iter()
        .map(|r| {
            let types: Vec<(bool, Option<ast::TypeRef>)> = r.params().map(|p| (p.is_var(), p.type_ref())).collect();
            Sig {
                name: r.name().to_lowercase(),
                declared_as: r.name(),
                params: types
                    .iter()
                    .map(|(var, t)| {
                        let key = t.as_ref().map(|t| param_key(ws, file, t)).unwrap_or_default();
                        format!("{}{key}", if *var { "var:" } else { "" })
                    })
                    .collect(),
                takes_page: types.iter().flat_map(|(_, t)| t).any(|t| {
                    let element = t.type_args().pop();
                    element.as_ref().unwrap_or(t).type_name().eq_ignore_ascii_case("page")
                }),
            }
        })
        .collect()
}

fn interface(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    let at = offset_of(obj.syntax());
    let own = ws.objects[oi].name.clone();
    if trailing_comma(obj) {
        // alc points at the comma; the parser rejects the file too.
        push(
            out,
            ws,
            file,
            at,
            "AL0301",
            "A list must end with a member; not a separator ,.".into(),
        );
    }
    let names = obj.extends_all_parts();
    let mut seen: Vec<usize> = Vec::new();
    let mut direct: Vec<usize> = Vec::new();
    for parts in &names {
        let shown = parts.join(".");
        match ws.resolve_ref(file, ObjKind::Interface, parts) {
            Resolution::Found(b) => {
                if seen.contains(&b) {
                    push(
                        out,
                        ws,
                        file,
                        at,
                        "AL0587",
                        format!("'{}' is already listed in the interface list.", ws.objects[b].name),
                    );
                    continue;
                }
                seen.push(b);
                direct.push(b);
                if b == oi || ws.interface_bases(b).contains(&oi) {
                    push(
                        out,
                        ws,
                        file,
                        at,
                        "AL0852",
                        format!(
                            "Interface '{own}' cannot extend interface {} since it causes a circular reference.",
                            ws.objects[b].name
                        ),
                    );
                }
            }
            // A name of another kind of object (a codeunit) is certain; a name nobody declares is judged only where no
            // dependency app is absent (`names_object`).
            Resolution::Missing
                if !ws.names_object(file, ObjKind::Interface, parts) || names_other_kind(ws, file, parts) =>
            {
                // One bad base among several is measured by hand only (the compiler reports it once or twice from run to run, so
                // no must-not-compile case holds it). A compile refusal carries no flagged-pass mark.
                push(out, ws, file, at, "AL0185", format!("Interface '{shown}' is missing"));
            }
            _ => {}
        }
    }
    // The members.
    let mut closure: Vec<usize> = direct.clone();
    for &b in &direct {
        for x in ws.interface_bases(b) {
            if !closure.contains(&x) {
                closure.push(x);
            }
        }
    }
    if closure.contains(&oi) || !judged(ws, oi, &closure) {
        return;
    }
    redeclared(ws, oi, &closure, at, out);
    same_in_two_bases(ws, oi, &direct, &closure, at, out);
}

/// Whether the compiler's verdict on `a` of interface `i` and `b` of interface `j`, one signature, is not known: the member has a
/// `Page` parameter and the two are of two apps. AL 18.1 reports AL0868 there or not by what else the file holds, and no
/// AL0867 (header of the probe of assumption `interface-list-of-other-app`), so neither is reported.
fn undecided(ws: &Workspace, (i, a): (usize, &Sig), j: usize) -> bool {
    a.takes_page && ws.objects[i].app != ws.objects[j].app
}

/// Whether two interfaces of `family`, one the base of the other or not, declare one member that is `undecided`.
pub(crate) fn repeats_undecided_member(ws: &Workspace, family: &[usize]) -> bool {
    family.iter().any(|&i| {
        signatures(ws, i).iter().filter(|a| a.takes_page).any(|a| {
            family
                .iter()
                .filter(|&&j| undecided(ws, (i, a), j))
                .any(|&j| signatures(ws, j).iter().any(|b| same_signature(a, b)))
        })
    })
}

/// AL0867: a procedure of interface `oi` that an interface of `closure` declares with the same name and parameter types
/// (but see `undecided`).
fn redeclared(ws: &Workspace, oi: usize, closure: &[usize], at: usize, out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    for mine in signatures(ws, oi) {
        let hit = closure
            .iter()
            .find(|&&b| !undecided(ws, (oi, &mine), b) && signatures(ws, b).iter().any(|s| same_signature(&mine, s)));
        if let Some(&b) = hit {
            push(
                out,
                ws,
                file,
                at,
                "AL0867",
                format!(
                    "The method '{}' is already declared in the interface '{}' in the extension '{}'.",
                    mine.declared_as, ws.objects[b].name, ws.apps[ws.objects[b].app].name
                ),
            );
        }
    }
}

/// AL0868, one diagnostic per direct base that declares a procedure itself that an interface of `closure` that is no base of
/// it and not it declares in the same name and parameter types.
fn same_in_two_bases(
    ws: &Workspace,
    oi: usize,
    direct: &[usize],
    closure: &[usize],
    at: usize,
    out: &mut Vec<Diagnostic>,
) {
    let file = ws.objects[oi].file;
    for &d in direct {
        let bases_of_d = ws.interface_bases(d);
        let conflict = signatures(ws, d).into_iter().find_map(|s| {
            closure
                .iter()
                .copied()
                .find(|&e| {
                    e != d
                        && !bases_of_d.contains(&e)
                        && !ws.interface_bases(e).contains(&d)
                        && !undecided(ws, (d, &s), e)
                        && signatures(ws, e).iter().any(|t| same_signature(&s, t))
                })
                .map(|e| (s, e))
        });
        // Case 3923: the text names the app of the other interface.
        if let Some((s, other)) = conflict {
            push(
                out,
                ws,
                file,
                at,
                "AL0868",
                format!(
                    "The method '{}' from this interface is already declared in the interface '{}' in the extension '{}'. It will not be possible to invoke this method via this interface.",
                    s.declared_as, ws.objects[d].name, ws.apps[ws.objects[other].app].name
                ),
            );
        }
    }
}

/// Whether the header of the interface ends its `extends` list with a comma: the last token before the first `{` is a comma.
fn trailing_comma(obj: &ast::Object) -> bool {
    let mut last = None;
    let mut extends = false;
    for t in obj
        .syntax()
        .descendants_with_tokens()
        .filter_map(|e| e.into_token())
        .filter(|t| !t.kind().is_trivia())
    {
        if t.kind() == SyntaxKind::LBrace {
            break;
        }
        extends |= t.text().eq_ignore_ascii_case("extends");
        last = Some(t);
    }
    extends && last.is_some_and(|t| t.kind() == SyntaxKind::Comma)
}

/// AL0582 for the interfaces codeunit `oi` implements (see the module).
fn implementations(ws: &Workspace, oi: usize, out: &mut Vec<Diagnostic>) {
    let file = ws.objects[oi].file;
    let obj = ws.object_ast(oi);
    let routines = ast::routines_in(obj.syntax());
    for parts in &ws.objects[oi].implements {
        let Resolution::Found(i) = ws.resolve_ref(file, ObjKind::Interface, parts) else {
            continue;
        };
        let family: Vec<usize> = std::iter::once(i).chain(ws.interface_bases(i)).collect();
        if !judged(ws, i, &family) {
            continue;
        }
        let lengths = ws.interface_multi_extends(i);
        for &j in &family {
            for member in ast::routines_in(ws.object_ast(j).syntax()) {
                let named: Vec<&ast::Routine> = routines
                    .iter()
                    .filter(|r| r.name().eq_ignore_ascii_case(&member.name()))
                    .collect();
                if member.body().is_some() || named.iter().any(|r| counts_as(r, &member, lengths)) {
                    continue;
                }
                // Cases 1384, 1752, 3920: a try function for a member that returns Boolean is AL0831 (and not AL0582).
                if let Some(r) = named
                    .iter()
                    .find(|r| r.is_try_function() && type_key(member.return_type()) == "boolean")
                {
                    push(
                        out,
                        ws,
                        file,
                        offset_of(r.syntax()),
                        "AL0831",
                        format!(
                            "The method '{}' is not supported as the implementation for the interface method because it is a try function.",
                            r.name()
                        ),
                    );
                    continue;
                }
                push(
                    out,
                    ws,
                    file,
                    offset_of(obj.syntax()),
                    "AL0582",
                    format!(
                        "'{}' does not implement the interface member '{}.{}'.",
                        ws.objects[oi].name,
                        ws.objects[i].name,
                        member.name()
                    ),
                );
            }
        }
    }
}

/// Whether procedure `r` of a codeunit implements interface procedure `member` of its name: a plain procedure without a
/// shape that differs for certain (see the module). `lengths`: the interface is of a family with a list of bases.
fn counts_as(r: &ast::Routine, member: &ast::Routine, lengths: bool) -> bool {
    // `Scope('Cloud')` implements (IxMultiExtendsShapes.al, pull request 1786); `Scope('OnPrem')` is AL0922 (cases 1377,
    // 3921), which is not reported here.
    !r.is_local() && !r.is_try_function() && !differs_for_certain(r, member, lengths)
}

fn differs_for_certain(r: &ast::Routine, member: &ast::Routine, lengths: bool) -> bool {
    let (a, b): (Vec<_>, Vec<_>) = (r.params().collect(), member.params().collect());
    if a.len() != b.len() {
        return true;
    }
    let temporary = |p: &ast::Param| type_key(p.type_ref()).ends_with("temporary");
    if a.iter()
        .zip(&b)
        .any(|(x, y)| x.is_var() != y.is_var() || temporary(x) != temporary(y))
    {
        return true;
    }
    // The pairs of plain types the cases measure as different, either way round (3917, 3918): Decimal/Integer, Code/Text,
    // Date/DateTime, Boolean/Integer, Integer/Text, Integer/BigInteger. Any other pair is not judged.
    const MEASURED: [(&str, &str); 6] = [
        ("decimal", "integer"),
        ("code", "text"),
        ("date", "datetime"),
        ("boolean", "integer"),
        ("integer", "text"),
        ("integer", "biginteger"),
    ];
    let base = |t: Option<ast::TypeRef>| type_key(t).split('[').next().unwrap_or("").to_string();
    // Case 3918, for a family with a list of bases: Text or Code of another length on each side (a missing length is a
    // value of its own) differs. No case measures it for an interface without a list in its family.
    let known_other = |x: Option<ast::TypeRef>, y: Option<ast::TypeRef>| {
        let (p, q) = (base(x.clone()), base(y.clone()));
        MEASURED.iter().any(|&(m, n)| (p == m && q == n) || (p == n && q == m))
            || (lengths && p == q && (p == "text" || p == "code") && type_key(x) != type_key(y))
    };
    a.iter().zip(&b).any(|(x, y)| known_other(x.type_ref(), y.type_ref()))
        || match (r.return_type(), member.return_type()) {
            (None, None) => false,
            (Some(x), Some(y)) => known_other(Some(x), Some(y)),
            _ => true,
        }
}

/// Whether `parts` names a codeunit, table, page, report, query, xmlport or enum that `file` sees.
fn names_other_kind(ws: &Workspace, file: usize, parts: &[String]) -> bool {
    use ObjKind::*;
    [Codeunit, Table, Page, Report, Query, XmlPort, Enum]
        .into_iter()
        .any(|k| matches!(ws.resolve_ref(file, k, parts), Resolution::Found(_)))
}

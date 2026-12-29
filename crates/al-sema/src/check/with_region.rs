//! The `with` statement in the checker: which subject supplies a bare name, and the code the statement stands for.
//!
//! `with X do S` is textual qualification: every bare name of `S` that is a member of `X` means `X.Name`, and `X` is
//! evaluated again at each one. A record variable as the subject needs no other code, because the lowering reads the
//! record as a place each time (`Res::With`). For every other subject the checker writes the names out: a
//! [`WithRegion`] is the file's tree with the statement replaced by its qualified body, checked like any other code, so
//! `X.Name` has one meaning whether the program or the compiler wrote it. Statements nested in the region are written
//! out with it, each name with the subject of the innermost statement that has it.
//!
//! Entry points: `Checker::walk_with`, `WithRegion`.
use super::*;
use rowan::{GreenNode, GreenToken, NodeOrToken};

/// The qualified body of an outermost `with` statement, recorded as [`Res::WithRegion`] at the statement.
///
/// Its nodes lie in a tree of their own, after a copy of the file: every offset in it is at or above `base`, so it never
/// equals an offset of the file.
pub struct WithRegion {
    root: GreenNode,
    /// The way from the root to the body: the index among the children (nodes and tokens) at each level.
    path: Vec<usize>,
    /// The length of the file.
    base: usize,
    /// The statement, in the file.
    written: std::ops::Range<usize>,
    /// The body, in the region's tree. What lies around it there is a copy of the file, which has no `types` and
    /// `resolutions` of its own.
    span: std::ops::Range<usize>,
    /// For each token of the body, its offset and the offset in the file of the code it stands for, in order.
    origins: Vec<(usize, usize)>,
    pub(crate) types: PosMap<Ty>,
    pub(crate) resolutions: PosMap<Res>,
}

/// Two regions are equal when they stand for the same code; `types` and `resolutions` follow from it.
impl PartialEq for WithRegion {
    fn eq(&self, other: &Self) -> bool {
        self.root == other.root && self.path == other.path && self.origins == other.origins
    }
}

impl Eq for WithRegion {}

impl std::fmt::Debug for WithRegion {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let body = self.body().map(|b| b.text().to_string());
        f.debug_tuple("WithRegion").field(&body).finish()
    }
}

impl WithRegion {
    /// The body, as a node of the region's tree.
    pub(crate) fn body(&self) -> Option<SyntaxNode> {
        self.path
            .iter()
            .try_fold(SyntaxNode::new_root(self.root.clone()), |n, &i| {
                n.children_with_tokens().nth(i)?.into_node()
            })
    }

    /// Whether `n` is a node of a region's tree, not of the file.
    pub(crate) fn holds(&self, n: &SyntaxNode) -> bool {
        usize::from(n.text_range().start()) >= self.base
    }

    /// The offset in the file of the code at `at`: of the bare name for the subject written before it.
    pub(crate) fn origin(&self, at: usize) -> usize {
        if at < self.base {
            return at;
        }
        if !self.span.contains(&at) {
            return self.around(at);
        }
        match self.origins.partition_point(|&(start, _)| start <= at) {
            0 => self.written.start,
            i => self.origins[i - 1].1,
        }
    }

    /// The offset in the file of offset `at` of the copy of the file around the body.
    fn around(&self, at: usize) -> usize {
        if at < self.span.end {
            at - self.base
        } else {
            at - self.span.end + self.written.end
        }
    }

    /// Where in the file the region's node from `start` to `end` stands; `None` for a node of the body, whose `types` and
    /// `resolutions` are the region's.
    pub(crate) fn file_range(&self, start: usize, end: usize) -> Option<(usize, usize)> {
        let in_body = self.span.start <= start && end <= self.span.end;
        (!in_body).then(|| (self.around(start), self.around(end)))
    }
}

/// What the walk over an outermost `with` statement finds for its region.
#[derive(Default)]
pub(crate) struct WithDraft {
    /// The bare names a `with` statement supplied, by start offset: the start offset of the statement.
    supplied: HashMap<usize, usize>,
    /// Whether a subject in it has a type whose members the runner does not know, or one BC was not measured with
    /// ([`measured_subject`]): the statement gets no region, and the lowering refuses it.
    unserved: bool,
}

/// A `with` statement around the code being checked.
#[derive(Clone)]
pub(crate) struct With {
    /// The type of its subject.
    ty: Ty,
    /// The start offset of the statement.
    at: usize,
    source: Source,
}

/// What the subject of a `with` statement is.
#[derive(Clone, Copy, PartialEq)]
enum Source {
    /// The keyword `this`.
    This,
    /// The name of a type that has static methods only.
    Class,
    /// Any other expression.
    Value,
}

/// Whether BC's rule for a `with` statement covers a value of type `t` as its subject: every type that has methods and
/// that the AL compiler accepts there (corpus-pr3073:"WOBFlow", corpus-pr3073:"WOBValues"; assumption with-any-subject).
/// The part, the filter and the request page of a test page, a .NET value and a system option were not measured; the
/// lowering refuses those.
pub(crate) fn measured_subject(catalog: &Catalog, t: &Ty) -> bool {
    match t {
        Ty::Record { .. }
        | Ty::Object(
            ObjKind::Codeunit
            | ObjKind::Report
            | ObjKind::Page
            | ObjKind::XmlPort
            | ObjKind::Query
            | ObjKind::Interface,
            _,
        ) => true,
        Ty::Object(..) | Ty::TestRequestPage(_) | Ty::TestPart(_) | Ty::TestFilter(_) | Ty::DotNet(_) => false,
        Ty::Builtin(name) if al_builtins::sysenum::members(name).is_some() => false,
        t => !no_with_subject(t) && receiver_of(t).is_some_and(|r| catalog.knows_receiver(&r)),
    }
}

/// The types the AL compiler rejects as a subject (AL0140): the names of such a statement stay unresolved.
fn no_with_subject(t: &Ty) -> bool {
    matches!(
        t,
        Ty::Option(_) | Ty::Enum(_) | Ty::Code(_) | Ty::Char | Ty::DateFormula | Ty::Array(..)
    )
}

/// Writes out the statements of a region.
struct Writer<'d> {
    draft: &'d WithDraft,
    /// The subject of each `with` statement of the region, by start offset.
    subjects: HashMap<usize, SyntaxNode>,
    /// The offset the next token gets.
    at: usize,
    origins: Vec<(usize, usize)>,
}

impl Writer<'_> {
    /// `n` with its names qualified. Inside a subject written before a bare name, `name` is the offset of that name.
    fn node(&mut self, n: &SyntaxNode, name: Option<usize>) -> GreenNode {
        let start = usize::from(n.text_range().start());
        if n.kind() == SyntaxKind::WithStmt {
            return match n.children().nth(1) {
                Some(body) => self.node(&body, name),
                None => GreenNode::new(SyntaxKind::Block.into(), []),
            };
        }
        let subject = (n.kind() == SyntaxKind::NameRef)
            .then(|| self.draft.supplied.get(&start))
            .flatten()
            .and_then(|w| self.subjects.get(w))
            .cloned();
        if let Some(subject) = subject {
            let name = name.unwrap_or(start);
            let qualified = [
                NodeOrToken::Node(self.node(&subject, Some(name))),
                NodeOrToken::Token(self.token(GreenToken::new(SyntaxKind::Dot.into(), "."), name)),
                NodeOrToken::Node(self.children(n, Some(name))),
            ];
            return GreenNode::new(SyntaxKind::MemberExpr.into(), qualified);
        }
        self.children(n, name)
    }

    fn children(&mut self, n: &SyntaxNode, name: Option<usize>) -> GreenNode {
        let children: Vec<_> = n
            .children_with_tokens()
            .map(|c| match c {
                NodeOrToken::Node(c) => NodeOrToken::Node(self.node(&c, name)),
                NodeOrToken::Token(t) => {
                    let origin = name.unwrap_or_else(|| t.text_range().start().into());
                    NodeOrToken::Token(self.token(t.green().to_owned(), origin))
                }
            })
            .collect();
        GreenNode::new(n.kind().into(), children)
    }

    fn token(&mut self, t: GreenToken, origin: usize) -> GreenToken {
        self.origins.push((self.at, origin));
        self.at += usize::from(t.text_len());
        t
    }
}

/// `subject` without the parentheses around it: `with (Var) do` reads the variable itself.
fn without_parens(mut subject: SyntaxNode) -> SyntaxNode {
    while subject.kind() == SyntaxKind::ParenExpr {
        let Some(inner) = subject.children().next() else { break };
        subject = inner;
    }
    subject
}

/// The region of statement `with`, without what the check of its body finds.
fn write_out(with: &SyntaxNode, draft: &WithDraft) -> Option<WithRegion> {
    let file = with.ancestors().last()?;
    let base = usize::from(file.text_range().end());
    let subjects = with
        .descendants()
        .filter(|n| n.kind() == SyntaxKind::WithStmt)
        .filter_map(|n| {
            Some((
                usize::from(n.text_range().start()),
                without_parens(n.children().next()?),
            ))
        })
        .collect();
    let mut writer = Writer {
        draft,
        subjects,
        at: base + usize::from(with.text_range().start()),
        origins: Vec::new(),
    };
    let start = writer.at;
    let mut green = writer.node(with, None);
    let span = start..writer.at;
    let mut path = Vec::new();
    for n in with.ancestors() {
        let Some(parent) = n.parent() else { break };
        path.push(n.index());
        green = parent.green().replace_child(n.index(), NodeOrToken::Node(green));
    }
    // The changed file follows the file itself.
    path.push(1);
    path.reverse();
    let both = [NodeOrToken::Node(file.green().into_owned()), NodeOrToken::Node(green)];
    Some(WithRegion {
        root: GreenNode::new(file.kind().into(), both),
        path,
        base,
        written: with.text_range().start().into()..with.text_range().end().into(),
        span,
        origins: writer.origins,
        types: PosMap::default(),
        resolutions: PosMap::default(),
    })
}

impl<'a> Checker<'a> {
    /// What the bare name `n`, written at the start of `node`, means as a member of a `with` subject: of the innermost
    /// statement whose subject has it. With `called` only a member that can be called counts.
    pub(crate) fn with_name(&mut self, sc: &Scope, node: &SyntaxNode, n: &str, called: bool) -> Option<E> {
        for w in sc.withs.clone().iter().rev() {
            let Some(mut e) = self.with_member(sc, w, n) else {
                continue;
            };
            match &mut e {
                E::Callable(cs) => cs.iter_mut().for_each(|c| c.with_off = Some(w.at)),
                _ if called => continue,
                _ => {}
            }
            if !called && let Some(r) = self.field_res(sc, &w.ty, n) {
                self.record_with(sc, node, r, Some(w.at));
            }
            if let Some(draft) = &mut self.with_draft {
                draft.supplied.insert(node.text_range().start().into(), w.at);
            }
            return Some(e);
        }
        None
    }

    /// Member `name` of the subject of `with`. The data items, elements and controls of an object are no members of a
    /// variable of it (corpus-pr3073:"WOBFlow"/F06_QueryBuiltins, corpus-pr3073:"WOBNames"/N13_QueryColumnVsGlobal),
    /// except the columns of a query.
    fn with_member(&mut self, sc: &Scope, with: &With, name: &str) -> Option<E> {
        if with.source == Source::Class {
            return self.static_members(&with.ty, name).map(E::Callable);
        }
        let e = self.member(sc, &with.ty, name).filter(|e| {
            !matches!(
                (&with.ty, e),
                (
                    Ty::Object(ObjKind::Page | ObjKind::Query | ObjKind::Report | ObjKind::XmlPort, _),
                    E::Val(Ty::Unknown | Ty::TestPart(_))
                )
            )
        })?;
        match e {
            E::Callable(cs) => self.without_local_procedures(sc, with, name, cs).map(E::Callable),
            e => Some(e),
        }
    }

    /// `cs`, the procedures `name` of the subject of `with`, without the local ones where the subject is the object
    /// `this`: its local procedures are no members (corpus-pr3073:"WOBThis"/H07_LocalVsLocalProcedure,
    /// corpus-pr3073:"WOBThis"/H15_OuterVsThisLocalProcedure), its internal ones are
    /// (corpus-pr3073:"WOBThis"/H17_OuterVsThisInternalProcedure). Its global variables are not either
    /// (corpus-pr3073:"WOBThis"/H04_LocalVsGlobalVariable); `member` has none for an object.
    fn without_local_procedures(
        &mut self,
        sc: &Scope,
        with: &With,
        name: &str,
        mut cs: Vec<Cand>,
    ) -> Option<Vec<Cand>> {
        let members = &self.members;
        let is_local = |c: &Cand| {
            matches!(c.target, Res::Proc { object, offset } if members[object]
                .procedures_named(name)
                .iter()
                .any(|p| p.declared_in == object && p.offset == offset && p.local))
        };
        let own = with.source == Source::This && matches!(with.ty, Ty::Object(..));
        let before = cs.len();
        if own {
            cs.retain(|c| !is_local(c));
            if cs.is_empty() {
                return None;
            }
        }
        // Not measured: overloads of which some are local, and a local procedure of a subject that is not `this`. `this`
        // of a page, report or XmlPort has a type only here, so `this.Name` is served for a procedure alone; and `this.Name`
        // is the global variable where the object has one of that name too.
        let page_like = matches!(
            with.ty,
            Ty::Object(ObjKind::Page | ObjKind::Report | ObjKind::XmlPort, _)
        );
        let unserved = if own {
            cs.len() < before
                || sc.globals.contains_key(&name.to_lowercase())
                || page_like && cs.iter().any(|c| !matches!(c.target, Res::Proc { .. }))
        } else {
            cs.iter().any(is_local)
        };
        if let Some(draft) = &mut self.with_draft {
            draft.unserved |= unserved;
        }
        Some(cs)
    }

    /// The type of `this` as the subject in a page, report or XmlPort, which has no type as an expression
    /// (corpus-pr3073:"WOBThis"/H11_PageThis, corpus-pr3073:"WOBThis"/H12_ReportThis, corpus-pr3073:"WOBThis"/H13_XmlPortThis).
    fn this_object(&self, sc: &Scope) -> Option<Ty> {
        let o = &self.ws.objects[sc.oi];
        (sc.self_obj == sc.oi && matches!(o.kind, ObjKind::Page | ObjKind::Report | ObjKind::XmlPort))
            .then(|| Ty::Object(o.kind, o.name.as_str().into()))
    }

    /// What `subject` is, and the type whose members it supplies.
    fn with_subject(&mut self, sc: &mut Scope, subject: &SyntaxNode) -> (Source, Ty) {
        let e = self.infer(sc, subject);
        // `with Session do`: the name of a type of which every method is a static one
        // (corpus-pr3073:"WOBValues"/StaticClassSubjects). A type that also has values was not measured.
        if let E::TypeName(class @ Ty::Builtin(name)) = &e
            && subject.kind() == SyntaxKind::NameRef
            && self.catalog.knows_receiver(name)
            && !self
                .catalog
                .signatures
                .iter()
                .any(|s| s.instance && s.receiver.eq_ignore_ascii_case(name))
        {
            return (Source::Class, class.clone());
        }
        let t = self.ty_of_inferred(sc, subject, e);
        if !is_this_keyword(&without_parens(subject.clone())) {
            return (Source::Value, t);
        }
        (Source::This, self.this_object(sc).unwrap_or(t))
    }

    /// Whether the members of type `t` are known, so that `with` can take names from it.
    fn supplies_names(&self, sc: &Scope, t: &Ty) -> bool {
        match t {
            // Names are only taken from an object that is known: an unresolved one would swallow every name and hide the
            // unresolved-name diagnostics.
            Ty::Record { table, .. } => self.resolve(sc, ObjKind::Table, table).is_some(),
            Ty::Object(kind, name) => self.resolve(sc, *kind, name).is_some(),
            t if no_with_subject(t) => false,
            t => receiver_of(t).is_some_and(|r| self.catalog.knows_receiver(&r)),
        }
    }

    /// `with X do S`: the subject's members come before every variable and procedure of the code around it. A field wins
    /// over a global, a local, a procedure of the codeunit and a builtin method of the same name
    /// (corpus:"LT WithAmb"); the inner statement's record comes first, then the outer's (corpus:"LT WithN"). The
    /// subject itself is read in the scope outside this statement.
    pub(crate) fn walk_with(&mut self, sc: &mut Scope, node: &SyntaxNode) {
        let mut kids = node.children();
        let subject = kids.next();
        let body: Vec<SyntaxNode> = kids.collect();
        let Some(subject) = subject.filter(|s| is_expr(s.kind())) else {
            body.iter().for_each(|b| self.walk(sc, b));
            return;
        };
        let raised = self.diags.len();
        // The outermost statement whose subject is more than a record variable gets a region for all it holds. A record
        // subject that the lowering reads as a place keeps that way (`Lowerer::with_stmt`).
        let outermost = self.with_draft.is_none();
        if outermost {
            self.with_draft = Some(WithDraft::default());
        }
        let (source, t) = self.with_subject(sc, &subject);
        let is_record = matches!(t, Ty::Record { .. });
        let own_region =
            outermost && !(is_record && subject.kind() == SyntaxKind::NameRef && self.is_variable(sc, &subject));
        if outermost && !own_region {
            self.with_draft = None;
        }
        let subject_fails = self.diags.len() > raised;
        let known = source == Source::Class || self.supplies_names(sc, &t);
        let refuse = !known && !subject_fails && !is_record && !no_with_subject(&t) && !matches!(t, Ty::Object(..));
        let measured = match source {
            Source::Class => true,
            // `this` in the default body of an interface procedure was not measured.
            Source::This => !matches!(t, Ty::Object(ObjKind::Interface, _)),
            Source::Value => measured_subject(self.catalog, &t) && self.measured_subject_expression(sc, &subject, &t),
        };
        if let Some(draft) = &mut self.with_draft {
            draft.unserved |= !known || !measured;
        }
        let found = self.diags.len();
        if known {
            let at = usize::from(node.text_range().start());
            sc.withs.push(With { ty: t, at, source });
        }
        body.iter().for_each(|b| self.walk(sc, b));
        if known {
            sc.withs.pop();
        }
        if refuse {
            // The lowering refuses the statement and names the type, so the names it may supply are no errors of the app.
            self.diags.truncate(found);
        }
        if own_region
            && let Some(draft) = self.with_draft.take()
            && !draft.unserved
        {
            self.check_region(sc, node, &draft, raised);
        }
    }

    /// Whether BC was measured with a subject of type `t` written as `subject`: a variable of any measured type; a
    /// function result or an array element for a codeunit, a record and an interface (cells F08, F09, F11 and F23:
    /// corpus-pr3073:"WOBFlow"); a function result that is a Text or an ErrorInfo
    /// (corpus-pr3073:"WOBValues"/FunctionResultSubject_EvaluatedAtEveryReference); a Text, Blob, Media or MediaSet field
    /// of a record (corpus-pr3073:"WOBValues"/TextSubjects_MemberWinsOverCallerName,
    /// corpus-pr3073:"WOBValues"/FieldSubjects_BlobMediaAndMediaSet).
    fn measured_subject_expression(&self, sc: &Scope, subject: &SyntaxNode, t: &Ty) -> bool {
        if subject.kind() == SyntaxKind::NameRef && self.is_variable(sc, subject) {
            return true;
        }
        let read = matches!(
            subject.kind(),
            SyntaxKind::NameRef | SyntaxKind::CallExpr | SyntaxKind::MemberExpr
        );
        match t {
            Ty::Record { .. } => return true,
            Ty::Object(ObjKind::Codeunit | ObjKind::Interface, _) => {}
            Ty::Text(_) if read => {}
            Ty::Builtin(name) if read && matches!(&**name, "ErrorInfo" | "Blob" | "Media" | "MediaSet") => {}
            _ => return false,
        }
        // The variable of a base object of another app, or of another extension, was not measured.
        subject.descendants().all(|n| match self.recorded_res(sc, &n) {
            Some(Res::BaseGlobal(_)) => self.extends_own_app(sc),
            Some(Res::ExtGlobal { .. } | Res::RecGlobal { .. } | Res::ThisBaseGlobal(_)) => false,
            _ => true,
        })
    }

    /// Whether the name `n` is a variable, not a call written without parentheses: also a protected variable of the page or
    /// report an extension of the same app extends (corpus-pr3073:"WOBBaseVars"/V01_PageExtensionList,
    /// corpus-pr3073:"WOBBaseVars"/V09_ReportExtensionList). One of another app was not measured.
    fn is_variable(&self, sc: &Scope, n: &SyntaxNode) -> bool {
        match self.recorded_res(sc, n) {
            Some(Res::Local(_) | Res::Global(_)) => true,
            Some(Res::BaseGlobal(_)) => self.extends_own_app(sc),
            _ => false,
        }
    }

    fn recorded_res(&self, sc: &Scope, n: &SyntaxNode) -> Option<&Res> {
        let r = n.text_range();
        let res = self.resolutions.get(&(sc.file, r.start().into(), r.end().into()));
        res.map(Res::inner)
    }

    /// Whether the code is in an extension of a page or report of the same app.
    fn extends_own_app(&self, sc: &Scope) -> bool {
        sc.base_obj
            .is_some_and(|b| self.ws.objects[b].app == self.ws.objects[sc.oi].app)
    }

    /// Checks the code statement `with` stands for and records it. The diagnostics from `raised` on are those of the
    /// statement as written; code that raises another one is not recorded, and the lowering refuses the statement.
    fn check_region(&mut self, sc: &mut Scope, with: &SyntaxNode, draft: &WithDraft, raised: usize) {
        let Some(mut region) = write_out(with, draft) else {
            return;
        };
        let Some(body) = region.body() else { return };
        let types = std::mem::take(&mut self.types);
        let resolutions = std::mem::take(&mut self.resolutions);
        let written = self.diags.len();
        self.walk(sc, &body);
        region.types = std::mem::replace(&mut self.types, types);
        region.resolutions = std::mem::replace(&mut self.resolutions, resolutions);
        let more = self.diags.split_off(written);
        let as_written = more.iter().all(|d| {
            let at = region.origin(d.offset);
            self.diags[raised..].iter().any(|o| o.offset == at && o.code == d.code)
        });
        if as_written {
            self.record(sc, with, Res::WithRegion(std::sync::Arc::new(region)));
        }
    }
}

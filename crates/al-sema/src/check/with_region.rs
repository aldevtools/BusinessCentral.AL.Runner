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
    /// The `CurrPage.X` subjects of the statements in it, which the region writes out again.
    currpage: Vec<String>,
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
    /// The name of a type.
    Class,
    /// Any other expression.
    Value,
}

/// What the subject expression resolved to, or that it is the name of a type.
#[derive(Clone, Copy, PartialEq)]
enum Form {
    /// A variable: also `this.Name`, `CurrPage.Name` and a same-app base page or report variable.
    Variable,
    /// A field of a record.
    Field,
    /// The result of a procedure or a built-in method.
    Result,
    /// An element of an array.
    Element,
    /// A field, action, part or filter of a test page.
    Control,
    /// The name of a type, of which the body then calls the static methods.
    TypeName,
}

/// Every type BC was measured with as a `with` subject, by the form of the subject. A type or form that is not listed
/// keeps the refusal. The cell of each row is in corpus PR 3073 or in the cells the assumption with-any-subject names
/// (tests/neighbors/with-any-subject/probe-facts.tsv, one row per type and form).
const SUBJECTS: &[(Form, &[&str])] = &[
    (
        Form::Variable,
        &[
            // corpus-pr3073:"WOBFlow"
            "Codeunit",
            "Report",
            "Page",
            "XmlPort",
            "Query",
            "Interface",
            "TestPage",
            "Record",
            "List",
            "Dictionary",
            "JsonObject",
            "TextBuilder",
            "XmlElement",
            "RecordRef",
            // corpus-pr3073:"WOBValues"
            "Text",
            "Label",
            "Integer",
            "BigInteger",
            "Decimal",
            "Boolean",
            "Byte",
            "Guid",
            "Variant",
            "Date",
            "Time",
            "DateTime",
            "Duration",
            "RecordId",
            "FieldRef",
            "KeyRef",
            "ModuleInfo",
            "Version",
            "SecretText",
            "OutStream",
            "InStream",
            "BigText",
            "Dialog",
            "ErrorInfo",
            "Notification",
            "FilterPageBuilder",
            "SessionSettings",
            "DataTransfer",
            "HttpClient",
            "HttpContent",
            "HttpHeaders",
            "HttpRequestMessage",
            "HttpResponseMessage",
            "Cookie",
            "JsonToken",
            "JsonArray",
            "JsonValue",
            "XmlDocument",
            "XmlNode",
            // BC 28.5 standalone cells T01 to T20 (assumption with-any-subject)
            "XmlAttribute",
            "XmlAttributeCollection",
            "XmlCData",
            "XmlComment",
            "XmlDeclaration",
            "XmlNamespaceManager",
            "XmlNameTable",
            "XmlNodeList",
            "XmlProcessingInstruction",
            "XmlText",
            "ModuleDependencyInfo",
            "TestHttpResponseMessage",
            "TestHttpRequestMessage",
            "WebServiceActionContext",
            "FileUpload",
        ],
    ),
    // corpus-pr3073:"WOBValues"
    (Form::Field, &["Text", "Blob", "Media", "MediaSet"]),
    // corpus-pr3073:"WOBFlow", corpus-pr3073:"WOBValues"
    (Form::Result, &["Codeunit", "Record", "Interface", "Text", "ErrorInfo"]),
    // corpus-pr3073:"WOBElements", corpus-pr3073:"WOBFlow"
    (Form::Element, &["Codeunit", "Record", "Interface"]),
    // BC 28.5 standalone cells T13 to T16
    (Form::Control, &["TestField", "TestAction", "TestPart", "TestFilter"]),
    (
        Form::TypeName,
        &[
            // corpus-pr3073:"WOBValues"/StaticClassSubjects
            "Session",
            "System",
            "CompanyProperty",
            "NumberSequence",
            "IsolatedStorage",
            "NavApp",
            "ProductName",
            "SessionInformation",
            // BC 28.5 standalone cells S01 to S13
            "Codeunit",
            "Page",
            "Report",
            "XmlPort",
            "Query",
            "Debugger",
            "TaskScheduler",
            "File",
            "Dialog",
            "Text",
            "Version",
            "XmlElement",
            "XmlDocument",
        ],
    ),
];

fn measured(form: Form, receiver: &str) -> bool {
    SUBJECTS
        .iter()
        .any(|(f, types)| *f == form && types.iter().any(|t| t.eq_ignore_ascii_case(receiver)))
}

/// The name [`SUBJECTS`] has for type `t`. The catalog has no receiver for an interface.
fn subject_receiver(t: &Ty) -> Option<String> {
    match t {
        Ty::Object(ObjKind::Interface, _) => Some("Interface".into()),
        t => receiver_of(t),
    }
}

/// Whether BC was measured with a value of type `t` as the subject of a `with` statement, in some form.
pub(crate) fn measured_subject(t: &Ty) -> bool {
    !no_with_subject(t) && subject_receiver(t).is_some_and(|r| SUBJECTS.iter().any(|(f, _)| measured(*f, &r)))
}

/// The types the AL compiler rejects as a subject (AL0140): the names of such a statement stay unresolved.
fn no_with_subject(t: &Ty) -> bool {
    matches!(
        t,
        Ty::Option(_) | Ty::Enum(_) | Ty::Code(_) | Ty::Char | Ty::DateFormula | Ty::Array(..)
    )
}

/// Whether `n` is the word `CurrPage`, with no local of that name.
pub(super) fn is_currpage(sc: &Scope, n: &SyntaxNode) -> bool {
    n.kind() == SyntaxKind::NameRef
        && name_of(n).eq_ignore_ascii_case("currpage")
        && !sc.vars.iter().any(|frame| frame.contains_key("currpage"))
}

/// The test page filter whose method `target` a `with` statement supplies: the first argument of `SetFilter` and
/// `GetFilter` names a field of its table, as after `X.` (BC 28.5 standalone cell T16, assumption with-any-subject).
pub(super) fn with_filter(sc: &Scope, target: &E) -> Option<Ty> {
    let E::Callable(cands) = target else { return None };
    let at = cands.first()?.with_off?;
    let with = sc.withs.iter().find(|w| w.at == at)?;
    matches!(with.ty, Ty::TestFilter(_)).then(|| with.ty.clone())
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

/// The subject of statement `with` without the parentheses around it, which change nothing for any kind of subject (BC
/// 28.5 standalone cells R01 to R21, assumption with-any-subject). The checker and the lowering read a subject only here.
pub(crate) fn subject_of(with: &SyntaxNode) -> Option<SyntaxNode> {
    let mut subject = with.children().next()?;
    while subject.kind() == SyntaxKind::ParenExpr {
        let Some(inner) = subject.children().next() else { break };
        subject = inner;
    }
    Some(subject)
}

/// The region of statement `with`, without what the check of its body finds.
fn write_out(with: &SyntaxNode, draft: &WithDraft) -> Option<WithRegion> {
    let file = with.ancestors().last()?;
    let base = usize::from(file.text_range().end());
    let subjects = with
        .descendants()
        .filter(|n| n.kind() == SyntaxKind::WithStmt)
        .filter_map(|n| Some((usize::from(n.text_range().start()), subject_of(&n)?)))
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
            let members = self.static_members(&with.ty, name)?;
            // A type name with a method that only a value has was not measured.
            let receiver = receiver_of(&with.ty)?;
            if self.catalog.overloads(&receiver, name).iter().all(|s| s.instance)
                && let Some(draft) = &mut self.with_draft
            {
                draft.unserved = true;
            }
            return Some(E::Callable(members));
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
            e => self.control_member(sc, &with.ty, name, e),
        }
    }

    /// `e`, the value `name` of the subject, unless it is a section of the page that a test handle shows and that is no
    /// member. Measured (standalone cells): a field, an action and a part are members, a repeater is not. Every other
    /// section kind keeps main's answer.
    fn control_member(&mut self, sc: &Scope, subject: &Ty, name: &str, e: E) -> Option<E> {
        let (Ty::TestPage(page) | Ty::TestPart(page)) = subject else {
            return Some(e);
        };
        let section = self
            .resolve(sc, ObjKind::Page, page)
            .and_then(|oi| self.named_section(oi, name));
        match section.map(|s| s.name().to_ascii_lowercase()).as_deref() {
            Some("repeater") => None,
            None | Some("field" | "action" | "part") => Some(e),
            Some(_) => {
                if let Some(draft) = &mut self.with_draft {
                    draft.unserved = true;
                }
                Some(e)
            }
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
        // `with Session do`, `with Codeunit do`: the name of a type.
        let class = match &e {
            E::TypeName(Ty::Builtin(name)) => Some(name.to_string()),
            E::ObjKeyword(kind) => Some(kind_receiver(*kind).to_string()),
            _ => None,
        };
        if let Some(class) = class
            && subject.kind() == SyntaxKind::NameRef
            && measured(Form::TypeName, &class)
        {
            return (Source::Class, Ty::Builtin(class.as_str().into()));
        }
        let t = self.ty_of_inferred(sc, subject, e);
        if !is_this_keyword(subject) {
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
        let body: Vec<SyntaxNode> = node.children().skip(1).collect();
        let Some(subject) = subject_of(node).filter(|s| is_expr(s.kind())) else {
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
        let named = self.currpage_subjects.len();
        if let Some(key) = self.currpage_variable(sc, &subject) {
            if let Some(draft) = &mut self.with_draft {
                draft.currpage.push(key.clone());
            }
            self.currpage_subjects.push(key);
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
            Source::Value => self.measured_subject_expression(sc, &subject, &t),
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
            self.currpage_subjects.extend_from_slice(&draft.currpage);
            self.check_region(sc, node, &draft, raised);
        }
        self.currpage_subjects.truncate(named);
    }

    /// The variable `X` of a subject written `CurrPage.X` in the code of a page that declares it `protected`.
    fn currpage_variable(&self, sc: &Scope, subject: &SyntaxNode) -> Option<String> {
        let o = &self.ws.objects[sc.oi];
        if subject.kind() != SyntaxKind::MemberExpr || o.kind != ObjKind::Page || sc.self_obj != sc.oi {
            return None;
        }
        let kids: Vec<_> = subject.children().collect();
        let [base, member] = kids.as_slice() else {
            return None;
        };
        let key = name_of(member).to_lowercase();
        let protected = crate::base_access::visible_vars(&self.ws.object_ast(sc.oi));
        (is_currpage(sc, base) && protected.iter().any(|(name, _)| *name == key)).then_some(key)
    }

    /// `CurrPage.X` inside a `with` statement whose subject names it: the page's variable, as the plain name is (BC
    /// 28.5 standalone cell H07, assumption with-any-subject). Elsewhere the member keeps the diagnostic it had.
    pub(crate) fn currpage_global(&mut self, sc: &mut Scope, node: &SyntaxNode, kids: &[SyntaxNode]) -> Option<E> {
        let [base, member] = kids else { return None };
        let key = name_of(member).to_lowercase();
        if !(self.currpage_subjects.contains(&key) && is_currpage(sc, base)) {
            return None;
        }
        let t = sc.globals.get(&key).cloned()?;
        self.infer(sc, base);
        self.record(sc, node, Self::global_res(sc, key));
        Some(E::Val(t))
    }

    /// Whether BC was measured with a subject of type `t` in the form `subject` has ([`SUBJECTS`]). A record is served
    /// however it is written, as the lowering reads it as a place.
    fn measured_subject_expression(&self, sc: &Scope, subject: &SyntaxNode, t: &Ty) -> bool {
        if matches!(t, Ty::Record { .. }) {
            return true;
        }
        if no_with_subject(t) {
            return false;
        }
        let Some(receiver) = subject_receiver(t) else {
            return false;
        };
        if self.is_variable(sc, subject) {
            // `CurrPage.X` for a variable of the base page was not measured.
            let through_base = matches!(self.recorded_res(sc, subject), Some(Res::BaseGlobal(_)))
                && subject.kind() == SyntaxKind::MemberExpr;
            return !through_base && measured(Form::Variable, &receiver);
        }
        // The variable of a base object of another app, or of another extension, was not measured.
        let foreign = subject.descendants().any(|n| match self.recorded_res(sc, &n) {
            Some(Res::BaseGlobal(_)) => !self.extends_own_app(sc),
            Some(Res::ExtGlobal { .. } | Res::RecGlobal { .. } | Res::ThisBaseGlobal(_)) => true,
            _ => false,
        });
        !foreign
            && self
                .subject_form(sc, subject, &receiver)
                .is_some_and(|f| measured(f, &receiver))
    }

    /// The form of a subject that is no variable, by what it resolved to.
    fn subject_form(&self, sc: &Scope, subject: &SyntaxNode, receiver: &str) -> Option<Form> {
        if measured(Form::Control, receiver) {
            // A control reached through a test page, not through its request page.
            let base = subject.children().next()?.text_range();
            let key = (sc.file, base.start().into(), base.end().into());
            let of_page = matches!(self.types.get(&key), Some(Ty::TestPage(_) | Ty::TestPart(_)));
            return (subject.kind() == SyntaxKind::MemberExpr && of_page).then_some(Form::Control);
        }
        match subject.kind() {
            SyntaxKind::CallExpr => Some(Form::Result),
            SyntaxKind::IndexExpr => Some(Form::Element),
            SyntaxKind::NameRef | SyntaxKind::MemberExpr => match self.recorded_res(sc, subject)? {
                Res::Proc { .. } | Res::Builtin(_) => Some(Form::Result),
                Res::Field { .. } | Res::MovedStubField { .. } => Some(Form::Field),
                _ => None,
            },
            _ => None,
        }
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
